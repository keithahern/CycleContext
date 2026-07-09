import SwiftUI
import UIKit
import Combine
import MapKit
import CoreLocation

struct ContentView: View {
    @StateObject private var loc = LocationManager()
    @StateObject private var geo = GeocodeService()

    // Live map camera. We drive it manually from the compass heading so the map
    // rotates the moment you turn the phone — SwiftUI's followsHeading only reacts
    // to GPS course (i.e. while actually moving), which isn't what we want.
    @State private var camera: MapCameraPosition = .automatic

    // Camera distance in metres — roughly a neighbourhood-level view.
    private let mapDistance: CLLocationDistance = 650

    @State private var showDebug = false
    @State private var collapsed = false

    private func recenter() {
        guard let coord = loc.location?.coordinate else { return }
        camera = .camera(MapCamera(centerCoordinate: coord,
                                   distance: mapDistance,
                                   heading: loc.trueHeading,
                                   pitch: 0))
    }

    var body: some View {
        ZStack {
            // Live map background — user stays at the centre.
            Map(position: $camera) {
                UserAnnotation()
            }
            .mapStyle(.standard(pointsOfInterest: .excludingAll))
            .mapControls { }                 // no default buttons; we keep it glanceable
            .ignoresSafeArea()

            // Overlaid, glanceable information.
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    CompassView(heading: loc.trueHeading, available: loc.headingAvailable)
                        .padding(10)
                        .background(.ultraThinMaterial,
                                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer()

                VStack(spacing: 12) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.5))
                        .frame(width: 38, height: 5)

                    CurrentPlaceView(place: geo.current)

                    if !collapsed {
                        DirectionRose(neighbors: geo.neighbors)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(18)
                .background(.ultraThinMaterial,
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
                .contentShape(Rectangle())
                // Swipe down to shrink to just the place you're in; swipe up to restore.
                .gesture(
                    DragGesture(minimumDistance: 20)
                        .onEnded { value in
                            if value.translation.height > 30 {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { collapsed = true }
                            } else if value.translation.height < -30 {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { collapsed = false }
                            }
                        }
                )
                // Long-press the panel to inspect the raw geocoder fields.
                .onLongPressGesture(minimumDuration: 0.6) {
                    showDebug = true
                }
            }

            if !loc.authorized {
                PermissionPrompt()
            }

            if showDebug {
                DebugFieldsView(dump: geo.debugDump) { showDebug = false }
            }
        }
        .onAppear {
            loc.start()
            UIApplication.shared.isIdleTimerDisabled = true   // keep the screen on while cycling
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        // Refresh when you move: recentre the map and update the suburbs.
        .onReceive(loc.$location.compactMap { $0 }) { newValue in
            withAnimation(.easeInOut(duration: 0.3)) { recenter() }
            Task { await geo.update(location: newValue, bearing: loc.trueHeading) }
        }
        // ...and also when you turn (compass changes) even while standing still:
        // rotate the map and re-orient the ahead/behind/left/right suburbs, both keyed
        // to the same compass heading so screen-up always matches "Ahead".
        .onReceive(loc.$trueHeading) { newHeading in
            withAnimation(.easeInOut(duration: 0.2)) { recenter() }
            guard let here = loc.location else { return }
            Task { await geo.update(location: here, bearing: newHeading) }
        }
    }
}

// MARK: - Current place

private struct CurrentPlaceView: View {
    let place: PlaceInfo

    var body: some View {
        VStack(spacing: 4) {
            Text("YOU ARE IN")
                .font(.caption2).fontWeight(.bold)
                .tracking(3)
                .foregroundStyle(.secondary)

            Text(place.suburbDisplay)
                .font(.system(size: 42, weight: .heavy, design: .rounded))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
                .lineLimit(2)

            Text(place.streetDisplay)
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.cyan)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
                .lineLimit(2)
        }
    }
}

// MARK: - Compass (North indicator)

private struct CompassView: View {
    let heading: CLLocationDirection
    let available: Bool

    // A continuously-accumulating angle so the needle never spins the long way
    // round when the heading wraps past 360°/0°.
    @State private var displayedHeading: Double = 0

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.2), lineWidth: 2)

                // North needle + label rotate together so the red tip always points north.
                ZStack {
                    Image(systemName: "location.north.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(.red)
                        .offset(y: -6)
                    Text("N")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(.red)
                        .offset(y: -28)
                }
                .rotationEffect(.degrees(-displayedHeading))
                .animation(.easeOut(duration: 0.25), value: displayedHeading)
            }
            .frame(width: 64, height: 64)

            Text(available ? "\(Int(heading.rounded()))°" : "compass…")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .onAppear { displayedHeading = heading }
        .onChange(of: heading) { _, newValue in
            // Move by the shortest signed delta; keeps rotation continuous across the wrap.
            displayedHeading += angleDelta(newValue, displayedHeading)
        }
    }
}

// MARK: - Directional rose (neighbouring suburbs)

private struct DirectionRose: View {
    let neighbors: [RelativeDirection: AreaLabel]

    var body: some View {
        VStack(spacing: 10) {
            cell(.ahead)
            HStack(spacing: 10) {
                cell(.left)
                cell(.right)
            }
            cell(.behind)
        }
    }

    private func cell(_ direction: RelativeDirection) -> some View {
        let label = neighbors[direction]
        return VStack(spacing: 2) {
            HStack(spacing: 5) {
                Image(systemName: direction.systemImage)
                Text(direction.rawValue.uppercased())
            }
            .font(.caption2).fontWeight(.bold)
            .foregroundStyle(.secondary)

            Text(label?.primary ?? "…")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)

            ForEach(label?.rest ?? [], id: \.self) { level in
                Text(level)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }

            if let interest = label?.interest {
                HStack(spacing: 3) {
                    Image(systemName: "mappin.and.ellipse")
                    Text(interest)
                        .italic()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .font(.caption2)
                .foregroundStyle(Color.cyan)
                .padding(.top, 1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.primary.opacity(0.06),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Permission prompt

private struct PermissionPrompt: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "location.slash")
                .font(.system(size: 40))
            Text("Location access needed")
                .font(.headline)
            Text("Allow location while using the app so CycleContext can show the map, your suburb and street, and nearby suburbs. You can change this in Settings.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding(26)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(36)
    }
}

// MARK: - Debug overlay (long-press to open)

private struct DebugFieldsView: View {
    let dump: String
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.65).ignoresSafeArea()
                .onTapGesture(perform: onClose)

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Geocoder fields — here")
                        .font(.headline)
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(dump)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Tell me which field to use for the cards.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(20)
        }
    }
}

#Preview {
    ContentView()
}
