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
            return useMetric ? "50 m · \(kg) kg" : "50 m · \(Int(Double(kg) * 2.20462)) lb"
        case .sledPull:
            let kg: Int = switch self {
            case .openMen, .doublesMen, .doublesMixed, .proWomen, .relay: 103
            case .openWomen, .doublesWomen: 78
            case .proMen: 153
            }
            return useMetric ? "50 m · \(kg) kg" : "50 m · \(Int(Double(kg) * 2.20462)) lb"
        case .burpeeBroadJump:
            return "80 m"
        case .row:
            return "1,000 m"
        case .farmersCarry:
            let kg: Int = switch self {
            case .openMen, .doublesMen, .doublesMixed, .proWomen, .relay: 24
            case .openWomen, .doublesWomen: 16
            case .proMen: 32
            }
            return useMetric ? "200 m · 2×\(kg) kg" : "200 m · 2×\(Int(Double(kg) * 2.20462)) lb"
        case .sandbagLunges:
            let kg: Int = switch self {
            case .openMen, .doublesMen, .doublesMixed, .proWomen, .relay: 20
            case .openWomen, .doublesWomen: 10
            case .proMen: 30
            }
            return useMetric ? "100 m · \(kg) kg" : "100 m · \(Int(Double(kg) * 2.20462)) lb"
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
        case .halfSim: "Half Sim"
        case .compromisedIntervals: "Compromised 4×1"
        case .doubles: "Doubles Sim"
        }
    }

    public var shortLabel: String {
        switch self {
        case .fullRace: "FULL"
        case .halfSim: "HALF"
        case .compromisedIntervals: "4×1KM"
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

    public var code: String {
        switch self {
        case .run(let n): "R\(n)"
        case .roxzone(let n): "TZ\(n)"
        case .station(let s): s.compactCode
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

    public var runNumber: Int? {
        if case .run(let n) = self { return n }
        return nil
    }

    public var stationValue: HybridStation? {
        if case .station(let s) = self { return s }
        return nil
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

    public init(
        id: UUID = UUID(),
        name: String,
        division: RaceDivision,
        format: RaceFormat,
        archetype: AthleteArchetype,
        goalSeconds: TimeInterval,
        segments: [RaceSegmentPlan],
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.division = division
        self.format = format
        self.archetype = archetype
        self.goalSeconds = goalSeconds
        self.segments = segments
        self.updatedAt = updatedAt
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
        isDemoData: Bool = false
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
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        date = try container.decode(Date.self, forKey: .date)
        division = try container.decode(RaceDivision.self, forKey: .division)
        format = try container.decode(RaceFormat.self, forKey: .format)
        source = try container.decode(SessionSource.self, forKey: .source)
        targetDuration = try container.decode(TimeInterval.self, forKey: .targetDuration)
        segments = try container.decode([RecordedSegment].self, forKey: .segments)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        rpe = try container.decodeIfPresent(Int.self, forKey: .rpe)
        isDemoData = try container.decodeIfPresent(Bool.self, forKey: .isDemoData) ?? false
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
    case firstTimer
    case returning
    case competitive

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .firstTimer: "New to HYROX"
        case .returning: "1–2 Races Done"
        case .competitive: "Experienced / Pro"
        }
    }

    public var badge: String {
        switch self {
        case .firstTimer: "FIRST RACE"
        case .returning: "IMPROVING"
        case .competitive: "RACE PRO"
        }
    }

    public var subtitle: String {
        switch self {
        case .firstTimer: "Step-by-step guidance, station tutorials, and an 8-week ramp"
        case .returning: "Dial in pacing splits, trim Roxzone time, and beat your PR"
        case .competitive: "Direct access to telemetry, drift curves, and dual-watch sync"
        }
    }
}

public struct WidgetSnapshot: Codable, Hashable, Sendable {
    public var raceName: String
    public var daysToRace: Int
    public var divisionCode: String
    public var goalSeconds: TimeInterval
    public var runLoad7d: Int
    public var strengthLoad7d: Int
    public var readinessScore: Int
    public var updatedAt: Date

    public init(
        raceName: String,
        daysToRace: Int,
        divisionCode: String,
        goalSeconds: TimeInterval,
        runLoad7d: Int,
        strengthLoad7d: Int,
        readinessScore: Int,
        updatedAt: Date = Date()
    ) {
        self.raceName = raceName
        self.daysToRace = daysToRace
        self.divisionCode = divisionCode
        self.goalSeconds = goalSeconds
        self.runLoad7d = runLoad7d
        self.strengthLoad7d = strengthLoad7d
        self.readinessScore = readinessScore
        self.updatedAt = updatedAt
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
        experienceLevel: AthleteExperienceLevel = .firstTimer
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
    }

    public var daysToRace: Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: targetRaceDate)).day ?? 0)
    }
}

public enum LoadBalanceState: String, Codable, Sendable {
    case primeReady
    case runningDeficit
    case muscularFatigue
    case balancedBuild
    case taperFresh

    public var badgeTitle: String {
        switch self {
        case .primeReady: "PRIME READY"
        case .runningDeficit: "RUN THRESHOLD DEFICIT"
        case .muscularFatigue: "LOWER-BODY FATIGUE"
        case .balancedBuild: "BALANCED BUILD"
        case .taperFresh: "RACE TAPER"
        }
    }

    public var coachingDirective: String {
        switch self {
        case .primeReady:
            "Aerobic and muscular strain are balanced. Green light for race-pace compromised threshold work."
        case .runningDeficit:
            "Strength volume exceeds aerobic load. Prioritize Zone 3-4 compromised running off short station transitions."
        case .muscularFatigue:
            "Heavy sled/lunge strain detected. Keep today's running strictly Zone 2 and protect eccentric recovery."
        case .balancedBuild:
            "Consistent concurrent load. Maintain threshold run volume paired with crisp station mechanics."
        case .taperFresh:
            "Inside race-week taper. Cut total volume 40%, retain short sharp neuromuscular bursts and Roxzone flow."
        }
    }
}

public struct WorkoutBlock: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let code: String
    public let title: String
    public let prescription: String
    public let targetZone: String

    public init(id: UUID = UUID(), code: String, title: String, prescription: String, targetZone: String) {
        self.id = id
        self.code = code
        self.title = title
        self.prescription = prescription
        self.targetZone = targetZone
    }
}

public struct PrescribedWorkout: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let title: String
    public let subtitle: String
    public let estimatedMinutes: Int
    public let launchFormat: RaceFormat
    public let blocks: [WorkoutBlock]

    public init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        estimatedMinutes: Int,
        launchFormat: RaceFormat,
        blocks: [WorkoutBlock]
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.estimatedMinutes = estimatedMinutes
        self.launchFormat = launchFormat
        self.blocks = blocks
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

    public init(
        runLoad7d: Int,
        strengthLoad7d: Int,
        readinessScore: Int,
        latestHRV: Double?,
        latestRHR: Int?,
        state: LoadBalanceState,
        prescribedWorkout: PrescribedWorkout
    ) {
        self.runLoad7d = runLoad7d
        self.strengthLoad7d = strengthLoad7d
        self.readinessScore = readinessScore
        self.latestHRV = latestHRV
        self.latestRHR = latestRHR
        self.state = state
        self.prescribedWorkout = prescribedWorkout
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
