import SwiftUI
import Foundation

/// Notification frequency mode
enum NotificationFrequency: String, CaseIterable, Identifiable {
    case off = "off"
    case appOpenOnly = "app_open_only"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .off:
            return "No notifications"
        case .appOpenOnly:
            return "Notify me if I have opened the app on that day"
        }
    }
    
    var description: String {
        switch self {
        case .off:
            return "You won't receive any notifications"
        case .appOpenOnly:
            return "Notifications are scheduled when you open the app each day"
        }
    }
    
    var icon: String {
        switch self {
        case .off:
            return "bell.slash.fill"
        case .appOpenOnly:
            return "bell.badge.fill"
        }
    }
}

@Observable
final class AppSettings {
    // Using UserDefaults directly since @AppStorage only works in SwiftUI views
    private let defaults = UserDefaults.standard
    
    // HealthKit integration
    var healthKitManager = HealthKitManager()
    var useHealthKitData: Bool {
        didSet { 
            defaults.set(useHealthKitData, forKey: "useHealthKitData")
        }
    }
    
    // Notification integration
    var notificationManager = NotificationManager()
    
    // New: Notification frequency mode
    var notificationFrequency: NotificationFrequency {
        didSet {
            defaults.set(notificationFrequency.rawValue, forKey: "notificationFrequency")
            Task {
                await handleNotificationFrequencyChange()
            }
        }
    }
    
    // Individual notification toggles
    var notifyFirstCoffee: Bool {
        didSet { 
            defaults.set(notifyFirstCoffee, forKey: "notifyFirstCoffee")
            Task { await scheduleNotifications() }
        }
    }
    var notifyLastCoffee: Bool {
        didSet { 
            defaults.set(notifyLastCoffee, forKey: "notifyLastCoffee")
            Task { await scheduleNotifications() }
        }
    }

    var wakeHour: Int {
        didSet { 
            defaults.set(wakeHour, forKey: "wakeHour")
            Task { await scheduleNotifications() }
        }
    }
    var wakeMinute: Int {
        didSet { 
            defaults.set(wakeMinute, forKey: "wakeMinute")
            Task { await scheduleNotifications() }
        }
    }
    var bedtimeHour: Int {
        didSet { 
            defaults.set(bedtimeHour, forKey: "bedtimeHour")
            Task { await scheduleNotifications() }
        }
    }
    var bedtimeMinute: Int {
        didSet { 
            defaults.set(bedtimeMinute, forKey: "bedtimeMinute")
            Task { await scheduleNotifications() }
        }
    }
    
    // Track if user has manually overridden HealthKit data today
    var hasManualBedtimeOverride: Bool {
        didSet {
            defaults.set(hasManualBedtimeOverride, forKey: "hasManualBedtimeOverride")
        }
    }
    var hasManualWakeTimeOverride: Bool {
        didSet {
            defaults.set(hasManualWakeTimeOverride, forKey: "hasManualWakeTimeOverride")
        }
    }
    var manualOverrideDate: String {
        didSet {
            defaults.set(manualOverrideDate, forKey: "manualOverrideDate")
        }
    }
    var caffeineDelay: Int {
        didSet { 
            defaults.set(caffeineDelay, forKey: "caffeineDelay")
            Task { await scheduleNotifications() }
        }
    }
    var caffeineClearanceHours: Double {
        didSet { 
            defaults.set(caffeineClearanceHours, forKey: "caffeineClearanceHours")
            Task { await scheduleNotifications() }
        }
    }
    var caffeineMg: Int {
        didSet { defaults.set(caffeineMg, forKey: "caffeineMg") }
    }
    var lastDailyWakeDate: String {
        didSet { defaults.set(lastDailyWakeDate, forKey: "lastDailyWakeDate") }
    }
    
    var hasSeenHealthKitPrompt: Bool {
        didSet { defaults.set(hasSeenHealthKitPrompt, forKey: "hasSeenHealthKitPrompt") }
    }
    
    var hasSeenNotificationPrompt: Bool {
        didSet { defaults.set(hasSeenNotificationPrompt, forKey: "hasSeenNotificationPrompt") }
    }
    
