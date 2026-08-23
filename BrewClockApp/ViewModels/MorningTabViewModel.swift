import SwiftUI

@Observable
final class MorningTabViewModel {
    let settings: AppSettings
    var now = Date()

    init(settings: AppSettings) {
        self.settings = settings
    }

    var minutesSinceWake: Double {
        now.timeIntervalSince(settings.wakeTimeDate) / 60
    }

    var hoursSinceWake: Double {
        minutesSinceWake / 60
    }

    var shouldShowMorningGraph: Bool {
        hoursSinceWake < 6
    }

    var caffeineMinutes: Double {
        settings.caffeineTimeDate.timeIntervalSince(settings.wakeTimeDate) / 60
    }

    var cortisolLevel: Double {
        CaffeineModel.cortisolLevel(minutesSinceWake: max(0, minutesSinceWake))
    }

    var cortisolPercent: Int {
        Int(cortisolLevel * 100)
    }

    var cortisolColor: Color {
        CaffeineModel.caffeineColor(minutesSinceWake: minutesSinceWake, caffeineMinutes: caffeineMinutes)
    }

    var canDrinkCoffee: Bool {
        now >= settings.caffeineTimeDate
    }

    var msUntilCoffee: TimeInterval {
        settings.caffeineTimeDate.timeIntervalSince(now)
    }

    var formattedWakeTime: String {
        Self.formatTime(settings.wakeTimeDate)
    }

    func tick() {
        now = Date()
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }()

    static func formatTime(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }
}
