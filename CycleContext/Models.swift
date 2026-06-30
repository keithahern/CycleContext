import Foundation

/// Trims a string and returns nil if it's empty/whitespace.
/// Apple's geocoder sometimes returns "" rather than nil, which would otherwise
/// slip past `??` fallbacks.
func nonEmpty(_ value: String?) -> String? {
    guard let t = value?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
    return t
}

/// What we know about a single point on the map.
struct PlaceInfo: Equatable {
    var suburb: String?    // CLPlacemark.subLocality          (e.g. "Pembroke")
    var street: String?    // CLPlacemark.thoroughfare         (e.g. "St John's Road")
    var locality: String?  // CLPlacemark.locality             (the CITY, e.g. "Dublin")
    var region: String?    // CLPlacemark.subAdministrativeArea (the outer region, e.g. "Co. Dublin")
    var interest: String?  // CLPlacemark.areasOfInterest.first (a landmark, e.g. "Herbert Park")

    /// Best available name for where you are now, falling back to the town/city.
    var suburbDisplay: String { suburb ?? locality ?? "—" }

    /// Best available name for the street.
    var streetDisplay: String { street ?? "—" }
}

/// A label for a neighbouring area. `areas` holds the administrative levels from
/// the suburb outward, finest first, capped at the city (empties/duplicates
/// dropped). `interest` is a landmark/area-of-interest, kept separate so the UI
/// can style it differently from an administrative area.
struct AreaLabel: Equatable {
    var areas: [String]       // fine → coarse, e.g. ["Ballsbridge", "Dublin"]
    var interest: String?     // a landmark, shown with distinct styling

    var primary: String { areas.first ?? interest ?? "—" }
    var rest: [String] { Array(areas.dropFirst()) }

    static let placeholder = AreaLabel(areas: ["—"], interest: nil)
}

/// The four neighbours, relative to your direction of travel.
enum RelativeDirection: String, CaseIterable, Hashable {
    case ahead = "Ahead"
    case behind = "Behind"
    case left = "Left"
    case right = "Right"

    var systemImage: String {
        switch self {
        case .ahead: return "arrow.up"
        case .behind: return "arrow.down"
        case .left: return "arrow.left"
        case .right: return "arrow.right"
        }
    }
}
