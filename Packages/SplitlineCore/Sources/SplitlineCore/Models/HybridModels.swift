import Foundation

// MARK: - Divisions & Official Station Specs

public enum RaceDivision: String, Codable, CaseIterable, Identifiable, Sendable {
    case openMen
    case openWomen
    case proMen
    case proWomen
    case doublesMen
    case doublesWomen
    case doublesMixed
    case relay

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .openMen: "Open Men"
        case .openWomen: "Open Women"
        case .proMen: "Pro Men"
        case .proWomen: "Pro Women"
        case .doublesMen: "Doubles Men"
        case .doublesWomen: "Doubles Women"
        case .doublesMixed: "Doubles Mixed"
        case .relay: "Team Relay"
        }
    }

    public var shortCode: String {
        switch self {
        case .openMen: "OPEN M"
        case .openWomen: "OPEN W"
        case .proMen: "PRO M"
        case .proWomen: "PRO W"
        case .doublesMen: "DBL M"
        case .doublesWomen: "DBL W"
        case .doublesMixed: "DBL MX"
        case .relay: "RELAY"
        }
    }

    public var stationDifficultyFactor: Double {
        switch self {
        case .openMen, .doublesMen, .doublesMixed: 1.00
        case .openWomen, .doublesWomen: 0.96
        case .proMen: 1.24
        case .proWomen: 1.15
        case .relay: 0.88
        }
    }

    public func stationSpec(for station: HybridStation, useMetric: Bool = true) -> String {
        switch station {
        case .skiErg:
            return "1,000 m"
        case .sledPush:
            let kg: Int = switch self {
            case .openMen, .doublesMen, .doublesMixed, .proWomen, .relay: 152
            case .openWomen, .doublesWomen: 102
            case .proMen: 202
            }
            return useMetric ? "50 m · \(kg) kg" : "50 m · \(Int((Double(kg) * 2.20462).rounded())) lb"
        case .sledPull:
            let kg: Int = switch self {
            case .openMen, .doublesMen, .doublesMixed, .proWomen, .relay: 103
            case .openWomen, .doublesWomen: 78
            case .proMen: 153
            }
            return useMetric ? "50 m · \(kg) kg" : "50 m · \(Int((Double(kg) * 2.20462).rounded())) lb"
        case .burpeeBroadJump:
            return useMetric ? "80 m" : "88 yd"
        case .row:
            return "1,000 m"
        case .farmersCarry:
            let kg: Int = switch self {
            case .openMen, .doublesMen, .doublesMixed, .proWomen, .relay: 24
            case .openWomen, .doublesWomen: 16
            case .proMen: 32
            }
            return useMetric ? "200 m · 2×\(kg) kg" : "220 yd · 2×\(Int((Double(kg) * 2.20462).rounded())) lb"
        case .sandbagLunges:
            let kg: Int = switch self {
            case .openMen, .doublesMen, .doublesMixed, .proWomen, .relay: 20
            case .openWomen, .doublesWomen: 10
            case .proMen: 30
            }
            return useMetric ? "100 m · \(kg) kg" : "110 yd · \(Int((Double(kg) * 2.20462).rounded())) lb"
        case .wallBalls:
            let reps: Int
            let kg: Int
            switch self {
            case .openMen, .doublesMen, .doublesMixed, .relay:
                reps = 100; kg = 6
            case .openWomen, .doublesWomen:
                reps = 75; kg = 4
            case .proMen:
                reps = 100; kg = 9
            case .proWomen:
                reps = 100; kg = 6
            }
            return useMetric ? "\(reps) reps · \(kg) kg" : "\(reps) reps · \(Int(round(Double(kg) * 2.20462))) lb"
        }
    }
}

// MARK: - Stations & Formats

public enum HybridStation: Int, Codable, CaseIterable, Identifiable, Sendable {
    case skiErg = 1
    case sledPush = 2
    case sledPull = 3
    case burpeeBroadJump = 4
    case row = 5
    case farmersCarry = 6
    case sandbagLunges = 7
    case wallBalls = 8

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .skiErg: "SkiErg"
        case .sledPush: "Sled Push"
        case .sledPull: "Sled Pull"
        case .burpeeBroadJump: "Burpee Broad Jump"
        case .row: "Row"
        case .farmersCarry: "Farmers Carry"
        case .sandbagLunges: "Sandbag Lunges"
        case .wallBalls: "Wall Balls"
        }
    }

    public var shortName: String {
        switch self {
        case .skiErg: "SkiErg"
        case .sledPush: "Sled Push"
        case .sledPull: "Sled Pull"
        case .burpeeBroadJump: "Burpee BJ"
        case .row: "Row"
        case .farmersCarry: "Farmers"
        case .sandbagLunges: "Lunges"
        case .wallBalls: "Wall Balls"
        }
    }

    public var compactCode: String {
        switch self {
        case .skiErg: "SK"
        case .sledPush: "SP"
        case .sledPull: "SL"
        case .burpeeBroadJump: "BJ"
        case .row: "RW"
        case .farmersCarry: "FC"
        case .sandbagLunges: "SB"
        case .wallBalls: "WB"
        }
    }

    /// Physiological fatigue factor imposed on the NEXT 1 km run leg.
    public var compromisedRunPenaltyWeight: Double {
        switch self {
        case .skiErg: 0.45
        case .sledPush: 1.55
        case .sledPull: 1.15
        case .burpeeBroadJump: 1.70
        case .row: 0.70
        case .farmersCarry: 1.05
        case .sandbagLunges: 1.85
        case .wallBalls: 0.0
        }
    }

    public var baselineShareWeight: Double {
        switch self {
        case .skiErg: 1.00
        case .sledPush: 0.72
        case .sledPull: 0.92
        case .burpeeBroadJump: 1.12
        case .row: 1.02
        case .farmersCarry: 0.62
        case .sandbagLunges: 1.14
        case .wallBalls: 1.24
        }
    }
}

