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

enum PendingPresentation: Sendable {
    case liveSession(
        RacePlan,
        autoAdvance: Bool,
        forceVoice: Bool = false,
        equipmentOverride: GymEquipmentProfile? = nil,
        jointsOverride: [JointCheckArea]? = nil
    )
    case paywall
    case onboarding
    case bodyMetrics
    case completedSession(RaceSession)
    case doublesStrategist
    case quickWin
    case equipmentSetup
    case longevityHub
}

@MainActor
@Observable
final class AppState {
    var selectedTab: MainTab = .today
    var appLanguage: SplitlineLanguage = {
        if let raw = UserDefaults.standard.string(forKey: "splitline_app_language"),
           let lang = SplitlineLanguage(rawValue: raw) {
            return lang
        }
        return .system
    }()

    var effectiveLocale: Locale {
        appLanguage.locale
    }

    func setAppLanguage(_ language: SplitlineLanguage) {
        appLanguage = language
        UserDefaults.standard.set(language.rawValue, forKey: "splitline_app_language")
    }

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
    var voiceCoachEnabledDefault: Bool
    var coachVoiceStyle: CoachVoiceStyle
    var coachVoiceTimbre: CoachVoiceTimbre
    var selectedVoiceIdentifier: String?
    var cadenceMetronomeEnabled: Bool
    var compromised300mCuesEnabled: Bool
    var structuralResilienceHistory: [StructuralResilienceEntry]
    var neuralVoiceBackend: NeuralVoiceBackendPreference
    var selectedNeuralPersonaID: String
    var doublesPartnerAName: String
    var doublesPartnerBName: String
    var coachSelectedSectionIndex: Int = 0
    var morningBriefingText: String = ""
    var isRefreshingBriefing: Bool = false
    var acceptedAdaptiveSwapToday: Bool = false
    var activeLiveAutoAdvance: Bool = false
    var activeLiveForceVoice: Bool = false
    var activeLiveEquipmentOverride: GymEquipmentProfile? = nil
    var activeLiveJointsOverride: [JointCheckArea]? = nil

    // Modal & navigation presentations
    var activeLivePlan: RacePlan?
    var newlyCompletedSession: RaceSession?
    var selectedDetailSession: RaceSession?
    var selectedTutorial: StationTutorial?
    var selectedTutorialEquipment: GymEquipmentProfile? = nil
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
    var showingLongevityHub: Bool = false
    var showingVoiceStudio: Bool = false
    var hasCompletedOnboarding: Bool = false
    var toastBanner: String?
    var deletedSessionIDs: Set<UUID> = []
    var hasClearedDemoData: Bool = false
    var stateUpdatedAt: Date = Date()
    @ObservationIgnored private var pendingPresentation: PendingPresentation?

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
    let voiceCoach = NaturalVoiceCoachEngine()
    @ObservationIgnored private var briefingTask: Task<Void, Never>?
    @ObservationIgnored private var toastTask: Task<Void, Never>?
    @ObservationIgnored private var reminderTask: Task<Void, Never>?

