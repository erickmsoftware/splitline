import Foundation

// MARK: - Pacing & Compromised Drift Engine

public struct CompromisedDriftSummary: Codable, Hashable, Sendable {
    public let run1PaceSecPerKm: Double
    public let averageCompromisedPaceSecPerKm: Double
    public let averageDriftSecPerKm: Double
    public let worstTriggerStation: HybridStation?
    public let worstDriftSecPerKm: Double
    public let totalRoxzoneSeconds: TimeInterval
    public let biggestTimeLeakLabel: String
    public let estimatedSavableSeconds: TimeInterval

    public init(
        run1PaceSecPerKm: Double,
        averageCompromisedPaceSecPerKm: Double,
        averageDriftSecPerKm: Double,
        worstTriggerStation: HybridStation?,
        worstDriftSecPerKm: Double,
        totalRoxzoneSeconds: TimeInterval,
        biggestTimeLeakLabel: String,
        estimatedSavableSeconds: TimeInterval
    ) {
        self.run1PaceSecPerKm = run1PaceSecPerKm
        self.averageCompromisedPaceSecPerKm = averageCompromisedPaceSecPerKm
        self.averageDriftSecPerKm = averageDriftSecPerKm
        self.worstTriggerStation = worstTriggerStation
        self.worstDriftSecPerKm = worstDriftSecPerKm
        self.totalRoxzoneSeconds = totalRoxzoneSeconds
        self.biggestTimeLeakLabel = biggestTimeLeakLabel
        self.estimatedSavableSeconds = estimatedSavableSeconds
    }
}

public struct CompromisedRunSplitStrategy: Codable, Hashable, Sendable {
    public let runNumber: Int
    public let precedingStation: HybridStation?
    public let shockPhaseMeters: Int
    public let cruisePhaseMeters: Int
    public let shockPhaseTargetSeconds: TimeInterval
    public let cruisePhaseTargetSeconds: TimeInterval
    public let shockPaceSecPerKm: Double
    public let cruisePaceSecPerKm: Double
    public let shockPenaltySecPerKm: Double
    public let shockHeadline: String
    public let shockCue: String
    public let settleCue: String

    public init(
        runNumber: Int,
        precedingStation: HybridStation?,
        shockPhaseMeters: Int,
        cruisePhaseMeters: Int,
        shockPhaseTargetSeconds: TimeInterval,
        cruisePhaseTargetSeconds: TimeInterval,
        shockPaceSecPerKm: Double,
        cruisePaceSecPerKm: Double,
        shockPenaltySecPerKm: Double,
        shockHeadline: String,
        shockCue: String,
        settleCue: String
    ) {
        self.runNumber = runNumber
        self.precedingStation = precedingStation
        self.shockPhaseMeters = shockPhaseMeters
        self.cruisePhaseMeters = cruisePhaseMeters
        self.shockPhaseTargetSeconds = shockPhaseTargetSeconds
        self.cruisePhaseTargetSeconds = cruisePhaseTargetSeconds
        self.shockPaceSecPerKm = shockPaceSecPerKm
        self.cruisePaceSecPerKm = cruisePaceSecPerKm
        self.shockPenaltySecPerKm = shockPenaltySecPerKm
        self.shockHeadline = shockHeadline
        self.shockCue = shockCue
        self.settleCue = settleCue
    }
}

