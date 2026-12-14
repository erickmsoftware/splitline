import Foundation
import Observation
import SplitlineCore
import SwiftUI

enum MainTab: Int, CaseIterable, Identifiable {
    case today = 0
    case coach = 1
    case plan = 2
    case splits = 3
    case settings = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .today: "Today"
        case .coach: "Coach"
        case .plan: "Race Plan"
        case .splits: "Splits"
        case .settings: "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .today: "gauge.with.needle"
        case .coach: "figure.strengthtraining.traditional"
        case .plan: "stopwatch"
        case .splits: "chart.xyaxis.line"
        case .settings: "gearshape"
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
    var performanceTrend: PerformanceTrendSnapshot
    var checklistCompletedIDs: Set<String>
    var manualStationPRs: [Int: TimeInterval]
    var completedLessonIDs: Set<String>
    var completedPlanWorkoutIDs: Set<String>
    var completedQuizIDs: Set<String>
    var weeklyWorkoutTarget: Int
    var trainingReminderEnabled: Bool
    var trainingReminderHour: Int
    var guidedModeEnabled: Bool
    var dismissedStarterCard: Bool
    var roxAlertSeconds: Int
    var watchCoachEnabled: Bool
    var autoSyncWatches: Bool
    var bodyMetricHistory: [BodyMetricEntry]
    var postWorkoutCheckIns: [PostWorkoutCheckIn]
    var restPassDates: [Date]
    var doublesPartnerAName: String
    var doublesPartnerBName: String
    var coachSelectedSectionIndex: Int = 0
    var morningBriefingText: String = ""
    var isRefreshingBriefing: Bool = false
    var acceptedAdaptiveSwapToday: Bool = false
    var activeLiveAutoAdvance: Bool = false

    // Modal & navigation presentations
    var activeLivePlan: RacePlan?
    var newlyCompletedSession: RaceSession?
    var selectedDetailSession: RaceSession?
    var selectedTutorial: StationTutorial?
    var showingPaywall: Bool = false
    var showingOnboarding: Bool = false
    var showingComparison: Bool = false
    var showingPlaybook: Bool = false
    var showingLogRace: Bool = false
    var showingBenchmarks: Bool = false
    var showingGlossary: Bool = false
    var showingVoiceLog: Bool = false
    var showingBodyMetricsSheet: Bool = false
    var showingDoublesStrategist: Bool = false
    var showingQuickWinSheet: Bool = false
    var showingEquipmentSheet: Bool = false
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
    let reminderManager = TrainingReminderManager()
    let cloudSync = CloudSyncManager()
    let onDeviceAI = OnDeviceAICoach()
    @ObservationIgnored private var briefingTask: Task<Void, Never>?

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
        self.completedLessonIDs = loaded?.completedLessonIDs ?? []
        self.completedPlanWorkoutIDs = loaded?.completedPlanWorkoutIDs ?? []
        self.completedQuizIDs = loaded?.completedQuizIDs ?? []
        self.weeklyWorkoutTarget = loaded?.weeklyWorkoutTarget ?? 4
        self.trainingReminderEnabled = loaded?.trainingReminderEnabled ?? false
        self.trainingReminderHour = loaded?.trainingReminderHour ?? 7
        self.guidedModeEnabled = loaded?.guidedModeEnabled ?? (initialProfile.experienceLevel == .firstTimer || initialProfile.experienceLevel == .startingFresh)
        self.dismissedStarterCard = loaded?.dismissedStarterCard ?? false
        self.roxAlertSeconds = loaded?.roxAlertSeconds ?? 25
        self.watchCoachEnabled = loaded?.watchCoachEnabled ?? true
        self.autoSyncWatches = loaded?.autoSyncWatches ?? true
        self.bodyMetricHistory = (loaded?.bodyMetricHistory ?? []).sorted { $0.date > $1.date }
        self.postWorkoutCheckIns = (loaded?.postWorkoutCheckIns ?? []).sorted { $0.date > $1.date }
        self.restPassDates = (loaded?.restPassDates ?? []).sorted(by: >)
        self.doublesPartnerAName = loaded?.doublesPartnerAName ?? "You"
        self.doublesPartnerBName = loaded?.doublesPartnerBName ?? "Partner"
        self.geminiApiKey = KeychainHelper.loadGeminiKey()

