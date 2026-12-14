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
