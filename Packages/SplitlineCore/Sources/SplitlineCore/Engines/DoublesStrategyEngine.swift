import Foundation

// MARK: - Doubles Partner Strategist & Station Handoff Planner

public enum DoublesSplitPreset: String, Codable, CaseIterable, Identifiable, Sendable {
    case even5050
    case strengthPartnerA
    case cardioPartnerA
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .even5050: "Even 50 / 50"
        case .strengthPartnerA: "A: Sleds & Carries"
        case .cardioPartnerA: "A: Longer Ergs"
        case .custom: "Custom"
        }
    }
}

public struct DoublesStationAllocation: Identifiable, Hashable, Codable, Sendable {
    public let id: Int
    public let station: HybridStation
    public let partnerASharePercent: Int
    public let partnerBSharePercent: Int
    public let partnerAWorkLabel: String
    public let partnerBWorkLabel: String
    public let handoffCue: String
    public let estimatedStationSeconds: TimeInterval

    public init(
        id: Int,
        station: HybridStation,
        partnerASharePercent: Int,
        partnerBSharePercent: Int,
        partnerAWorkLabel: String,
        partnerBWorkLabel: String,
        handoffCue: String,
        estimatedStationSeconds: TimeInterval
    ) {
        self.id = id
        self.station = station
        self.partnerASharePercent = partnerASharePercent
        self.partnerBSharePercent = partnerBSharePercent
        self.partnerAWorkLabel = partnerAWorkLabel
        self.partnerBWorkLabel = partnerBWorkLabel
        self.handoffCue = handoffCue
        self.estimatedStationSeconds = estimatedStationSeconds
    }
}

public struct DoublesGamePlan: Hashable, Codable, Sendable {
    public let partnerAName: String
    public let partnerBName: String
    public let partnerAStyle: AthleteArchetype
    public let partnerBStyle: AthleteArchetype
    public let division: RaceDivision
    public let goalSeconds: TimeInterval
    public let projectedRunPaceSecPerKm: Double
    public let allocations: [DoublesStationAllocation]
    public let teamSummary: String

    public init(
        partnerAName: String,
        partnerBName: String,
        partnerAStyle: AthleteArchetype,
        partnerBStyle: AthleteArchetype,
        division: RaceDivision,
        goalSeconds: TimeInterval,
        projectedRunPaceSecPerKm: Double,
        allocations: [DoublesStationAllocation],
        teamSummary: String
    ) {
        self.partnerAName = partnerAName
        self.partnerBName = partnerBName
        self.partnerAStyle = partnerAStyle
        self.partnerBStyle = partnerBStyle
        self.division = division
        self.goalSeconds = goalSeconds
        self.projectedRunPaceSecPerKm = projectedRunPaceSecPerKm
        self.allocations = allocations
        self.teamSummary = teamSummary
    }
}

public enum DoublesStrategyEngine: Sendable {
    public static func recommendedShares(
        preset: DoublesSplitPreset,
        styleA: AthleteArchetype,
        styleB: AthleteArchetype
    ) -> [HybridStation: Int] {
        var result: [HybridStation: Int] = [:]
        for station in HybridStation.allCases {
            switch preset {
            case .even5050:
                result[station] = 50
            case .strengthPartnerA:
                switch station {
                case .sledPush, .sledPull, .farmersCarry, .sandbagLunges:
                    result[station] = 70
                case .skiErg, .row:
                    result[station] = 40
                case .burpeeBroadJump, .wallBalls:
                    result[station] = 50
                }
            case .cardioPartnerA:
                switch station {
                case .skiErg, .row, .burpeeBroadJump:
                    result[station] = 65
                case .sledPush, .sledPull:
                    result[station] = 40
                case .farmersCarry, .sandbagLunges, .wallBalls:
                    result[station] = 50
                }
            case .custom:
                // Use style synergy baseline
                if styleA == .strengthHeavy && styleB == .strongRunner {
                    result[station] = (station == .sledPush || station == .sledPull || station == .sandbagLunges) ? 70 : 40
                } else if styleA == .strongRunner && styleB == .strengthHeavy {
                    result[station] = (station == .skiErg || station == .row || station == .burpeeBroadJump) ? 65 : 35
                } else {
                    result[station] = 50
                }
            }
        }
        return result
    }