public enum RaceFormat: String, Codable, CaseIterable, Identifiable, Sendable {
    case fullRace
    case halfSim
    case compromisedIntervals
    case doubles

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .fullRace: "Full Race"
        case .halfSim: "Half Race Sim"
        case .compromisedIntervals: "Station + Run 4×1"
        case .doubles: "Doubles Sim"
        }
    }

    public var shortLabel: String {
        shortLabel(useMetric: true)
    }

    public func shortLabel(useMetric: Bool) -> String {
        switch self {
        case .fullRace: "FULL"
        case .halfSim: "HALF"
        case .compromisedIntervals: useMetric ? "4×1KM" : "4×0.6MI"
        case .doubles: "DOUBLES"
        }
    }

    public var defaultGoalSeconds: TimeInterval {
        switch self {
        case .fullRace: 4500 // 1:15:00
        case .halfSim: 2220 // 37:00
        case .compromisedIntervals: 1920 // 32:00
        case .doubles: 4080 // 1:08:00
        }
    }
}

public enum AthleteArchetype: String, Codable, CaseIterable, Identifiable, Sendable {
    case strongRunner
    case balancedHybrid
    case strengthHeavy

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .strongRunner: "Runner"
        case .balancedHybrid: "Balanced"
        case .strengthHeavy: "Strength"
        }
    }

    /// Share of non-Roxzone time spent running vs stations.
    public var runShareOfActiveTime: Double {
        switch self {
        case .strongRunner: 0.49
        case .balancedHybrid: 0.53
        case .strengthHeavy: 0.58
        }
    }

    public var roxzoneShareOfGoal: Double {
        switch self {
        case .strongRunner: 0.068
        case .balancedHybrid: 0.074
        case .strengthHeavy: 0.080
        }
    }
}

// MARK: - Segments & Plans

public enum SegmentKind: Codable, Hashable, Sendable {
    case run(Int)
    case roxzone(Int)
    case station(HybridStation)
    case recovery(Int)

    public var code: String {
        switch self {
        case .run(let n): "R\(n)"
        case .roxzone(let n): "TZ\(n)"
        case .station(let s): s.compactCode
        case .recovery(let n): "RC\(n)"
        }
    }

    public var isRun: Bool {
        if case .run = self { return true }
        return false
    }

    public var isRoxzone: Bool {
        if case .roxzone = self { return true }
        return false
    }

    public var isStation: Bool {
        if case .station = self { return true }
        return false
    }

    public var isRecovery: Bool {
        if case .recovery = self { return true }
        return false
    }

    public var runNumber: Int? {
        if case .run(let n) = self { return n }
        return nil
    }

    public var stationValue: HybridStation? {
        if case .station(let s) = self { return s }
        return nil
    }
}

public enum SessionCategory: String, Codable, Hashable, Sendable {
    case officialRaceSim
    case trainingBrick
    case starterOnRamp
    case runWalk
    case habitSaver
    case adaptedGym
    case doublesRace

    public static func defaultCategory(for format: RaceFormat) -> SessionCategory {
        switch format {
        case .fullRace, .halfSim: .officialRaceSim
        case .compromisedIntervals: .trainingBrick
        case .doubles: .doublesRace
        }
    }
}

public struct RaceSegmentPlan: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let order: Int
    public let kind: SegmentKind
    public let title: String
    public let specLabel: String
    public let distanceMeters: Int
    public var targetDuration: TimeInterval
    public let baselinePaceSecPerKm: Double?
    public let compromisedPenaltySecPerKm: Double?
    public let isCustomOverride: Bool

    public init(
        id: String,
        order: Int,
        kind: SegmentKind,
        title: String,
        specLabel: String,
        distanceMeters: Int,
        targetDuration: TimeInterval,
        baselinePaceSecPerKm: Double? = nil,
        compromisedPenaltySecPerKm: Double? = nil,
        isCustomOverride: Bool = false
    ) {
        self.id = id
        self.order = order
        self.kind = kind
        self.title = title
        self.specLabel = specLabel
        self.distanceMeters = distanceMeters
        self.targetDuration = targetDuration
        self.baselinePaceSecPerKm = baselinePaceSecPerKm
        self.compromisedPenaltySecPerKm = compromisedPenaltySecPerKm
        self.isCustomOverride = isCustomOverride
    }
}

public struct RacePlan: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var division: RaceDivision
    public var format: RaceFormat
    public var archetype: AthleteArchetype
    public var goalSeconds: TimeInterval
    public var segments: [RaceSegmentPlan]
    public var updatedAt: Date
    public var category: SessionCategory

    public init(
        id: UUID = UUID(),
        name: String,
        division: RaceDivision,
        format: RaceFormat,
        archetype: AthleteArchetype,
        goalSeconds: TimeInterval,
        segments: [RaceSegmentPlan],
        updatedAt: Date = Date(),
        category: SessionCategory? = nil
    ) {
        self.id = id
        self.name = name
        self.division = division
        self.format = format
        self.archetype = archetype
        self.goalSeconds = goalSeconds
        self.segments = segments
        self.updatedAt = updatedAt
        self.category = category ?? SessionCategory.defaultCategory(for: format)
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        division = try container.decode(RaceDivision.self, forKey: .division)
        let decodedFormat = try container.decode(RaceFormat.self, forKey: .format)
        format = decodedFormat
        archetype = try container.decode(AthleteArchetype.self, forKey: .archetype)
        goalSeconds = try container.decode(TimeInterval.self, forKey: .goalSeconds)
        segments = try container.decode([RaceSegmentPlan].self, forKey: .segments)
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
        category = try container.decodeIfPresent(SessionCategory.self, forKey: .category)
            ?? SessionCategory.defaultCategory(for: decodedFormat)
    }

    public var totalRunTarget: TimeInterval {
        segments.filter { $0.kind.isRun }.reduce(0) { $0 + $1.targetDuration }
    }

    public var totalStationTarget: TimeInterval {
        segments.filter { $0.kind.isStation }.reduce(0) { $0 + $1.targetDuration }
    }

    public var totalRoxzoneTarget: TimeInterval {
        segments.filter { $0.kind.isRoxzone }.reduce(0) { $0 + $1.targetDuration }
    }

    public var averageRunPaceSecPerKm: Double {
        let runs = segments.filter { $0.kind.isRun && $0.distanceMeters > 0 }
        let distKm = Double(runs.reduce(0) { $0 + $1.distanceMeters }) / 1000.0
        guard distKm > 0 else { return 0 }
        return totalRunTarget / distKm
    }
}

