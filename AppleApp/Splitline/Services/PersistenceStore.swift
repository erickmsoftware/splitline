import Foundation
import SplitlineCore
#if canImport(WidgetKit)
import WidgetKit
#endif

struct PersistedState: Codable, Sendable {
    var profile: AthleteProfile
    var sessions: [RaceSession]
    var customOverrides: [String: TimeInterval]
    var selectedFormat: RaceFormat
    var hasCompletedOnboarding: Bool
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
    var updatedAt: Date
    var deletedSessionIDs: Set<UUID>
    var hasClearedDemoData: Bool
    var voiceCoachEnabledDefault: Bool
    var coachVoiceStyle: CoachVoiceStyle
    var coachVoiceTimbre: CoachVoiceTimbre
    var selectedVoiceIdentifier: String?
    var cadenceMetronomeEnabled: Bool
    var compromised300mCuesEnabled: Bool
    var structuralResilienceHistory: [StructuralResilienceEntry]
    var neuralVoiceBackend: NeuralVoiceBackendPreference
    var selectedNeuralPersonaID: String

    init(
        profile: AthleteProfile,
        sessions: [RaceSession],
        customOverrides: [String: TimeInterval],
        selectedFormat: RaceFormat,
        hasCompletedOnboarding: Bool = false,
        checklistCompletedIDs: Set<String> = [],
        manualStationPRs: [Int: TimeInterval] = [:],
        completedLessonIDs: Set<String> = [],
        completedPlanWorkoutIDs: Set<String> = [],
        completedQuizIDs: Set<String> = [],
        weeklyWorkoutTarget: Int = 4,
        trainingReminderEnabled: Bool = false,
        trainingReminderHour: Int = 7,
        guidedModeEnabled: Bool = true,
        dismissedStarterCard: Bool = false,
        roxAlertSeconds: Int = 25,
        watchCoachEnabled: Bool = true,
        autoSyncWatches: Bool = true,
        bodyMetricHistory: [BodyMetricEntry] = [],
        postWorkoutCheckIns: [PostWorkoutCheckIn] = [],
        restPassDates: [Date] = [],
        doublesPartnerAName: String = "You",
        doublesPartnerBName: String = "Partner",
        updatedAt: Date = Date(),
        deletedSessionIDs: Set<UUID> = [],
        hasClearedDemoData: Bool = false,
        voiceCoachEnabledDefault: Bool = true,
        coachVoiceStyle: CoachVoiceStyle = .calmStrategist,
        coachVoiceTimbre: CoachVoiceTimbre = .auto,
        selectedVoiceIdentifier: String? = nil,
        cadenceMetronomeEnabled: Bool = false,
        compromised300mCuesEnabled: Bool = true,
        structuralResilienceHistory: [StructuralResilienceEntry] = [],
        neuralVoiceBackend: NeuralVoiceBackendPreference = .autoRecommended,
        selectedNeuralPersonaID: String = NeuralVoicePersona.defaultPersona.id
    ) {
        self.profile = profile
        self.sessions = sessions
        self.customOverrides = customOverrides
        self.selectedFormat = selectedFormat
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.checklistCompletedIDs = checklistCompletedIDs
        self.manualStationPRs = manualStationPRs
        self.completedLessonIDs = completedLessonIDs
        self.completedPlanWorkoutIDs = completedPlanWorkoutIDs
        self.completedQuizIDs = completedQuizIDs
        self.weeklyWorkoutTarget = weeklyWorkoutTarget
        self.trainingReminderEnabled = trainingReminderEnabled
        self.trainingReminderHour = trainingReminderHour
        self.guidedModeEnabled = guidedModeEnabled
        self.dismissedStarterCard = dismissedStarterCard
        self.roxAlertSeconds = roxAlertSeconds
        self.watchCoachEnabled = watchCoachEnabled
        self.autoSyncWatches = autoSyncWatches
        self.bodyMetricHistory = bodyMetricHistory
        self.postWorkoutCheckIns = postWorkoutCheckIns
        self.restPassDates = restPassDates
        self.doublesPartnerAName = doublesPartnerAName
        self.doublesPartnerBName = doublesPartnerBName
        self.updatedAt = updatedAt
        self.deletedSessionIDs = deletedSessionIDs
        self.hasClearedDemoData = hasClearedDemoData
        self.voiceCoachEnabledDefault = voiceCoachEnabledDefault
        self.coachVoiceStyle = coachVoiceStyle
        self.coachVoiceTimbre = coachVoiceTimbre
        self.selectedVoiceIdentifier = selectedVoiceIdentifier
        self.cadenceMetronomeEnabled = cadenceMetronomeEnabled
        self.compromised300mCuesEnabled = compromised300mCuesEnabled
        self.structuralResilienceHistory = structuralResilienceHistory
        self.neuralVoiceBackend = neuralVoiceBackend
        self.selectedNeuralPersonaID = selectedNeuralPersonaID
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        profile = try container.decode(AthleteProfile.self, forKey: .profile)
        sessions = try container.decode([RaceSession].self, forKey: .sessions)
        customOverrides = try container.decode([String: TimeInterval].self, forKey: .customOverrides)
        selectedFormat = try container.decode(RaceFormat.self, forKey: .selectedFormat)
        hasCompletedOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? true
        checklistCompletedIDs = try container.decodeIfPresent(Set<String>.self, forKey: .checklistCompletedIDs) ?? []
        manualStationPRs = try container.decodeIfPresent([Int: TimeInterval].self, forKey: .manualStationPRs) ?? [:]
        completedLessonIDs = try container.decodeIfPresent(Set<String>.self, forKey: .completedLessonIDs) ?? []
        completedPlanWorkoutIDs = try container.decodeIfPresent(Set<String>.self, forKey: .completedPlanWorkoutIDs) ?? []
        completedQuizIDs = try container.decodeIfPresent(Set<String>.self, forKey: .completedQuizIDs) ?? []
        weeklyWorkoutTarget = try container.decodeIfPresent(Int.self, forKey: .weeklyWorkoutTarget) ?? 4
        trainingReminderEnabled = try container.decodeIfPresent(Bool.self, forKey: .trainingReminderEnabled) ?? false
        trainingReminderHour = try container.decodeIfPresent(Int.self, forKey: .trainingReminderHour) ?? 7
        guidedModeEnabled = try container.decodeIfPresent(Bool.self, forKey: .guidedModeEnabled) ?? true
        dismissedStarterCard = try container.decodeIfPresent(Bool.self, forKey: .dismissedStarterCard) ?? false
        roxAlertSeconds = try container.decodeIfPresent(Int.self, forKey: .roxAlertSeconds) ?? 25
        watchCoachEnabled = try container.decodeIfPresent(Bool.self, forKey: .watchCoachEnabled) ?? true
        autoSyncWatches = try container.decodeIfPresent(Bool.self, forKey: .autoSyncWatches) ?? true
        bodyMetricHistory = try container.decodeIfPresent([BodyMetricEntry].self, forKey: .bodyMetricHistory) ?? []
        postWorkoutCheckIns = try container.decodeIfPresent([PostWorkoutCheckIn].self, forKey: .postWorkoutCheckIns) ?? []
        restPassDates = try container.decodeIfPresent([Date].self, forKey: .restPassDates) ?? []
        doublesPartnerAName = try container.decodeIfPresent(String.self, forKey: .doublesPartnerAName) ?? "You"
        doublesPartnerBName = try container.decodeIfPresent(String.self, forKey: .doublesPartnerBName) ?? "Partner"
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date.distantPast
        deletedSessionIDs = try container.decodeIfPresent(Set<UUID>.self, forKey: .deletedSessionIDs) ?? []
        hasClearedDemoData = try container.decodeIfPresent(Bool.self, forKey: .hasClearedDemoData) ?? false
        voiceCoachEnabledDefault = try container.decodeIfPresent(Bool.self, forKey: .voiceCoachEnabledDefault) ?? true
        coachVoiceStyle = try container.decodeIfPresent(CoachVoiceStyle.self, forKey: .coachVoiceStyle) ?? .calmStrategist
        coachVoiceTimbre = try container.decodeIfPresent(CoachVoiceTimbre.self, forKey: .coachVoiceTimbre) ?? .auto
        selectedVoiceIdentifier = try container.decodeIfPresent(String.self, forKey: .selectedVoiceIdentifier)
        cadenceMetronomeEnabled = try container.decodeIfPresent(Bool.self, forKey: .cadenceMetronomeEnabled) ?? false
        compromised300mCuesEnabled = try container.decodeIfPresent(Bool.self, forKey: .compromised300mCuesEnabled) ?? true
        structuralResilienceHistory = try container.decodeIfPresent([StructuralResilienceEntry].self, forKey: .structuralResilienceHistory) ?? []
        neuralVoiceBackend = try container.decodeIfPresent(NeuralVoiceBackendPreference.self, forKey: .neuralVoiceBackend) ?? .autoRecommended
        selectedNeuralPersonaID = try container.decodeIfPresent(String.self, forKey: .selectedNeuralPersonaID) ?? NeuralVoicePersona.defaultPersona.id
    }
}

enum WidgetSnapshotStore {
    static let appGroupID = "group.com.splitline.app"
    static let snapshotKey = "splitline_widget_snapshot_v1"

    static func save(_ snapshot: WidgetSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults(suiteName: appGroupID)?.set(data, forKey: snapshotKey)
        UserDefaults.standard.set(data, forKey: snapshotKey)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}

enum PersistenceStore {
    private static var fileURL: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = support.appendingPathComponent("Splitline", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("splitline_state.json")
    }

    static func load() -> PersistedState? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        do {
            return try JSONDecoder().decode(PersistedState.self, from: data)
        } catch {
            let timestamp = Int(Date().timeIntervalSince1970)
            let quarantineURL = fileURL
                .deletingLastPathComponent()
                .appendingPathComponent("splitline_state_corrupt_\(timestamp).json")
            try? FileManager.default.copyItem(at: fileURL, to: quarantineURL)
            return nil
        }
    }

    static func save(_ state: PersistedState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}
