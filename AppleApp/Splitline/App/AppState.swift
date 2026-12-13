import Foundation
import Observation
import SplitlineCore
import SwiftUI

enum MainTab: Int, CaseIterable, Identifiable {
    case today = 0
    case plan = 1
    case splits = 2
    case gear = 3

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .today: "Today"
        case .plan: "Race Plan"
        case .splits: "Splits"
        case .gear: "Watches"
        }
    }

    var systemImage: String {
        switch self {
        case .today: "gauge.with.needle"
        case .plan: "stopwatch"
        case .splits: "chart.xyaxis.line"
        case .gear: "applewatch.radiowaves.left.and.right"
        }
    }
}

@MainActor
@Observable
final class AppState {
    var selectedTab: MainTab = .today
    var profile: AthleteProfile
    var sessions: [RaceSession]
    var customOverrides: [String: TimeInterval]
    var selectedFormat: RaceFormat
    var activePlan: RacePlan
    var loadSnapshot: ConcurrentLoadSnapshot
    var checklistCompletedIDs: Set<String>
    var manualStationPRs: [Int: TimeInterval]

    // Modal & navigation presentations
    var activeLivePlan: RacePlan?
    var newlyCompletedSession: RaceSession?
    var selectedDetailSession: RaceSession?
    var showingPaywall: Bool = false
    var showingOnboarding: Bool = false
    var showingComparison: Bool = false
    var showingPlaybook: Bool = false
    var showingLogRace: Bool = false
    var showingBenchmarks: Bool = false
    var hasCompletedOnboarding: Bool = false
    var toastBanner: String?

    // Optional Gemini Key (stored in Keychain)
    var geminiApiKey: String {
        didSet { KeychainHelper.saveGeminiKey(geminiApiKey) }
    }

    // Platform services
    let healthKit = HealthKitManager()
    let watchConnectivity = PhoneWatchConnectivity()
    let garminBridge = GarminCompanionBridge()
    let storeKit = StoreKitManager()

    init() {
        let loaded = PersistenceStore.load()
        let initialProfile = loaded?.profile ?? DemoDataFactory.defaultProfile()
        let initialSessions = loaded?.sessions ?? DemoDataFactory.sampleSessions()
        let initialOverrides = loaded?.customOverrides ?? [:]
        let initialFormat = loaded?.selectedFormat ?? .fullRace

        self.profile = initialProfile
        self.sessions = initialSessions.sorted { $0.date > $1.date }
        self.customOverrides = initialOverrides
        self.selectedFormat = initialFormat
        self.hasCompletedOnboarding = loaded?.hasCompletedOnboarding ?? false
        self.showingOnboarding = !(loaded?.hasCompletedOnboarding ?? false)
        self.checklistCompletedIDs = loaded?.checklistCompletedIDs ?? []
        self.manualStationPRs = loaded?.manualStationPRs ?? [:]
        self.geminiApiKey = KeychainHelper.loadGeminiKey()

        self.activePlan = PacingEngine.generatePlan(
            name: initialProfile.targetRaceName,
            goalSeconds: initialFormat == .fullRace ? initialProfile.goalFinishSeconds : initialFormat.defaultGoalSeconds,
            division: initialProfile.division,
            format: initialFormat,
            archetype: initialProfile.archetype,
            useMetricUnits: initialProfile.useMetricUnits,
            customOverrides: initialOverrides
        )

        self.loadSnapshot = ConcurrentLoadEngine.evaluate(
            profile: initialProfile,
            sessions: initialSessions
        )

        watchConnectivity.onSessionReceived = { [weak self] payload in
            self?.ingestWatchCompletedPayload(payload)
        }
        garminBridge.onSessionReceived = { [weak self] payload in
            self?.ingestWatchCompletedPayload(payload)
        }
        garminBridge.prepareSyncPayload(for: activePlan)
        #if DEBUG
        applyDebugLaunchArgumentsIfPresent()
        #endif
        publishWidgetSnapshot()
    }

