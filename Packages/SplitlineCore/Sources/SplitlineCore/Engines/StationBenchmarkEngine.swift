import Foundation

// MARK: - Station PR Mining, Percentiles & Erg/Wall-Ball Calculators

public enum BenchmarkTier: String, Codable, Sendable {
    case elite = "ELITE · TOP 5%"
    case podium = "PODIUM · TOP 15%"
    case competitive = "COMPETITIVE · TOP 35%"
    case solid = "SOLID · TOP 65%"
    case building = "BUILDING"
}

public struct StationPRRecord: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let station: HybridStation
    public let bestDuration: TimeInterval?
    public let sourceLabel: String
    public let planTarget: TimeInterval?
    public let tier: BenchmarkTier?
    public let percentileEstimate: Int?
    public let deltaVsPlan: TimeInterval?

    public init(
        id: String,
        station: HybridStation,
        bestDuration: TimeInterval?,
        sourceLabel: String,
        planTarget: TimeInterval?,
        tier: BenchmarkTier?,
        percentileEstimate: Int?,
        deltaVsPlan: TimeInterval?
    ) {
        self.id = id
        self.station = station
        self.bestDuration = bestDuration
        self.sourceLabel = sourceLabel
        self.planTarget = planTarget
        self.tier = tier
        self.percentileEstimate = percentileEstimate
        self.deltaVsPlan = deltaVsPlan
    }
}

public struct BenchmarkOverview: Hashable, Codable, Sendable {
    public let records: [StationPRRecord]
    public let best1kRunSeconds: TimeInterval?
    public let bestFullRaceSeconds: TimeInterval?
    public let bestRoxzoneSeconds: TimeInterval?
    public let overallTier: BenchmarkTier
    public let strongestStation: HybridStation?
    public let biggestOpportunityStation: HybridStation?

    public init(
        records: [StationPRRecord],
        best1kRunSeconds: TimeInterval?,
        bestFullRaceSeconds: TimeInterval?,
        bestRoxzoneSeconds: TimeInterval?,
        overallTier: BenchmarkTier,
        strongestStation: HybridStation?,
        biggestOpportunityStation: HybridStation?
    ) {
        self.records = records
        self.best1kRunSeconds = best1kRunSeconds
        self.bestFullRaceSeconds = bestFullRaceSeconds
        self.bestRoxzoneSeconds = bestRoxzoneSeconds
        self.overallTier = overallTier
        self.strongestStation = strongestStation
        self.biggestOpportunityStation = biggestOpportunityStation
    }
}

public enum StationBenchmarkEngine: Sendable {
    public static func evaluate(
        sessions: [RaceSession],
        activePlan: RacePlan,
        division: RaceDivision,
        manualPRs: [Int: TimeInterval] = [:]
    ) -> BenchmarkOverview {
        var bestSessionStation: [HybridStation: TimeInterval] = [:]
        var best1kRun: TimeInterval?
        var bestFullRace: TimeInterval?
        var bestRoxzone: TimeInterval?

        let userIsTeam = (division == .doublesMen || division == .doublesWomen || division == .doublesMixed || division == .relay)
        let realSessions = sessions.filter { !$0.isDemoData }
        let pool = realSessions.isEmpty ? sessions : realSessions
        for session in pool {
            let categoryEligible = (session.category == .officialRaceSim || session.category == .trainingBrick || session.category == .doublesRace)
            guard categoryEligible else { continue }
            let sessionIsTeam = session.format == .doubles
                || session.division == .doublesMen
                || session.division == .doublesWomen
                || session.division == .doublesMixed
                || session.division == .relay
            guard sessionIsTeam == userIsTeam || realSessions.isEmpty else { continue }

            let stationCount = session.segments.filter(\.kind.isStation).count
            if session.format == .fullRace, stationCount >= 8, session.totalDuration >= 1800 {
                let total = session.totalDuration
                if bestFullRace.map({ total < $0 }) ?? true {
                    bestFullRace = total
                }
                let rox = session.totalRoxzoneDuration
                if rox > 0, bestRoxzone.map({ rox < $0 }) ?? true {
                    bestRoxzone = rox
                }
            }

            for seg in session.segments {
                if seg.kind.isRun, seg.distanceMeters >= 950, seg.actualDuration > 120 {
                    let normPace = seg.paceSecPerKm ?? seg.actualDuration
                    if best1kRun.map({ normPace < $0 }) ?? true {
                        best1kRun = normPace
                    }
                }
                if let st = seg.kind.stationValue, seg.actualDuration > 30 {
                    if bestSessionStation[st].map({ seg.actualDuration < $0 }) ?? true {
                        bestSessionStation[st] = seg.actualDuration
                    }
                }
            }
        }

        let records: [StationPRRecord] = HybridStation.allCases.map { station in
            let loggedBest = bestSessionStation[station]
            let manualBest = manualPRs[station.rawValue]
            let best: TimeInterval?
            let sourceLabel: String

            switch (loggedBest, manualBest) {
            case let (l?, m?):
                if m <= l {
                    best = m
                    sourceLabel = "MANUAL PR"
                } else {
                    best = l
                    sourceLabel = "RACE LOG"
                }
            case let (l?, nil):
                best = l
                sourceLabel = "RACE LOG"
            case let (nil, m?):
                best = m
                sourceLabel = "MANUAL PR"
            case (nil, nil):
                best = nil
                sourceLabel = "NO DATA"
            }

            let target = activePlan.segments.first(where: { $0.kind.stationValue == station })?.targetDuration
            let tierAndPct = best.map { classify(duration: $0, station: station, division: division) }
            let delta = (best != nil && target != nil) ? (best! - target!) : nil

            return StationPRRecord(
                id: "pr-\(station.rawValue)",
                station: station,
                bestDuration: best,
                sourceLabel: sourceLabel,
                planTarget: target,
                tier: tierAndPct?.0,
                percentileEstimate: tierAndPct?.1,
                deltaVsPlan: delta
            )
        }

        let validPcts = records.compactMap(\.percentileEstimate)
        let overallTier: BenchmarkTier
        if validPcts.isEmpty {
            overallTier = .building
        } else {
            let avgTopPct = Double(validPcts.reduce(0, +)) / Double(validPcts.count)
            overallTier = tier(forTopPercentile: Int(avgTopPct.rounded()))
        }

        let strongest = records
            .filter { $0.percentileEstimate != nil }
            .min { ($0.percentileEstimate ?? 99) < ($1.percentileEstimate ?? 99) }?
            .station

        let opportunity = records
            .filter { $0.deltaVsPlan != nil }
            .max { ($0.deltaVsPlan ?? -.infinity) < ($1.deltaVsPlan ?? -.infinity) }?
            .station

        return BenchmarkOverview(
            records: records,
            best1kRunSeconds: best1kRun,
            bestFullRaceSeconds: bestFullRace,
            bestRoxzoneSeconds: bestRoxzone,
            overallTier: overallTier,
            strongestStation: strongest,
            biggestOpportunityStation: opportunity
        )
    }