// MARK: - Recorded Sessions & Telemetry

public enum SessionSource: String, Codable, Sendable {
    case appleWatch
    case garminConnectIQ
    case iPhoneLive
    case garminFITImport
    case manual

    public var badgeText: String {
        switch self {
        case .appleWatch: "APPLE WATCH"
        case .garminConnectIQ: "GARMIN CIQ"
        case .iPhoneLive: "IPHONE LIVE"
        case .garminFITImport: "GARMIN .FIT"
        case .manual: "OFFICIAL LOG"
        }
    }
}

public struct RecordedSegment: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let order: Int
    public let kind: SegmentKind
    public let title: String
    public let specLabel: String
    public let distanceMeters: Int
    public let targetDuration: TimeInterval
    public let actualDuration: TimeInterval
    public let averageHeartRate: Int?
    public let maxHeartRate: Int?

    public init(
        id: String,
        order: Int,
        kind: SegmentKind,
        title: String,
        specLabel: String,
        distanceMeters: Int,
        targetDuration: TimeInterval,
        actualDuration: TimeInterval,
        averageHeartRate: Int? = nil,
        maxHeartRate: Int? = nil
    ) {
        self.id = id
        self.order = order
        self.kind = kind
        self.title = title
        self.specLabel = specLabel
        self.distanceMeters = distanceMeters
        self.targetDuration = targetDuration
        self.actualDuration = actualDuration
        self.averageHeartRate = averageHeartRate
        self.maxHeartRate = maxHeartRate
    }

    public var delta: TimeInterval {
        actualDuration - targetDuration
    }

    public var paceSecPerKm: Double? {
        guard kind.isRun, distanceMeters > 0 else { return nil }
        return actualDuration / (Double(distanceMeters) / 1000.0)
    }
}

public struct RaceSession: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var date: Date
    public var division: RaceDivision
    public var format: RaceFormat
    public var source: SessionSource
    public var targetDuration: TimeInterval
    public var segments: [RecordedSegment]
    public var notes: String?
    public var rpe: Int?
    public var isDemoData: Bool
    public var category: SessionCategory

    public init(
        id: UUID = UUID(),
        title: String,
        date: Date,
        division: RaceDivision,
        format: RaceFormat,
        source: SessionSource,
        targetDuration: TimeInterval,
        segments: [RecordedSegment],
        notes: String? = nil,
        rpe: Int? = nil,
        isDemoData: Bool = false,
        category: SessionCategory? = nil
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.division = division
        self.format = format
        self.source = source
        self.targetDuration = targetDuration
        self.segments = segments
        self.notes = notes
        self.rpe = rpe
        self.isDemoData = isDemoData
        self.category = category ?? SessionCategory.defaultCategory(for: format)
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        date = try container.decode(Date.self, forKey: .date)
        division = try container.decode(RaceDivision.self, forKey: .division)
        let decodedFormat = try container.decode(RaceFormat.self, forKey: .format)
        format = decodedFormat
        source = try container.decode(SessionSource.self, forKey: .source)
        targetDuration = try container.decode(TimeInterval.self, forKey: .targetDuration)
        segments = try container.decode([RecordedSegment].self, forKey: .segments)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        rpe = try container.decodeIfPresent(Int.self, forKey: .rpe)
        isDemoData = try container.decodeIfPresent(Bool.self, forKey: .isDemoData) ?? false
        category = try container.decodeIfPresent(SessionCategory.self, forKey: .category)
            ?? SessionCategory.defaultCategory(for: decodedFormat)
    }

    public var isOfficialBenchmarkEligible: Bool {
        !isDemoData && (category == .officialRaceSim || category == .trainingBrick)
    }

    public var totalDuration: TimeInterval {
        segments.reduce(0) { $0 + $1.actualDuration }
    }

    public var totalRunDuration: TimeInterval {
        segments.filter { $0.kind.isRun }.reduce(0) { $0 + $1.actualDuration }
    }

    public var totalStationDuration: TimeInterval {
        segments.filter { $0.kind.isStation }.reduce(0) { $0 + $1.actualDuration }
    }

    public var totalRoxzoneDuration: TimeInterval {
        segments.filter { $0.kind.isRoxzone }.reduce(0) { $0 + $1.actualDuration }
    }

    public var averageHeartRate: Int? {
        let hrs = segments.compactMap(\.averageHeartRate)
        guard !hrs.isEmpty else { return nil }
        return hrs.reduce(0, +) / hrs.count
    }

    public var totalDelta: TimeInterval {
        totalDuration - targetDuration
    }
}

// MARK: - Athlete Profile, Concurrent Load & Debrief

public enum WatchEcosystemPreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case appleWatch
    case garmin
    case both
    case iPhoneOnly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .appleWatch: "Apple Watch"
        case .garmin: "Garmin Watch"
        case .both: "Both Watches"
        case .iPhoneOnly: "iPhone Only"
        }
    }

    public var shortLabel: String {
        switch self {
        case .appleWatch: "APPLE WATCH"
        case .garmin: "GARMIN CIQ"
        case .both: "APPLE + GARMIN"
        case .iPhoneOnly: "IPHONE ONLY"
        }
    }
}

public enum AthleteExperienceLevel: String, Codable, CaseIterable, Identifiable, Sendable {
    case startingFresh
    case firstTimer
    case returning
    case competitive

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .startingFresh: "Starting Fresh"
        case .firstTimer: "New to HYROX"
        case .returning: "1–2 Races Done"
        case .competitive: "Experienced / Pro"
        }
    }

    public var badge: String {
        switch self {
        case .startingFresh: "COUCH TO HYBRID"
        case .firstTimer: "FIRST RACE"
        case .returning: "IMPROVING"
        case .competitive: "RACE PRO"
        }
    }

    public var subtitle: String {
        switch self {
        case .startingFresh: "Gentle walk-jog ramp, joint-safe moves & 10–25 min starter workouts"
        case .firstTimer: "Step-by-step guidance, station tutorials, and an 8-week ramp"
        case .returning: "Dial in pacing splits, trim transition time, and beat your PR"
        case .competitive: "Direct access to deep split stats, fade curves, and dual-watch sync"
        }
    }

    public var isBeginnerTier: Bool {
        self == .startingFresh || self == .firstTimer
    }
}

