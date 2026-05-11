import SwiftUI

@Observable
final class SettingsViewModel {
    let settings: AppSettings

    init(settings: AppSettings) {
        self.settings = settings
    }

    // MARK: - Bindings

    var wakeTimeBinding: Binding<Date> {
        Binding(
            get: { self.settings.wakeTimeDate },
            set: { newDate in
                let components = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                self.settings.wakeHour = components.hour ?? 7
                self.settings.wakeMinute = components.minute ?? 0
                self.settings.hasManualWakeTimeOverride = true
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy-MM-dd"
                self.settings.manualOverrideDate = formatter.string(from: Date())
            }
        )
    }

    var bedtimeBinding: Binding<Date> {
        Binding(
            get: { self.settings.bedtimeDate },
            set: { newDate in
                let components = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                self.settings.bedtimeHour = components.hour ?? 22
                self.settings.bedtimeMinute = components.minute ?? 30
                self.settings.hasManualBedtimeOverride = true
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy-MM-dd"
                self.settings.manualOverrideDate = formatter.string(from: Date())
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
