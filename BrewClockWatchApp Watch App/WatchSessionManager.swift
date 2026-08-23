import Foundation
import WatchConnectivity
import WidgetKit

/// Receives the widget snapshot the iPhone app mirrors over WatchConnectivity,
/// persists it to the App Group so the watch widgets can read it, and exposes
/// it to the watch app's views.
///
/// The class is implicitly `@MainActor` (the target uses main-actor default
/// isolation), but WatchConnectivity invokes its delegate on a background
/// queue, so the delegate methods are `nonisolated` and hop back explicitly.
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

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        // The phone may have pushed a context while we weren't running.
        apply(context: session.receivedApplicationContext)
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveApplicationContext applicationContext: [String: Any]
    ) {
        apply(context: applicationContext)
    }

    private nonisolated func apply(context: [String: Any]) {
        guard let wakeTime = context["wakeTime"] as? Date,
              let caffeineTime = context["caffeineTime"] as? Date else { return }
        let confirmedDay = context["confirmedDay"] as? String ?? ""
        Task { @MainActor in
            let snapshot = WidgetSnapshot(
                wakeTime: wakeTime,
                caffeineTime: caffeineTime,
                confirmedDay: confirmedDay
            )
            snapshot.save()
            WidgetCenter.shared.reloadAllTimelines()
            self.snapshot = snapshot
        }
    }
}
