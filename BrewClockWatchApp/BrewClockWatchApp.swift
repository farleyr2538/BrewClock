import SwiftUI

@main
struct BrewClockWatchApp: App {
    // Created eagerly so the WatchConnectivity session activates at launch
    // and today's times arrive even if the user only glances at a widget later.
    @State private var sessionManager = WatchSessionManager.shared

    var body: some Scene {
        WindowGroup {
            WatchContentView()
                .environment(sessionManager)
        }
    }
}
