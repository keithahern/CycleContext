import Foundation
import CoreLocation

/// Wraps CoreLocation: publishes position, compass heading (for the North arrow)
/// and course-over-ground (your direction of travel while cycling).
@MainActor
final class LocationManager: NSObject, ObservableObject {
    private let manager = CLLocationManager()

    @Published var location: CLLocation?
    @Published var trueHeading: CLLocationDirection = 0      // compass — drives the North arrow
    @Published var courseHeading: CLLocationDirection?       // direction of travel (when moving)
    @Published var authorized = false
    @Published var headingAvailable = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5          // metres
        manager.headingFilter = 3           // degrees
        manager.activityType = .fitness
        headingAvailable = CLLocationManager.headingAvailable()
    }

    func start() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    /// The bearing we treat as "ahead". Prefer course-over-ground while actually
    /// moving (more stable on a bike); otherwise fall back to the compass.
    var travelBearing: CLLocationDirection {
        if let c = courseHeading, c >= 0 { return c }
        return trueHeading
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorized = (status == .authorizedWhenInUse || status == .authorizedAlways)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            self.location = loc
            // course is valid (>= 0) and meaningful only when actually moving
            if loc.course >= 0 && loc.speed > 0.6 {
                self.courseHeading = loc.course
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateHeading newHeading: CLHeading) {
        guard newHeading.headingAccuracy >= 0 else { return }
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        Task { @MainActor in
            self.trueHeading = value
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Transient errors (e.g. kCLErrorLocationUnknown) are safe to ignore;
        // CoreLocation keeps trying.
    }
}
