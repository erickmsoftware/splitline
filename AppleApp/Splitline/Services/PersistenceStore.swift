import Foundation
import SplitlineCore

struct PersistedState: Codable, Sendable {
    var profile: AthleteProfile
    var sessions: [RaceSession]
    var customOverrides: [String: TimeInterval]
    var selectedFormat: RaceFormat
    var hasCompletedOnboarding: Bool
    var checklistCompletedIDs: Set<String>
    var manualStationPRs: [Int: TimeInterval]

    init(
        profile: AthleteProfile,
        sessions: [RaceSession],
        customOverrides: [String: TimeInterval],
        selectedFormat: RaceFormat,
        hasCompletedOnboarding: Bool = false,
        checklistCompletedIDs: Set<String> = [],
        manualStationPRs: [Int: TimeInterval] = [:]
    ) {
        self.profile = profile
        self.sessions = sessions
        self.customOverrides = customOverrides
        self.selectedFormat = selectedFormat
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.checklistCompletedIDs = checklistCompletedIDs
        self.manualStationPRs = manualStationPRs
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
    }
}

enum WidgetSnapshotStore {
    static let appGroupID = "group.com.splitline.app"
    static let snapshotKey = "splitline_widget_snapshot_v1"

    static func save(_ snapshot: WidgetSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults(suiteName: appGroupID)?.set(data, forKey: snapshotKey)
        UserDefaults.standard.set(data, forKey: snapshotKey)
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
        return try? JSONDecoder().decode(PersistedState.self, from: data)
    }

    static func save(_ state: PersistedState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}
