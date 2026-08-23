import Foundation

/// The minimal slice of state the widget needs from the main app.
/// Persisted to the App Group's `UserDefaults` so it survives between
/// the main app's process and the widget extension's process.
///
/// The times are only meaningful for the day they were confirmed on
/// (`confirmedDay`). Yesterday's wake time is deliberately not reused —
/// it could be dramatically different from today's — so once the day
/// changes the widget shows a "no wake time yet" state until the app
/// (foreground or HealthKit background update) confirms today's times.
struct WidgetSnapshot: Codable {
    let wakeTime: Date
    let caffeineTime: Date
    /// "yyyy-MM-dd" for the day the times are confirmed for; empty if the
    /// stored times haven't been confirmed for any day yet.
    let confirmedDay: String

    private static let storageKey = "widgetSnapshot.v3"

    static func load() -> WidgetSnapshot? {
        guard let data = BrewClockAppGroup.sharedDefaults.data(forKey: storageKey) else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        BrewClockAppGroup.sharedDefaults.set(data, forKey: Self.storageKey)
    }

    /// Whether the stored times apply to the day containing `date`.
    func isValid(on date: Date = Date()) -> Bool {
        !confirmedDay.isEmpty && confirmedDay == Self.dayString(for: date)
    }

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    /// Same "yyyy-MM-dd" format the app uses for its daily-confirmation keys.
    static func dayString(for date: Date) -> String {
        dayFormatter.string(from: date)
    }
}
