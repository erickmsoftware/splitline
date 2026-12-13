import Foundation
import Observation
import SplitlineCore
#if canImport(ConnectIQ)
import ConnectIQ
#endif

@MainActor
@Observable
final class GarminCompanionBridge: NSObject {
    static let garminAppUUID = "e4b91d7a-3f20-4c88-a712-9d0c6e51b304"
    static let callbackURLScheme = "splitline-ciq"
    private static let savedDeviceKey = "splitline_saved_iq_device_v1"

    var lastExportedURL: URL?
    var lastSyncPacketSizeBytes: Int = 0
    var lastSyncPayloadJSON: String = ""
    var lastSyncedAt: Date?
    var pairedDeviceName: String?
    var isConnectIQSDKLinked: Bool = {
        #if canImport(ConnectIQ)
        return true
        #else
        return false
        #endif
    }()
    var statusText: String = "Connect IQ Ready · .FIT & Packet Bridge"

    var onSessionReceived: ((WatchCompletedSessionPayload) -> Void)?

    #if canImport(ConnectIQ)
    private var pairedDevice: IQDevice?
    private var isSDKInitialized = false
    #endif

    override init() {
        super.init()
        initializeSDKIfAvailable()
        restoreSavedDeviceIfAvailable()
    }

    func initializeSDKIfAvailable() {
        #if canImport(ConnectIQ)
        guard !isSDKInitialized else { return }
        ConnectIQ.sharedInstance().initialize(withUrlScheme: Self.callbackURLScheme, uiOverrideDelegate: nil)
        isSDKInitialized = true
        statusText = "Connect IQ SDK Ready"
        #endif
    }

    private func restoreSavedDeviceIfAvailable() {
        #if canImport(ConnectIQ)
        guard let data = UserDefaults.standard.data(forKey: Self.savedDeviceKey),
              let device = try? NSKeyedUnarchiver.unarchivedObject(ofClass: IQDevice.self, from: data) else {
            return
        }
        register(device: device)
        #endif
    }

    func showDeviceSelection() -> Bool {
        #if canImport(ConnectIQ)
        initializeSDKIfAvailable()
        ConnectIQ.sharedInstance().showDeviceSelection()
        return true
        #else
        statusText = "Packet & .FIT Ready (run scripts/fetch_garmin_ios_sdk.sh for BLE push)"
        return false
        #endif
    }

    func handleOpenURL(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == Self.callbackURLScheme else { return false }
        #if canImport(ConnectIQ)
        if let devices = ConnectIQ.sharedInstance().parseDeviceSelectionResponse(from: url) as? [IQDevice],
           let first = devices.first {
            if let archived = try? NSKeyedArchiver.archivedData(withRootObject: first, requiringSecureCoding: true) {
                UserDefaults.standard.set(archived, forKey: Self.savedDeviceKey)
            }
            register(device: first)
            return true
        }
        #endif
        return false
    }

    #if canImport(ConnectIQ)
    private func register(device: IQDevice) {
        pairedDevice = device
        pairedDeviceName = device.friendlyName
        statusText = "Paired · \(device.friendlyName ?? "Garmin Watch")"
        ConnectIQ.sharedInstance().register(forDeviceEvents: device, delegate: self)
        if let uuid = UUID(uuidString: Self.garminAppUUID),
           let watchApp = IQApp(uuid: uuid, store: uuid, device: device) {
            ConnectIQ.sharedInstance().register(forAppMessages: watchApp, delegate: self)
        }
    }
    #endif

    func prepareSyncPayload(for plan: RacePlan) {
        do {
            let json = try WatchSyncCodec.encodePlanJSON(plan)
            lastSyncPayloadJSON = json
            lastSyncPacketSizeBytes = json.utf8.count
            lastSyncedAt = Date()
            statusText = pairedDeviceName.map { "Ready for \($0) (\(lastSyncPacketSizeBytes) B)" }
                ?? "Packet Ready (\(lastSyncPacketSizeBytes) B) · Garmin CIQ"
        } catch {
            statusText = "Failed to encode Garmin packet"
        }
    }