public enum GymEquipmentProfile: String, Codable, CaseIterable, Identifiable, Sendable {
    case officialHyrox
    case commercialGym
    case homeDumbbells
    case bodyweightPark

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .officialHyrox: "Official HYROX Gym"
        case .commercialGym: "Standard Gym"
        case .homeDumbbells: "Home / Dumbbells"
        case .bodyweightPark: "No Equipment / Park"
        }
    }

    public var shortBadge: String {
        switch self {
        case .officialHyrox: "HYROX GYM"
        case .commercialGym: "STD GYM"
        case .homeDumbbells: "HOME DB"
        case .bodyweightPark: "NO GEAR"
        }
    }

    public var systemImage: String {
        switch self {
        case .officialHyrox: "dumbbell.fill"
        case .commercialGym: "building.2.fill"
        case .homeDumbbells: "house.fill"
        case .bodyweightPark: "figure.run"
        }
    }

    public var subtitle: String {
        switch self {
        case .officialHyrox: "SkiErg, sleds, turf, rowers & wall balls"
        case .commercialGym: "Treadmills, rowers, cables, dumbbells & kettlebells"
        case .homeDumbbells: "Dumbbells, bands, kettlebell or weighted backpack"
        case .bodyweightPark: "Bodyweight & open space — zero machines needed"
        }
    }
}

public enum JointCheckArea: String, Codable, CaseIterable, Identifiable, Sendable {
    case allGood
    case knees
    case calvesAchilles
    case lowerBack
    case shoulders

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .allGood: "All Good"
        case .knees: "Knees"
        case .calvesAchilles: "Calves / Achilles"
        case .lowerBack: "Lower Back"
        case .shoulders: "Shoulders"
        }
    }

    public var systemImage: String {
        switch self {
        case .allGood: "checkmark.shield.fill"
        case .knees: "figure.walk"
        case .calvesAchilles: "shoeprints.fill"
        case .lowerBack: "figure.flexibility"
        case .shoulders: "figure.arms.open"
        }
    }
}

public enum WorkoutEffortFeedback: String, Codable, CaseIterable, Identifiable, Sendable {
    case tooEasy
    case justRight
    case tooHard

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .tooEasy: "Too Easy"
        case .justRight: "Just Right"
        case .tooHard: "Too Hard"
        }
    }

    public var badge: String {
        switch self {
        case .tooEasy: "+5% NEXT"
        case .justRight: "ON TRACK"
        case .tooHard: "-10% NEXT"
        }
    }

    public var scaleDelta: Double {
        switch self {
        case .tooEasy: 0.05
        case .justRight: 0.0
        case .tooHard: -0.10
        }
    }
}

public struct PostWorkoutCheckIn: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let sessionID: UUID
    public let date: Date
    public let effort: WorkoutEffortFeedback
    public let flaggedJoints: [JointCheckArea]
    public let note: String?

    public init(
        id: UUID = UUID(),
        sessionID: UUID,
        date: Date = Date(),
        effort: WorkoutEffortFeedback,
        flaggedJoints: [JointCheckArea] = [],
        note: String? = nil
    ) {
        self.id = id
        self.sessionID = sessionID
        self.date = date
        self.effort = effort
        self.flaggedJoints = flaggedJoints
        self.note = note
    }
}

public struct WidgetSnapshot: Codable, Hashable, Sendable {
    public var raceName: String
    public var daysToRace: Int
    public var targetRaceDate: Date?
    public var divisionCode: String
    public var goalSeconds: TimeInterval
    public var runLoad7d: Int
    public var strengthLoad7d: Int
    public var readinessScore: Int
    public var updatedAt: Date

    public init(
        raceName: String,
        daysToRace: Int,
        targetRaceDate: Date? = nil,
        divisionCode: String,
        goalSeconds: TimeInterval,
        runLoad7d: Int,
        strengthLoad7d: Int,
        readinessScore: Int,
        updatedAt: Date = Date()
    ) {
        self.raceName = raceName
        self.daysToRace = daysToRace
        self.targetRaceDate = targetRaceDate
        self.divisionCode = divisionCode
        self.goalSeconds = goalSeconds
        self.runLoad7d = runLoad7d
        self.strengthLoad7d = strengthLoad7d
        self.readinessScore = readinessScore
        self.updatedAt = updatedAt
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        raceName = try container.decode(String.self, forKey: .raceName)
        daysToRace = try container.decode(Int.self, forKey: .daysToRace)
        targetRaceDate = try container.decodeIfPresent(Date.self, forKey: .targetRaceDate)
        divisionCode = try container.decode(String.self, forKey: .divisionCode)
        goalSeconds = try container.decode(TimeInterval.self, forKey: .goalSeconds)
        runLoad7d = try container.decode(Int.self, forKey: .runLoad7d)
        strengthLoad7d = try container.decode(Int.self, forKey: .strengthLoad7d)
        readinessScore = try container.decode(Int.self, forKey: .readinessScore)
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }

    public func liveDaysToRace(from referenceDate: Date = Date()) -> Int {
        if let targetRaceDate {
            let cal = Calendar.current
            let start = cal.startOfDay(for: referenceDate)
            let end = cal.startOfDay(for: targetRaceDate)
            return max(0, cal.dateComponents([.day], from: start, to: end).day ?? daysToRace)
        }
        return max(0, daysToRace)
    }

    public static let placeholder = WidgetSnapshot(
        raceName: "Chicago Hybrid Open",
        daysToRace: 38,
        divisionCode: "OPEN M",
        goalSeconds: 4380,
        runLoad7d: 72,
        strengthLoad7d: 68,
        readinessScore: 84
    )
}