public enum PacingEngine {
    public static func generatePlan(
        name: String = "Target Race Plan",
        goalSeconds: TimeInterval,
        division: RaceDivision,
        format: RaceFormat,
        archetype: AthleteArchetype,
        useMetricUnits: Bool = true,
        customOverrides: [String: TimeInterval] = [:]
    ) -> RacePlan {
        let clampedGoal = max(600, goalSeconds.rounded())
        let blueprint = buildBlueprint(format: format)

        // 1. Compute Roxzone total and individual transition targets
        let roxCount = blueprint.filter { $0.isRoxzone }.count
        let roxBudget = clampedGoal * (format == .compromisedIntervals ? 0.04 : archetype.roxzoneShareOfGoal)
        let perRoxSeconds = roxCount > 0 ? (roxBudget / Double(roxCount)) : 0

        // 2. Remaining active budget split between Runs and Stations
        let activeBudget = max(300, clampedGoal - (perRoxSeconds * Double(roxCount)))

        // Adjust run share slightly by division station demand
        let divisionStationPull = (division.stationDifficultyFactor - 1.0) * 0.04
        let runShare = min(0.66, max(0.42, archetype.runShareOfActiveTime - divisionStationPull))
        let runBudget = activeBudget * runShare
        let stationBudget = activeBudget - runBudget

        // 3. Compute run weights including physiological compromised decay
        let runSegments = blueprint.filter { $0.isRun }
        let runWeights = computeRunWeights(blueprint: blueprint, archetype: archetype)
        let totalRunWeight = runWeights.values.reduce(0, +)

        // Baseline fresh Run 1 pace for reporting compromised penalties
        let firstRunWeight = runWeights[runSegments.first?.code ?? "R1"] ?? 1.0
        let baselineRun1Seconds = totalRunWeight > 0 ? runBudget * (firstRunWeight / totalRunWeight) : 240

        // 4. Compute station weights
        let stationSegments = blueprint.filter { $0.isStation }
        var stationWeights: [String: Double] = [:]
        for seg in stationSegments {
            if case .station(let st) = seg {
                stationWeights[seg.code] = st.baselineShareWeight * division.stationDifficultyFactor
            }
        }
        let totalStationWeight = stationWeights.values.reduce(0, +)

        // 5. Build initial unadjusted durations
        var rawSegments: [RaceSegmentPlan] = []
        for (idx, kind) in blueprint.enumerated() {
            let order = idx + 1
            let id = "\(format.rawValue)-\(kind.code)"
            switch kind {
            case .run(let num):
                let dist = (format == .halfSim && num > 4) ? 500 : 1000
                let w = runWeights[kind.code] ?? 1.0
                let raw = totalRunWeight > 0 ? runBudget * (w / totalRunWeight) : 240
                let penalty = max(0, raw - baselineRun1Seconds)
                let overridden = customOverrides[id]
                rawSegments.append(
                    RaceSegmentPlan(
                        id: id,
                        order: order,
                        kind: kind,
                        title: "Run \(num)",
                        specLabel: useMetricUnits ? "1,000 m" : "0.62 mi",
                        distanceMeters: dist,
                        targetDuration: overridden ?? raw,
                        baselinePaceSecPerKm: baselineRun1Seconds,
                        compromisedPenaltySecPerKm: penalty,
                        isCustomOverride: overridden != nil
                    )
                )
            case .roxzone(let num):
                let overridden = customOverrides[id]
                rawSegments.append(
                    RaceSegmentPlan(
                        id: id,
                        order: order,
                        kind: kind,
                        title: "Roxzone \(num)",
                        specLabel: "Transition",
                        distanceMeters: 0,
                        targetDuration: overridden ?? perRoxSeconds,
                        isCustomOverride: overridden != nil
                    )
                )
            case .station(let st):
                let w = stationWeights[kind.code] ?? 1.0
                let raw = totalStationWeight > 0 ? stationBudget * (w / totalStationWeight) : 180
                let overridden = customOverrides[id]
                rawSegments.append(
                    RaceSegmentPlan(
                        id: id,
                        order: order,
                        kind: kind,
                        title: st.displayName,
                        specLabel: division.stationSpec(for: st, useMetric: useMetricUnits),
                        distanceMeters: 0,
                        targetDuration: overridden ?? raw,
                        isCustomOverride: overridden != nil
                    )
                )
            case .recovery(let num):
                let overridden = customOverrides[id]
                rawSegments.append(
                    RaceSegmentPlan(
                        id: id,
                        order: order,
                        kind: kind,
                        title: "Recovery \(num)",
                        specLabel: "Easy Walk",
                        distanceMeters: 150,
                        targetDuration: overridden ?? 60,
                        isCustomOverride: overridden != nil
                    )
                )
            }
        }

        // 6. Rebalance non-overridden segments if overrides shifted the sum, then round preserving exact goalSeconds
        let normalized = normalizeToExactGoal(segments: rawSegments, goalSeconds: clampedGoal)
        let recomputedGoal = normalized.reduce(0.0) { $0 + $1.targetDuration }

        return RacePlan(
            name: name,
            division: division,
            format: format,
            archetype: archetype,
            goalSeconds: recomputedGoal,
            segments: normalized
        )
    }

