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
    static let garminStoreUUID = "eec53a63-fb6a-4376-a603-c995f4700787"
    static let callbackURLScheme = "splitline-ciq"
    private static let savedDeviceKey = "splitline_saved_iq_device_v1"
    private static let savedDeviceV2Key = "splitline_saved_iq_device_v2"

    private struct SavedGarminDevice: Codable {
        let uuid: String
        let modelName: String
        let friendlyName: String
        let partNumber: String
    }

    var lastExportedURL: URL?
    var lastSyncPacketSizeBytes: Int = 0
    var lastSyncPayloadJSON: String = ""
    var lastSyncedAt: Date?
    var lastPushSucceededAt: Date?
    var isPushing: Bool = false
    var pairedDeviceName: String?
    var isDeviceReadyForMessaging: Bool = false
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
        Task { @MainActor [weak self] in
            self?.restoreSavedDeviceIfAvailable()
        }
    }

    func initializeSDKIfAvailable() {
        #if canImport(ConnectIQ)
        guard !isSDKInitialized else { return }
        ConnectIQ.sharedInstance().initialize(withUrlScheme: Self.callbackURLScheme, uiOverrideDelegate: self)
        isSDKInitialized = true
        statusText = "Connect IQ SDK Ready"
        #endif
    }

    private func restoreSavedDeviceIfAvailable() {
        #if canImport(ConnectIQ)
        guard pairedDevice == nil else { return }

        if let v2Data = UserDefaults.standard.data(forKey: Self.savedDeviceV2Key),
           let saved = try? JSONDecoder().decode(SavedGarminDevice.self, from: v2Data),
           let uuid = UUID(uuidString: saved.uuid),
           let device = IQDevice(
               id: uuid,
               modelName: saved.modelName,
               friendlyName: saved.friendlyName,
               partNumber: saved.partNumber
           ) {
            register(device: device)
            return
        }

        if let v1Data = UserDefaults.standard.data(forKey: Self.savedDeviceKey) {
            if let device = try? NSKeyedUnarchiver.unarchivedObject(ofClass: IQDevice.self, from: v1Data) {
                persistSavedDevice(device)
                register(device: device)
            } else {
                // Remove unreadable legacy archive so it cannot crash-loop on launch.
                UserDefaults.standard.removeObject(forKey: Self.savedDeviceKey)
            }
        }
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
        initializeSDKIfAvailable()
        if let devices = ConnectIQ.sharedInstance().parseDeviceSelectionResponse(from: url) as? [IQDevice],
           let first = devices.first {
            persistSavedDevice(first)
            ConnectIQ.sharedInstance().unregister(forAllDeviceEvents: self)
            ConnectIQ.sharedInstance().unregister(forAllAppMessages: self)
            register(device: first)
            return true
        }
        #endif
        return false
    }

    func disconnectDevice() {
        #if canImport(ConnectIQ)
        ConnectIQ.sharedInstance().unregister(forAllDeviceEvents: self)
        ConnectIQ.sharedInstance().unregister(forAllAppMessages: self)
        pairedDevice = nil
        #endif
        pairedDeviceName = nil
        isDeviceReadyForMessaging = false
        UserDefaults.standard.removeObject(forKey: Self.savedDeviceKey)
        UserDefaults.standard.removeObject(forKey: Self.savedDeviceV2Key)
        statusText = "Connect IQ Ready · Pair Garmin Watch"
    }

    #if canImport(ConnectIQ)
    private func persistSavedDevice(_ device: IQDevice) {
        let saved = SavedGarminDevice(
            uuid: device.uuid.uuidString,
            modelName: device.modelName ?? "",
            friendlyName: device.friendlyName ?? "Garmin Watch",
            partNumber: device.partNumber ?? ""
        )
        if let encoded = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(encoded, forKey: Self.savedDeviceV2Key)
            UserDefaults.standard.removeObject(forKey: Self.savedDeviceKey)
        }
    }

    private func register(device: IQDevice) {
        pairedDevice = device
        pairedDeviceName = device.friendlyName
        isDeviceReadyForMessaging = false
        statusText = "Paired · \(device.friendlyName ?? "Garmin Watch")"
        ConnectIQ.sharedInstance().register(forDeviceEvents: device, delegate: self)
        if let uuid = UUID(uuidString: Self.garminAppUUID),
           let watchApp = IQApp(
               uuid: uuid,
               store: UUID(uuidString: Self.garminStoreUUID) ?? uuid,
               device: device
           ) {
            ConnectIQ.sharedInstance().register(forAppMessages: watchApp, delegate: self)
        }
    }
    #endif

    func prepareSyncPayload(
        for plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true,
        mode: String? = nil,
        label: String? = nil
    ) {
        do {
            let json = try WatchSyncCodec.encodePlanJSON(
                plan,
                useMetric: useMetric,
                roxAlertSeconds: roxAlertSeconds,
                coachEnabled: coachEnabled,
                mode: mode,
                label: label
            )
            lastSyncPayloadJSON = json
            lastSyncPacketSizeBytes = json.utf8.count
            lastSyncedAt = Date()
            statusText = pairedDeviceName.map { "Ready for \($0) (\(lastSyncPacketSizeBytes) B)" }
                ?? "Packet Ready (\(lastSyncPacketSizeBytes) B) · Garmin CIQ"
        } catch {
            statusText = "Failed to encode Garmin packet"
        }
    }

    func sendPlanWirelessly(
        for plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true,
        mode: String? = nil,
        label: String? = nil
    ) {
        prepareSyncPayload(
            for: plan,
            useMetric: useMetric,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: coachEnabled,
            mode: mode,
            label: label
        )
        #if canImport(ConnectIQ)
        guard let device = pairedDevice,
              let uuid = UUID(uuidString: Self.garminAppUUID),
              let watchApp = IQApp(
                  uuid: uuid,
                  store: UUID(uuidString: Self.garminStoreUUID) ?? uuid,
                  device: device
              ) else {
            statusText = "Pair Garmin Watch in Settings tab for wireless push"
            return
        }
        let payload = makePlistSafePayload(
            for: plan,
            useMetric: useMetric,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: coachEnabled,
            mode: mode,
            label: label
        )
        let deviceLabel = device.friendlyName ?? "Garmin"
        let segmentCount = plan.segments.count
        isPushing = true
        statusText = "Pushing \(segmentCount) stages to \(deviceLabel)..."
        ConnectIQ.sharedInstance().sendMessage(payload, to: watchApp, progress: nil) { [weak self] result in
            Task { @MainActor in
                self?.isPushing = false
                if result == .success {
                    self?.lastPushSucceededAt = Date()
                    self?.statusText = "Synced \(segmentCount) stages to \(deviceLabel)"
                } else {
                    self?.statusText = "Open Splitline on \(deviceLabel) & retry (\(NSStringFromSendMessageResult(result)))"
                }
            }
        }
        #endif
    }

    func makePlistSafePayload(
        for plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true,
        mode: String? = nil,
        label: String? = nil
    ) -> [String: Any] {
        let payload = WatchPlanPayload(
            plan: plan,
            useMetric: useMetric,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: coachEnabled,
            mode: mode,
            label: label
        )
        let segDicts: [[String: Any]] = payload.segs.map { seg in
            [
                "c": seg.c,
                "n": seg.n,
                "t": seg.t,
                "s": seg.s
            ]
        }
        var dict: [String: Any] = [
            "v": payload.v,
            "id": payload.id,
            "div": payload.div,
            "fmt": payload.fmt,
            "goal": payload.goal,
            "pace": payload.pace,
            "metric": useMetric,
            "rox": roxAlertSeconds,
            "coach": coachEnabled,
            "segs": segDicts
        ]
        if let mode { dict["mode"] = mode }
        if let label { dict["label"] = label }
        return dict
    }

    func exportSyncPacketFile(
        for plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true
    ) -> URL? {
        prepareSyncPayload(for: plan, useMetric: useMetric, roxAlertSeconds: roxAlertSeconds, coachEnabled: coachEnabled)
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
extension GarminCompanionBridge: IQDeviceEventDelegate, IQAppMessageDelegate, IQUIOverrideDelegate {
    nonisolated func deviceStatusChanged(_ device: IQDevice!, status: IQDeviceStatus) {
        let name = device?.friendlyName ?? "Garmin Watch"
        Task { @MainActor [weak self] in
            switch status {
            case .connected:
                self?.statusText = "Connected · \(name)"
            case .notConnected:
                self?.isDeviceReadyForMessaging = false
                self?.statusText = "Paired (Disconnected) · \(name)"
            case .bluetoothNotReady:
                self?.isDeviceReadyForMessaging = false
                self?.statusText = "Bluetooth Off · \(name)"
            default:
                break
            }
        }
    }

    nonisolated func deviceCharacteristicsDiscovered(_ device: IQDevice!) {
        let name = device?.friendlyName ?? "Garmin Watch"
        Task { @MainActor [weak self] in
            self?.isDeviceReadyForMessaging = true
            self?.statusText = "Connected & Ready · \(name)"
        }
    }

    nonisolated func receivedMessage(_ message: Any!, from app: IQApp!) {
        guard let dict = message as? [String: Any],
              JSONSerialization.isValidJSONObject(dict),
              let data = try? JSONSerialization.data(withJSONObject: dict),
              let decoded = try? WatchSyncCodec.decodeCompleted(from: data) else {
            return
        }
        Task { @MainActor [weak self] in
            self?.onSessionReceived?(decoded)
        }
    }

    nonisolated func needsToInstallConnectMobile() {
        Task { @MainActor [weak self] in
            self?.statusText = "Install Garmin Connect app from App Store to pair"
        }
    }
}
#endif
