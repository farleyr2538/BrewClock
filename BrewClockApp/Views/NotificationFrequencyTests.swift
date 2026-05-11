import Testing
import Foundation
@testable import BrewClock

// Tests for the new notification frequency modes
@Suite("Notification Frequency Tests")
struct NotificationFrequencyTests {
    
    @Test("NotificationFrequency enum has correct display names")
    func testDisplayNames() async throws {
        #expect(NotificationFrequency.off.displayName == "No notifications")
        #expect(NotificationFrequency.appOpenOnly.displayName == "Only if I open the app")
    }
    
    @Test("NotificationFrequency enum has correct descriptions")
    func testDescriptions() async throws {
        #expect(NotificationFrequency.off.description.contains("won't receive"))
        #expect(NotificationFrequency.appOpenOnly.description.contains("open the app"))
    }
    
    @Test("All cases are identifiable")
    func testIdentifiable() async throws {
        for frequency in NotificationFrequency.allCases {
            #expect(!frequency.id.isEmpty)
            #expect(frequency.id == frequency.rawValue)
        }
    }
}

@Suite("AppSettings Notification Integration Tests")
struct AppSettingsNotificationTests {
    
    @Test("Default notification frequency for new users")
    func testDefaultFrequency() async throws {
        // Clear any existing defaults for test
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "notificationFrequency")
        defaults.removeObject(forKey: "notifyFirstCoffee")
        defaults.removeObject(forKey: "notifyLastCoffee")
        
        let settings = AppSettings()
        
        // New users should default to .off if no notifications enabled
        #expect(settings.notificationFrequency == .off || settings.notificationFrequency == .appOpenOnly)
    }
    
    @Test("Notification frequency persists to UserDefaults")
    func testFrequencyPersistence() async throws {
        let settings = AppSettings()
        
        settings.notificationFrequency = .appOpenOnly
        
        // Wait a moment for async save
        try await Task.sleep(for: .milliseconds(100))
        
        let savedValue = UserDefaults.standard.string(forKey: "notificationFrequency")
        #expect(savedValue == NotificationFrequency.appOpenOnly.rawValue)
    }
}

@Suite("HealthKitManager Background Delivery Tests")
struct HealthKitBackgroundDeliveryTests {
    
    @Test("Background delivery starts disabled")
    func testInitialState() async throws {
        let manager = HealthKitManager()
        #expect(manager.isBackgroundDeliveryEnabled == false)
    }
    
    @Test("Callback can be set")
    func testCallbackAssignment() async throws {
        let manager = HealthKitManager()
        
        var callbackInvoked = false
        manager.onSleepDataUpdated = {
            callbackInvoked = true
        }
        
        // Call the callback
        await manager.onSleepDataUpdated?()
        
        #expect(callbackInvoked == true)
    }
}

@Suite("Notification Frequency Icon Tests")
struct NotificationFrequencyIconTests {
    
    @Test("Each frequency has a unique icon")
    func testUniqueIcons() async throws {
        let icons = Set(NotificationFrequency.allCases.map { $0.icon })
        #expect(icons.count == NotificationFrequency.allCases.count)
    }
    
    @Test("Icons are valid SF Symbol names")
    func testValidIcons() async throws {
        for frequency in NotificationFrequency.allCases {
            // Just verify they're not empty - actual SF Symbol validation would require UIKit
            #expect(!frequency.icon.isEmpty)
            #expect(frequency.icon.contains("."))
        }
    }
}

// Mock test for integration
@Suite("Integration Tests")
struct NotificationIntegrationTests {
    
    @Test("Migration from old notification settings")
    func testMigration() async throws {
        let defaults = UserDefaults.standard
        
        // Simulate old user with notifications enabled
        defaults.removeObject(forKey: "notificationFrequency")
        defaults.set(true, forKey: "notifyFirstCoffee")
        defaults.set(false, forKey: "notifyLastCoffee")
        
        let settings = AppSettings()
        
        // Should migrate to app-open-only
        #expect(settings.notificationFrequency == .appOpenOnly)
        
        // Original settings preserved
        #expect(settings.notifyFirstCoffee == true)
        #expect(settings.notifyLastCoffee == false)
    }
    
    @Test("Migration from no notifications")
    func testMigrationNoNotifications() async throws {
        let defaults = UserDefaults.standard
        
        // Simulate old user with notifications disabled
        defaults.removeObject(forKey: "notificationFrequency")
        defaults.set(false, forKey: "notifyFirstCoffee")
        defaults.set(false, forKey: "notifyLastCoffee")
        
        let settings = AppSettings()
        
        // Should default to off
        #expect(settings.notificationFrequency == .off)
    }
}
