import Foundation

public struct SegmentComparisonRow: Identifiable, Hashable, Sendable {
    public let id: String
    public let code: String
    public let title: String
    public let kind: SegmentKind
    public let newerDuration: TimeInterval
    public let olderDuration: TimeInterval
    /// Negative means newer session was faster (improved).
    public let deltaSeconds: TimeInterval
    public let newerHR: Int?
    public let olderHR: Int?

    public init(
        id: String,
        code: String,
        title: String,
        kind: SegmentKind,
        newerDuration: TimeInterval,
        olderDuration: TimeInterval,
        newerHR: Int?,
        olderHR: Int?
    ) {
        self.id = id
        self.code = code
        self.title = title
        self.kind = kind
        self.newerDuration = newerDuration
        self.olderDuration = olderDuration
        self.deltaSeconds = newerDuration - olderDuration
        self.newerHR = newerHR
        self.olderHR = olderHR
    }
}

public struct RaceComparisonSummary: Hashable, Sendable {
    public let newer: RaceSession
    public let older: RaceSession
    public let totalDelta: TimeInterval
    public let runDelta: TimeInterval
    public let stationDelta: TimeInterval
    public let roxzoneDelta: TimeInterval
    public let driftDeltaSecPerKm: Double
    public let biggestGainLabel: String
    public let biggestGainSeconds: TimeInterval
    public let biggestRegressionLabel: String
    public let biggestRegressionSeconds: TimeInterval
    public let rows: [SegmentComparisonRow]

    public init(
        newer: RaceSession,
        older: RaceSession,
        totalDelta: TimeInterval,
        runDelta: TimeInterval,
        stationDelta: TimeInterval,
        roxzoneDelta: TimeInterval,
        driftDeltaSecPerKm: Double,
        biggestGainLabel: String,
        biggestGainSeconds: TimeInterval,
        biggestRegressionLabel: String,
        biggestRegressionSeconds: TimeInterval,
        rows: [SegmentComparisonRow]
    ) {
        self.newer = newer
        self.older = older
        self.totalDelta = totalDelta
        self.runDelta = runDelta
        self.stationDelta = stationDelta
        self.roxzoneDelta = roxzoneDelta
        self.driftDeltaSecPerKm = driftDeltaSecPerKm
        self.biggestGainLabel = biggestGainLabel
        self.biggestGainSeconds = biggestGainSeconds
        self.biggestRegressionLabel = biggestRegressionLabel
        self.biggestRegressionSeconds = biggestRegressionSeconds
        self.rows = rows
    }
}

public enum RaceComparisonEngine {
    public static func compare(newer: RaceSession, older: RaceSession) -> RaceComparisonSummary {
        var olderQueueByCode: [String: [RecordedSegment]] = [:]
        for seg in older.segments.sorted(by: { $0.order < $1.order }) {
            olderQueueByCode[seg.kind.code, default: []].append(seg)
        }

        var rows: [SegmentComparisonRow] = []
        for (idx, newerSeg) in newer.segments.enumerated() {
            var queue = olderQueueByCode[newerSeg.kind.code] ?? []
            guard !queue.isEmpty else { continue }
            let olderSeg = queue.removeFirst()
            olderQueueByCode[newerSeg.kind.code] = queue
            rows.append(
                SegmentComparisonRow(
                    id: "\(newerSeg.id)-\(idx)",
                    code: newerSeg.kind.code,
                    title: newerSeg.title,
                    kind: newerSeg.kind,
                    newerDuration: newerSeg.actualDuration,
                    olderDuration: olderSeg.actualDuration,
                    newerHR: newerSeg.averageHeartRate,
                    olderHR: olderSeg.averageHeartRate
                )
            )
        }

        let totalDelta = newer.totalDuration - older.totalDuration
        let runDelta = newer.totalRunDuration - older.totalRunDuration
        let stationDelta = newer.totalStationDuration - older.totalStationDuration
        let roxzoneDelta = newer.totalRoxzoneDuration - older.totalRoxzoneDuration

        let newerDrift = PacingEngine.analyzeDrift(session: newer).averageDriftSecPerKm
        let olderDrift = PacingEngine.analyzeDrift(session: older).averageDriftSecPerKm

        let bestGain = rows.min { $0.deltaSeconds < $1.deltaSeconds }
        let worstRegression = rows.max { $0.deltaSeconds < $1.deltaSeconds }

        return RaceComparisonSummary(
            newer: newer,
            older: older,
            totalDelta: totalDelta,
            runDelta: runDelta,
            stationDelta: stationDelta,
            roxzoneDelta: roxzoneDelta,
            driftDeltaSecPerKm: newerDrift - olderDrift,
            biggestGainLabel: bestGain?.title ?? "Overall Pacing",
            biggestGainSeconds: bestGain?.deltaSeconds ?? 0,
            biggestRegressionLabel: worstRegression?.title ?? "None",
            biggestRegressionSeconds: worstRegression?.deltaSeconds ?? 0,
            rows: rows
        )
    }
}
