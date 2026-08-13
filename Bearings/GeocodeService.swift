import Foundation
import CoreLocation
import Contacts

/// Reverse-geocodes where you are, plus the next *distinct* area in each of the
/// four directions relative to travel.
///
/// For each direction we step outward until we reach an area whose name differs
/// from the one you're currently in — so a card never just repeats your own
/// suburb. The city name is deliberately never shown on the direction cards
/// (you already know which city you're in); each card shows the next area and,
/// underneath, its outer/parent region.
///
/// CLGeocoder is rate-limited and handles one request at a time, so every
/// request is issued sequentially with a small gap, and the whole refresh is
/// throttled.
@MainActor
final class GeocodeService: ObservableObject {
    @Published var current = PlaceInfo()
    @Published var neighbors: [RelativeDirection: AreaLabel] = [:]
    /// Raw dump of every geocoder field at your current spot — for the debug panel.
    @Published var debugDump: String = "Move outdoors to load location…"

    private let geocoder = CLGeocoder()

    /// Distances (metres) probed outward until a different area is found.
    private let probeDistances: [CLLocationDistance] = [350, 700, 1100, 1700, 2400]

    /// Gap between geocoding requests to respect the rate limit.
    private let requestGap: UInt64 = 250_000_000   // 0.25 s

    // Throttling state
    private var lastQueryLocation: CLLocation?
    private var lastQueryBearing: CLLocationDirection = -999
    private var lastRunTime: Date = .distantPast
    private var isWorking = false

    func update(location: CLLocation, bearing: CLLocationDirection) async {
        let movedEnough = lastQueryLocation.map { location.distance(from: $0) > 35 } ?? true
        let turnedEnough = abs(angleDelta(bearing, lastQueryBearing)) > 25
        let timeElapsed = Date().timeIntervalSince(lastRunTime) > 6

        guard !isWorking, (movedEnough || turnedEnough), timeElapsed else { return }

        isWorking = true
        lastRunTime = Date()
        lastQueryLocation = location
        lastQueryBearing = bearing
        defer { isWorking = false }

        // Where you are now.
        if let result = await reverseGeocode(location) {
            current = result.info
            debugDump = result.dump
        }

        // Next distinct area in each direction (relative to travel).
        let directions: [(RelativeDirection, CLLocationDirection)] = [
            (.ahead, bearing),
            (.behind, bearing + 180),
            (.left, bearing - 90),
            (.right, bearing + 90)
        ]

        for (direction, brg) in directions {
            if let label = await nextDistinctArea(from: location.coordinate,
                                                  bearing: brg,
                                                  current: current) {
                neighbors[direction] = label
            } else {
                neighbors[direction] = .placeholder
            }
        }
    }

    /// Steps outward along `bearing` until it reaches an area whose name differs
    /// from the area you're currently in, then returns its label.
    private func nextDistinctArea(from coord: CLLocationCoordinate2D,
                                  bearing: CLLocationDirection,
                                  current: PlaceInfo) async -> AreaLabel? {
        let currentFine = nonEmpty(current.suburb) ?? nonEmpty(current.region)
        var lastSeen: PlaceInfo?

        for distance in probeDistances {
            let point = destinationPoint(from: coord,
                                         bearing: normalizeBearing(bearing),
                                         distance: distance)
            let sample = CLLocation(latitude: point.latitude, longitude: point.longitude)
            let result = await reverseGeocode(sample)
            try? await Task.sleep(nanoseconds: requestGap)

            guard let info = result?.info else { continue }
            lastSeen = info

            // Compare at the suburb level (fall back to region if there's no suburb).
            let fine = nonEmpty(info.suburb) ?? nonEmpty(info.region)
            if let fine, fine != currentFine {
                return makeLabel(info)
            }
        }

        // Nothing clearly different within range: show the last sampled area if its
        // city at least differs from where you are; otherwise nothing.
        if let info = lastSeen, let city = nonEmpty(info.locality), city != currentFine {
            return makeLabel(info)
        }
        return nil
    }

    /// Builds a card label: administrative levels from the suburb outward, capped
    /// at the city (empties/duplicates dropped), plus any landmark kept separate.
    private func makeLabel(_ info: PlaceInfo) -> AreaLabel {
        let chain = [nonEmpty(info.suburb), nonEmpty(info.locality)]
        var areas: [String] = []
        for value in chain {
            if let value, !areas.contains(value) { areas.append(value) }
        }
        // Keep the landmark only if it isn't just repeating an administrative name.
        var interest = nonEmpty(info.interest)
        if let i = interest, areas.contains(i) { interest = nil }

        if areas.isEmpty && interest == nil { areas = ["—"] }
        return AreaLabel(areas: areas, interest: interest)
    }

    private func reverseGeocode(_ location: CLLocation) async -> (info: PlaceInfo, dump: String)? {
        await withCheckedContinuation { continuation in
            geocoder.reverseGeocodeLocation(location,
                                            preferredLocale: Locale(identifier: "en_IE")) { placemarks, _ in
                guard let p = placemarks?.first else {
                    continuation.resume(returning: nil)
                    return
                }
                // thoroughfare is the cleanest street name; fall back through other
                // fields because Apple sometimes leaves it empty even on a named road.
                let street = nonEmpty(p.thoroughfare)
                    ?? nonEmpty(p.postalAddress?.street)
                    ?? nonEmpty(p.name)
                let info = PlaceInfo(
                    suburb: nonEmpty(p.subLocality),
                    street: street,
                    locality: nonEmpty(p.locality),
                    region: nonEmpty(p.subAdministrativeArea),
                    interest: nonEmpty(p.areasOfInterest?.first)
                )
                continuation.resume(returning: (info, Self.dump(p)))
            }
        }
    }

    /// Formats every relevant field of a placemark so it can be inspected on-device.
    private nonisolated static func dump(_ p: CLPlacemark) -> String {
        func show(_ label: String, _ value: String?) -> String {
            "\(label): \(value?.isEmpty == false ? value! : "—")"
        }
        var lines = [
            show("name", p.name),
            show("thoroughfare", p.thoroughfare),
            show("subThoroughfare", p.subThoroughfare),
            show("subLocality  (suburb)", p.subLocality),
            show("locality     (city)", p.locality),
            show("subAdminArea (county)", p.subAdministrativeArea),
            show("adminArea    (region)", p.administrativeArea),
            show("postalCode", p.postalCode),
            show("country", p.country),
            show("inlandWater", p.inlandWater)
        ]
        if let aoi = p.areasOfInterest, !aoi.isEmpty {
            lines.append("areasOfInterest: \(aoi.joined(separator: ", "))")
        } else {
            lines.append("areasOfInterest: —")
        }
        return lines.joined(separator: "\n")
    }
}
