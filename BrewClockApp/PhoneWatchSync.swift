import Foundation
import WatchConnectivity

/// Mirrors the widget snapshot to the paired Apple Watch so the watch app and
/// its widgets can show the same countdown and cortisol curve. Uses
/// `updateApplicationContext`, which always delivers the most recent values —
/// stale intermediate updates are deliberately dropped by the system.
final class PhoneWatchSync: NSObject, WCSessionDelegate {
    static let shared = PhoneWatchSync()

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ snapshot: WidgetSnapshot) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isWatchAppInstalled else { return }
        let context: [String: Any] = [
            "wakeTime": snapshot.wakeTime,
            "caffeineTime": snapshot.caffeineTime,
            "confirmedDay": snapshot.confirmedDay,
        ]
        try? session.updateApplicationContext(context)
    }

    // MARK: - WCSessionDelegate

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        // Snapshots published before activation completed couldn't be sent;
        // push the latest one now.
        if activationState == .activated, let snapshot = WidgetSnapshot.load() {
            send(snapshot)
        }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        // Re-activate so the session keeps working after the user switches watches.
        session.activate()
    }
}