    public static func analyzeDrift(session: RaceSession) -> CompromisedDriftSummary {
        let runs = session.segments.filter { $0.kind.isRun }.sorted { $0.order < $1.order }
        let run1Pace = runs.first?.paceSecPerKm ?? 270
        let subsequentRuns = Array(runs.dropFirst())
        let subsequentPaces = subsequentRuns.compactMap(\.paceSecPerKm)
        let avgCompromisedPace: Double
        if subsequentPaces.isEmpty {
            avgCompromisedPace = run1Pace
        } else {
            avgCompromisedPace = subsequentPaces.reduce(0, +) / Double(subsequentPaces.count)
        }
        let avgDrift = avgCompromisedPace - run1Pace

        // Identify worst trigger station (station immediately preceding the slowest compromised run)
        var worstStation: HybridStation?
        var worstDrift: Double = 0
        for run in subsequentRuns {
            guard let pace = run.paceSecPerKm else { continue }
            let drift = pace - run1Pace
            if drift > worstDrift {
                worstDrift = drift
                let precedingStation = session.segments
                    .filter { $0.order < run.order && $0.kind.isStation }
                    .max { $0.order < $1.order }
                if let st = precedingStation?.kind.stationValue {
                    worstStation = st
                }
            }
        }

        let roxTotal = session.totalRoxzoneDuration
        let runOver = session.segments.filter { $0.kind.isRun }.reduce(0.0) { $0 + $1.delta }
        let stationOver = session.segments.filter { $0.kind.isStation }.reduce(0.0) { $0 + $1.delta }
        let roxOver = session.segments.filter { $0.kind.isRoxzone }.reduce(0.0) { $0 + $1.delta }
        let slowestStation = session.segments.filter { $0.kind.isStation }.max { $0.delta < $1.delta }?.kind.stationValue

        let biggestLeak: String
        let savable: TimeInterval
        if roxOver >= runOver && roxOver >= stationOver && roxOver > 15 {
            biggestLeak = "Roxzone Transitions"
            savable = max(30, roxOver * 0.75)
        } else if stationOver >= runOver && stationOver > 15 {
            biggestLeak = (slowestStation ?? worstStation).map { "\($0.shortName) Execution" } ?? "Station Execution"
            savable = max(35, stationOver * 0.65)
        } else if runOver > 15 {
            biggestLeak = worstStation.map { "Post-\($0.shortName) Run Drift" } ?? "Late Run Pacing"
            savable = max(40, runOver * 0.6)
        } else {
            biggestLeak = "Roxzone Tightening"
            savable = max(25, roxTotal * 0.18)
        }

        return CompromisedDriftSummary(
            run1PaceSecPerKm: run1Pace,
            averageCompromisedPaceSecPerKm: avgCompromisedPace,
            averageDriftSecPerKm: avgDrift,
            worstTriggerStation: worstStation,
            worstDriftSecPerKm: worstDrift,
            totalRoxzoneSeconds: roxTotal,
            biggestTimeLeakLabel: biggestLeak,
            estimatedSavableSeconds: savable.rounded()
        )
    }

