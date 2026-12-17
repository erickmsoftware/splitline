import Foundation
import Observation
import SplitlineCore
#if canImport(ConnectIQ)
@preconcurrency import ConnectIQ
#endif

@MainActor
@Observable
final class GarminCompanionBridge: NSObject {
    static let garminPublicAppUUID = "9cb8a676-4c18-4dfb-a1d3-d2189ca5bd7b"
    static let garminPublicStoreUUID = "ad16c8a3-b23f-4990-a224-f67ddedb6668"
    static let garminBetaAppUUID = "e4b91d7a-3f20-4c88-a712-9d0c6e51b304"
    static let garminAppUUID = garminBetaAppUUID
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
    @ObservationIgnored private var pendingPayloads: [WatchCompletedSessionPayload] = []

    #if canImport(ConnectIQ)
    private var pairedDevice: IQDevice?
    private var isSDKInitialized = false
    @ObservationIgnored private var resolvedInstalledAppUUID: String?
    @ObservationIgnored private var activePushCandidates: [IQApp] = []
    @ObservationIgnored private var activePushPayload: [String: Any] = [:]
    @ObservationIgnored private var activePushToken: Int = 0
    @ObservationIgnored private var activePushTimeoutTask: Task<Void, Never>?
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
        activePushToken += 1
        activePushTimeoutTask?.cancel()
        activePushTimeoutTask = nil
        ConnectIQ.sharedInstance().unregister(forAllDeviceEvents: self)
        ConnectIQ.sharedInstance().unregister(forAllAppMessages: self)
        pairedDevice = nil
        resolvedInstalledAppUUID = nil
        activePushCandidates = []
        activePushPayload = [:]
        #endif
        isPushing = false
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

    private func makeTargetApps(for device: IQDevice) -> [IQApp] {
        var apps: [IQApp] = []
        if let publicUUID = UUID(uuidString: Self.garminPublicAppUUID),
           let publicApp = IQApp(
               uuid: publicUUID,
               store: UUID(uuidString: Self.garminPublicStoreUUID) ?? publicUUID,
               device: device
           ) {
            apps.append(publicApp)
        }
        if let betaUUID = UUID(uuidString: Self.garminBetaAppUUID),
           let betaApp = IQApp(
               uuid: betaUUID,
               store: UUID(uuidString: Self.garminStoreUUID) ?? betaUUID,
               device: device
           ) {
            apps.append(betaApp)
        }
        if let resolved = resolvedInstalledAppUUID {
            apps.sort { lhs, rhs in
                let lMatch = lhs.uuid.uuidString.lowercased() == resolved
                let rMatch = rhs.uuid.uuidString.lowercased() == resolved
                return lMatch && !rMatch
            }
        }
        return apps
    }