    func sendPlanWirelessly(for plan: RacePlan) {
        prepareSyncPayload(for: plan)
        #if canImport(ConnectIQ)
        guard let device = pairedDevice,
              let uuid = UUID(uuidString: Self.garminAppUUID),
              let watchApp = IQApp(uuid: uuid, store: uuid, device: device) else {
            statusText = "Pair Garmin Watch in Watches tab for wireless push"
            return
        }
        let payload = makePlistSafePayload(for: plan)
        let deviceLabel = device.friendlyName ?? "Garmin"
        let segmentCount = plan.segments.count
        ConnectIQ.sharedInstance().sendMessage(payload, to: watchApp, progress: nil) { [weak self] result in
            Task { @MainActor in
                if result == .success {
                    self?.statusText = "Pushed \(segmentCount) splits to \(deviceLabel)"
                } else {
                    self?.statusText = "Garmin BLE push queued/retry (\(NSStringFromSendMessageResult(result)))"
                }
            }
        }
        #endif
    }

    func makePlistSafePayload(for plan: RacePlan) -> [String: Any] {
        let payload = WatchPlanPayload(plan: plan)
        let segDicts: [[String: Any]] = payload.segs.map { seg in
            [
                "c": seg.c,
                "n": seg.n,
                "t": seg.t,
                "s": seg.s
            ]
        }
        return [
            "v": payload.v,
            "id": payload.id,
            "div": payload.div,
            "fmt": payload.fmt,
            "goal": payload.goal,
            "pace": payload.pace,
            "segs": segDicts
        ]
    }

    func exportSyncPacketFile(for plan: RacePlan) -> URL? {
        prepareSyncPayload(for: plan)
        let filename = "splitline_plan_\(plan.format.shortLabel.lowercased()).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try lastSyncPayloadJSON.write(to: url, atomically: true, encoding: .utf8)
            lastExportedURL = url
            return url
        } catch {
            return nil
        }
    }

    func exportFITFile(for session: RaceSession) -> URL? {
        let data = GarminFITWriter.makeFITData(from: session)
        let sanitized = session.title
            .replacingOccurrences(of: " ", with: "_")
            .lowercased()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(sanitized).fit")
        do {
            try data.write(to: url, options: [.atomic])
            lastExportedURL = url
            return url
        } catch {
            return nil
        }
    }

    func importFITFile(at url: URL, division: RaceDivision, referencePlan: RacePlan?) throws -> RaceSession {
        let accessGranted = url.startAccessingSecurityScopedResource()
        defer {
            if accessGranted { url.stopAccessingSecurityScopedResource() }
        }
        let data = try Data(contentsOf: url)
        let baseTitle = url.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "_", with: " ")
            .capitalized
        return try GarminFITParser.importRaceSession(
            from: data,
            title: baseTitle.isEmpty ? "Garmin FIT Import" : baseTitle,
            division: division,
            plan: referencePlan
        )
    }
}

#if canImport(ConnectIQ)
extension GarminCompanionBridge: IQDeviceEventDelegate, IQAppMessageDelegate {
    nonisolated func deviceStatusChanged(_ device: IQDevice!, status: IQDeviceStatus) {
        let name = device.friendlyName ?? "Garmin Watch"
        Task { @MainActor in
            switch status {
            case .connected:
                self.statusText = "Connected · \(name)"
            case .notConnected:
                self.statusText = "Paired (Disconnected) · \(name)"
            case .bluetoothNotReady:
                self.statusText = "Bluetooth Off · \(name)"
            default:
                break
            }
        }
    }

    nonisolated func receivedMessage(_ message: Any!, from app: IQApp!) {
        guard let dict = message as? [String: Any],
              JSONSerialization.isValidJSONObject(dict),
              let data = try? JSONSerialization.data(withJSONObject: dict),
              let decoded = try? WatchSyncCodec.decodeCompleted(from: data) else {
            return
        }
        Task { @MainActor in
            self.onSessionReceived?(decoded)
        }
    }
}
#endif
