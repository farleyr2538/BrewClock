import SwiftUI

@Observable
final class SettingsViewModel {
    let settings: AppSettings

    init(settings: AppSettings) {
        self.settings = settings
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    // MARK: - Bindings

    var wakeTimeBinding: Binding<Date> {
        Binding(
            get: { self.settings.wakeTimeDate },
            set: { newDate in
                let components = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                // Mark the override before setting the time so the widget
                // snapshot published by the setters counts as today's data.
                self.settings.hasManualWakeTimeOverride = true
                self.settings.manualOverrideDate = Self.dateFormatter.string(from: Date())
                self.settings.wakeHour = components.hour ?? 7
                self.settings.wakeMinute = components.minute ?? 0
            }
        )
    }

    var bedtimeBinding: Binding<Date> {
        Binding(
            get: { self.settings.bedtimeDate },
            set: { newDate in
                let components = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                // Mark the override before setting the time so the HealthKit
                // background task sees the flag before it can check it.
                self.settings.hasManualBedtimeOverride = true
                self.settings.manualOverrideDate = Self.dateFormatter.string(from: Date())
                self.settings.bedtimeHour = components.hour ?? 22
                self.settings.bedtimeMinute = components.minute ?? 30
            }
        )
    }

    var healthKitBinding: Binding<Bool> {
        Binding(
            get: { self.settings.useHealthKitData },
            set: { newValue in
                self.settings.useHealthKitData = newValue
                if newValue {
                    Task {
                        await self.settings.updateFromHealthKit()
                    }
                }
            }
        )
    }

    // MARK: - HealthKit Restore

    var canRestoreHealthKitWakeTime: Bool {
        settings.useHealthKitData &&
        settings.hasStoredHealthKitWakeTime &&
        (settings.wakeHour != settings.healthKitWakeHour || settings.wakeMinute != settings.healthKitWakeMinute)
    }

    var canRestoreHealthKitBedtime: Bool {
        settings.useHealthKitData &&
        settings.hasStoredHealthKitBedtime &&
        (settings.bedtimeHour != settings.healthKitBedtimeHour || settings.bedtimeMinute != settings.healthKitBedtimeMinute)
    }

    func restoreHealthKitWakeTime() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        settings.restoreHealthKitWakeTime()
    }

    func restoreHealthKitBedtime() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        settings.restoreHealthKitBedtime()
    }

    // MARK: - Actions

    func selectNotificationFrequency(_ frequency: NotificationFrequency) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        if frequency != .off && !settings.notificationManager.isAuthorized {
            Task {
                let granted = try? await settings.notificationManager.requestAuthorization()
                if granted == true {
                    await MainActor.run {
                        withAnimation {
                            settings.notificationFrequency = frequency
                        }
                    }
                }
            }
        } else {
            withAnimation {
                settings.notificationFrequency = frequency
            }
        }
    }

    func selectCaffeineDelay(_ option: Int) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        settings.caffeineDelay = option
    }

    func decreaseClearanceHours() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        settings.caffeineClearanceHours = max(1, settings.caffeineClearanceHours - 1)
    }

    func increaseClearanceHours() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        settings.caffeineClearanceHours = min(10, settings.caffeineClearanceHours + 1)
    }

    var canDecreaseClearance: Bool {
        settings.caffeineClearanceHours > 1
    }

    var canIncreaseClearance: Bool {
        settings.caffeineClearanceHours < 10
    }

    func formatClearance(_ hours: Double) -> String {
        if hours == hours.rounded() {
            return String(Int(hours))
        }
        return String(format: "%.1f", hours)
    }
}