    /// Computes a two-phase pacing strategy for a run leg: the initial 300m "physiological shock absorber"
    /// after heavy functional stations, followed by a steady cruise settle phase.
    public static func compromisedRunStrategy(
        for segment: RaceSegmentPlan,
        in plan: RacePlan,
        useMetricUnits: Bool = true
    ) -> CompromisedRunSplitStrategy? {
        guard case .run(let runNum) = segment.kind,
              segment.distanceMeters >= 500,
              segment.targetDuration >= 60 else {
            return nil
        }

        var precedingStation: HybridStation?
        if let idx = plan.segments.firstIndex(where: { $0.id == segment.id }), idx > 0 {
            for back in stride(from: idx - 1, through: 0, by: -1) {
                if case .station(let st) = plan.segments[back].kind {
                    precedingStation = st
                    break
                }
                if plan.segments[back].kind.isRun { break }
            }
        }

        let shockMeters = min(300, Int((Double(segment.distanceMeters) * 0.30).rounded()))
        let cruiseMeters = max(100, segment.distanceMeters - shockMeters)
        let shockFraction = Double(shockMeters) / Double(segment.distanceMeters)

        let isLowImpactAdapted = segment.title.localizedCaseInsensitiveContains("Low-Impact")
            || segment.specLabel.localizedCaseInsensitiveContains("Walk / Bike")
        if isLowImpactAdapted {
            let shockSeconds = min(max(20, (segment.targetDuration * 0.30).rounded()), max(20, segment.targetDuration - 20))
            let cruiseSeconds = max(20, segment.targetDuration - shockSeconds)
            let shockPace = shockSeconds / (Double(shockMeters) / 1000.0)
            let cruisePace = cruiseSeconds / (Double(cruiseMeters) / 1000.0)
            return CompromisedRunSplitStrategy(
                runNumber: runNum,
                precedingStation: precedingStation,
                shockPhaseMeters: shockMeters,
                cruisePhaseMeters: cruiseMeters,
                shockPhaseTargetSeconds: shockSeconds,
                cruisePhaseTargetSeconds: cruiseSeconds,
                shockPaceSecPerKm: shockPace,
                cruisePaceSecPerKm: cruisePace,
                shockPenaltySecPerKm: 0,
                shockHeadline: "Easy Start · Joint-Safe",
                shockCue: "Keep cadence light and pain-free on bike or brisk walk — protect knees and tendons.",
                settleCue: "Warm and loose — settle into smooth Zone 2–3 aerobic rhythm."
            )
        }

        if let station = precedingStation {
            let totalPenalty = max(4.0, segment.compromisedPenaltySecPerKm ?? (station.compromisedRunPenaltyWeight * 9.0))
            let baseShock = segment.targetDuration * shockFraction
            let extraShockSec = min(segment.targetDuration * 0.12, max(2.0, (totalPenalty * 0.30 * 0.65).rounded()))
            let shockSeconds = min(segment.targetDuration - 25, max(20, (baseShock + extraShockSec).rounded()))
            let cruiseSeconds = max(20, segment.targetDuration - shockSeconds)
            let shockPace = shockSeconds / (Double(shockMeters) / 1000.0)
            let cruisePace = cruiseSeconds / (Double(cruiseMeters) / 1000.0)
            let shockPenalty = max(0, shockPace - cruisePace)

            let copy = shockCopy(for: station, shockMeters: shockMeters, useMetricUnits: useMetricUnits)
            return CompromisedRunSplitStrategy(
                runNumber: runNum,
                precedingStation: station,
                shockPhaseMeters: shockMeters,
                cruisePhaseMeters: cruiseMeters,
                shockPhaseTargetSeconds: shockSeconds,
                cruisePhaseTargetSeconds: cruiseSeconds,
                shockPaceSecPerKm: shockPace,
                cruisePaceSecPerKm: cruisePace,
                shockPenaltySecPerKm: shockPenalty,
                shockHeadline: copy.headline,
                shockCue: copy.shockCue,
                settleCue: copy.settleCue
            )
        } else {
            let rawShock = (segment.targetDuration * shockFraction + 2).rounded()
            let shockSeconds = min(max(15, rawShock), max(15, segment.targetDuration - 20))
            let cruiseSeconds = max(15, segment.targetDuration - shockSeconds)
            let shockPace = shockSeconds / (Double(shockMeters) / 1000.0)
            let cruisePace = cruiseSeconds / (Double(cruiseMeters) / 1000.0)
            let distLabel = useMetricUnits ? "\(shockMeters)m" : "0.19 mi"
            return CompromisedRunSplitStrategy(
                runNumber: runNum,
                precedingStation: nil,
                shockPhaseMeters: shockMeters,
                cruisePhaseMeters: cruiseMeters,
                shockPhaseTargetSeconds: shockSeconds,
                cruisePhaseTargetSeconds: cruiseSeconds,
                shockPaceSecPerKm: shockPace,
                cruisePaceSecPerKm: cruisePace,
                shockPenaltySecPerKm: 0,
                shockHeadline: "Opening \(distLabel) Control",
                shockCue: "Smooth, tall posture — hold back 3s early so Runs 5–8 stay fast.",
                settleCue: "Settled into clean cruise rhythm — breathe 2-in, 2-out."
            )
        }
    }