    public static func buildGamePlan(
        partnerAName: String,
        partnerBName: String,
        styleA: AthleteArchetype,
        styleB: AthleteArchetype,
        division: RaceDivision,
        goalSeconds: TimeInterval,
        useMetric: Bool = true,
        preset: DoublesSplitPreset = .even5050,
        customShares: [HybridStation: Int] = [:]
    ) -> DoublesGamePlan {
        let nameA = partnerAName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Partner A" : partnerAName
        let nameB = partnerBName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Partner B" : partnerBName

        let effectiveDiv: RaceDivision = (division == .doublesWomen || division == .doublesMixed || division == .doublesMen)
            ? division
            : .doublesMixed

        let plan = PacingEngine.generatePlan(
            name: "\(nameA) & \(nameB)",
            goalSeconds: max(2700, goalSeconds),
            division: effectiveDiv,
            format: .doubles,
            archetype: .balancedHybrid,
            useMetricUnits: useMetric
        )

        let defaults = recommendedShares(preset: preset, styleA: styleA, styleB: styleB)

        let allocations: [DoublesStationAllocation] = HybridStation.allCases.map { station in
            let rawA = customShares[station] ?? defaults[station] ?? 50
            let shareA = max(10, min(90, rawA))
            let shareB = 100 - shareA
            let stationTarget = plan.segments.first(where: { $0.kind.stationValue == station })?.targetDuration ?? 160
            let (labelA, labelB, cue) = workLabels(
                station: station,
                shareA: shareA,
                division: effectiveDiv,
                useMetric: useMetric,
                nameA: nameA,
                nameB: nameB
            )
            return DoublesStationAllocation(
                id: station.rawValue,
                station: station,
                partnerASharePercent: shareA,
                partnerBSharePercent: shareB,
                partnerAWorkLabel: labelA,
                partnerBWorkLabel: labelB,
                handoffCue: cue,
                estimatedStationSeconds: stationTarget
            )
        }

        let avgA = allocations.map(\.partnerASharePercent).reduce(0, +) / max(1, allocations.count)
        let lapLabel = useMetric ? "8× 1 km" : "8× 0.62 mi"
        let summary = "\(nameA) leads \(avgA)% of total station volume while \(nameB) takes \(100 - avgA)%. Run all \(lapLabel) laps side-by-side at \(SplitlineFormatters.formatPace(plan.averageRunPaceSecPerKm, useMetric: useMetric))."

        return DoublesGamePlan(
            partnerAName: nameA,
            partnerBName: nameB,
            partnerAStyle: styleA,
            partnerBStyle: styleB,
            division: effectiveDiv,
            goalSeconds: plan.goalSeconds,
            projectedRunPaceSecPerKm: plan.averageRunPaceSecPerKm,
            allocations: allocations,
            teamSummary: summary
        )
    }

    public static func buildLivePlan(from gamePlan: DoublesGamePlan, profile: AthleteProfile) -> RacePlan {
        let base = PacingEngine.generatePlan(
            name: "\(gamePlan.partnerAName) & \(gamePlan.partnerBName)",
            goalSeconds: gamePlan.goalSeconds,
            division: gamePlan.division,
            format: .doubles,
            archetype: gamePlan.partnerAStyle,
            useMetricUnits: profile.useMetricUnits
        )
        let allocationByStation = Dictionary(uniqueKeysWithValues: gamePlan.allocations.map { ($0.station, $0) })
        let enrichedSegments = base.segments.map { seg in
            guard let station = seg.kind.stationValue, let alloc = allocationByStation[station] else {
                return seg
            }
            return RaceSegmentPlan(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: "\(station.shortName) · \(alloc.partnerASharePercent)/\(alloc.partnerBSharePercent)",
                specLabel: "\(gamePlan.partnerAName): \(alloc.partnerAWorkLabel) · \(gamePlan.partnerBName): \(alloc.partnerBWorkLabel)",
                distanceMeters: seg.distanceMeters,
                targetDuration: seg.targetDuration,
                baselinePaceSecPerKm: seg.baselinePaceSecPerKm,
                compromisedPenaltySecPerKm: seg.compromisedPenaltySecPerKm,
                isCustomOverride: seg.isCustomOverride
            )
        }
        return RacePlan(
            name: "\(gamePlan.partnerAName) + \(gamePlan.partnerBName) Doubles",
            division: gamePlan.division,
            format: .doubles,
            archetype: gamePlan.partnerAStyle,
            goalSeconds: base.goalSeconds,
            segments: enrichedSegments,
            category: .doublesRace
        )
    }