    public static func erg500mSplit(for1000mDuration seconds: TimeInterval) -> TimeInterval {
        max(60, seconds / 2.0)
    }

    public static func wallBallRepPlan(reps: Int, targetSeconds: TimeInterval) -> [Int] {
        let clampedReps = max(10, reps)
        let template: [Int]
        if clampedReps == 75 {
            if targetSeconds <= 210 {
                template = [30, 25, 20]
            } else if targetSeconds <= 300 {
                template = [25, 20, 15, 15]
            } else {
                template = [15, 15, 15, 15, 15]
            }
        } else if clampedReps == 100 {
            if targetSeconds <= 220 {
                template = [40, 30, 20, 10]
            } else if targetSeconds <= 275 {
                template = [30, 25, 20, 15, 10]
            } else if targetSeconds <= 350 {
                template = [20, 20, 15, 15, 15, 15]
            } else {
                template = [15, 15, 15, 15, 15, 15, 10]
            }
        } else {
            let sets = max(2, min(8, Int((Double(clampedReps) / 15.0).rounded())))
            let base = clampedReps / sets
            let rem = clampedReps % sets
            return (0..<sets).map { idx in base + (idx < rem ? 1 : 0) }
        }
        return template
    }

    private static func baselineCompetitiveMedian(for station: HybridStation) -> TimeInterval {
        switch station {
        case .skiErg: 250
        case .sledPush: 165
        case .sledPull: 225
        case .burpeeBroadJump: 265
        case .row: 255
        case .farmersCarry: 130
        case .sandbagLunges: 270
        case .wallBalls: 295
        }
    }

    private static func classify(
        duration: TimeInterval,
        station: HybridStation,
        division: RaceDivision
    ) -> (BenchmarkTier, Int) {
        let ergScale: Double = switch division {
        case .proMen: 0.94
        case .openWomen, .doublesWomen: 1.08
        case .proWomen: 1.02
        case .relay: 0.90
        default: 1.0
        }
        let divisionScale: Double = switch station {
        case .skiErg, .row: ergScale
        case .burpeeBroadJump: ergScale
        case .sledPush, .sledPull, .farmersCarry, .sandbagLunges, .wallBalls:
            division.stationDifficultyFactor
        }
        let median = baselineCompetitiveMedian(for: station) * divisionScale
        let ratio = duration / max(60, median)
        // Map ratio smoothly to Top-X% (lower = stronger, clamped 3...95).
        let rawPct = Int((35.0 * ratio * ratio).rounded())
        let pct = max(3, min(95, rawPct))
        return (tier(forTopPercentile: pct), pct)
    }

    private static func tier(forTopPercentile pct: Int) -> BenchmarkTier {
        switch pct {
        case ...8: .elite
        case 9...18: .podium
        case 19...38: .competitive
        case 39...65: .solid
        default: .building
        }
    }
}
