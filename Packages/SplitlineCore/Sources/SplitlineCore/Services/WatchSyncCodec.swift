import Foundation

// MARK: - Compact Watch Sync Wire Protocol (Apple WatchConnectivity & Garmin Connect IQ)

public struct WatchPlanSegmentWire: Codable, Hashable, Sendable {
    /// Compact segment code: "R1", "TZ1", "SK", "SP", etc.
    public let c: String
    /// Short display label for tiny watch screens
    public let n: String
    /// Target duration in whole seconds
    public let t: Int
    /// Short station spec ("152kg", "1000m", "ROX")
    public let s: String

    public init(c: String, n: String, t: Int, s: String) {
        self.c = c
        self.n = n
        self.t = t
        self.s = s
    }
}

public struct WatchPlanPayload: Codable, Hashable, Sendable {
    public let v: Int
    public let id: String
    public let div: String
    public let fmt: String
    public let goal: Int
    public let pace: Int
    public let metric: Bool?
    public let rox: Int?
    public let coach: Bool?
    public let mode: String?
    public let label: String?
    public let z5: Int?
    public let cat: String?
    public let segs: [WatchPlanSegmentWire]

    public init(
        v: Int = 1,
        id: String,
        div: String,
        fmt: String,
        goal: Int,
        pace: Int,
        metric: Bool? = nil,
        rox: Int? = nil,
        coach: Bool? = nil,
        mode: String? = nil,
        label: String? = nil,
        z5: Int? = nil,
        cat: String? = nil,
        segs: [WatchPlanSegmentWire]
    ) {
        self.v = v
        self.id = id
        self.div = div
        self.fmt = fmt
        self.goal = goal
        self.pace = pace
        self.metric = metric
        self.rox = rox
        self.coach = coach
        self.mode = mode
        self.label = label
        self.z5 = z5
        self.cat = cat
        self.segs = segs
    }

    public init(
        plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true,
        mode: String? = nil,
        label: String? = nil,
        z5Bpm: Int? = nil
    ) {
        self.v = 1
        self.id = plan.id.uuidString
        self.div = plan.division.shortCode
        self.fmt = plan.format.rawValue
        self.goal = Int(plan.goalSeconds.rounded())
        self.pace = Int(plan.averageRunPaceSecPerKm.rounded())
        self.metric = useMetric
        self.rox = roxAlertSeconds
        self.coach = coachEnabled
        self.mode = mode
        self.label = label
        self.z5 = z5Bpm
        self.cat = plan.category.rawValue
        self.segs = plan.segments.map { seg in
            WatchPlanSegmentWire(
                c: seg.kind.code,
                n: seg.kind.isRoxzone ? "ROXZONE" : seg.title,
                t: Int(seg.targetDuration.rounded()),
                s: seg.specLabel
            )
        }
    }
}

public struct WatchCompletedSegmentWire: Codable, Hashable, Sendable {
    public let c: String
    public let a: Int
    public let hr: Int?

    public init(c: String, a: Int, hr: Int? = nil) {
        self.c = c
        self.a = a
        self.hr = hr
    }
}

public struct WatchCompletedSessionPayload: Codable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let div: String
    public let fmt: String
    public let src: String
    public let goal: Int
    public let cat: String?
    public let segs: [WatchCompletedSegmentWire]
    public let endedAtEpoch: TimeInterval

    public init(
        id: String = UUID().uuidString,
        title: String,
        div: String,
        fmt: String,
        src: String,
        goal: Int,
        cat: String? = nil,
        segs: [WatchCompletedSegmentWire],
        endedAtEpoch: TimeInterval = Date().timeIntervalSince1970
    ) {
        self.id = id
        self.title = title
        self.div = div
        self.fmt = fmt
        self.src = src
        self.goal = goal
        self.cat = cat
        self.segs = segs
        self.endedAtEpoch = endedAtEpoch
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try container.decode(String.self, forKey: .title)
        div = try container.decode(String.self, forKey: .div)
        fmt = try container.decode(String.self, forKey: .fmt)
        src = try container.decode(String.self, forKey: .src)
        goal = try container.decode(Int.self, forKey: .goal)
        cat = try container.decodeIfPresent(String.self, forKey: .cat)
        segs = try container.decode([WatchCompletedSegmentWire].self, forKey: .segs)
        endedAtEpoch = try container.decodeIfPresent(TimeInterval.self, forKey: .endedAtEpoch)
            ?? Date().timeIntervalSince1970
    }
}

public enum WatchSyncCodec {
    public static func encodePlan(
        _ plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true,
        mode: String? = nil,
        label: String? = nil,
        z5Bpm: Int? = nil
    ) throws -> Data {
        let payload = WatchPlanPayload(
            plan: plan,
            useMetric: useMetric,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: coachEnabled,
            mode: mode,
            label: label,
            z5Bpm: z5Bpm
        )
        return try JSONEncoder().encode(payload)
    }

    public static func encodePlanJSON(
        _ plan: RacePlan,
        useMetric: Bool = true,
        roxAlertSeconds: Int = 25,
        coachEnabled: Bool = true,
        mode: String? = nil,
        label: String? = nil,
        z5Bpm: Int? = nil
    ) throws -> String {
        let data = try encodePlan(
            plan,
            useMetric: useMetric,
            roxAlertSeconds: roxAlertSeconds,
            coachEnabled: coachEnabled,
            mode: mode,
            label: label,
            z5Bpm: z5Bpm
        )
        return String(decoding: data, as: UTF8.self)
    }