public enum SweatRateProfile: String, Codable, CaseIterable, Identifiable, Sendable {
    case low
    case moderate
    case heavy
    case hotArena

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .low: "Low Sweat"
        case .moderate: "Moderate Sweat"
        case .heavy: "Heavy Sweater"
        case .hotArena: "Hot Arena / Salty"
        }
    }

    public var shortBadge: String {
        switch self {
        case .low: "LOW SWEAT"
        case .moderate: "MODERATE SWEAT"
        case .heavy: "HEAVY SWEAT"
        case .hotArena: "HOT ARENA"
        }
    }

    public var sodiumMgPerLiter: Int {
        switch self {
        case .low: 500
        case .moderate: 750
        case .heavy: 1000
        case .hotArena: 1150
        }
    }

    public var sweatLitersPerHour: Double {
        switch self {
        case .low: 0.8
        case .moderate: 1.2
        case .heavy: 1.6
        case .hotArena: 1.9
        }
    }
}

public enum TrainingMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case racePrep
    case hybridLongevity

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .racePrep: "Race Prep"
        case .hybridLongevity: "Everyday Fitness & Longevity"
        }
    }

    public var shortBadge: String {
        switch self {
        case .racePrep: "RACE PREP"
        case .hybridLongevity: "FITNESS"
        }
    }

    public var subtitle: String {
        switch self {
        case .racePrep: "Build race speed, faster transitions & strong legs for event day"
        case .hybridLongevity: "Year-round cardio fitness, easy-pace base & functional strength"
        }
    }
}

public enum BiologicalSexReference: String, Codable, CaseIterable, Identifiable, Sendable {
    case male
    case female
    case unspecified

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .male: "Male"
        case .female: "Female"
        case .unspecified: "Prefer Not to Say"
        }
    }

    public static func inferred(from division: RaceDivision) -> BiologicalSexReference {
        switch division {
        case .openWomen, .proWomen, .doublesWomen:
            return .female
        case .openMen, .proMen, .doublesMen:
            return .male
        case .doublesMixed, .relay:
            return .unspecified
        }
    }
}

public struct StructuralResilienceEntry: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var date: Date
    public var deadHangSeconds: Int?
    public var farmersHoldSeconds: Int?
    public var farmersHoldLoadKgPerHand: Double?
    public var gripDynamometerKg: Double?
    public var squatToBodyweightRatio: Double?
    public var hingeToBodyweightRatio: Double?
    public var note: String?

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        deadHangSeconds: Int? = nil,
        farmersHoldSeconds: Int? = nil,
        farmersHoldLoadKgPerHand: Double? = nil,
        gripDynamometerKg: Double? = nil,
        squatToBodyweightRatio: Double? = nil,
        hingeToBodyweightRatio: Double? = nil,
        note: String? = nil
    ) {
        self.id = id
        self.date = date
        self.deadHangSeconds = deadHangSeconds
        self.farmersHoldSeconds = farmersHoldSeconds
        self.farmersHoldLoadKgPerHand = farmersHoldLoadKgPerHand
        self.gripDynamometerKg = gripDynamometerKg
        self.squatToBodyweightRatio = squatToBodyweightRatio
        self.hingeToBodyweightRatio = hingeToBodyweightRatio
        self.note = note
    }
}

public struct BodyMetricEntry: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var date: Date
    public var weightKg: Double?
    public var restingHeartRate: Int?
    public var hrvMs: Double?
    public var vo2Max: Double?
    public var sleepHours: Double?
    public var note: String?

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        weightKg: Double? = nil,
        restingHeartRate: Int? = nil,
        hrvMs: Double? = nil,
        vo2Max: Double? = nil,
        sleepHours: Double? = nil,
        note: String? = nil
    ) {
        self.id = id
        self.date = date
        self.weightKg = weightKg
        self.restingHeartRate = restingHeartRate
        self.hrvMs = hrvMs
        self.vo2Max = vo2Max
        self.sleepHours = sleepHours
        self.note = note
    }
}

public struct HeartRateZoneBand: Identifiable, Hashable, Codable, Sendable {
    public let id: Int
    public let zone: Int
    public let name: String
    public let lowerBPM: Int
    public let upperBPM: Int
    public let purpose: String

    public init(id: Int, zone: Int, name: String, lowerBPM: Int, upperBPM: Int, purpose: String) {
        self.id = id
        self.zone = zone
        self.name = name
        self.lowerBPM = lowerBPM
        self.upperBPM = upperBPM
        self.purpose = purpose
    }
}

public struct AthleteProfile: Codable, Hashable, Sendable {
    public var athleteName: String
    public var targetRaceName: String
    public var targetRaceDate: Date
    public var division: RaceDivision
    public var archetype: AthleteArchetype
    public var goalFinishSeconds: TimeInterval
    public var threshold10kPaceSecPerKm: Double
    public var maxHeartRate: Int
    public var restingHeartRate: Int
    public var baselineHRV: Double
    public var useMetricUnits: Bool
    public var watchEcosystem: WatchEcosystemPreference
    public var experienceLevel: AthleteExperienceLevel
    public var heightCm: Double
    public var weightKg: Double
    public var ageYears: Int
    public var lactateThresholdHR: Int
    public var vo2Max: Double?
    public var sleepHoursBaseline: Double
    public var sweatRate: SweatRateProfile
    public var trainingMode: TrainingMode
    public var equipmentProfile: GymEquipmentProfile
    public var activeJointFlags: [JointCheckArea]
    public var adaptiveDifficultyScale: Double
    public var biologicalSex: BiologicalSexReference

