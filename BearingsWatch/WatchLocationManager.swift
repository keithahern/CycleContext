import CoreLocation
import Contacts
import Foundation

@MainActor
final class WatchLocationManager: NSObject, ObservableObject {
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var lastGeocodedLocation: CLLocation?
    private var lastGeocodeDate: Date?

    @Published var location: CLLocation?
    @Published var heading: CLLocationDirection = 0
    @Published var suburb: String?
    @Published var street: String?
    @Published var authorized = false
    @Published var isLoadingPlace = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 10
        manager.headingFilter = 5
        manager.activityType = .fitness
    }

    func start() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    var headingText: String {
        String(format: "%03d°", Int(heading.rounded()) % 360)
    }

    var cardinalDirection: String {
        let directions = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        return directions[Int((heading + 22.5) / 45) % 8]
    }

    private func updatePlace(for location: CLLocation) {
        if let last = lastGeocodedLocation,
           location.distance(from: last) < 50,
           let date = lastGeocodeDate,
           Date().timeIntervalSince(date) < 15 {
            return
        }

        guard !geocoder.isGeocoding else { return }
        lastGeocodedLocation = location
        lastGeocodeDate = Date()
        isLoadingPlace = true

        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.isLoadingPlace = false }

            do {
                let placemarks = try await self.geocoder.reverseGeocodeLocation(location)
                guard let placemark = placemarks.first else { return }
                self.suburb = Self.nonEmpty(placemark.subLocality) ?? Self.nonEmpty(placemark.locality)
                self.street = Self.nonEmpty(placemark.thoroughfare)
                    ?? Self.nonEmpty(placemark.postalAddress?.street)
                    ?? Self.nonEmpty(placemark.name)
            } catch {
                // Keep the last successful place while the geocoder retries later.
            }
        }
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        return value
    }
}

extension WatchLocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorized = status == .authorizedWhenInUse || status == .authorizedAlways
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            self.location = location
            self.updatePlace(for: location)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateHeading newHeading: CLHeading) {
        guard newHeading.headingAccuracy >= 0 else { return }
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        Task { @MainActor in
            self.heading = value
        }
    }
}
