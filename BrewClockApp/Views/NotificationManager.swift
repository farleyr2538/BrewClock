import Foundation
import UserNotifications

@Observable
final class NotificationManager {
    var authorizationStatus: UNAuthorizationStatus = .notDetermined
    
    init() {
        Task {
            await checkAuthorizationStatus()
        }
    }
    
    // MARK: - Authorization
    
    func checkAuthorizationStatus() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        await MainActor.run {
            authorizationStatus = settings.authorizationStatus
        }
    }
    
    func requestAuthorization() async throws -> Bool {
        let center = UNUserNotificationCenter.current()
        
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await checkAuthorizationStatus()
            return granted
        } catch {
            throw error
        }
    }
    
    var isAuthorized: Bool {
        authorizationStatus == .authorized
    }
    
    // MARK: - Notification Scheduling
    
    func scheduleNotifications(
        firstCoffeeTime: Date,
        lastCoffeeTime: Date,
        notifyFirstCoffee: Bool,
        notifyLastCoffee: Bool
    ) async {
        // Remove existing notifications first
        await clearAllNotifications()
        
        guard isAuthorized else { return }
        
        let center = UNUserNotificationCenter.current()
        
        // Schedule first coffee notification
        if notifyFirstCoffee {
            let content = UNMutableNotificationContent()
            content.title = "☕️ Coffee time!"
            content.body = "Your cortisol has dipped—it's now optimal to have your first coffee."
            content.sound = .default
            content.categoryIdentifier = "COFFEE_TIMING"
            
            let components = Calendar.current.dateComponents([.hour, .minute], from: firstCoffeeTime)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            
            let request = UNNotificationRequest(
                identifier: "first-coffee",
                content: content,
                trigger: trigger
            )
            
            do {
                try await center.add(request)
            } catch {
                print("Failed to schedule first coffee notification: \(error)")
            }
        }
        
        // Schedule last coffee notification (15 minutes before cutoff)
        if notifyLastCoffee {
            let content = UNMutableNotificationContent()
            content.title = "⏰ Last call for coffee"
            content.body = "You have 15 minutes left to have caffeine without affecting your sleep."
            content.sound = .default
            content.categoryIdentifier = "COFFEE_TIMING"
            
            // Schedule 15 minutes before the cutoff time
            let notificationTime = lastCoffeeTime.addingTimeInterval(-15 * 60)
            let components = Calendar.current.dateComponents([.hour, .minute], from: notificationTime)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            
            let request = UNNotificationRequest(
                identifier: "last-coffee",
                content: content,
                trigger: trigger
            )
            
            do {
                try await center.add(request)
            } catch {
                print("Failed to schedule last coffee notification: \(error)")
            }
        }
    }
    
    func clearAllNotifications() async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
    }
    
    func clearNotification(identifier: String) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }
    
    // MARK: - Debugging
    
    func getPendingNotifications() async -> [UNNotificationRequest] {
        let center = UNUserNotificationCenter.current()
        return await center.pendingNotificationRequests()
    }
}