    private static func shockCopy(
        for station: HybridStation,
        shockMeters: Int,
        useMetricUnits: Bool
    ) -> (headline: String, shockCue: String, settleCue: String) {
        let distTag = useMetricUnits ? "\(shockMeters)m" : "0.19 mi"
        switch station {
        case .sledPush:
            return (
                "Post-Sled \(distTag) Reset",
                "Short quick steps out of the exit chute — let quad lactate clear before opening stride.",
                "Quads flushed — lengthen smoothly into target cruise pace."
            )
        case .sandbagLunges:
            return (
                "Post-Lunge \(distTag) Reset",
                "Keep cadence quick and upright; avoid over-striding on heavy glutes and quads.",
                "Stride elasticity is back — lock your race cruise rhythm."
            )
        case .burpeeBroadJump:
            return (
                "Post-Burpee \(distTag) Reset",
                "Relax shoulders and take two deep nasal inhales to drop HR after floor jumps.",
                "Heart rate settling — roll smoothly into target lap pace."
            )
        case .sledPull:
            return (
                "Post-Pull \(distTag) Reset",
                "Shake out forearms and open your chest for full diaphragm expansion.",
                "Grip and breathing reset — hold even rhythm down the track."
            )
        case .farmersCarry:
            return (
                "Post-Carry \(distTag) Reset",
                "Relax traps and swing arms loosely to unload upper back tension.",
                "Posture tall — lock target cruise pace to the finish chute."
            )
        case .row:
            return (
                "Post-Row \(distTag) Reset",
                "Stand tall early after seated rowing to open hip flexors smoothly.",
                "Hips open — hold steady turnover for the remaining run."
            )
        case .skiErg:
            return (
                "Post-Ski \(distTag) Reset",
                "Soft rhythm for the first minute — keep core braced, arms loose.",
                "Rhythm locked — settle on target run splits."
            )
        case .wallBalls:
            return (
                "Final \(distTag) Flush",
                "Smooth light cadence — flush late-stage leg fatigue cleanly.",
                "Lock steady form all the way home."
            )
        }
    }

    // MARK: - Private Helpers

