import SwiftUI

struct WatchContentView: View {
    @StateObject private var location = WatchLocationManager()

    var body: some View {
        VStack(spacing: 5) {
            FittingWatchText(
                location.suburb ?? (location.authorized ? "Finding area…" : "Location needed"),
                baseSize: 28,
                weight: .bold
            )

            FittingWatchText(
                location.street ?? "—",
                baseSize: 19,
                weight: .regular,
                color: .secondary
            )

            Spacer(minLength: 2)

            HStack(spacing: 4) {
                Image(systemName: "location.north.fill")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(.cyan)
                    .frame(width: 42, height: 42)
                    .rotationEffect(.degrees(location.heading))
                    .animation(.easeOut(duration: 0.2), value: location.heading)

                Text(location.cardinalDirection)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text(location.headingText)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 4)
        .task {
            location.start()
        }
    }
}

/// Chooses the largest one-line size that fits the available watch width.
private struct FittingWatchText: View {
    let value: String
    let baseSize: CGFloat
    let weight: Font.Weight
    let color: Color

    init(_ value: String, baseSize: CGFloat, weight: Font.Weight, color: Color = .primary) {
        self.value = value
        self.baseSize = baseSize
        self.weight = weight
        self.color = color
    }

    var body: some View {
        Text(value)
            .font(.system(size: baseSize, weight: weight))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.35)
            .frame(maxWidth: .infinity)
    }
}