    public static func toRacePlan(from payload: WatchPlanPayload, fallbackMetric: Bool = true) -> RacePlan {
        let division: RaceDivision = RaceDivision.allCases.first { $0.shortCode == payload.div }
            ?? (payload.div.uppercased() == "DOUBLES" ? .doublesMixed : .openMen)
        let format = RaceFormat(rawValue: payload.fmt) ?? .fullRace
        let effectiveMetric = payload.metric ?? fallbackMetric
        let resolvedCategory = payload.cat.flatMap(SessionCategory.init(rawValue:))

        if payload.segs.isEmpty {
            return PacingEngine.generatePlan(
                name: payload.label ?? "Synced Plan",
                goalSeconds: TimeInterval(max(300, payload.goal)),
                division: division,
                format: format,
                archetype: .balancedHybrid,
                useMetricUnits: effectiveMetric
            )
        }

        let segments: [RaceSegmentPlan] = payload.segs.enumerated().map { idx, wire in
            let kind = decodeSegmentKind(code: wire.c)
            return RaceSegmentPlan(
                id: "sync-\(idx + 1)-\(wire.c)",
                order: idx + 1,
                kind: kind,
                title: wire.n,
                specLabel: wire.s,
                distanceMeters: kind.isRun ? 1000 : 0,
                targetDuration: TimeInterval(max(1, wire.t)),
                isCustomOverride: true
            )
        }
        return RacePlan(
            id: UUID(uuidString: payload.id) ?? UUID(),
            name: payload.label ?? "Synced Plan",
            division: division,
            format: format,
            archetype: .balancedHybrid,
            goalSeconds: TimeInterval(max(60, payload.goal)),
            segments: segments,
            category: resolvedCategory
        )
    }

    public static func decodePlan(from data: Data) throws -> WatchPlanPayload {
        try JSONDecoder().decode(WatchPlanPayload.self, from: data)
    }

    public static func encodeCompleted(_ payload: WatchCompletedSessionPayload) throws -> Data {
        try JSONEncoder().encode(payload)
    }

    public static func decodeCompleted(from data: Data) throws -> WatchCompletedSessionPayload {
        try JSONDecoder().decode(WatchCompletedSessionPayload.self, from: data)
    }

    public static func toRaceSession(_ payload: WatchCompletedSessionPayload, referencePlan: RacePlan?) -> RaceSession {
        let division: RaceDivision = RaceDivision.allCases.first { $0.shortCode == payload.div }
            ?? (payload.div.uppercased() == "DOUBLES" ? .doublesMixed : .openMen)
        let format = RaceFormat(rawValue: payload.fmt) ?? .fullRace
        let source: SessionSource = payload.src == "garmin" ? .garminConnectIQ : .appleWatch
        let resolvedCategory = payload.cat.flatMap(SessionCategory.init(rawValue:))

        let matchedReferenceSegments: [RaceSegmentPlan]? = {
            if let ref = referencePlan, ref.format == format, ref.segments.count == payload.segs.count {
                return ref.segments
            }
            return PacingEngine.generatePlan(
                name: payload.title,
                goalSeconds: TimeInterval(max(300, payload.goal)),
                division: division,
                format: format,
                archetype: .balancedHybrid
            ).segments
        }()

        let recorded: [RecordedSegment] = payload.segs.enumerated().map { idx, wire in
            let candidateByIndex = (matchedReferenceSegments?.indices.contains(idx) == true)
                ? matchedReferenceSegments?[idx]
                : nil
            let refSeg: RaceSegmentPlan? = if let byIdx = candidateByIndex, byIdx.kind.code == wire.c {
                byIdx
            } else {
                matchedReferenceSegments?.first { $0.kind.code == wire.c }
            }
            let kind = refSeg?.kind ?? decodeSegmentKind(code: wire.c)
            let normalizedHR: Int? = (wire.hr ?? 0) > 0 ? wire.hr : nil
            return RecordedSegment(
                id: "watch-\(idx + 1)",
                order: idx + 1,
                kind: kind,
                title: refSeg?.title ?? defaultTitle(for: kind, fallbackCode: wire.c),
                specLabel: refSeg?.specLabel ?? "",
                distanceMeters: refSeg?.distanceMeters ?? (kind.isRun ? 1000 : 0),
                targetDuration: refSeg?.targetDuration ?? TimeInterval(wire.a),
                actualDuration: TimeInterval(wire.a),
                averageHeartRate: normalizedHR
            )
        }

        return RaceSession(
            id: UUID(uuidString: payload.id) ?? UUID(),
            title: payload.title,
            date: Date(timeIntervalSince1970: payload.endedAtEpoch),
            division: division,
            format: format,
            source: source,
            targetDuration: TimeInterval(payload.goal),
            segments: recorded,
            category: resolvedCategory
        )
    }

    private static func defaultTitle(for kind: SegmentKind, fallbackCode: String) -> String {
        switch kind {
        case .run(let n): "Run \(n)"
        case .roxzone(let n): "Roxzone \(n)"
        case .station(let st): st.displayName
        case .recovery(let n): "Recovery \(n)"
        }
    }

    private static func decodeSegmentKind(code: String) -> SegmentKind {
        if code.hasPrefix("RC"), let n = Int(code.dropFirst(2)) {
            return .recovery(n)
        }
        if code.hasPrefix("R"), let n = Int(code.dropFirst()) {
            return .run(n)
        }
        if code.hasPrefix("TZ"), let n = Int(code.dropFirst(2)) {
            return .roxzone(n)
        }
        if let st = HybridStation.allCases.first(where: { $0.compactCode == code }) {
            return .station(st)
        }
        return .run(1)
    }
}