    public init(
        athleteName: String = "Athlete",
        targetRaceName: String = "Chicago Hybrid Open",
        targetRaceDate: Date = Calendar.current.date(byAdding: .day, value: 38, to: Date()) ?? Date(),
        division: RaceDivision = .openMen,
        archetype: AthleteArchetype = .balancedHybrid,
        goalFinishSeconds: TimeInterval = 4440,
        threshold10kPaceSecPerKm: Double = 248,
        maxHeartRate: Int = 188,
        restingHeartRate: Int = 49,
        baselineHRV: Double = 64,
        useMetricUnits: Bool = true,
        watchEcosystem: WatchEcosystemPreference = .both,
        experienceLevel: AthleteExperienceLevel = .firstTimer,
        heightCm: Double = 176.0,
        weightKg: Double = 75.0,
        ageYears: Int = 32,
        lactateThresholdHR: Int = 170,
        vo2Max: Double? = nil,
        sleepHoursBaseline: Double = 7.4,
        sweatRate: SweatRateProfile = .moderate,
        trainingMode: TrainingMode = .racePrep,
        equipmentProfile: GymEquipmentProfile = .officialHyrox,
        activeJointFlags: [JointCheckArea] = [],
        adaptiveDifficultyScale: Double = 1.0,
        biologicalSex: BiologicalSexReference = .unspecified
    ) {
        self.athleteName = athleteName
        self.targetRaceName = targetRaceName
        self.targetRaceDate = targetRaceDate
        self.division = division
        self.archetype = archetype
        self.goalFinishSeconds = goalFinishSeconds
        self.threshold10kPaceSecPerKm = threshold10kPaceSecPerKm
        self.maxHeartRate = maxHeartRate
        self.restingHeartRate = restingHeartRate
        self.baselineHRV = baselineHRV
        self.useMetricUnits = useMetricUnits
        self.watchEcosystem = watchEcosystem
        self.experienceLevel = experienceLevel
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.ageYears = ageYears
        self.lactateThresholdHR = lactateThresholdHR
        self.vo2Max = vo2Max
        self.sleepHoursBaseline = sleepHoursBaseline
        self.sweatRate = sweatRate
        self.trainingMode = trainingMode
        self.equipmentProfile = equipmentProfile
        self.activeJointFlags = activeJointFlags
        self.adaptiveDifficultyScale = adaptiveDifficultyScale
        self.biologicalSex = biologicalSex
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        athleteName = try container.decode(String.self, forKey: .athleteName)
        targetRaceName = try container.decode(String.self, forKey: .targetRaceName)
        targetRaceDate = try container.decode(Date.self, forKey: .targetRaceDate)
        division = try container.decode(RaceDivision.self, forKey: .division)
        archetype = try container.decode(AthleteArchetype.self, forKey: .archetype)
        goalFinishSeconds = try container.decode(TimeInterval.self, forKey: .goalFinishSeconds)
        threshold10kPaceSecPerKm = try container.decode(Double.self, forKey: .threshold10kPaceSecPerKm)
        maxHeartRate = try container.decode(Int.self, forKey: .maxHeartRate)
        restingHeartRate = try container.decode(Int.self, forKey: .restingHeartRate)
        baselineHRV = try container.decode(Double.self, forKey: .baselineHRV)
        useMetricUnits = try container.decode(Bool.self, forKey: .useMetricUnits)
        watchEcosystem = try container.decodeIfPresent(WatchEcosystemPreference.self, forKey: .watchEcosystem) ?? .both
        experienceLevel = try container.decodeIfPresent(AthleteExperienceLevel.self, forKey: .experienceLevel) ?? .returning
        heightCm = try container.decodeIfPresent(Double.self, forKey: .heightCm) ?? 176.0
        weightKg = try container.decodeIfPresent(Double.self, forKey: .weightKg) ?? 75.0
        ageYears = try container.decodeIfPresent(Int.self, forKey: .ageYears) ?? 32
        let inferredLTHR = Int((Double(maxHeartRate) * 0.90).rounded())
        lactateThresholdHR = try container.decodeIfPresent(Int.self, forKey: .lactateThresholdHR) ?? min(maxHeartRate - 6, max(120, inferredLTHR))
        vo2Max = try container.decodeIfPresent(Double.self, forKey: .vo2Max)
        sleepHoursBaseline = try container.decodeIfPresent(Double.self, forKey: .sleepHoursBaseline) ?? 7.4
        sweatRate = try container.decodeIfPresent(SweatRateProfile.self, forKey: .sweatRate) ?? .moderate
        trainingMode = try container.decodeIfPresent(TrainingMode.self, forKey: .trainingMode) ?? .racePrep
        equipmentProfile = try container.decodeIfPresent(GymEquipmentProfile.self, forKey: .equipmentProfile) ?? .officialHyrox
        activeJointFlags = try container.decodeIfPresent([JointCheckArea].self, forKey: .activeJointFlags) ?? []
        adaptiveDifficultyScale = try container.decodeIfPresent(Double.self, forKey: .adaptiveDifficultyScale) ?? 1.0
        biologicalSex = try container.decodeIfPresent(BiologicalSexReference.self, forKey: .biologicalSex) ?? .unspecified
    }