    private func register(device: IQDevice) {
        pairedDevice = device
        pairedDeviceName = device.friendlyName
        isDeviceReadyForMessaging = false
        resolvedInstalledAppUUID = nil
        statusText = "Paired · \(device.friendlyName ?? "Garmin Watch")"
        ConnectIQ.sharedInstance().register(forDeviceEvents: device, delegate: self)
        for watchApp in makeTargetApps(for: device) {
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
        label: String? = nil,
        z5Bpm: Int? = nil
    ) {
        do {
            let json = try WatchSyncCodec.encodePlanJSON(
                plan,
                useMetric: useMetric,
                roxAlertSeconds: roxAlertSeconds,
                coachEnabled: coachEnabled,
                mode: mode,
                label: label,
                z5Bpm: z5Bpm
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
        label: String? = nil,
        z5Bpm: Int? = nil
    ) {
        prepareSyncPayload(
            for: plan,
            useMetric: useMetric,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: coachEnabled,
            mode: mode,
            label: label,
            z5Bpm: z5Bpm
        )
        #if canImport(ConnectIQ)
        guard let device = pairedDevice else {
            statusText = "Pair Garmin Watch in Settings tab for wireless push"
            return
        }
        let candidates = makeTargetApps(for: device)
        guard !candidates.isEmpty else {
            statusText = "Garmin Connect IQ app UUID unavailable"
            return
        }
        let payload = makePlistSafePayload(
            for: plan,
            useMetric: useMetric,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: coachEnabled,
            mode: mode,
            label: label,
            z5Bpm: z5Bpm
        )
        let deviceLabel = device.friendlyName ?? "Garmin"
        let segmentCount = plan.segments.count
        activePushToken += 1
        let currentToken = activePushToken
        activePushCandidates = candidates
        activePushPayload = payload
        isPushing = true
        statusText = "Pushing \(segmentCount) stages to \(deviceLabel)..."
        activePushTimeoutTask?.cancel()
        activePushTimeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(15))
            guard let self, !Task.isCancelled, self.activePushToken == currentToken, self.isPushing else { return }
            self.isPushing = false
            self.activePushCandidates = []
            self.activePushPayload = [:]
            self.statusText = "Garmin BLE timed out — open Splitline on \(deviceLabel) & retry"
        }
        sendToCandidateApps(
            index: 0,
            segmentCount: segmentCount,
            deviceLabel: deviceLabel,
            token: currentToken
        )
        #endif
    }

    #if canImport(ConnectIQ)
    private func sendToCandidateApps(
        index: Int,
        segmentCount: Int,
        deviceLabel: String,
        token: Int
    ) {
        guard token == activePushToken, activePushCandidates.indices.contains(index) else {
            if token == activePushToken { isPushing = false }
            return
        }
        let targetApp = activePushCandidates[index]
        let targetUUID = targetApp.uuid.uuidString.lowercased()
        let nextIndex = index + 1
        let hasNext = nextIndex < activePushCandidates.count
        ConnectIQ.sharedInstance().sendMessage(activePushPayload, to: targetApp, progress: nil) { [weak self] result in
            let isSuccess = (result == .success)
            let reason = isSuccess ? "" : (NSStringFromSendMessageResult(result) ?? "code \(result.rawValue)")
            Task { @MainActor [weak self] in
                guard let self, token == self.activePushToken else { return }
                if isSuccess {
                    self.activePushTimeoutTask?.cancel()
                    self.activePushTimeoutTask = nil
                    self.isPushing = false
                    self.lastPushSucceededAt = Date()
                    self.resolvedInstalledAppUUID = targetUUID
                    self.activePushCandidates = []
                    self.activePushPayload = [:]
                    self.statusText = "Synced \(segmentCount) stages to \(deviceLabel)"
                } else if hasNext {
                    self.sendToCandidateApps(
                        index: nextIndex,
                        segmentCount: segmentCount,
                        deviceLabel: deviceLabel,
                        token: token
                    )
                } else {
                    self.activePushTimeoutTask?.cancel()
                    self.activePushTimeoutTask = nil
                    self.isPushing = false
                    self.activePushCandidates = []
                    self.activePushPayload = [:]
                    self.statusText = "Open Splitline on \(deviceLabel) & retry (\(reason))"
                }
            }
        }
    }
    #endif

    func makePlistSafePayload(
        for plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true,
        mode: String? = nil,
        label: String? = nil,
        z5Bpm: Int? = nil
    ) -> [String: Any] {
        let payload = WatchPlanPayload(
            plan: plan,
            useMetric: useMetric,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: coachEnabled,
            mode: mode,
            label: label,
            z5Bpm: z5Bpm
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
        if let cat = payload.cat { dict["cat"] = cat }
        if let mode { dict["mode"] = mode }
        if let label { dict["label"] = label }
        if let z5 = payload.z5 { dict["z5"] = z5 }
        return dict
    }

    func exportSyncPacketFile(
        for plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true,
        z5Bpm: Int? = nil
    ) -> URL? {
        prepareSyncPayload(for: plan, useMetric: useMetric, roxAlertSeconds: roxAlertSeconds, coachEnabled: coachEnabled, z5Bpm: z5Bpm)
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
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let cleaned = session.title.lowercased().unicodeScalars.map { scalar -> Character in
            allowed.contains(scalar) ? Character(scalar) : "_"
        }
        var sanitized = String(cleaned)
        while sanitized.contains("__") {
            sanitized = sanitized.replacingOccurrences(of: "__", with: "_")
        }
        sanitized = sanitized.trimmingCharacters(in: CharacterSet(charactersIn: "_"))
        if sanitized.isEmpty { sanitized = "splitline_session" }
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

    private func probeInstalledApps(for device: IQDevice) {
        for app in makeTargetApps(for: device) {
            let appUUID = app.uuid.uuidString.lowercased()
            ConnectIQ.sharedInstance().getAppStatus(app) { [weak self] appStatus in
                let installed = appStatus?.isInstalled == true
                guard installed else { return }
                Task { @MainActor [weak self] in
                    self?.resolvedInstalledAppUUID = appUUID
                }
            }
        }
    }

    nonisolated func deviceCharacteristicsDiscovered(_ device: IQDevice!) {
        let name = device?.friendlyName ?? "Garmin Watch"
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isDeviceReadyForMessaging = true
            self.statusText = "Connected & Ready · \(name)"
            if let paired = self.pairedDevice {
                self.probeInstalledApps(for: paired)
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
        Task { @MainActor [weak self] in
            guard let self else { return }
            if let handler = self.onSessionReceived {
                handler(decoded)
            } else {
                self.pendingPayloads.append(decoded)
            }
        }
    }

    nonisolated func needsToInstallConnectMobile() {
        Task { @MainActor [weak self] in
            self?.statusText = "Install Garmin Connect app from App Store to pair"
        }
    }
}
#endif
