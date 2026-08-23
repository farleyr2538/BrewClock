import SwiftUI

@Observable
final class WakeTimePromptViewModel {
    let settings: AppSettings
    var wakeTime: Date
    var bedTime: Date
    var isLoadingHealthKit = false
    var healthKitDataFetched = false
    var dataSource: DataSource = .manual

    init(settings: AppSettings) {
        self.settings = settings

        let calendar = Calendar.current
        let now = Date()
        let baseComponents = calendar.dateComponents([.year, .month, .day], from: now)

        var wakeComponents = baseComponents
        wakeComponents.hour = settings.wakeHour
        wakeComponents.minute = settings.wakeMinute
        wakeComponents.second = 0
        self.wakeTime = calendar.date(from: wakeComponents) ?? now

        var bedComponents = baseComponents
        bedComponents.hour = settings.bedtimeHour
        bedComponents.minute = settings.bedtimeMinute
        bedComponents.second = 0

        var bedDate = calendar.date(from: bedComponents) ?? now
        if settings.bedtimeHour < settings.wakeHour ||
           (settings.bedtimeHour == settings.wakeHour && settings.bedtimeMinute <= settings.wakeMinute) {
            bedDate = calendar.date(byAdding: .day, value: -1, to: bedDate) ?? bedDate
        }
        self.bedTime = bedDate
    }

    // MARK: - Computed Properties

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 17 { return "Good afternoon" }
        return "Good evening"
    }

    var greetingIcon: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "sun.horizon" }
        if hour < 17 { return "sun.max.fill" }
        return "moon.stars.fill"
    }

    var wakeTimeComponents: (hour: Int, minute: Int) {
        let components = Calendar.current.dateComponents([.hour, .minute], from: wakeTime)
        return (components.hour ?? 7, components.minute ?? 0)
    }

    var bedTimeComponents: (hour: Int, minute: Int) {
        let components = Calendar.current.dateComponents([.hour, .minute], from: bedTime)
        return (components.hour ?? 22, components.minute ?? 0)
    }

    // MARK: - Actions

    func confirm() -> (wakeH: Int, wakeM: Int, bedH: Int, bedM: Int) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let wake = wakeTimeComponents
        let bed = bedTimeComponents
        return (wake.hour, wake.minute, bed.hour, bed.minute)
    }

    func fetchHealthKitData() async {
        guard settings.useHealthKitData else {
            dataSource = .manual
            return
        }

        isLoadingHealthKit = true

        do {
            let fetchedWakeTime = try await settings.healthKitManager.fetchWakeUpTime()
            let fetchedBedtime = try await settings.healthKitManager.fetchBedtime()
            
            let didFetchAnyData = fetchedWakeTime != nil || fetchedBedtime != nil
            
            await MainActor.run {
                if let wakeTimeComponents = fetchedWakeTime {
                    wakeTime = wakeTimeComponents.date
                }
                
                if let bedtimeComponents = fetchedBedtime {
                    bedTime = bedtimeComponents.date
                }
                
                if didFetchAnyData {
                    dataSource = .healthKit
                    withAnimation(.spring(duration: 0.4)) {
                        healthKitDataFetched = true
                    }
                } else {
                    dataSource = .manual
                }
            }
        } catch {
            print("Failed to fetch HealthKit data: \(error.localizedDescription)")
            await MainActor.run {
                dataSource = .manual
                isLoadingHealthKit = false
            }
            return
        }

        await MainActor.run { isLoadingHealthKit = false }
    }
}