    public var daysToRace: Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: targetRaceDate)).day ?? 0)
    }

    public var estimatedTanakaMaxHR: Int {
        Int((208.0 - 0.7 * Double(max(15, min(85, ageYears)))).rounded())
    }

    public var bmi: Double {
        let meters = max(1.2, heightCm / 100.0)
        return weightKg / (meters * meters)
    }

    public var sledPushToBodyweightRatio: Double {
        let sledKg: Double = switch division {
        case .openMen, .doublesMen, .doublesMixed, .proWomen, .relay: 152.0
        case .openWomen, .doublesWomen: 102.0
        case .proMen: 202.0
        }
        return sledKg / max(40.0, weightKg)
    }

    public var heartRateZones: [HeartRateZoneBand] {
        let rhr = max(35, min(restingHeartRate, 100))
        let maxHR = max(rhr + 40, maxHeartRate)
        let lt2 = min(maxHR - 6, max(rhr + 30, lactateThresholdHR))
        let z1Upper = max(rhr + 6, Int((Double(lt2) * 0.77).rounded()))
        let z2Upper = max(z1Upper + 6, Int((Double(lt2) * 0.87).rounded()))
        let z3Upper = max(z2Upper + 6, Int((Double(lt2) * 0.95).rounded()))
        let z4Upper = min(maxHR - 4, max(z3Upper + 4, Int((Double(lt2) * 1.03).rounded())))

        return [
            HeartRateZoneBand(id: 1, zone: 1, name: "Z1 Very Easy", lowerBPM: rhr, upperBPM: z1Upper, purpose: "Warm-up & active recovery"),
            HeartRateZoneBand(id: 2, zone: 2, name: "Z2 Easy Base", lowerBPM: z1Upper + 1, upperBPM: z2Upper, purpose: "Conversational pace · builds endurance"),
            HeartRateZoneBand(id: 3, zone: 3, name: "Z3 Moderate", lowerBPM: z2Upper + 1, upperBPM: z3Upper, purpose: "Steady tempo · limit time spent here"),
            HeartRateZoneBand(id: 4, zone: 4, name: "Z4 Race Threshold", lowerBPM: z3Upper + 1, upperBPM: z4Upper, purpose: "Hard, sustainable race effort"),
            HeartRateZoneBand(id: 5, zone: 5, name: "Z5 All-Out", lowerBPM: z4Upper + 1, upperBPM: maxHR, purpose: "Peak effort on sleds & final push")
        ]
    }

    public var formattedHeight: String {
        if useMetricUnits {
            return "\(Int(heightCm.rounded())) cm"
        }
        let totalInches = Int((heightCm / 2.54).rounded())
        return "\(totalInches / 12)'\(totalInches % 12)\""
    }

    public var formattedWeight: String {
        if useMetricUnits {
            return String(format: "%.1f kg", weightKg)
        }
        return String(format: "%.1f lb", weightKg * 2.20462)
    }
}

public enum LoadBalanceState: String, Codable, Sendable {
    case primeReady
    case runningDeficit
    case strengthDeficit
    case muscularFatigue
    case balancedBuild
    case taperFresh

    public var badgeTitle: String {
        switch self {
        case .primeReady: "READY TO PUSH"
        case .runningDeficit: "BUILD RUNNING VOLUME"
        case .strengthDeficit: "BUILD STRENGTH"
        case .muscularFatigue: "HEAVY LEG FATIGUE"
        case .balancedBuild: "STEADY PROGRESS"
        case .taperFresh: "RACE WEEK TAPER"
        }
    }

    public var coachingDirective: String {
        switch self {
        case .primeReady:
            "Cardio and strength workloads are balanced. You're cleared for a race-pace workout today."
        case .runningDeficit:
            "Your strength work is ahead of your running lately. Focus on steady running right after station work today."
        case .strengthDeficit:
            "Your cardio volume is ahead of functional strength. Prioritize controlled station technique & leg durability today."
        case .muscularFatigue:
            "Your legs are carrying heavy sled and lunge fatigue. Keep today's run at an easy pace so your muscles recover."
        case .balancedBuild:
            "Your weekly balance looks solid. Keep building steady running alongside clean station technique."
        case .taperFresh:
            "Race week is here. Cut total volume by 40% and keep a few short, crisp bursts to stay sharp."
        }
    }
}

public struct WorkoutBlock: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let code: String
    public let title: String
    public let prescription: String
    public let targetZone: String
    public var kind: SegmentKind?
    public var durationSeconds: TimeInterval?

    public init(
        id: UUID = UUID(),
        code: String,
        title: String,
        prescription: String,
        targetZone: String,
        kind: SegmentKind? = nil,
        durationSeconds: TimeInterval? = nil
    ) {
        self.id = id
        self.code = code
        self.title = title
        self.prescription = prescription
        self.targetZone = targetZone
        self.kind = kind
        self.durationSeconds = durationSeconds
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        code = try container.decode(String.self, forKey: .code)
        title = try container.decode(String.self, forKey: .title)
        prescription = try container.decode(String.self, forKey: .prescription)
        targetZone = try container.decode(String.self, forKey: .targetZone)
        kind = try container.decodeIfPresent(SegmentKind.self, forKey: .kind)
        durationSeconds = try container.decodeIfPresent(TimeInterval.self, forKey: .durationSeconds)
    }
}

public struct PrescribedWorkout: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let title: String
    public let subtitle: String
    public let estimatedMinutes: Int
    public let launchFormat: RaceFormat
    public let blocks: [WorkoutBlock]
    public var category: SessionCategory
    public var isRecoveryWorkout: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        estimatedMinutes: Int,
        launchFormat: RaceFormat,
        blocks: [WorkoutBlock],
        category: SessionCategory? = nil,
        isRecoveryWorkout: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.estimatedMinutes = estimatedMinutes
        self.launchFormat = launchFormat
        self.blocks = blocks
        self.category = category ?? (isRecoveryWorkout ? .adaptedGym : .trainingBrick)
        self.isRecoveryWorkout = isRecoveryWorkout
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        subtitle = try container.decode(String.self, forKey: .subtitle)
        estimatedMinutes = try container.decode(Int.self, forKey: .estimatedMinutes)
        let fmt = try container.decode(RaceFormat.self, forKey: .launchFormat)
        launchFormat = fmt
        blocks = try container.decode([WorkoutBlock].self, forKey: .blocks)
        let rec = try container.decodeIfPresent(Bool.self, forKey: .isRecoveryWorkout) ?? false
        isRecoveryWorkout = rec
        category = try container.decodeIfPresent(SessionCategory.self, forKey: .category)
            ?? (rec ? .adaptedGym : SessionCategory.defaultCategory(for: fmt))
    }
}

public struct AdaptiveWorkoutSwap: Codable, Hashable, Sendable {
    public let reasonBadge: String
    public let summary: String
    public let physiologicalWhy: String
    public let originalTitle: String
    public let adaptedWorkout: PrescribedWorkout

    public init(
        reasonBadge: String,
        summary: String,
        physiologicalWhy: String,
        originalTitle: String,
        adaptedWorkout: PrescribedWorkout
    ) {
        self.reasonBadge = reasonBadge
        self.summary = summary
        self.physiologicalWhy = physiologicalWhy
        self.originalTitle = originalTitle
        self.adaptedWorkout = adaptedWorkout
    }
}

