import SwiftUI

@Observable
final class ContentViewModel {
    let settings: AppSettings
    var showSettings = false
    var selectedTab = 0
    var showHealthKitAuth = false
    var showNotificationPermission = false
    private var hasSetInitialTab = false

    init(settings: AppSettings) {
        self.settings = settings
    }

    // MARK: - Lifecycle

    func handleInitialAppear() {
        if !settings.shouldShowOnboarding && settings.shouldShowHealthKitPrompt {
            showHealthKitAuth = true
        }

        if !hasSetInitialTab {
            hasSetInitialTab = true
            let now = Date()
            let wakeTime = settings.wakeTimeDate
            let hoursSinceWake = now.timeIntervalSince(wakeTime) / 3600

            if hoursSinceWake > 5 {
                selectedTab = 1
            }
        }
    }

    func loadInitialData() async {
        if !showHealthKitAuth && !settings.needsDailyWakeTime && !settings.shouldShowOnboarding {
            await settings.updateFromHealthKit()
        }

        if settings.notificationFrequency == .appOpenOnly {
            await settings.scheduleNotifications()
        }
    }

    // MARK: - Flow Handlers

    func handleHealthKitComplete(authorized: Bool) {
        withAnimation(.easeInOut(duration: 0.4)) {
            settings.hasSeenHealthKitPrompt = true
            showHealthKitAuth = false

            if authorized {
                Task {
                    await settings.updateFromHealthKit()
                }
            }
        }
    }

    func handleNotificationComplete(granted: Bool) {
        withAnimation(.easeInOut(duration: 0.4)) {
            settings.hasSeenNotificationPrompt = true
            showNotificationPermission = false
        }
    }

    func handleOnboardingComplete() {
        withAnimation(.easeInOut(duration: 0.4)) {
            settings.hasCompletedOnboarding = true
            settings.hasSeenHealthKitPrompt = true
            settings.hasSeenNotificationPrompt = true
        }
    }

    func handleWakeTimeConfirm(wakeH: Int, wakeM: Int, bedH: Int, bedM: Int) {
        withAnimation(.easeInOut(duration: 0.4)) {
            settings.confirmDailyWakeTime(wakeH: wakeH, wakeM: wakeM, bedH: bedH, bedM: bedM)

            if settings.shouldShowNotificationPrompt {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.showNotificationPermission = true
                }
            }
        }
    }
}
