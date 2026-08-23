import Foundation
import WatchConnectivity
import WidgetKit

/// Receives the widget snapshot the iPhone app mirrors over WatchConnectivity,
/// persists it to the App Group so the watch widgets can read it, and exposes
/// it to the watch app's views.
@Observable
final class WatchSessionManager: NSObject, WCSessionDelegate {
    static let shared = WatchSessionManager()

    /// Last known times; seeded from the App Group so the app shows data
    /// immediately even before the session finishes activating.
    var snapshot: WidgetSnapshot? = WidgetSnapshot.load()

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        // The phone may have pushed a context while we weren't running.
        apply(context: session.receivedApplicationContext)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        apply(context: applicationContext)
    }

    private func apply(context: [String: Any]) {
        guard let wakeTime = context["wakeTime"] as? Date,
              let caffeineTime = context["caffeineTime"] as? Date else { return }
        let snapshot = WidgetSnapshot(
            wakeTime: wakeTime,
            caffeineTime: caffeineTime,
            confirmedDay: context["confirmedDay"] as? String ?? ""
        )
        snapshot.save()
        WidgetCenter.shared.reloadAllTimelines()
        Task { @MainActor in
            self.snapshot = snapshot
        }
    }
}