public struct ConcurrentLoadSnapshot: Codable, Hashable, Sendable {
    public let runLoad7d: Int
    public let strengthLoad7d: Int
    public let readinessScore: Int
    public let latestHRV: Double?
    public let latestRHR: Int?
    public let state: LoadBalanceState
    public let prescribedWorkout: PrescribedWorkout
    public let acwr: Double
    public let acuteTrimp7d: Int
    public let chronicTrimpWeeklyAvg: Int
    public let eccentricRecoveryScore: Int
    public let zoneLowPct: Int
    public let zoneMidPct: Int
    public let zoneHighPct: Int
    public let hrvZScore: Double
    public let latestSleepHours: Double?
    public let latestVO2Max: Double?
    public let adaptiveSwap: AdaptiveWorkoutSwap?
    public let biomechanicalTip: String?

    public init(
        runLoad7d: Int,
        strengthLoad7d: Int,
        readinessScore: Int,
        latestHRV: Double?,
        latestRHR: Int?,
        state: LoadBalanceState,
        prescribedWorkout: PrescribedWorkout,
        acwr: Double = 1.0,
        acuteTrimp7d: Int = 0,
        chronicTrimpWeeklyAvg: Int = 0,
        eccentricRecoveryScore: Int = 85,
        zoneLowPct: Int = 72,
        zoneMidPct: Int = 12,
        zoneHighPct: Int = 16,
        hrvZScore: Double = 0.0,
        latestSleepHours: Double? = nil,
        latestVO2Max: Double? = nil,
        adaptiveSwap: AdaptiveWorkoutSwap? = nil,
        biomechanicalTip: String? = nil
    ) {
        self.runLoad7d = runLoad7d
        self.strengthLoad7d = strengthLoad7d
        self.readinessScore = readinessScore
        self.latestHRV = latestHRV
        self.latestRHR = latestRHR
        self.state = state
        self.prescribedWorkout = prescribedWorkout
        self.acwr = acwr
        self.acuteTrimp7d = acuteTrimp7d
        self.chronicTrimpWeeklyAvg = chronicTrimpWeeklyAvg
        self.eccentricRecoveryScore = eccentricRecoveryScore
        self.zoneLowPct = zoneLowPct
        self.zoneMidPct = zoneMidPct
        self.zoneHighPct = zoneHighPct
        self.hrvZScore = hrvZScore
        self.latestSleepHours = latestSleepHours
        self.latestVO2Max = latestVO2Max
        self.adaptiveSwap = adaptiveSwap
        self.biomechanicalTip = biomechanicalTip
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        runLoad7d = try container.decode(Int.self, forKey: .runLoad7d)
        strengthLoad7d = try container.decode(Int.self, forKey: .strengthLoad7d)
        readinessScore = try container.decode(Int.self, forKey: .readinessScore)
        latestHRV = try container.decodeIfPresent(Double.self, forKey: .latestHRV)
        latestRHR = try container.decodeIfPresent(Int.self, forKey: .latestRHR)
        state = try container.decode(LoadBalanceState.self, forKey: .state)
        prescribedWorkout = try container.decode(PrescribedWorkout.self, forKey: .prescribedWorkout)
        acwr = try container.decodeIfPresent(Double.self, forKey: .acwr) ?? 1.0
        acuteTrimp7d = try container.decodeIfPresent(Int.self, forKey: .acuteTrimp7d) ?? 0
        chronicTrimpWeeklyAvg = try container.decodeIfPresent(Int.self, forKey: .chronicTrimpWeeklyAvg) ?? 0
        eccentricRecoveryScore = try container.decodeIfPresent(Int.self, forKey: .eccentricRecoveryScore) ?? 85
        zoneLowPct = try container.decodeIfPresent(Int.self, forKey: .zoneLowPct) ?? 72
        zoneMidPct = try container.decodeIfPresent(Int.self, forKey: .zoneMidPct) ?? 12
        zoneHighPct = try container.decodeIfPresent(Int.self, forKey: .zoneHighPct) ?? 16
        hrvZScore = try container.decodeIfPresent(Double.self, forKey: .hrvZScore) ?? 0.0
        latestSleepHours = try container.decodeIfPresent(Double.self, forKey: .latestSleepHours)
        latestVO2Max = try container.decodeIfPresent(Double.self, forKey: .latestVO2Max)
        adaptiveSwap = try container.decodeIfPresent(AdaptiveWorkoutSwap.self, forKey: .adaptiveSwap)
        biomechanicalTip = try container.decodeIfPresent(String.self, forKey: .biomechanicalTip)
    }
}

public struct DebriefInsight: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let category: String
    public let headline: String
    public let metricCallout: String
    public let actionPrescription: String

    public init(id: String, category: String, headline: String, metricCallout: String, actionPrescription: String) {
        self.id = id
        self.category = category
        self.headline = headline
        self.metricCallout = metricCallout
        self.actionPrescription = actionPrescription
    }
}

// MARK: - Formatting Helpers

public enum SplitlineFormatters {
    public static func formatClock(_ seconds: TimeInterval, alwaysIncludeHours: Bool = false) -> String {
        let clamped = max(0, Int(seconds.rounded()))
        let h = clamped / 3600
        let m = (clamped % 3600) / 60
        let s = clamped % 60
        if h > 0 || alwaysIncludeHours {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    public static func formatPace(_ secPerKm: Double, useMetric: Bool = true) -> String {
        let adjusted = useMetric ? secPerKm : secPerKm * 1.60934
        let clamped = max(60, Int(adjusted.rounded()))
        let m = clamped / 60
        let s = clamped % 60
        return String(format: "%d:%02d %@", m, s, useMetric ? "/km" : "/mi")
    }

    public static func formatDelta(_ seconds: TimeInterval) -> String {
        let rounded = Int(seconds.rounded())
        if rounded == 0 { return "EVEN" }
        let sign = rounded > 0 ? "+" : "-"
        let absSec = abs(rounded)
        let m = absSec / 60
        let s = absSec % 60
        return String(format: "%@%d:%02d", sign, m, s)
    }
}