    private static func workLabels(
        station: HybridStation,
        shareA: Int,
        division: RaceDivision,
        useMetric: Bool,
        nameA: String,
        nameB: String
    ) -> (String, String, String) {
        let pctA = Double(shareA) / 100.0
        switch station {
        case .skiErg, .row:
            if useMetric {
                let mA = Int(((1000.0 * pctA) / 50.0).rounded()) * 50
                let mB = 1000 - mA
                return ("\(mA) m", "\(mB) m", "Switch fast in ~3s at halfway marks (or 250 m bursts) with zero strap fumble.")
            } else {
                let ydA = Int(((1100.0 * pctA) / 50.0).rounded()) * 50
                let ydB = 1100 - ydA
                return ("\(ydA) yd", "\(ydB) yd", "Switch fast in ~3s at halfway marks (or 275 yd bursts) with zero strap fumble.")
            }
        case .sledPush, .sledPull:
            let lanesA = max(1, min(3, Int((4.0 * pctA).rounded())))
            let lanesB = 4 - lanesA
            let distLabel: (Int) -> String = { lanes in
                if useMetric {
                    let meters = Double(lanes) * 12.5
                    return meters.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(meters)) m" : String(format: "%.1f m", meters)
                } else {
                    return "\(lanes * 41) ft"
                }
            }
            return (
                "\(lanesA) lane\(lanesA == 1 ? "" : "s") (\(distLabel(lanesA)))",
                "\(lanesB) lane\(lanesB == 1 ? "" : "s") (\(distLabel(lanesB)))",
                "Non-working partner steps behind the sled cleanly at the turn line to swap instantly."
            )
        case .burpeeBroadJump:
            if useMetric {
                let mA = max(10, min(70, Int(((80.0 * pctA) / 5.0).rounded()) * 5))
                let mB = 80 - mA
                return ("\(mA) m", "\(mB) m", "Tag cleanly every 10–15 m so breathing stays steady for the next run.")
            } else {
                let ydA = max(10, min(75, Int(((88.0 * pctA) / 5.0).rounded()) * 5))
                let ydB = 88 - ydA
                return ("\(ydA) yd", "\(ydB) yd", "Tag cleanly every 15 yd so breathing stays steady for the next run.")
            }
        case .farmersCarry:
            if useMetric {
                let mA = max(25, min(175, Int(((200.0 * pctA) / 25.0).rounded()) * 25))
                let mB = 200 - mA
                return ("\(mA) m", "\(mB) m", "Keep handles warm—non-working partner walks closely to catch instant handoff before grip fails.")
            } else {
                let ydA = max(25, min(195, Int(((220.0 * pctA) / 25.0).rounded()) * 25))
                let ydB = 220 - ydA
                return ("\(ydA) yd", "\(ydB) yd", "Keep handles warm—non-working partner walks closely to catch instant handoff before grip fails.")
            }
        case .sandbagLunges:
            if useMetric {
                let mA = max(15, min(85, Int(((100.0 * pctA) / 5.0).rounded()) * 5))
                let mB = 100 - mA
                return ("\(mA) m", "\(mB) m", "Pass the sandbag waist-to-shoulder smoothly without letting it touch the floor.")
            } else {
                let ydA = max(15, min(95, Int(((110.0 * pctA) / 5.0).rounded()) * 5))
                let ydB = 110 - ydA
                return ("\(ydA) yd", "\(ydB) yd", "Pass the sandbag waist-to-shoulder smoothly without letting it touch the floor.")
            }
        case .wallBalls:
            let totalReps = division == .doublesWomen ? 75 : 100
            let rA = max(10, min(totalReps - 10, Int(((Double(totalReps) * pctA) / 5.0).rounded()) * 5))
            let rB = totalReps - rA
            return ("\(rA) reps", "\(rB) reps", "Trade fast sets of 10–15 reps so the ball stays off the floor and squat depth stays sharp (\(nameA) + \(nameB)).")
        }
    }
}