    var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: "hasCompletedOnboarding") }
    }

    var needsDailyWakeTime: Bool {
        lastDailyWakeDate != todayString
    }
    
    var shouldShowHealthKitPrompt: Bool {
        !hasSeenHealthKitPrompt && needsDailyWakeTime
    }
    
    var shouldShowNotificationPrompt: Bool {
        !hasSeenNotificationPrompt && needsDailyWakeTime && hasSeenHealthKitPrompt
    }
    
    var shouldShowOnboarding: Bool {
        !hasCompletedOnboarding
    }

    init() {
        let d = UserDefaults.standard
        self.wakeHour = d.object(forKey: "wakeHour") as? Int ?? 7
        self.wakeMinute = d.object(forKey: "wakeMinute") as? Int ?? 0
        self.bedtimeHour = d.object(forKey: "bedtimeHour") as? Int ?? 22
        self.bedtimeMinute = d.object(forKey: "bedtimeMinute") as? Int ?? 30
        self.caffeineDelay = d.object(forKey: "caffeineDelay") as? Int ?? 90
        self.caffeineClearanceHours = d.object(forKey: "caffeineClearanceHours") as? Double ?? 6.0
        self.caffeineMg = d.object(forKey: "caffeineMg") as? Int ?? 95
        self.lastDailyWakeDate = d.string(forKey: "lastDailyWakeDate") ?? ""
        self.useHealthKitData = d.bool(forKey: "useHealthKitData")
        self.hasSeenHealthKitPrompt = d.bool(forKey: "hasSeenHealthKitPrompt")
        self.hasSeenNotificationPrompt = d.bool(forKey: "hasSeenNotificationPrompt")
        self.hasCompletedOnboarding = d.bool(forKey: "hasCompletedOnboarding")
        self.hasManualBedtimeOverride = d.bool(forKey: "hasManualBedtimeOverride")
        self.hasManualWakeTimeOverride = d.bool(forKey: "hasManualWakeTimeOverride")
        self.manualOverrideDate = d.string(forKey: "manualOverrideDate") ?? ""
        
        // Load notification toggles first (before frequency)
        let notifyFirst = d.bool(forKey: "notifyFirstCoffee")
        let notifyLast = d.bool(forKey: "notifyLastCoffee")
        self.notifyFirstCoffee = notifyFirst
        self.notifyLastCoffee = notifyLast
        
        // Load notification frequency (default to app-open-only if notifications are enabled)
        if let frequencyString = d.string(forKey: "notificationFrequency"),
           let frequency = NotificationFrequency(rawValue: frequencyString) {
            self.notificationFrequency = frequency
        } else {
            // Migrate existing users: if they have notifications enabled, use app-open-only
            if notifyFirst || notifyLast {
                self.notificationFrequency = .appOpenOnly
            } else {
                self.notificationFrequency = .off
            }
        }
        
        // Set up HealthKit callback for background updates
        healthKitManager.onSleepDataUpdated = { [weak self] in
            await self?.handleHealthKitBackgroundUpdate()
        }
    }
    
    // Fetch and update times from HealthKit
    func updateFromHealthKit() async {
        guard useHealthKitData else { return }
        
        let today = todayString
        
        // Reset override flags if it's a new day
        // Only reset if we had an override from a previous day
        if !manualOverrideDate.isEmpty && manualOverrideDate != today {
            print("🔄 New day detected. Clearing manual overrides from \(manualOverrideDate)")
            await MainActor.run {
                hasManualBedtimeOverride = false
                hasManualWakeTimeOverride = false
                manualOverrideDate = ""
            }
        } else if !manualOverrideDate.isEmpty {
            print("✅ Manual override still valid for today (\(today))")
        }
        
        do {
            // Request authorization if needed
            if !healthKitManager.isAuthorized {
                try await healthKitManager.requestAuthorization()
            }
            
            // Fetch wake time from actual sleep data (only if not manually overridden)
            if !hasManualWakeTimeOverride, let wakeTime = try await healthKitManager.fetchWakeUpTime() {
                await MainActor.run {
                    print("📥 Updating wake time from HealthKit: \(wakeTime.hour):\(wakeTime.minute)")
                    self.wakeHour = wakeTime.hour
                    self.wakeMinute = wakeTime.minute
                }
            } else if hasManualWakeTimeOverride {
                print("⏭️ Skipping wake time update - manual override active")
            }
            
            // Fetch bedtime from sleep data (only if not manually overridden)
            if !hasManualBedtimeOverride, let bedtime = try await healthKitManager.fetchBedtime() {
                await MainActor.run {
                    print("📥 Updating bedtime from HealthKit: \(bedtime.hour):\(bedtime.minute)")
                    self.bedtimeHour = bedtime.hour
                    self.bedtimeMinute = bedtime.minute
                }
            } else if hasManualBedtimeOverride {
                print("⏭️ Skipping bedtime update - manual override active")
            }
        } catch {
            print("HealthKit error: \(error.localizedDescription)")
        }
    }

    var wakeTimeDate: Date {
        let now = Date()
        let cal = Calendar.current
        var components = cal.dateComponents([.year, .month, .day], from: now)
        components.hour = wakeHour
        components.minute = wakeMinute
        components.second = 0
        let wake = cal.date(from: components) ?? now
        
        // If the constructed wake time is in the future (hasn't happened yet today),
        // it means we haven't woken up yet, so use yesterday's wake time
        if wake > now {
            return cal.date(byAdding: .day, value: -1, to: wake) ?? wake
        }
        
        // Otherwise, wake time was earlier today
        return wake
    }

    var caffeineTimeDate: Date {
        Calendar.current.date(byAdding: .minute, value: caffeineDelay, to: wakeTimeDate) ?? wakeTimeDate
    }

    var bedtimeDate: Date {
        let now = Date()
        let cal = Calendar.current
        var components = cal.dateComponents([.year, .month, .day], from: now)
        components.hour = bedtimeHour
        components.minute = bedtimeMinute
        components.second = 0
        let bed = cal.date(from: components) ?? now
        return bed <= wakeTimeDate ? cal.date(byAdding: .day, value: 1, to: bed) ?? bed : bed
    }

    func confirmDailyWakeTime(wakeH: Int, wakeM: Int, bedH: Int, bedM: Int) {
        wakeHour = wakeH
        wakeMinute = wakeM
        bedtimeHour = bedH
        bedtimeMinute = bedM
        lastDailyWakeDate = todayString
        
        // Update notifications with new times (fallback for app-open-only mode)
        Task {
            await scheduleNotifications()
        }
    }
    
    // Schedule notifications based on current settings
    func scheduleNotifications() async {
        // Don't schedule if notifications are off
        guard notificationFrequency != .off else {
            await notificationManager.clearAllNotifications()
            return
        }
        
        guard notificationManager.isAuthorized else { return }
        
        let firstCoffeeTime = caffeineTimeDate
        let lastCoffeeTime = bedtimeDate.addingTimeInterval(-caffeineClearanceHours * 3600)
        
        await notificationManager.scheduleNotifications(
            firstCoffeeTime: firstCoffeeTime,
            lastCoffeeTime: lastCoffeeTime,
            notifyFirstCoffee: notifyFirstCoffee,
            notifyLastCoffee: notifyLastCoffee
        )
    }
    
    // MARK: - Background Delivery Support
    
    /// Handle notification frequency changes
    private func handleNotificationFrequencyChange() async {
        switch notificationFrequency {
        case .off:
            // Clear all notifications
            await notificationManager.clearAllNotifications()
            
        case .appOpenOnly:
            // Schedule notifications for current settings
            await scheduleNotifications()
        }
    }
    
    /// Handle background update triggered by HealthKit
    func handleHealthKitBackgroundUpdate() async {
        print("📱 Background update triggered by HealthKit sleep data change")
        
        // Update times from HealthKit
        await updateFromHealthKit()
        
        // Reschedule notifications with new times
        await scheduleNotifications()
        
        print("✅ Background update completed - notifications rescheduled")
    }

    private var todayString: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }
}