        let initialPlan = PacingEngine.generatePlan(
            name: initialProfile.targetRaceName,
            goalSeconds: initialFormat == .fullRace ? initialProfile.goalFinishSeconds : initialFormat.defaultGoalSeconds,
            division: initialProfile.division,
            format: initialFormat,
            archetype: initialProfile.archetype,
            useMetricUnits: initialProfile.useMetricUnits,
            customOverrides: initialOverrides
        )
        self.activePlan = initialPlan

        self.loadSnapshot = ConcurrentLoadEngine.evaluate(
            profile: initialProfile,
            sessions: initialSessions
        )
        self.performanceTrend = PerformanceTrendEngine.evaluate(
            sessions: initialSessions,
            profile: initialProfile,
            activePlan: initialPlan,
            manualPRs: loaded?.manualStationPRs ?? [:]
        )

        watchConnectivity.onSessionReceived = { [weak self] payload in
            self?.ingestWatchCompletedPayload(payload)
        }
        garminBridge.onSessionReceived = { [weak self] payload in
            self?.ingestWatchCompletedPayload(payload)
        }
        cloudSync.onExternalStateReceived = { [weak self] cloudState in
            self?.mergeCloudState(cloudState)
        }
        if loaded == nil, let cloudState = cloudSync.pullState() {
            mergeCloudState(cloudState)
        }
        garminBridge.prepareSyncPayload(
            for: activePlan,
            useMetric: initialProfile.useMetricUnits,
            roxAlertSeconds: self.roxAlertSeconds,
            coachEnabled: self.watchCoachEnabled
        )
        #if DEBUG
        applyDebugLaunchArgumentsIfPresent()
        #endif
        publishWidgetSnapshot()
        refreshMorningIntelligence()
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
            case "coach":
                selectedTab = .coach
            case "tutorial":
                selectedTab = .coach
                selectedTutorial = BeginnerAcademyEngine.stationTutorials(
                    for: profile.division,
                    useMetric: profile.useMetricUnits
                ).first(where: { $0.station == .sledPush })
            case "glossary":
                selectedTab = .today
                showingGlossary = true
            case "plan":
                selectedTab = .plan
            case "splits":
                selectedTab = .splits
            case "gear", "settings":
                selectedTab = .settings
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
            case "shortdetail":
                selectedTab = .splits
                selectedDetailSession = RaceSession(
                    title: "Short Live Workout Test · FULL",
                    date: Date(),
                    division: profile.division,
                    format: .fullRace,
                    source: .iPhoneLive,
                    targetDuration: 600,
                    segments: [
                        RecordedSegment(id: "short-r1", order: 1, kind: .run(1), title: "Run 1", specLabel: "1,000 m", distanceMeters: 1000, targetDuration: 260, actualDuration: 5),
                        RecordedSegment(id: "short-sk", order: 2, kind: .station(.skiErg), title: "SkiErg", specLabel: "1,000 m", distanceMeters: 0, targetDuration: 240, actualDuration: 4),
                        RecordedSegment(id: "short-r2", order: 3, kind: .run(2), title: "Run 2", specLabel: "1,000 m", distanceMeters: 1000, targetDuration: 265, actualDuration: 6)
                    ]
                )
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
        garminBridge.prepareSyncPayload(
            for: activePlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled
        )
        if autoSyncWatches {
            autoSyncIfConnected()
        }
        persist()
    }

    func recomputeLoadSnapshot() {
        loadSnapshot = ConcurrentLoadEngine.evaluate(
            profile: profile,
            sessions: sessions,
            latestHRV: healthKit.latestHRV,
            latestRHR: healthKit.latestRHR,
            recentHealthRunMinutes7d: healthKit.recentRunMinutes7d,
            recentHealthStrengthMinutes7d: healthKit.recentStrengthMinutes7d,
            hrvBaseline30d: healthKit.hrvBaseline30d,
            hrvStdDev30d: healthKit.hrvStdDev30d,
            rhrBaseline30d: healthKit.rhrBaseline30d,
            latestSleepHours: healthKit.latestSleepHours,
            latestVO2Max: healthKit.latestVO2Max,
            recentHealthRunMinutes28d: healthKit.recentRunMinutes28d,
            recentHealthStrengthMinutes28d: healthKit.recentStrengthMinutes28d,
            zoneMinutes7d: healthKit.zoneMinutes7d
        )
        if loadSnapshot.adaptiveSwap == nil {
            acceptedAdaptiveSwapToday = false
        }
        performanceTrend = PerformanceTrendEngine.evaluate(
            sessions: sessions,
            profile: profile,
            activePlan: activePlan,
            manualPRs: manualStationPRs
        )
        refreshMorningIntelligence()
    }

    var activePrescribedWorkout: PrescribedWorkout {
        if acceptedAdaptiveSwapToday, let adapted = loadSnapshot.adaptiveSwap?.adaptedWorkout {
            return adapted
        }
        return loadSnapshot.prescribedWorkout
    }

    var longevitySnapshot: HybridLongevitySnapshot {
        FirstPrinciplesDiagnosticsEngine.evaluateLongevity(
            profile: profile,
            load: loadSnapshot,
            sessions: sessions,
            bodyHistory: bodyMetricHistory
        )
    }

    func refreshMorningIntelligence() {
        briefingTask?.cancel()
        let snapshotProfile = profile
        let snapshotLoad = loadSnapshot
        let snapshotLongevity = longevitySnapshot
        let snapshotSessions = Array(sessions.prefix(5))
        isRefreshingBriefing = true
        briefingTask = Task {
            let summary = await onDeviceAI.generateMorningBriefing(
                profile: snapshotProfile,
                load: snapshotLoad,
                longevity: snapshotLongevity,
                recentSessions: snapshotSessions
            )
            guard !Task.isCancelled else { return }
            self.morningBriefingText = summary
            self.isRefreshingBriefing = false
        }
    }

    func applyAdaptiveWorkoutSwap() {
        guard let swap = loadSnapshot.adaptiveSwap else { return }
        acceptedAdaptiveSwapToday = true
        if storeKit.effectiveProAccess {
            let adaptedPlan = WatchWorkoutBuilder.buildPrescribedWorkoutPlan(from: swap.adaptedWorkout, profile: profile)
            pushCustomPlanToWatches(adaptedPlan, mode: "workout", label: "ADAPT Z2")
        } else {
            showToast("Adapted today's workout on iPhone · Pro unlocks Watch push")
        }
    }

    func revertAdaptiveWorkoutSwap() {
        acceptedAdaptiveSwapToday = false
        showToast("Restored original prescribed workout")
    }

    func importBodyMetricsFromHealthKit() {
        Task {
            _ = await importBodyMetricsFromHealthKitAsync()
        }
    }

    @discardableResult
    func importBodyMetricsFromHealthKitAsync() async -> Bool {
        await healthKit.requestAuthorizationAndRefresh()
        var updated = false
        if let weight = healthKit.latestWeightKg, weight > 30, weight < 220 {
            profile.weightKg = (weight * 10.0).rounded() / 10.0
            updated = true
        }
        if let height = healthKit.latestHeightCm, height > 120, height < 230 {
            profile.heightCm = height.rounded()
            updated = true
        }
        if let vo2 = healthKit.latestVO2Max, vo2 > 15, vo2 < 95 {
            profile.vo2Max = (vo2 * 10.0).rounded() / 10.0
            updated = true
        }
        if let rhr = healthKit.latestRHR, (35...105).contains(rhr) {
            profile.restingHeartRate = rhr
            updated = true
        }
        if let hrv = healthKit.hrvBaseline30d ?? healthKit.latestHRV, hrv > 10, hrv < 220 {
            profile.baselineHRV = hrv.rounded()
            updated = true
        }
        if let sleep = healthKit.latestSleepHours, sleep >= 3, sleep <= 13 {
            profile.sleepHoursBaseline = (sleep * 10.0).rounded() / 10.0
            updated = true
        }
        if updated {
            let entry = BodyMetricEntry(
                weightKg: healthKit.latestWeightKg,
                restingHeartRate: healthKit.latestRHR,
                hrvMs: healthKit.latestHRV,
                vo2Max: healthKit.latestVO2Max,
                sleepHours: healthKit.latestSleepHours,
                note: "Synced from Apple Health"
            )
            bodyMetricHistory.insert(entry, at: 0)
        }
        rebuildPlanAndLoad()
        showToast(updated ? "Imported biometrics from Apple Health" : healthKit.statusLabel)
        return updated
    }

    func recordBodyMetricCheckIn(
        weightKg: Double? = nil,
        heightCm: Double? = nil,
        restingHR: Int? = nil,
        hrv: Double? = nil,
        vo2Max: Double? = nil,
        sleepHours: Double? = nil,
        note: String? = nil
    ) {
        if let weightKg, weightKg >= 35, weightKg <= 220 {
            profile.weightKg = (weightKg * 10.0).rounded() / 10.0
        }
        if let heightCm, heightCm >= 120, heightCm <= 230 {
            profile.heightCm = heightCm.rounded()
        }
        if let restingHR, (35...105).contains(restingHR) {
            profile.restingHeartRate = restingHR
        }
        if let hrv, hrv >= 10, hrv <= 220 {
            profile.baselineHRV = hrv.rounded()
        }
        if let vo2Max, vo2Max >= 15, vo2Max <= 95 {
            profile.vo2Max = (vo2Max * 10.0).rounded() / 10.0
        }
        if let sleepHours, sleepHours >= 3, sleepHours <= 14 {
            profile.sleepHoursBaseline = (sleepHours * 10.0).rounded() / 10.0
        }
        let entry = BodyMetricEntry(
            weightKg: weightKg ?? profile.weightKg,
            restingHeartRate: restingHR ?? profile.restingHeartRate,
            hrvMs: hrv ?? profile.baselineHRV,
            vo2Max: vo2Max ?? profile.vo2Max,
            sleepHours: sleepHours ?? profile.sleepHoursBaseline,
            note: note
        )
        bodyMetricHistory.insert(entry, at: 0)
        rebuildPlanAndLoad()
        showToast("Saved body & physiology check-in")
    }

    func saveQuickLoggedSession(_ session: RaceSession) {
        sessions.insert(session, at: 0)
        recomputeLoadSnapshot()
        persist()
        newlyCompletedSession = session
        Task {
            await healthKit.saveHybridWorkout(session: session)
        }
        showToast("Logged \(session.title) · Load & readiness updated")
    }

    var canLogAdditionalSession: Bool {
        if storeKit.effectiveProAccess { return true }
        let nonDemoCount = sessions.filter { !$0.isDemoData }.count
        return nonDemoCount < 3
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
        garminBridge.prepareSyncPayload(
            for: activePlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled
        )
        if autoSyncWatches {
            autoSyncIfConnected()
        }
        persist()
    }

    func setUseMetricUnits(_ useMetric: Bool) {
        guard profile.useMetricUnits != useMetric else { return }
        profile.useMetricUnits = useMetric
        rebuildPlanAndLoad()
        showToast(useMetric ? "Units set to Metric (km · kg)" : "Units set to Imperial (mi · lb)")
    }

    private func autoSyncIfConnected() {
        if watchConnectivity.isPaired {
            _ = watchConnectivity.pushPlan(
                activePlan,
                useMetric: profile.useMetricUnits,
                roxAlertSeconds: roxAlertSeconds,
                coachEnabled: watchCoachEnabled
            )
        }
        if garminBridge.isDeviceReadyForMessaging {
            garminBridge.sendPlanWirelessly(
                for: activePlan,
                useMetric: profile.useMetricUnits,
                roxAlertSeconds: roxAlertSeconds,
                coachEnabled: watchCoachEnabled
            )
        }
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
        activeLiveAutoAdvance = false
        activeLivePlan = EquipmentSwapEngine.adaptPlan(
            activePlan,
            equipment: profile.equipmentProfile,
            activeJoints: profile.activeJointFlags,
            useMetric: profile.useMetricUnits
        )
    }

    func launchRunWalkSession(_ preset: GuidedRunWalkPreset) {
        activeLiveAutoAdvance = true
        activeLivePlan = StarterOnRampEngine.buildRunWalkPlan(preset: preset, profile: profile)
    }

    func launchHabitSaverWorkout(_ workout: HabitSaverWorkout) {
        activeLiveAutoAdvance = true
        activeLivePlan = StarterOnRampEngine.buildHabitSaverPlan(workout, profile: profile)
    }

    func setEquipmentProfile(_ equipment: GymEquipmentProfile) {
        profile.equipmentProfile = equipment
        rebuildPlanAndLoad()
        showToast("Gym setup set to \(equipment.displayName)")
    }

    func toggleJointFlag(_ joint: JointCheckArea) {
        if joint == .allGood {
            profile.activeJointFlags = []
            rebuildPlanAndLoad()
            showToast("Joint Shield cleared · Full movement modes active")
            return
        }
        if let idx = profile.activeJointFlags.firstIndex(of: joint) {
            profile.activeJointFlags.remove(at: idx)
        } else {
            profile.activeJointFlags.append(joint)
        }
        rebuildPlanAndLoad()
        let activeCount = profile.activeJointFlags.filter { $0 != .allGood }.count
        showToast(activeCount == 0 ? "Joint Shield cleared" : "Joint-safe swaps active for \(activeCount) area\(activeCount == 1 ? "" : "s")")
    }

    func recordPostWorkoutCheckIn(
        sessionID: UUID,
        effort: WorkoutEffortFeedback,
        joints: [JointCheckArea],
        note: String? = nil
    ) {
        let filteredJoints = joints.filter { $0 != .allGood }
        let entry = PostWorkoutCheckIn(
            sessionID: sessionID,
            effort: effort,
            flaggedJoints: filteredJoints,
            note: note
        )
        postWorkoutCheckIns.removeAll { $0.sessionID == sessionID }
        postWorkoutCheckIns.insert(entry, at: 0)

        profile.adaptiveDifficultyScale = max(0.75, min(1.20, profile.adaptiveDifficultyScale + effort.scaleDelta))
        profile.activeJointFlags = filteredJoints
        recomputeLoadSnapshot()
        persist()

        if !filteredJoints.isEmpty {
            showToast("Saved check-in · Joint-safe swaps & \(effort.badge) applied")
        } else {
            showToast("Saved check-in · Next week tuned (\(effort.badge))")
        }
    }

    func useWeeklyRestPass() {
        let health = healthspanSnapshot
        guard !health.hasUsedRestPassThisWeek else {
            showToast("Recovery Pass already active for this week")
            return
        }
        guard health.restPassesRemainingThisMonth > 0 else {
            showToast("All monthly Recovery Passes used")
            return
        }
        restPassDates.insert(Date(), at: 0)
        persist()
        showToast("Recovery Pass activated · Weekly streak protected")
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

    func completeLiveSession(_ session: RaceSession) {
        sessions.insert(session, at: 0)
        recomputeLoadSnapshot()
        persist()
        activeLivePlan = nil
        Task {
            await healthKit.saveHybridWorkout(session: session)
        }
        Task {
            try? await Task.sleep(for: .milliseconds(400))
            self.newlyCompletedSession = session
        }
    }

    func syncPlanToWatches(silent: Bool = false) {
        let appleSent = watchConnectivity.pushPlan(
            activePlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            mode: "race",
            label: activePlan.format.shortLabel
        )
        garminBridge.sendPlanWirelessly(
            for: activePlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            mode: "race",
            label: activePlan.format.shortLabel
        )
        guard !silent else { return }
        if garminBridge.pairedDeviceName != nil && appleSent {
            showToast("Syncing \(profile.useMetricUnits ? "KM" : "MI") plan to Garmin & Apple Watch")
        } else if appleSent {
            showToast("Synced to Apple Watch · Garmin packet ready (\(garminBridge.lastSyncPacketSizeBytes) B)")
        } else {
            showToast("Garmin CIQ packet ready (\(garminBridge.lastSyncPacketSizeBytes) B) · Apple Watch queued")
        }
    }

    func pushCustomPlanToWatches(_ customPlan: RacePlan, mode: String, label: String) {
        guard storeKit.effectiveProAccess else {
            showingPaywall = true
            return
        }
        let appleSent = watchConnectivity.pushPlan(
            customPlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            mode: mode,
            label: label
        )
        garminBridge.sendPlanWirelessly(
            for: customPlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            mode: mode,
            label: label
        )
        if appleSent || garminBridge.pairedDeviceName != nil {
            showToast("Pushed \(label) (\(customPlan.segments.count) stages) to Watch")
        } else {
            showToast("Prepared \(label) packet (\(garminBridge.lastSyncPacketSizeBytes) B) · Watch queued")
        }
    }

    func pushPrescribedWorkoutToWatches() {
        let rxPlan = WatchWorkoutBuilder.buildPrescribedWorkoutPlan(from: activePrescribedWorkout, profile: profile)
        let label = acceptedAdaptiveSwapToday ? "ADAPT Z2" : "TODAY RX"
        pushCustomPlanToWatches(rxPlan, mode: "workout", label: label)
    }

    func pushCoachSessionToWatches(_ item: CoachSessionItem) {
        let wkPlan = WatchWorkoutBuilder.buildStructuredWorkoutPlan(from: item, profile: profile)
        pushCustomPlanToWatches(wkPlan, mode: "workout", label: item.focusTag)
    }

    func pushGhostPRToWatches(session: RaceSession) {
        let ghostPlan = WatchWorkoutBuilder.buildGhostPRPlan(from: session, useMetricUnits: profile.useMetricUnits)
        pushCustomPlanToWatches(ghostPlan, mode: "ghost", label: "GHOST PR")
    }

    func launchGhostPRSession(session: RaceSession) {
        guard storeKit.effectiveProAccess else {
            showingPaywall = true
            return
        }
        activeLivePlan = WatchWorkoutBuilder.buildGhostPRPlan(from: session, useMetricUnits: profile.useMetricUnits)
    }

    func syncWithICloudNow() {
        if let cloudState = cloudSync.pullState() {
            mergeCloudState(cloudState)
        }
        persist()
        showToast(cloudSync.statusLabel)
    }

    func importBackupJSON(url: URL) {
        let accessGranted = url.startAccessingSecurityScopedResource()
        defer { if accessGranted { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            showToast("Unable to read backup file")
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let imported = try? decoder.decode(PersistedState.self, from: data) else {
            showToast("Invalid Splitline JSON backup")
            return
        }
        mergeCloudState(imported, preferImportedSettings: true)
        persist()
        showToast("Imported \(imported.sessions.count) sessions from backup")
    }

    private func mergeCloudState(_ incoming: PersistedState, preferImportedSettings: Bool = false) {
        var existingByID = Dictionary(uniqueKeysWithValues: sessions.map { ($0.id, $0) })
        for item in incoming.sessions where existingByID[item.id] == nil {
            existingByID[item.id] = item
        }
        sessions = Array(existingByID.values).sorted { $0.date > $1.date }
        checklistCompletedIDs.formUnion(incoming.checklistCompletedIDs)
        completedLessonIDs.formUnion(incoming.completedLessonIDs)
        completedPlanWorkoutIDs.formUnion(incoming.completedPlanWorkoutIDs)
        completedQuizIDs.formUnion(incoming.completedQuizIDs)
        for (k, v) in incoming.manualStationPRs {
            if let current = manualStationPRs[k] {
                manualStationPRs[k] = min(current, v)
            } else {
                manualStationPRs[k] = v
            }
        }
        var bodyByID = Dictionary(uniqueKeysWithValues: bodyMetricHistory.map { ($0.id, $0) })
        for entry in incoming.bodyMetricHistory where bodyByID[entry.id] == nil {
            bodyByID[entry.id] = entry
        }
        bodyMetricHistory = Array(bodyByID.values).sorted { $0.date > $1.date }
        var checkInByID = Dictionary(uniqueKeysWithValues: postWorkoutCheckIns.map { ($0.sessionID, $0) })
        for item in incoming.postWorkoutCheckIns where checkInByID[item.sessionID] == nil {
            checkInByID[item.sessionID] = item
        }
        postWorkoutCheckIns = Array(checkInByID.values).sorted { $0.date > $1.date }
        let existingRestSet = Set(restPassDates.map { Calendar.current.startOfDay(for: $0) })
        for dt in incoming.restPassDates where !existingRestSet.contains(Calendar.current.startOfDay(for: dt)) {
            restPassDates.append(dt)
        }
        restPassDates.sort(by: >)
        if preferImportedSettings || !hasCompletedOnboarding {
            profile = incoming.profile
            selectedFormat = incoming.selectedFormat
            customOverrides = incoming.customOverrides
            roxAlertSeconds = incoming.roxAlertSeconds
            watchCoachEnabled = incoming.watchCoachEnabled
            autoSyncWatches = incoming.autoSyncWatches
            hasCompletedOnboarding = incoming.hasCompletedOnboarding
            showingOnboarding = !incoming.hasCompletedOnboarding
        }
        recomputeLoadSnapshot()
    }

    func exportAllDataJSON() -> URL? {
        let backup = PersistedState(
            profile: profile,
            sessions: sessions,
            customOverrides: customOverrides,
            selectedFormat: selectedFormat,
            hasCompletedOnboarding: hasCompletedOnboarding,
            checklistCompletedIDs: checklistCompletedIDs,
            manualStationPRs: manualStationPRs,
            completedLessonIDs: completedLessonIDs,
            completedPlanWorkoutIDs: completedPlanWorkoutIDs,
            completedQuizIDs: completedQuizIDs,
            weeklyWorkoutTarget: weeklyWorkoutTarget,
            trainingReminderEnabled: trainingReminderEnabled,
            trainingReminderHour: trainingReminderHour,
            guidedModeEnabled: guidedModeEnabled,
            dismissedStarterCard: dismissedStarterCard,
            roxAlertSeconds: roxAlertSeconds,
            watchCoachEnabled: watchCoachEnabled,
            autoSyncWatches: autoSyncWatches,
            bodyMetricHistory: bodyMetricHistory,
            postWorkoutCheckIns: postWorkoutCheckIns,
            restPassDates: restPassDates,
            doublesPartnerAName: doublesPartnerAName,
            doublesPartnerBName: doublesPartnerBName
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(backup) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("splitline_workout_backup.json")
        do {
            try data.write(to: url, options: [.atomic])
            return url
        } catch {
            return nil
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
        activeLiveAutoAdvance = false
        activeLivePlan = EquipmentSwapEngine.adaptPlan(
            drillPlan,
            equipment: profile.equipmentProfile,
            activeJoints: profile.activeJointFlags,
            useMetric: profile.useMetricUnits
        )
    }

    // MARK: - Coaching Academy, Starter On-Ramp & Healthspan

    var eightWeekPlan: [TrainingWeekPlan] {
        CoachingAndRetentionEngine.generateEightWeekPlan(profile: profile)
    }

    var starterTwelveWeekPlan: [TrainingWeekPlan] {
        StarterOnRampEngine.generateTwelveWeekOnRamp(profile: profile)
    }

    var healthspanSnapshot: HealthspanSnapshot {
        HealthspanEngine.evaluate(
            profile: profile,
            sessions: sessions,
            bodyHistory: bodyMetricHistory,
            load: loadSnapshot,
            restPassDates: restPassDates,
            recentHealthRunMinutes7d: healthKit.recentRunMinutes7d,
            recentHealthStrengthMinutes7d: healthKit.recentStrengthMinutes7d
        )
    }

    var retentionSnapshot: RetentionSnapshot {
        CoachingAndRetentionEngine.evaluateRetention(
            sessions: sessions,
            profile: profile,
            completedLessonIDs: completedLessonIDs,
            completedPlanWorkoutIDs: completedPlanWorkoutIDs,
            completedQuizIDs: completedQuizIDs,
            weeklyTarget: weeklyWorkoutTarget,
            restPassDates: restPassDates
        )
    }

    func toggleLessonCompleted(_ id: String) {
        if completedLessonIDs.contains(id) {
            completedLessonIDs.remove(id)
        } else {
            completedLessonIDs.insert(id)
        }
        persist()
    }

    func togglePlanWorkoutCompleted(_ id: String) {
        if completedPlanWorkoutIDs.contains(id) {
            completedPlanWorkoutIDs.remove(id)
        } else {
            completedPlanWorkoutIDs.insert(id)
        }
        persist()
    }

    func markQuizPassed(_ id: String) {
        if !completedQuizIDs.contains(id) {
            completedQuizIDs.insert(id)
            persist()
        }
    }

    func setWeeklyWorkoutTarget(_ target: Int) {
        weeklyWorkoutTarget = max(2, min(7, target))
        persist()
    }

    func applyEstimatedGoal(_ estimate: FirstRaceEstimate) {
        selectedFormat = .fullRace
        profile.goalFinishSeconds = estimate.estimatedFinishSeconds
        profile.archetype = estimate.recommendedArchetype
        customOverrides.removeAll()
        rebuildPlanAndLoad()
        showToast("Goal updated to \(SplitlineFormatters.formatClock(estimate.estimatedFinishSeconds, alwaysIncludeHours: true)) (\(estimate.recommendedArchetype.displayName))")
    }

    func launchCoachSession(_ item: CoachSessionItem) {
        if let format = item.launchFormat {
            launchLiveSession(format: format)
        } else if let station = item.drillStation {
            launchStationDrill(station: station, includeCompromisedRun: station != .wallBalls)
        } else {
            launchLiveSession(format: .compromisedIntervals)
        }
    }

    func openCoach(sectionIndex: Int) {
        coachSelectedSectionIndex = max(0, min(2, sectionIndex))
        selectedTab = .coach
    }

    func setExperienceLevel(_ level: AthleteExperienceLevel) {
        profile.experienceLevel = level
        guidedModeEnabled = (level == .startingFresh || level == .firstTimer)
        if level == .startingFresh {
            weeklyWorkoutTarget = min(weeklyWorkoutTarget, 3)
            if !hasCompletedOnboarding {
                profile.trainingMode = .hybridLongevity
            }
        }
        recomputeLoadSnapshot()
        persist()
    }

    func updateTrainingReminder(enabled: Bool, hour: Int) {
        let clampedHour = max(5, min(21, hour))
        trainingReminderHour = clampedHour
        if !enabled {
            trainingReminderEnabled = false
            reminderManager.cancelReminders()
            persist()
            showToast("Training reminders turned off")
            return
        }

        Task {
            let active = await reminderManager.configureReminders(
                enabled: true,
                hour: clampedHour,
                raceName: profile.targetRaceName
            )
            self.trainingReminderEnabled = active
            self.persist()
            if active {
                self.showToast("Mon / Wed / Sat reminders scheduled at \(clampedHour):00")
            } else {
                self.showToast("Enable Notifications in iOS Settings for training reminders")
            }
        }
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
        let snapshot = PersistedState(
            profile: profile,
            sessions: sessions,
            customOverrides: customOverrides,
            selectedFormat: selectedFormat,
            hasCompletedOnboarding: hasCompletedOnboarding,
            checklistCompletedIDs: checklistCompletedIDs,
            manualStationPRs: manualStationPRs,
            completedLessonIDs: completedLessonIDs,
            completedPlanWorkoutIDs: completedPlanWorkoutIDs,
            completedQuizIDs: completedQuizIDs,
            weeklyWorkoutTarget: weeklyWorkoutTarget,
            trainingReminderEnabled: trainingReminderEnabled,
            trainingReminderHour: trainingReminderHour,
            guidedModeEnabled: guidedModeEnabled,
            dismissedStarterCard: dismissedStarterCard,
            roxAlertSeconds: roxAlertSeconds,
            watchCoachEnabled: watchCoachEnabled,
            autoSyncWatches: autoSyncWatches,
            bodyMetricHistory: bodyMetricHistory,
            postWorkoutCheckIns: postWorkoutCheckIns,
            restPassDates: restPassDates,
            doublesPartnerAName: doublesPartnerAName,
            doublesPartnerBName: doublesPartnerBName
        )
        PersistenceStore.save(snapshot)
        cloudSync.pushState(snapshot)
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
