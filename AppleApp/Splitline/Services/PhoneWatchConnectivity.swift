import Foundation
import Observation
import SplitlineCore
import WatchConnectivity

@MainActor
@Observable
final class PhoneWatchConnectivity: NSObject, WCSessionDelegate {
    var isPaired: Bool = false
    var isWatchAppInstalled: Bool = false
    var isReachable: Bool = false
    var lastSyncDate: Date?
    var statusMessage: String = "Checking Apple Watch..."

    var onSessionReceived: ((WatchCompletedSessionPayload) -> Void)?

    override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        } else {
            statusMessage = "WatchConnectivity Unsupported"
        }
    }

    func pushPlan(_ plan: RacePlan) -> Bool {
        guard WCSession.isSupported() else { return false }
        let session = WCSession.default
        guard session.activationState == .activated else {
            statusMessage = "Watch Session Not Active"
            return false
        }

        do {
            let payloadData = try WatchSyncCodec.encodePlan(plan)
            try session.updateApplicationContext(["splitline_plan_v1": payloadData])
            if session.isReachable {
                session.sendMessageData(payloadData, replyHandler: nil, errorHandler: nil)
            }
            lastSyncDate = Date()
            statusMessage = isPaired ? "Synced to Apple Watch" : "Queued for Apple Watch"
            return true
        } catch {
            statusMessage = "Sync Error: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: - WCSessionDelegate

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?) {
        let paired = session.isPaired
        let installed = session.isWatchAppInstalled
        let reachable = session.isReachable
        Task { @MainActor in
            self.isPaired = paired
            self.isWatchAppInstalled = installed
            self.isReachable = reachable
            if let error {
                self.statusMessage = error.localizedDescription
            } else if paired && installed {
                self.statusMessage = reachable ? "Apple Watch Ready" : "Apple Watch Paired"
            } else if paired {
                self.statusMessage = "Install Watch App on Watch"
            } else {
                self.statusMessage = "No Apple Watch Paired"
            }
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        Task { @MainActor in
            self.isReachable = reachable
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let data = userInfo["splitline_completed_v1"] as? Data,
              let decoded = try? WatchSyncCodec.decodeCompleted(from: data) else {
            return
        }
        Task { @MainActor in
            self.onSessionReceived?(decoded)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        guard let decoded = try? WatchSyncCodec.decodeCompleted(from: messageData) else { return }
        Task { @MainActor in
            self.onSessionReceived?(decoded)
        }
    }
}
