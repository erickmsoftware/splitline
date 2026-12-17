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

    var lastSyncSummary: String {
        guard let lastSyncDate else { return "Pending" }
        return "Synced \(lastSyncDate.formatted(date: .omitted, time: .shortened))"
    }

    var onSessionReceived: ((WatchCompletedSessionPayload) -> Void)? {
        didSet {
            guard let handler = onSessionReceived, !pendingPayloads.isEmpty else { return }
            let queued = pendingPayloads
            pendingPayloads.removeAll()
            for payload in queued {
                handler(payload)
            }
        }
    }
    var onWatchBecameReady: (() -> Void)?
    @ObservationIgnored private var pendingPayloads: [WatchCompletedSessionPayload] = []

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

    func pushPlan(
        _ plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true,
        mode: String? = nil,
        label: String? = nil,
        z5Bpm: Int? = nil
    ) -> Bool {
        guard WCSession.isSupported() else { return false }
        let session = WCSession.default
        guard session.activationState == .activated else {
            statusMessage = "Watch Session Not Active"
            return false
        }

        do {
            let payloadData = try WatchSyncCodec.encodePlan(
                plan,
                useMetric: useMetric,
                roxAlertSeconds: roxAlertSeconds,
                coachEnabled: coachEnabled,
                mode: mode,
                label: label,
                z5Bpm: z5Bpm
            )
            try session.updateApplicationContext(["splitline_plan_v1": payloadData])
            if session.isReachable {
                session.sendMessageData(payloadData, replyHandler: nil, errorHandler: nil)
            }
            lastSyncDate = Date()
            statusMessage = isPaired ? (isReachable ? "Synced Live to Apple Watch" : "Synced · Queued for Watch") : "Queued for Apple Watch"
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
        let completedData = session.receivedApplicationContext["splitline_completed_v1"] as? Data
        let coldDecoded = completedData.flatMap { try? WatchSyncCodec.decodeCompleted(from: $0) }
        Task { @MainActor in
            self.isPaired = paired
            self.isWatchAppInstalled = installed
            self.isReachable = reachable
            if let error {
                self.statusMessage = error.localizedDescription
            } else if paired && installed {
                self.statusMessage = reachable ? "Apple Watch Ready" : "Apple Watch Paired"
                self.onWatchBecameReady?()
            } else if paired {
                self.statusMessage = "Install Watch App on Watch"
            } else {
                self.statusMessage = "No Apple Watch Paired"
            }
            if let coldDecoded {
                self.deliverOrBuffer(coldDecoded)
            }
        }
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        let paired = session.isPaired
        let installed = session.isWatchAppInstalled
        let reachable = session.isReachable
        Task { @MainActor in
            self.isPaired = paired
            self.isWatchAppInstalled = installed
            self.isReachable = reachable
            if paired && installed {
                self.statusMessage = reachable ? "Apple Watch Ready" : "Apple Watch Paired"
                self.onWatchBecameReady?()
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
        let paired = session.isPaired
        let installed = session.isWatchAppInstalled
        let reachable = session.isReachable
        Task { @MainActor in
            self.isPaired = paired
            self.isWatchAppInstalled = installed
            self.isReachable = reachable
            if paired && installed {
                self.statusMessage = reachable ? "Apple Watch Ready" : "Apple Watch Paired"
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let data = userInfo["splitline_completed_v1"] as? Data,
              let decoded = try? WatchSyncCodec.decodeCompleted(from: data) else {
            return
        }
        Task { @MainActor in
            self.deliverOrBuffer(decoded)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        guard let decoded = try? WatchSyncCodec.decodeCompleted(from: messageData) else { return }
        Task { @MainActor in
            self.deliverOrBuffer(decoded)
        }
    }

    private func deliverOrBuffer(_ payload: WatchCompletedSessionPayload) {
        if let onSessionReceived {
            onSessionReceived(payload)
        } else {
            pendingPayloads.append(payload)
        }
    }
}