    private static func buildBlueprint(format: RaceFormat) -> [SegmentKind] {
        switch format {
        case .fullRace, .doubles:
            var list: [SegmentKind] = []
            for i in 1...8 {
                list.append(.run(i))
                list.append(.roxzone(i))
                if let station = HybridStation(rawValue: i) {
                    list.append(.station(station))
                }
            }
            return list
        case .halfSim:
            let stations: [HybridStation] = [.skiErg, .sledPush, .row, .wallBalls]
            var list: [SegmentKind] = []
            for (idx, st) in stations.enumerated() {
                list.append(.run(idx + 1))
                list.append(.roxzone(idx + 1))
                list.append(.station(st))
            }
            return list
        case .compromisedIntervals:
            let stations: [HybridStation] = [.sledPush, .burpeeBroadJump, .farmersCarry, .sandbagLunges]
            var list: [SegmentKind] = []
            for (idx, st) in stations.enumerated() {
                list.append(.station(st))
                list.append(.roxzone(idx + 1))
                list.append(.run(idx + 1))
            }
            return list
        }
    }

    private static func computeRunWeights(blueprint: [SegmentKind], archetype: AthleteArchetype) -> [String: Double] {
        var weights: [String: Double] = [:]
        var cumulativePenalty = 0.0
        let sensitivity: Double = switch archetype {
        case .strongRunner: 0.030
        case .balancedHybrid: 0.042
        case .strengthHeavy: 0.055
        }

        for (index, kind) in blueprint.enumerated() {
            if case .run = kind {
                // Check previous station if any
                if index > 0 {
                    for back in stride(from: index - 1, through: 0, by: -1) {
                        if case .station(let prevStation) = blueprint[back] {
                            cumulativePenalty += prevStation.compromisedRunPenaltyWeight * sensitivity
                            break
                        }
                        if case .run = blueprint[back] { break }
                    }
                }
                weights[kind.code] = 1.0 + min(0.28, cumulativePenalty)
            }
        }
        return weights
    }

    private static func normalizeToExactGoal(segments: [RaceSegmentPlan], goalSeconds: TimeInterval) -> [RaceSegmentPlan] {
        guard !segments.isEmpty else { return [] }
        let targetTotal = Int(goalSeconds.rounded())
        var result = segments

        let lockedSum = result.filter(\.isCustomOverride).reduce(0) { $0 + Int($1.targetDuration.rounded()) }
        let unlockedIndices = result.indices.filter { !result[$0].isCustomOverride }

        if unlockedIndices.isEmpty {
            // If every single segment is overridden, scale all proportionally
            let currentSum = result.reduce(0.0) { $0 + $1.targetDuration }
            let scale = currentSum > 0 ? Double(targetTotal) / currentSum : 1.0
            for i in result.indices {
                result[i].targetDuration = max(5, (result[i].targetDuration * scale).rounded())
            }
        } else {
            let remainingBudget = max(unlockedIndices.count * 5, targetTotal - lockedSum)
            let unlockedRawSum = unlockedIndices.reduce(0.0) { $0 + result[$1].targetDuration }
            let scale = unlockedRawSum > 0 ? Double(remainingBudget) / unlockedRawSum : 1.0
            for i in unlockedIndices {
                result[i].targetDuration = max(5, (result[i].targetDuration * scale).rounded())
            }
        }

        // Distribute rounding remainder +/- 1s across largest non-locked run/station segments
        let currentRoundedSum = result.reduce(0) { $0 + Int($1.targetDuration.rounded()) }
        var diff = targetTotal - currentRoundedSum
        let adjustable = (unlockedIndices.isEmpty ? Array(result.indices) : unlockedIndices)
            .sorted { result[$0].targetDuration > result[$1].targetDuration }

        var cursor = 0
        while diff != 0 && !adjustable.isEmpty {
            let idx = adjustable[cursor % adjustable.count]
            if diff > 0 {
                result[idx].targetDuration += 1
                diff -= 1
            } else if result[idx].targetDuration > 5 {
                result[idx].targetDuration -= 1
                diff += 1
            }
            cursor += 1
            if cursor > adjustable.count * 100 { break }
        }

        return result
    }
}
