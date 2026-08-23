import Foundation

/// Shared between the main app and the widget extension.
/// The same identifier must be added as an App Group capability on both targets.
enum BrewClockAppGroup {
    static let identifier = "group.Rob.BrewClock"

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}