    init() {
        let localLoaded = PersistenceStore.load()
        let cloudSeed: PersistedState? = cloudSync.pullState()
        let loaded = localLoaded ?? cloudSeed

        let initialProfile = loaded?.profile ?? DemoDataFactory.defaultProfile()
        let initialDeleted = loaded?.deletedSessionIDs ?? []
        let initialClearedDemo = loaded?.hasClearedDemoData ?? false
        let initialSessions = (loaded?.sessions ?? (initialClearedDemo ? [] : DemoDataFactory.sampleSessions()))
            .filter { !initialDeleted.contains($0.id) }
        let initialOverrides = loaded?.customOverrides ?? [:]
        let initialFormat = loaded?.selectedFormat ?? .fullRace

        let sortedSessions = initialSessions.sorted { $0.date > $1.date }
        self.profile = initialProfile
        self.sessions = sortedSessions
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
        self.guidedModeEnabled = loaded?.guidedModeEnabled ?? initialProfile.experienceLevel.isBeginnerTier
        self.dismissedStarterCard = loaded?.dismissedStarterCard ?? false
        self.roxAlertSeconds = loaded?.roxAlertSeconds ?? 25
        self.watchCoachEnabled = loaded?.watchCoachEnabled ?? true
        self.autoSyncWatches = loaded?.autoSyncWatches ?? true
        self.bodyMetricHistory = (loaded?.bodyMetricHistory ?? []).sorted { $0.date > $1.date }
        self.postWorkoutCheckIns = (loaded?.postWorkoutCheckIns ?? []).sorted { $0.date > $1.date }
        self.restPassDates = (loaded?.restPassDates ?? []).sorted(by: >)
        self.voiceCoachEnabledDefault = loaded?.voiceCoachEnabledDefault ?? true
        self.coachVoiceStyle = loaded?.coachVoiceStyle ?? .calmStrategist
        self.coachVoiceTimbre = loaded?.coachVoiceTimbre ?? .auto
        self.selectedVoiceIdentifier = loaded?.selectedVoiceIdentifier
        self.cadenceMetronomeEnabled = loaded?.cadenceMetronomeEnabled ?? false
        self.compromised300mCuesEnabled = loaded?.compromised300mCuesEnabled ?? true
        self.structuralResilienceHistory = (loaded?.structuralResilienceHistory ?? []).sorted { $0.date > $1.date }
        self.neuralVoiceBackend = loaded?.neuralVoiceBackend ?? .autoRecommended
        self.selectedNeuralPersonaID = loaded?.selectedNeuralPersonaID ?? NeuralVoicePersona.defaultPersona.id
        self.doublesPartnerAName = loaded?.doublesPartnerAName ?? "You"
        self.doublesPartnerBName = loaded?.doublesPartnerBName ?? "Partner"
        self.deletedSessionIDs = initialDeleted
        self.hasClearedDemoData = initialClearedDemo
        self.stateUpdatedAt = loaded?.updatedAt ?? Date()
        self.geminiApiKey = KeychainHelper.loadGeminiKey()

        let initialGoal: TimeInterval = switch initialFormat {
        case .fullRace: initialProfile.goalFinishSeconds
        case .doubles: max(3000, initialProfile.goalFinishSeconds * 0.91)
        case .halfSim: max(1500, initialProfile.goalFinishSeconds * 0.50)
        case .compromisedIntervals: max(1200, initialProfile.goalFinishSeconds * 0.43)
        }
        let initialPlan = PacingEngine.generatePlan(
            name: initialProfile.targetRaceName,
            goalSeconds: initialGoal.rounded(),
            division: initialProfile.division,
            format: initialFormat,
            archetype: initialProfile.archetype,
            useMetricUnits: initialProfile.useMetricUnits,
            customOverrides: initialOverrides
        )
        self.activePlan = initialPlan

        self.loadSnapshot = ConcurrentLoadEngine.evaluate(
            profile: initialProfile,
            sessions: sortedSessions
        )
        self.performanceTrend = PerformanceTrendEngine.evaluate(
            sessions: sortedSessions,
            profile: initialProfile,
            activePlan: initialPlan,
            manualPRs: loaded?.manualStationPRs ?? [:]
        )

        watchConnectivity.onSessionReceived = { [weak self] payload in
            self?.ingestWatchCompletedPayload(payload)
        }
        watchConnectivity.onWatchBecameReady = { [weak self] in
            guard let self, self.autoSyncWatches else { return }
            self.syncPlanToWatches(silent: true)
        }
        garminBridge.onSessionReceived = { [weak self] payload in
            self?.ingestWatchCompletedPayload(payload)
        }
        cloudSync.onExternalStateReceived = { [weak self] cloudState in
            self?.mergeCloudState(cloudState)
        }
        cloudSync.start()
        if localLoaded != nil, let cloudSeed {
            mergeCloudState(cloudSeed)
        }

        garminBridge.prepareSyncPayload(
            for: adaptedActivePlan,
            useMetric: initialProfile.useMetricUnits,
            roxAlertSeconds: self.roxAlertSeconds,
            coachEnabled: self.watchCoachEnabled,
            z5Bpm: self.watchZ5ThresholdBPM
        )
        #if DEBUG
        applyDebugLaunchArgumentsIfPresent()
        #endif
        publishWidgetSnapshot()
        refreshMorningIntelligence()

        if healthKit.isAuthorized {
            Task { @MainActor [weak self] in
                await self?.refreshHealthKitOnLaunch()
            }
        }
    }

    func enqueuePresentation(_ next: PendingPresentation) {
        pendingPresentation = next
    }

    func flushPendingPresentation() {
        guard let next = pendingPresentation else { return }
        pendingPresentation = nil
        switch next {
        case .liveSession(let plan, let autoAdvance, let forceVoice, let eqOverride, let jointsOverride):
            activeLiveAutoAdvance = autoAdvance
            activeLiveForceVoice = forceVoice
            activeLiveEquipmentOverride = eqOverride
            activeLiveJointsOverride = jointsOverride
            activeLivePlan = plan
        case .paywall:
            showingPaywall = true
        case .onboarding:
            showingOnboarding = true
        case .bodyMetrics:
            showingBodyMetricsSheet = true
        case .completedSession(let session):
            newlyCompletedSession = session
        case .doublesStrategist:
            showingDoublesStrategist = true
        case .quickWin:
            showingQuickWinSheet = true
        case .equipmentSetup:
            showingEquipmentSheet = true
        case .longevityHub:
            showingLongevityHub = true
        }
    }

