import SwiftUI

struct HealthStatus {
    let color: Color
    let bgColor: Color
    let label: String
    let description: String
}

@Observable
final class AfternoonTabViewModel {
    let settings: AppSettings
    var now = Date()
    var editingPopup: PopupType?
    var tempValue: String = ""

    enum PopupType: Identifiable {
        case cutoffHours
        var id: String { "cutoffHours" }
    }

    init(settings: AppSettings) {
        self.settings = settings
    }

    // MARK: - Computed Properties

    var hoursToBed: Double {
        max(0, settings.bedtimeDate.timeIntervalSince(now) / 3600)
    }

    var caffeineAtBedtime: Double {
        CaffeineModel.caffeineLevel(hoursAfterDrink: hoursToBed, initialMg: Double(settings.caffeineMg), halfLife: settings.caffeineClearanceHours)
    }

    var percentageAtBedtime: Double {
        CaffeineModel.caffeinePercentage(hoursAfterDrink: hoursToBed, halfLife: settings.caffeineClearanceHours)
    }

    var caffeineAtBedtimeRounded: Int {
        Int(caffeineAtBedtime.rounded())
    }

    var willReachHalfLife: Bool {
        hoursToBed >= settings.caffeineClearanceHours
    }

    var healthStatus: HealthStatus {
        if willReachHalfLife {
            return HealthStatus(color: .appCoffeeGreen, bgColor: Color.appCoffeeGreen.opacity(0.1), label: "Will reach half-life", description: "Caffeine will drop to 50% or less by bedtime.")
        } else if percentageAtBedtime <= 0.75 {
            return HealthStatus(color: .appCortisolHigh, bgColor: Color.appCortisolHigh.opacity(0.1), label: "Won't reach half-life", description: "Caffeine will still be at \(Int(percentageAtBedtime * 100))% by bedtime.")
        } else {
            return HealthStatus(color: .appAccentWarm, bgColor: Color.appAccentWarm.opacity(0.1), label: "High caffeine at bedtime", description: "Caffeine will still be at \(Int(percentageAtBedtime * 100))% by bedtime.")
        }
    }

    var latestDrinkTime: Date {
        settings.bedtimeDate.addingTimeInterval(-settings.caffeineClearanceHours * 3600)
    }

    var canStillDrink: Bool {
        latestDrinkTime > now
    }

    var hoursUntilCutoff: Double {
        max(0, latestDrinkTime.timeIntervalSince(now) / 3600)
    }

    var cutoffTimeText: String {
        if hoursUntilCutoff >= 1 {
            let h = Int(hoursUntilCutoff)
            let m = Int((hoursUntilCutoff.truncatingRemainder(dividingBy: 1)) * 60)
            return "\(h)h \(m)m until your cutoff"
        }
        let minutes = Int(hoursUntilCutoff * 60)
        if minutes < 1 {
            return "Less than a minute until your cutoff"
        }
        return "\(minutes)m until your cutoff"
    }

    var formattedBedtime: String {
        formatTime(settings.bedtimeDate)
    }

    var formattedLatestDrinkTime: String {
        formatTime(latestDrinkTime)
    }

    var formattedClearanceHours: String {
        formatClearance(settings.caffeineClearanceHours)
    }

    var displayedTempValue: String {
        tempValue.isEmpty ? formatClearance(settings.caffeineClearanceHours) : tempValue
    }

    // MARK: - Actions

    func tick() {
        now = Date()
    }

    func showCutoffHoursPopup() {
        editingPopup = .cutoffHours
    }

    func dismissPopup() {
        editingPopup = nil
    }

    func initializePopupValue() {
        tempValue = formatClearance(settings.caffeineClearanceHours)
    }

    func resetPopupValue() {
        tempValue = ""
    }

    func adjustPopupValue(delta: Int) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let current = Double(tempValue) ?? 0
        let next = max(4, min(10, current + (Double(delta) * 0.5)))
        tempValue = formatClearance(next)
    }

    func savePopupValue() {
        guard let num = Double(tempValue), num > 0 else {
            editingPopup = nil
            return
        }
        settings.caffeineClearanceHours = (num * 10).rounded() / 10
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        editingPopup = nil
    }

    func toggleLastCoffeeNotification(_ newValue: Bool) {
        Task {
            if newValue && !settings.notificationManager.isAuthorized {
                do {
                    let granted = try await settings.notificationManager.requestAuthorization()
                    if granted {
                        await MainActor.run {
                            settings.notifyLastCoffee = true
                        }
                    }
                } catch {
                    print("Failed to request notification authorization: \(error)")
                }
            } else {
                await MainActor.run {
                    settings.notifyLastCoffee = newValue
                }
            }
        }
    }

    // MARK: - Formatting

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }()

    func formatTime(_ date: Date) -> String {
        Self.timeFormatter.string(from: date)
    }

    func formatClearance(_ hours: Double) -> String {
        if hours == hours.rounded() {
            return String(Int(hours))
        }
        return String(format: "%.1f", hours)
    }
}
