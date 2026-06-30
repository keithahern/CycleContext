import Foundation
import CoreLocation

/// Returns a coordinate `distance` metres away from `coord` along compass `bearing` (degrees).
/// Uses the great-circle "destination point" formula.
func destinationPoint(from coord: CLLocationCoordinate2D,
                      bearing: CLLocationDirection,
                      distance: CLLocationDistance) -> CLLocationCoordinate2D {
    let earthRadius = 6_371_000.0            // metres
    let angularDistance = distance / earthRadius
    let bearingRad = bearing * .pi / 180.0
    let lat1 = coord.latitude * .pi / 180.0
    let lon1 = coord.longitude * .pi / 180.0

    let lat2 = asin(sin(lat1) * cos(angularDistance) +
                    cos(lat1) * sin(angularDistance) * cos(bearingRad))
    let lon2 = lon1 + atan2(sin(bearingRad) * sin(angularDistance) * cos(lat1),
                            cos(angularDistance) - sin(lat1) * sin(lat2))

    return CLLocationCoordinate2D(latitude: lat2 * 180.0 / .pi,
                                  longitude: lon2 * 180.0 / .pi)
}

/// Smallest signed difference between two bearings, in the range (-180, 180].
func angleDelta(_ a: CLLocationDirection, _ b: CLLocationDirection) -> Double {
    var d = (a - b).truncatingRemainder(dividingBy: 360)
    if d > 180 { d -= 360 }
    if d < -180 { d += 360 }
    return d
}

/// Normalises a bearing into 0..<360.
func normalizeBearing(_ b: CLLocationDirection) -> CLLocationDirection {
    let m = b.truncatingRemainder(dividingBy: 360)
    return m < 0 ? m + 360 : m
}