    var adaptedActivePlan: RacePlan {
        EquipmentSwapEngine.adaptPlan(
            activePlan,
            equipment: profile.equipmentProfile,
            activeJoints: profile.activeJointFlags,
            useMetric: profile.useMetricUnits
        )
    }

    var activeNeuralPersona: NeuralVoicePersona {
        NeuralVoicePersona.persona(for: selectedNeuralPersonaID)
    }

    var watchZ5ThresholdBPM: Int {
        profile.heartRateZones.first(where: { $0.zone == 5 })?.lowerBPM ?? max(160, profile.lactateThresholdHR)
    }

    private func refreshHealthKitOnLaunch() async {
        await healthKit.refreshRecentMetrics(profile: profile)
        recomputeLoadSnapshot()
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
            case "variation":
                selectedTab = .coach
                selectedTutorialEquipment = .homeDumbbells
                selectedTutorial = BeginnerAcademyEngine.stationTutorials(
                    for: profile.division,
                    useMetric: profile.useMetricUnits
                ).first(where: { $0.station == .sledPush })
            case "longevity":
                selectedTab = .today
                showingLongevityHub = true
            case "voicestudio":
                selectedTab = .settings
                showingVoiceStudio = true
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
            for: adaptedActivePlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            z5Bpm: watchZ5ThresholdBPM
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
        let workoutTitle = activePrescribedWorkout.title
        let languageLabel = appLanguage.displayName
        isRefreshingBriefing = true
        briefingTask = Task {
            let summary = await onDeviceAI.generateMorningBriefing(
                profile: snapshotProfile,
                load: snapshotLoad,
                longevity: snapshotLongevity,
                recentSessions: snapshotSessions,
                activeWorkoutTitle: workoutTitle,
                preferredLanguage: languageLabel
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
        await healthKit.requestAuthorizationAndRefresh(profile: profile)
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
        if profile.biologicalSex == .unspecified, let hkSex = healthKit.biologicalSex, hkSex != .unspecified {
            profile.biologicalSex = hkSex
            updated = true
        }
        if updated {
            let todayStart = Calendar.current.startOfDay(for: Date())
            let latestSameDay = bodyMetricHistory.first { Calendar.current.startOfDay(for: $0.date) == todayStart }
            let changed = latestSameDay == nil
                || latestSameDay?.weightKg != healthKit.latestWeightKg
                || latestSameDay?.restingHeartRate != healthKit.latestRHR
                || latestSameDay?.vo2Max != healthKit.latestVO2Max
            if changed {
                let entry = BodyMetricEntry(
                    weightKg: healthKit.latestWeightKg,
                    restingHeartRate: healthKit.latestRHR,
                    hrvMs: healthKit.latestHRV,
                    vo2Max: healthKit.latestVO2Max,
                    sleepHours: healthKit.latestSleepHours,
                    note: "Synced from Apple Health"
                )
                bodyMetricHistory.insert(entry, at: 0)
                bodyMetricHistory.sort { $0.date > $1.date }
            }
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

    private func insertSessionSorted(_ session: RaceSession) {
        sessions.removeAll { $0.id == session.id }
        deletedSessionIDs.remove(session.id)
        sessions.append(session)
        sessions.sort { $0.date > $1.date }
    }

    func saveQuickLoggedSession(_ session: RaceSession, queuePostDismiss: Bool = false) {
        insertSessionSorted(session)
        recomputeLoadSnapshot()
        persist()
        if queuePostDismiss {
            enqueuePresentation(.completedSession(session))
        } else {
            newlyCompletedSession = session
        }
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
        recomputeLoadSnapshot()
        garminBridge.prepareSyncPayload(
            for: adaptedActivePlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            z5Bpm: watchZ5ThresholdBPM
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
        let syncPlan = adaptedActivePlan
        let label = syncPlan.format.shortLabel(useMetric: profile.useMetricUnits)
        let z5 = watchZ5ThresholdBPM
        if watchConnectivity.isPaired {
            _ = watchConnectivity.pushPlan(
                syncPlan,
                useMetric: profile.useMetricUnits,
                roxAlertSeconds: roxAlertSeconds,
                coachEnabled: watchCoachEnabled,
                mode: "race",
                label: label,
                z5Bpm: z5
            )
        }
        if garminBridge.isDeviceReadyForMessaging {
            garminBridge.sendPlanWirelessly(
                for: syncPlan,
                useMetric: profile.useMetricUnits,
                roxAlertSeconds: roxAlertSeconds,
                coachEnabled: watchCoachEnabled,
                mode: "race",
                label: label,
                z5Bpm: z5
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

    private func presentLivePlan(
        _ plan: RacePlan,
        autoAdvance: Bool,
        forceVoice: Bool = false,
        equipmentOverride: GymEquipmentProfile? = nil,
        jointsOverride: [JointCheckArea]? = nil,
        fromSheet: Bool
    ) {
        if fromSheet {
            enqueuePresentation(
                .liveSession(
                    plan,
                    autoAdvance: autoAdvance,
                    forceVoice: forceVoice,
                    equipmentOverride: equipmentOverride,
                    jointsOverride: jointsOverride
                )
            )
        } else {
            activeLiveAutoAdvance = autoAdvance
            activeLiveForceVoice = forceVoice
            activeLiveEquipmentOverride = equipmentOverride
            activeLiveJointsOverride = jointsOverride
            activeLivePlan = plan
        }
    }

    func launchLiveSession(format: RaceFormat? = nil, fromSheet: Bool = false) {
        if let format, format != selectedFormat {
            selectedFormat = format
            rebuildPlanAndLoad()
        }
        presentLivePlan(adaptedActivePlan, autoAdvance: false, fromSheet: fromSheet)
    }

    func launchRunWalkSession(_ preset: GuidedRunWalkPreset, fromSheet: Bool = false) {
        let plan = StarterOnRampEngine.buildRunWalkPlan(preset: preset, profile: profile)
        presentLivePlan(plan, autoAdvance: true, fromSheet: fromSheet)
    }

    func launchHabitSaverWorkout(_ workout: HabitSaverWorkout, fromSheet: Bool = false) {
        let plan = StarterOnRampEngine.buildHabitSaverPlan(workout, profile: profile)
        presentLivePlan(plan, autoAdvance: true, fromSheet: fromSheet)
    }

    func launchPrescribedWorkout(fromSheet: Bool = false) {
        let rxPlan = WatchWorkoutBuilder.buildPrescribedWorkoutPlan(from: activePrescribedWorkout, profile: profile)
        presentLivePlan(rxPlan, autoAdvance: false, fromSheet: fromSheet)
    }

    func launchDoublesGamePlan(_ gamePlan: DoublesGamePlan, fromSheet: Bool = false) {
        let doublesPlan = DoublesStrategyEngine.buildLivePlan(from: gamePlan, profile: profile)
        presentLivePlan(doublesPlan, autoAdvance: false, fromSheet: fromSheet)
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
        let previousDelta = postWorkoutCheckIns.first(where: { $0.sessionID == sessionID })?.effort.scaleDelta ?? 0.0
        postWorkoutCheckIns.removeAll { $0.sessionID == sessionID }
        postWorkoutCheckIns.insert(entry, at: 0)

        let netDelta = effort.scaleDelta - previousDelta
        profile.adaptiveDifficultyScale = max(0.75, min(1.20, profile.adaptiveDifficultyScale + netDelta))
        let targetSession = sessions.first { $0.id == sessionID }
        let latestRealSessionID = sessions.first(where: { !$0.isDemoData })?.id ?? sessions.first?.id
        let isRecentSession = targetSession.map { abs(Date().timeIntervalSince($0.date)) <= 48 * 3600 } ?? true
        if targetSession == nil || sessionID == latestRealSessionID || isRecentSession {
            profile.activeJointFlags = filteredJoints
        }
        rebuildPlanAndLoad()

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

    func saveCompletedSession(_ session: RaceSession, queuePostDismiss: Bool = false) {
        insertSessionSorted(session)
        recomputeLoadSnapshot()
        persist()
        if queuePostDismiss {
            enqueuePresentation(.completedSession(session))
        } else {
            newlyCompletedSession = session
        }
        Task {
            await healthKit.saveHybridWorkout(session: session)
        }
    }

    func completeLiveSession(_ session: RaceSession) {
        insertSessionSorted(session)
        recomputeLoadSnapshot()
        persist(immediateCloud: true)
        enqueuePresentation(.completedSession(session))
        activeLivePlan = nil
        Task {
            await healthKit.saveHybridWorkout(session: session)
        }
    }

    func syncPlanToWatches(silent: Bool = false) {
        let syncPlan = adaptedActivePlan
        let label = syncPlan.format.shortLabel(useMetric: profile.useMetricUnits)
        let z5 = watchZ5ThresholdBPM
        let appleSent = watchConnectivity.pushPlan(
            syncPlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            mode: "race",
            label: label,
            z5Bpm: z5
        )
        garminBridge.sendPlanWirelessly(
            for: syncPlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            mode: "race",
            label: label,
            z5Bpm: z5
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

    func pushCustomPlanToWatches(_ customPlan: RacePlan, mode: String, label: String, fromSheet: Bool = false) {
        guard storeKit.effectiveProAccess else {
            if fromSheet {
                enqueuePresentation(.paywall)
            } else {
                showingPaywall = true
            }
            return
        }
        let z5 = watchZ5ThresholdBPM
        let appleSent = watchConnectivity.pushPlan(
            customPlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            mode: mode,
            label: label,
            z5Bpm: z5
        )
        garminBridge.sendPlanWirelessly(
            for: customPlan,
            useMetric: profile.useMetricUnits,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: watchCoachEnabled,
            mode: mode,
            label: label,
            z5Bpm: z5
        )
        if appleSent || garminBridge.pairedDeviceName != nil {
            showToast("Pushed \(label) (\(customPlan.segments.count) stages) to Watch")
        } else {
            showToast("Prepared \(label) packet (\(garminBridge.lastSyncPacketSizeBytes) B) · Watch queued")
        }
    }

    func pushPrescribedWorkoutToWatches(fromSheet: Bool = false) {
        let rxPlan = WatchWorkoutBuilder.buildPrescribedWorkoutPlan(from: activePrescribedWorkout, profile: profile)
        let label = acceptedAdaptiveSwapToday ? "ADAPT Z2" : "TODAY RX"
        pushCustomPlanToWatches(rxPlan, mode: "workout", label: label, fromSheet: fromSheet)
    }

    func pushCoachSessionToWatches(_ item: CoachSessionItem, fromSheet: Bool = false) {
        let wkPlan = item.id.hasPrefix("onramp-")
            ? StarterOnRampEngine.buildPlan(for: item, profile: profile)
            : WatchWorkoutBuilder.buildStructuredWorkoutPlan(from: item, profile: profile)
        pushCustomPlanToWatches(wkPlan, mode: "workout", label: item.focusTag, fromSheet: fromSheet)
    }

    func pushGhostPRToWatches(session: RaceSession, fromSheet: Bool = false) {
        let ghostPlan = WatchWorkoutBuilder.buildGhostPRPlan(from: session, useMetricUnits: profile.useMetricUnits)
        pushCustomPlanToWatches(ghostPlan, mode: "ghost", label: "GHOST PR", fromSheet: fromSheet)
    }

    func launchGhostPRSession(session: RaceSession, fromSheet: Bool = false) {
        guard storeKit.effectiveProAccess else {
            if fromSheet {
                enqueuePresentation(.paywall)
            } else {
                showingPaywall = true
            }
            return
        }
        let ghostPlan = WatchWorkoutBuilder.buildGhostPRPlan(from: session, useMetricUnits: profile.useMetricUnits)
        presentLivePlan(ghostPlan, autoAdvance: false, fromSheet: fromSheet)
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
        deletedSessionIDs.formUnion(incoming.deletedSessionIDs)
        var existingByID = Dictionary(
            sessions.filter { !deletedSessionIDs.contains($0.id) }.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        for item in incoming.sessions where !deletedSessionIDs.contains(item.id) {
            if let existing = existingByID[item.id] {
                if incoming.updatedAt > stateUpdatedAt {
                    var merged = existing
                    if let notes = item.notes, !notes.isEmpty { merged.notes = notes }
                    if let rpe = item.rpe { merged.rpe = rpe }
                    existingByID[item.id] = merged
                }
            } else {
                existingByID[item.id] = item
            }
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
        var bodyByID = Dictionary(bodyMetricHistory.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for entry in incoming.bodyMetricHistory where bodyByID[entry.id] == nil {
            bodyByID[entry.id] = entry
        }
        bodyMetricHistory = Array(bodyByID.values).sorted { $0.date > $1.date }
        var resilienceByID = Dictionary(structuralResilienceHistory.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for entry in incoming.structuralResilienceHistory where resilienceByID[entry.id] == nil {
            resilienceByID[entry.id] = entry
        }
        structuralResilienceHistory = Array(resilienceByID.values).sorted { $0.date > $1.date }
        var checkInByID = Dictionary(
            postWorkoutCheckIns.filter { !deletedSessionIDs.contains($0.sessionID) }.map { ($0.sessionID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        for item in incoming.postWorkoutCheckIns where !deletedSessionIDs.contains(item.sessionID) && checkInByID[item.sessionID] == nil {
            checkInByID[item.sessionID] = item
        }
        postWorkoutCheckIns = Array(checkInByID.values).sorted { $0.date > $1.date }
        let existingRestSet = Set(restPassDates.map { Calendar.current.startOfDay(for: $0) })
        for dt in incoming.restPassDates where !existingRestSet.contains(Calendar.current.startOfDay(for: dt)) {
            restPassDates.append(dt)
        }
        restPassDates.sort(by: >)
        if preferImportedSettings || !hasCompletedOnboarding || incoming.updatedAt > stateUpdatedAt {
            profile = incoming.profile
            selectedFormat = incoming.selectedFormat
            customOverrides = incoming.customOverrides
            roxAlertSeconds = incoming.roxAlertSeconds
            watchCoachEnabled = incoming.watchCoachEnabled
            autoSyncWatches = incoming.autoSyncWatches
            weeklyWorkoutTarget = incoming.weeklyWorkoutTarget
            trainingReminderEnabled = incoming.trainingReminderEnabled
            trainingReminderHour = incoming.trainingReminderHour
            guidedModeEnabled = incoming.guidedModeEnabled
            dismissedStarterCard = incoming.dismissedStarterCard
            voiceCoachEnabledDefault = incoming.voiceCoachEnabledDefault
            coachVoiceStyle = incoming.coachVoiceStyle
            coachVoiceTimbre = incoming.coachVoiceTimbre
            selectedVoiceIdentifier = incoming.selectedVoiceIdentifier
            cadenceMetronomeEnabled = incoming.cadenceMetronomeEnabled
            compromised300mCuesEnabled = incoming.compromised300mCuesEnabled
            neuralVoiceBackend = incoming.neuralVoiceBackend
            selectedNeuralPersonaID = incoming.selectedNeuralPersonaID
            doublesPartnerAName = incoming.doublesPartnerAName
            doublesPartnerBName = incoming.doublesPartnerBName
            hasClearedDemoData = incoming.hasClearedDemoData
            hasCompletedOnboarding = incoming.hasCompletedOnboarding
            showingOnboarding = !incoming.hasCompletedOnboarding
            stateUpdatedAt = max(stateUpdatedAt, incoming.updatedAt)
        }
        rebuildPlanAndLoad()
    }

    private func makePersistedSnapshot(updatedAt: Date) -> PersistedState {
        PersistedState(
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
            doublesPartnerBName: doublesPartnerBName,
            updatedAt: updatedAt,
            deletedSessionIDs: deletedSessionIDs,
            hasClearedDemoData: hasClearedDemoData,
            voiceCoachEnabledDefault: voiceCoachEnabledDefault,
            coachVoiceStyle: coachVoiceStyle,
            coachVoiceTimbre: coachVoiceTimbre,
            selectedVoiceIdentifier: selectedVoiceIdentifier,
            cadenceMetronomeEnabled: cadenceMetronomeEnabled,
            compromised300mCuesEnabled: compromised300mCuesEnabled,
            structuralResilienceHistory: structuralResilienceHistory,
            neuralVoiceBackend: neuralVoiceBackend,
            selectedNeuralPersonaID: selectedNeuralPersonaID
        )
    }

    func exportAllDataJSON() -> URL? {
        let backup = makePersistedSnapshot(updatedAt: stateUpdatedAt)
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
        guard canLogAdditionalSession else {
            showingPaywall = true
            return
        }
        do {
            let session = try garminBridge.importFITFile(at: url, division: profile.division, referencePlan: adaptedActivePlan)
            insertSessionSorted(session)
            recomputeLoadSnapshot()
            persist()
            newlyCompletedSession = session
            showToast("Imported \(session.segments.count) splits from .FIT")
        } catch {
            showToast("FIT import failed: \(error.localizedDescription)")
        }
    }

    func clearDemoData() {
        hasClearedDemoData = true
        sessions.removeAll { $0.isDemoData }
        recomputeLoadSnapshot()
        persist()
        showToast("Demo sessions cleared")
    }

    func restoreDemoData() {
        hasClearedDemoData = false
        let sample = DemoDataFactory.sampleSessions()
        for item in sample {
            deletedSessionIDs.remove(item.id)
        }
        let existingNonDemo = sessions.filter { !$0.isDemoData }
        sessions = (existingNonDemo + sample).sorted { $0.date > $1.date }
        recomputeLoadSnapshot()
        persist()
        showToast("Sample race sessions restored")
    }

    func deleteSession(id: UUID) {
        deletedSessionIDs.insert(id)
        sessions.removeAll { $0.id == id }
        postWorkoutCheckIns.removeAll { $0.sessionID == id }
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
        recomputeLoadSnapshot()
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
        let scaleFactor: Double = switch session.format {
        case .fullRace: 1.0
        case .doubles: 0.91
        case .halfSim: 0.50
        case .compromisedIntervals: 0.43
        }
        profile.goalFinishSeconds = max(2700, ((calibratedGoal / scaleFactor) / 30.0).rounded() * 30.0)
        customOverrides.removeAll()
        rebuildPlanAndLoad()
        showToast("Plan calibrated to \(SplitlineFormatters.formatClock(calibratedGoal, alwaysIncludeHours: calibratedGoal >= 3600)) (-2%)")
    }

    func launchStationDrill(
        station: HybridStation,
        equipmentOverride: GymEquipmentProfile? = nil,
        jointFlagsOverride: [JointCheckArea]? = nil,
        includeCompromisedRun: Bool,
        fromSheet: Bool = false
    ) {
        let effectiveEquipment = equipmentOverride ?? profile.equipmentProfile
        let effectiveJoints = jointFlagsOverride ?? profile.activeJointFlags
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
                    title: profile.useMetricUnits ? "Compromised 1 km" : "Compromised 0.62 mi",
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
        let adaptedDrill = EquipmentSwapEngine.adaptPlan(
            drillPlan,
            equipment: effectiveEquipment,
            activeJoints: effectiveJoints,
            useMetric: profile.useMetricUnits
        )
        presentLivePlan(
            adaptedDrill,
            autoAdvance: false,
            equipmentOverride: effectiveEquipment,
            jointsOverride: effectiveJoints,
            fromSheet: fromSheet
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
            recentHealthStrengthMinutes7d: healthKit.recentStrengthMinutes7d,
            recentHealthRunMinutesWeekToDate: healthKit.recentRunMinutesWeekToDate,
            recentHealthStrengthMinutesWeekToDate: healthKit.recentStrengthMinutesWeekToDate,
            recentHealthRunMinutes28d: healthKit.recentRunMinutes28d,
            recentHealthStrengthMinutes28d: healthKit.recentStrengthMinutes28d
        )
    }

    var cardioAgeReport: CardioAgeReport {
        LongevityEngine.evaluateCardioAge(
            profile: profile,
            latestHealthKitVO2: healthKit.latestVO2Max,
            latestHealthKitRHR: healthKit.latestRHR
        )
    }

    var structuralResilienceReport: StructuralResilienceReport {
        LongevityEngine.evaluateStructuralResilience(
            profile: profile,
            entries: structuralResilienceHistory,
            sessions: sessions,
            healthspan: healthspanSnapshot
        )
    }

    func recordStructuralResilience(_ entry: StructuralResilienceEntry) {
        structuralResilienceHistory.insert(entry, at: 0)
        structuralResilienceHistory.sort { $0.date > $1.date }
        persist()
        showToast("Saved grip & structural resilience benchmark")
    }

    func speakCoachingCue(_ text: String) {
        let langCode = appLanguage.speechLanguageCode
        voiceCoach.speak(
            text,
            languageCode: langCode,
            style: coachVoiceStyle,
            timbre: coachVoiceTimbre,
            preferredVoiceID: selectedVoiceIdentifier,
            persona: activeNeuralPersona,
            backendPreference: neuralVoiceBackend,
            playEarcon: true
        )
    }

    func speakVariationWalkthrough(_ swap: StationEquipmentSwap) {
        let line = AudioCoachScriptBuilder.variationWalkthroughPhrase(
            swap: swap,
            languageCode: appLanguage.speechLanguageCode
        )
        speakCoachingCue(line)
    }

    func stopCoachingCue() {
        voiceCoach.stopSpeaking()
    }

    func previewCoachVoice(style: CoachVoiceStyle? = nil) {
        let activeStyle = style ?? coachVoiceStyle
        let langCode = appLanguage.speechLanguageCode
        let line = AudioCoachScriptBuilder.previewPhrase(style: activeStyle, languageCode: langCode)
        voiceCoach.speak(
            line,
            languageCode: langCode,
            style: activeStyle,
            timbre: coachVoiceTimbre,
            preferredVoiceID: selectedVoiceIdentifier,
            persona: activeNeuralPersona,
            backendPreference: neuralVoiceBackend,
            playEarcon: true
        )
    }

    func previewNeuralPersona(_ persona: NeuralVoicePersona, style: CoachVoiceStyle? = nil) {
        let activeStyle = style ?? persona.recommendedStyle
        let langCode = appLanguage.speechLanguageCode
        let line = AudioCoachScriptBuilder.previewPhrase(style: activeStyle, languageCode: langCode)
        voiceCoach.speak(
            line,
            languageCode: langCode,
            style: activeStyle,
            timbre: persona.timbreHint,
            preferredVoiceID: selectedVoiceIdentifier,
            persona: persona,
            backendPreference: neuralVoiceBackend,
            playEarcon: true
        )
    }

    func launchEyesUpAudioSession(fromSheet: Bool = false) {
        let rxPlan = WatchWorkoutBuilder.buildPrescribedWorkoutPlan(from: activePrescribedWorkout, profile: profile)
        presentLivePlan(rxPlan, autoAdvance: false, forceVoice: true, fromSheet: fromSheet)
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

    func launchCoachSession(_ item: CoachSessionItem, fromSheet: Bool = false) {
        if item.id.hasPrefix("onramp-") {
            let starterPlan = StarterOnRampEngine.buildPlan(for: item, profile: profile)
            presentLivePlan(starterPlan, autoAdvance: true, fromSheet: fromSheet)
            return
        }
        let wkPlan = WatchWorkoutBuilder.buildStructuredWorkoutPlan(from: item, profile: profile)
        presentLivePlan(wkPlan, autoAdvance: false, fromSheet: fromSheet)
    }

    func openCoach(sectionIndex: Int) {
        coachSelectedSectionIndex = max(0, min(2, sectionIndex))
        selectedTab = .coach
    }

    func setExperienceLevel(_ level: AthleteExperienceLevel) {
        profile.experienceLevel = level
        guidedModeEnabled = level.isBeginnerTier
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
        reminderTask?.cancel()
        let clampedHour = max(5, min(21, hour))
        trainingReminderHour = clampedHour
        if !enabled {
            trainingReminderEnabled = false
            reminderManager.cancelReminders()
            persist()
            showToast("Training reminders turned off")
            return
        }

        let targetDays = weeklyWorkoutTarget
        let mode = profile.trainingMode
        let raceName = profile.targetRaceName
        reminderTask = Task {
            let active = await reminderManager.configureReminders(
                enabled: true,
                hour: clampedHour,
                raceName: raceName,
                weeklyTarget: targetDays,
                trainingMode: mode
            )
            guard !Task.isCancelled else { return }
            self.trainingReminderEnabled = active
            self.persist()
            if active {
                self.showToast("\(targetDays)×/wk reminders scheduled at \(clampedHour):00")
            } else {
                self.showToast("Enable Notifications in iOS Settings for training reminders")
            }
        }
    }

    func showToast(_ message: String) {
        toastTask?.cancel()
        toastBanner = message
        toastTask = Task {
            try? await Task.sleep(for: .seconds(3.2))
            guard !Task.isCancelled else { return }
            if self.toastBanner == message {
                self.toastBanner = nil
            }
        }
    }

    private func ingestWatchCompletedPayload(_ payload: WatchCompletedSessionPayload) {
        let session = WatchSyncCodec.toRaceSession(payload, referencePlan: adaptedActivePlan)
        guard !sessions.contains(where: { $0.id == session.id }) && !deletedSessionIDs.contains(session.id) else { return }
        insertSessionSorted(session)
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

    func persist(immediateCloud: Bool = false) {
        let now = Date()
        stateUpdatedAt = now
        let snapshot = makePersistedSnapshot(updatedAt: now)
        PersistenceStore.save(snapshot)
        if immediateCloud {
            cloudSync.pushStateImmediately(snapshot)
        } else {
            cloudSync.pushState(snapshot)
        }
        publishWidgetSnapshot()
    }

    func flushCloudSyncIfNeeded() {
        let snapshot = makePersistedSnapshot(updatedAt: stateUpdatedAt)
        PersistenceStore.save(snapshot)
        cloudSync.pushStateImmediately(snapshot)
    }

    private func publishWidgetSnapshot() {
        WidgetSnapshotStore.save(
            WidgetSnapshot(
                raceName: profile.targetRaceName,
                daysToRace: profile.daysToRace,
                targetRaceDate: profile.targetRaceDate,
                divisionCode: profile.division.shortCode,
                goalSeconds: profile.goalFinishSeconds,
                runLoad7d: loadSnapshot.runLoad7d,
                strengthLoad7d: loadSnapshot.strengthLoad7d,
                readinessScore: loadSnapshot.readinessScore
            )
        )
    }
}