    #if DEBUG
    private func applyDebugLaunchArgumentsIfPresent() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("--skip-onboarding") {
            hasCompletedOnboarding = true
            showingOnboarding = false
        }
        if let screenIdx = args.firstIndex(of: "--screen"), args.indices.contains(screenIdx + 1) {
            switch args[screenIdx + 1] {
            case "onboarding":
                showingOnboarding = true
            case "today":
                selectedTab = .today
            case "plan":
                selectedTab = .plan
            case "splits":
                selectedTab = .splits
            case "gear":
                selectedTab = .gear
            case "live":
                launchLiveSession(format: .fullRace)
            case "paywall":
                showingPaywall = true
            case "compare":
                selectedTab = .splits
                showingComparison = true
            case "detail":
                selectedTab = .splits
                selectedDetailSession = sessions.first { $0.format == .fullRace } ?? sessions.first
            case "playbook":
                selectedTab = .today
                showingPlaybook = true
            case "benchmarks":
                selectedTab = .splits
                showingBenchmarks = true
            case "lograce":
                selectedTab = .splits
                showingLogRace = true
            default:
                break
            }
        }
    }
    #endif

    func rebuildPlanAndLoad() {
        let goal: TimeInterval = switch selectedFormat {
        case .fullRace: profile.goalFinishSeconds
        case .doubles: max(3000, profile.goalFinishSeconds * 0.91)
        case .halfSim: max(1500, profile.goalFinishSeconds * 0.50)
        case .compromisedIntervals: max(1200, profile.goalFinishSeconds * 0.43)
        }

        activePlan = PacingEngine.generatePlan(
            name: profile.targetRaceName,
            goalSeconds: goal.rounded(),
            division: profile.division,
            format: selectedFormat,
            archetype: profile.archetype,
            useMetricUnits: profile.useMetricUnits,
            customOverrides: customOverrides
        )
        recomputeLoadSnapshot()
        garminBridge.prepareSyncPayload(for: activePlan)
        persist()
    }

    func recomputeLoadSnapshot() {
        loadSnapshot = ConcurrentLoadEngine.evaluate(
            profile: profile,
            sessions: sessions,
            latestHRV: healthKit.latestHRV,
            latestRHR: healthKit.latestRHR,
            recentHealthRunMinutes7d: healthKit.recentRunMinutes7d,
            recentHealthStrengthMinutes7d: healthKit.recentStrengthMinutes7d
        )
    }

    func updateGoalSeconds(_ newGoal: TimeInterval) {
        if selectedFormat == .fullRace {
            profile.goalFinishSeconds = newGoal
        }
        activePlan = PacingEngine.generatePlan(
            name: profile.targetRaceName,
            goalSeconds: newGoal,
            division: profile.division,
            format: selectedFormat,
            archetype: profile.archetype,
            useMetricUnits: profile.useMetricUnits,
            customOverrides: customOverrides
        )
        garminBridge.prepareSyncPayload(for: activePlan)
        persist()
    }

    func setOverride(segmentID: String, duration: TimeInterval?) {
        if let duration {
            customOverrides[segmentID] = duration
        } else {
            customOverrides.removeValue(forKey: segmentID)
        }
        rebuildPlanAndLoad()
    }

    func clearAllOverrides() {
        customOverrides.removeAll()
        rebuildPlanAndLoad()
    }

    func launchLiveSession(format: RaceFormat? = nil) {
        if let format, format != selectedFormat {
            selectedFormat = format
            rebuildPlanAndLoad()
        }
        activeLivePlan = activePlan
    }

    func saveCompletedSession(_ session: RaceSession) {
        sessions.insert(session, at: 0)
        recomputeLoadSnapshot()
        persist()
        newlyCompletedSession = session
        Task {
            await healthKit.saveHybridWorkout(session: session)
        }
    }

    func syncPlanToWatches() {
        let appleSent = watchConnectivity.pushPlan(activePlan)
        garminBridge.sendPlanWirelessly(for: activePlan)
        if appleSent {
            showToast("Plan synced to Apple Watch & Garmin packet ready (\(garminBridge.lastSyncPacketSizeBytes) B)")
        } else {
            showToast("Garmin CIQ packet ready (\(garminBridge.lastSyncPacketSizeBytes) B) · Apple Watch queued")
        }
    }

    func importFITFile(url: URL) {
        do {
            let session = try garminBridge.importFITFile(at: url, division: profile.division, referencePlan: activePlan)
            sessions.insert(session, at: 0)
            recomputeLoadSnapshot()
            persist()
            newlyCompletedSession = session
            showToast("Imported \(session.segments.count) splits from .FIT")
        } catch {
            showToast("FIT import failed: \(error.localizedDescription)")
        }
    }

    func clearDemoData() {
        sessions.removeAll { $0.isDemoData }
        recomputeLoadSnapshot()
        persist()
        showToast("Demo sessions cleared")
    }

    func restoreDemoData() {
        let existingNonDemo = sessions.filter { !$0.isDemoData }
        sessions = (existingNonDemo + DemoDataFactory.sampleSessions()).sorted { $0.date > $1.date }
        recomputeLoadSnapshot()
        persist()
        showToast("Sample race sessions restored")
    }

    func deleteSession(id: UUID) {
        sessions.removeAll { $0.id == id }
        recomputeLoadSnapshot()
        persist()
    }

    func toggleChecklistItem(_ id: String) {
        if checklistCompletedIDs.contains(id) {
            checklistCompletedIDs.remove(id)
        } else {
            checklistCompletedIDs.insert(id)
        }
        persist()
    }

    func resetChecklist() {
        checklistCompletedIDs.removeAll()
        persist()
        showToast("Race checklist reset")
    }

    func setManualStationPR(_ station: HybridStation, duration: TimeInterval?) {
        if let duration, duration > 0 {
            manualStationPRs[station.rawValue] = duration.rounded()
            showToast("Saved \(station.shortName) PR · \(SplitlineFormatters.formatClock(duration))")
        } else {
            manualStationPRs.removeValue(forKey: station.rawValue)
            showToast("Cleared manual \(station.shortName) PR")
        }
        persist()
    }

    func updateSessionMetadata(id: UUID, notes: String?, rpe: Int?) {
        guard let idx = sessions.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        sessions[idx].notes = (trimmed?.isEmpty == false) ? trimmed : nil
        sessions[idx].rpe = rpe
        persist()
    }

    func calibratePlanFromSession(_ session: RaceSession, targetImprovementPercent: Double = 0.02) {
        let baseGoal = session.totalDuration * (1.0 - targetImprovementPercent)
        let calibratedGoal = max(900, (baseGoal / 30.0).rounded() * 30.0)
        selectedFormat = session.format
        profile.division = session.division
        if session.format == .fullRace {
            profile.goalFinishSeconds = calibratedGoal
        }
        customOverrides.removeAll()
        rebuildPlanAndLoad()
        showToast("Plan calibrated to \(SplitlineFormatters.formatClock(calibratedGoal, alwaysIncludeHours: calibratedGoal >= 3600)) (-2%)")
    }

    func launchStationDrill(station: HybridStation, includeCompromisedRun: Bool) {
        let fullPlan = PacingEngine.generatePlan(
            name: profile.targetRaceName,
            goalSeconds: profile.goalFinishSeconds,
            division: profile.division,
            format: .fullRace,
            archetype: profile.archetype,
            useMetricUnits: profile.useMetricUnits
        )
        let stationTarget = fullPlan.segments.first(where: { $0.kind.stationValue == station })?.targetDuration
            ?? (180 * station.baselineShareWeight * profile.division.stationDifficultyFactor)
        let runTarget = fullPlan.segments.first(where: { $0.kind.isRun })?.targetDuration ?? 260
        let spec = profile.division.stationSpec(for: station, useMetric: profile.useMetricUnits)

        var drillSegments: [RaceSegmentPlan] = [
            RaceSegmentPlan(
                id: "drill-st-\(station.rawValue)",
                order: 1,
                kind: .station(station),
                title: station.displayName,
                specLabel: spec,
                distanceMeters: 0,
                targetDuration: stationTarget.rounded()
            )
        ]

        if includeCompromisedRun {
            let driftPenalty = (station.compromisedRunPenaltyWeight * 10.0).rounded()
            drillSegments.append(
                RaceSegmentPlan(
                    id: "drill-tz-1",
                    order: 2,
                    kind: .roxzone(1),
                    title: "Roxzone Exit",
                    specLabel: "Transition",
                    distanceMeters: 0,
                    targetDuration: 22
                )
            )
            drillSegments.append(
                RaceSegmentPlan(
                    id: "drill-run-1",
                    order: 3,
                    kind: .run(1),
                    title: "Compromised 1 km",
                    specLabel: profile.useMetricUnits ? "1,000 m" : "0.62 mi",
                    distanceMeters: 1000,
                    targetDuration: (runTarget + driftPenalty).rounded(),
                    baselinePaceSecPerKm: runTarget,
                    compromisedPenaltySecPerKm: driftPenalty
                )
            )
        }

        let total = drillSegments.reduce(0.0) { $0 + $1.targetDuration }
        let drillPlan = RacePlan(
            name: includeCompromisedRun ? "\(station.shortName) Brick" : "\(station.shortName) Focus",
            division: profile.division,
            format: .compromisedIntervals,
            archetype: profile.archetype,
            goalSeconds: total,
            segments: drillSegments
        )
        activeLivePlan = drillPlan
    }

    func showToast(_ message: String) {
        toastBanner = message
        Task {
            try? await Task.sleep(for: .seconds(3.2))
            if self.toastBanner == message {
                self.toastBanner = nil
            }
        }
    }

    private func ingestWatchCompletedPayload(_ payload: WatchCompletedSessionPayload) {
        let session = WatchSyncCodec.toRaceSession(payload, referencePlan: activePlan)
        guard !sessions.contains(where: { $0.id == session.id }) else { return }
        sessions.insert(session, at: 0)
        recomputeLoadSnapshot()
        persist()
        showToast("Received \(session.segments.count) splits from Watch")
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        showingOnboarding = false
        persist()
    }

    func reopenOnboarding() {
        showingOnboarding = true
    }

    func persist() {
        PersistenceStore.save(
            PersistedState(
                profile: profile,
                sessions: sessions,
                customOverrides: customOverrides,
                selectedFormat: selectedFormat,
                hasCompletedOnboarding: hasCompletedOnboarding,
                checklistCompletedIDs: checklistCompletedIDs,
                manualStationPRs: manualStationPRs
            )
        )
        publishWidgetSnapshot()
    }

    private func publishWidgetSnapshot() {
        WidgetSnapshotStore.save(
            WidgetSnapshot(
                raceName: profile.targetRaceName,
                daysToRace: profile.daysToRace,
                divisionCode: profile.division.shortCode,
                goalSeconds: profile.goalFinishSeconds,
                runLoad7d: loadSnapshot.runLoad7d,
                strengthLoad7d: loadSnapshot.strengthLoad7d,
                readinessScore: loadSnapshot.readinessScore
            )
        )
    }
}
