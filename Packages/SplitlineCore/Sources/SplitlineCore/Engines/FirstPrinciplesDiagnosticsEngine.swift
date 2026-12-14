import Foundation

// MARK: - First-Principles Physiology Diagnostics & Longevity Insights

public enum BottleneckDiagnosis: String, Codable, Hashable, Sendable {
    case centralAerobicDrift
    case peripheralMuscularFade
    case evenExecution
    case insufficientHRData

    public var badge: String {
        switch self {
        case .centralAerobicDrift: "CARDIO FADE"
        case .peripheralMuscularFade: "TIRED LEGS"
        case .evenExecution: "STEADY ENGINE"
        case .insufficientHRData: "ADD HEART RATE"
        }
    }
}

public struct CardiacDecouplingReport: Hashable, Codable, Sendable {
    public let firstHalfEF: Double
    public let secondHalfEF: Double
    public let decouplingPercent: Double
    public let bottleneckType: BottleneckDiagnosis
    public let headline: String
    public let detail: String

    public init(
        firstHalfEF: Double,
        secondHalfEF: Double,
        decouplingPercent: Double,
        bottleneckType: BottleneckDiagnosis,
        headline: String,
        detail: String
    ) {
        self.firstHalfEF = firstHalfEF
        self.secondHalfEF = secondHalfEF
        self.decouplingPercent = decouplingPercent
        self.bottleneckType = bottleneckType
        self.headline = headline
        self.detail = detail
    }
}

public struct TimeGainROIItem: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let category: String
    public let title: String
    public let recoverableSeconds: TimeInterval
    public let action: String

    public init(id: String, category: String, title: String, recoverableSeconds: TimeInterval, action: String) {
        self.id = id
        self.category = category
        self.title = title
        self.recoverableSeconds = recoverableSeconds
        self.action = action
    }
}

public struct TimeGainROIBreakdown: Hashable, Codable, Sendable {
    public let totalRecoverableSeconds: TimeInterval
    public let items: [TimeGainROIItem]

    public init(totalRecoverableSeconds: TimeInterval, items: [TimeGainROIItem]) {
        self.totalRecoverableSeconds = totalRecoverableSeconds
        self.items = items
    }
}

public struct HybridLongevitySnapshot: Hashable, Codable, Sendable {
    public let vo2Max: Double?
    public let vo2TierLabel: String
    public let polarizedGrade: String
    public let grayZonePercent: Int
    public let aerobicEfficiencyLabel: String
    public let weightTrendDeltaKg: Double?
    public let sledToBodyweightRatio: Double
    public let topRecommendation: String

    public init(
        vo2Max: Double?,
        vo2TierLabel: String,
        polarizedGrade: String,
        grayZonePercent: Int,
        aerobicEfficiencyLabel: String,
        weightTrendDeltaKg: Double?,
        sledToBodyweightRatio: Double,
        topRecommendation: String
    ) {
        self.vo2Max = vo2Max
        self.vo2TierLabel = vo2TierLabel
        self.polarizedGrade = polarizedGrade
        self.grayZonePercent = grayZonePercent
        self.aerobicEfficiencyLabel = aerobicEfficiencyLabel
        self.weightTrendDeltaKg = weightTrendDeltaKg
        self.sledToBodyweightRatio = sledToBodyweightRatio
        self.topRecommendation = topRecommendation
    }
}

public enum FirstPrinciplesDiagnosticsEngine: Sendable {
    /// Analyzes Run Efficiency Factor (Speed m/s ÷ HR) from first half to second half
    /// to separate central aerobic/heat/fueling drift from peripheral muscular fatigue.
    public static func analyzeCardiacDecoupling(session: RaceSession) -> CardiacDecouplingReport {
        let runs = session.segments
            .filter { $0.kind.isRun && $0.actualDuration > 10 && $0.distanceMeters > 0 }
            .sorted { $0.order < $1.order }

        let runsWithHR = runs.filter { ($0.averageHeartRate ?? 0) > 60 }
        guard runsWithHR.count >= 2 else {
            return CardiacDecouplingReport(
                firstHalfEF: 0,
                secondHalfEF: 0,
                decouplingPercent: 0,
                bottleneckType: .insufficientHRData,
                headline: "Add a watch or HR strap to see Cardio vs. Leg Fade",
                detail: "Comparing run speed to heart rate shows whether you slowed down from cardio/heat fatigue or tired legs."
            )
        }

        let mid = max(1, runsWithHR.count / 2)
        let firstHalf = Array(runsWithHR.prefix(mid))
        let secondHalf = Array(runsWithHR.dropFirst(mid))

        let ef1 = averageEF(for: firstHalf)
        let ef2 = averageEF(for: secondHalf)
        let hr1 = Double(firstHalf.compactMap(\.averageHeartRate).reduce(0, +)) / Double(firstHalf.count)
        let hr2 = Double(secondHalf.compactMap(\.averageHeartRate).reduce(0, +)) / Double(max(1, secondHalf.count))

        let pace1 = averagePaceSecPerKm(for: firstHalf)
        let pace2 = averagePaceSecPerKm(for: secondHalf)

        guard ef1 > 0 else {
            return CardiacDecouplingReport(
                firstHalfEF: 0,
                secondHalfEF: 0,
                decouplingPercent: 0,
                bottleneckType: .insufficientHRData,
                headline: "Add more run heart rate data to measure efficiency",
                detail: "Record at least two 1 km runs with heart rate data."
            )
        }

        let decoupling = ((ef1 - ef2) / ef1) * 100.0
        let roundedDecoupling = (decoupling * 10.0).rounded() / 10.0

        if decoupling >= 6.0 && (hr2 - hr1) >= 2.0 {
            return CardiacDecouplingReport(
                firstHalfEF: ef1,
                secondHalfEF: ef2,
                decouplingPercent: roundedDecoupling,
                bottleneckType: .centralAerobicDrift,
                headline: String(format: "%.1f%% cardio fade (HR climbed +%.0f bpm while slowing)", roundedDecoupling, hr2 - hr1),
                detail: "Your heart worked harder even as your pace slowed—usually caused by starting too fast, indoor heat, or under-hydrating."
            )
        } else if (pace2 - pace1) >= 12.0 && (hr2 - hr1) < 2.0 {
            let paceSuffix = "at steady HR"
            return CardiacDecouplingReport(
                firstHalfEF: ef1,
                secondHalfEF: ef2,
                decouplingPercent: roundedDecoupling,
                bottleneckType: .peripheralMuscularFade,
                headline: String(format: "Leg fatigue slowed runs (+%.0fs %@", pace2 - pace1, paceSuffix) + ")",
                detail: "Your heart rate stayed under control while your pace dropped—a classic sign of heavy legs after sleds and lunges."
            )
        } else if decoupling >= 6.0 {
            return CardiacDecouplingReport(
                firstHalfEF: ef1,
                secondHalfEF: ef2,
                decouplingPercent: roundedDecoupling,
                bottleneckType: .centralAerobicDrift,
                headline: String(format: "%.1f%% late-race efficiency fade", roundedDecoupling),
                detail: "Output per heartbeat drifted downward in the second half; steady opening pacing and cool hydration prevent this drop."
            )
        }

        return CardiacDecouplingReport(
            firstHalfEF: ef1,
            secondHalfEF: ef2,
            decouplingPercent: roundedDecoupling,
            bottleneckType: .evenExecution,
            headline: String(format: "Only %.1f%% fade — strong late-race pacing", max(0, roundedDecoupling)),
            detail: "Your pace-to-heart-rate efficiency stayed steady in the second half, showing smart race-day pacing."
        )
    }

    /// Ranks highest-ROI recoverable time buckets ("Cheapest Minutes PR") from cheapest effort to hardest.
    public static func analyzeTimeGainROI(
        session: RaceSession,
        division: RaceDivision,
        useMetricUnits: Bool = true
    ) -> TimeGainROIBreakdown {
        var items: [TimeGainROIItem] = []

        // 1. Roxzone discipline (target <= 20s per gate)
        let rox = session.segments.filter { $0.kind.isRoxzone }
        if !rox.isEmpty {
            let totalRox = rox.reduce(0.0) { $0 + $1.actualDuration }
            let eliteAvgCap = Double(rox.count) * 20.0
            let excess = max(0, totalRox - eliteAvgCap)
            if excess >= 15 {
                let save = (excess * 0.75).rounded()
                items.append(
                    TimeGainROIItem(
                        id: "roi-roxzone",
                        category: "EASY TIME GAIN · TRANSITIONS",
                        title: "Jog final 25 m & chute exits",
                        recoverableSeconds: save,
                        action: "Average \(Int((totalRox / Double(rox.count)).rounded()))s/transition → aim for ~22s to save \(SplitlineFormatters.formatClock(save)) with no extra fitness needed."
                    )
                )
            }
        }

        // 2. Opening-run overpacing tax
        let runs = session.segments.filter { $0.kind.isRun }.sorted { $0.order < $1.order }
        let runPaces = runs.compactMap(\.paceSecPerKm)
        if runs.count >= 4, runPaces.count >= 4 {
            let first2 = runs.prefix(2).compactMap(\.paceSecPerKm)
            let last2 = runs.suffix(2).compactMap(\.paceSecPerKm)
            let first2Avg = first2.isEmpty ? 0 : first2.reduce(0, +) / Double(first2.count)
            let last2Avg = last2.isEmpty ? 0 : last2.reduce(0, +) / Double(last2.count)
            if first2Avg > 0, last2Avg - first2Avg > 12 {
                let save = max(20, ((last2Avg - first2Avg) * Double(runs.count) * 0.25).rounded())
                let stepDrop = useMetricUnits ? "5s/km" : "8s/mi"
                items.append(
                    TimeGainROIItem(
                        id: "roi-pacing",
                        category: "PACING DISCIPLINE",
                        title: "Hold back \(stepDrop) on Runs 1–2",
                        recoverableSeconds: save,
                        action: "Starting at \(SplitlineFormatters.formatPace(first2Avg, useMetric: useMetricUnits)) slowed to \(SplitlineFormatters.formatPace(last2Avg, useMetric: useMetricUnits)); even pacing saves ~\(SplitlineFormatters.formatClock(save))."
                    )
                )
            }
        }

        // 3. Compromised drift cost
        let drift = PacingEngine.analyzeDrift(session: session)
        if let trigger = drift.worstTriggerStation, drift.worstDriftSecPerKm >= 8 {
            let save = max(20, (drift.worstDriftSecPerKm * 2.5).rounded())
            let runDist = useMetricUnits ? "800 m" : "0.5 mi"
            let driftVal = Int((useMetricUnits ? drift.worstDriftSecPerKm : drift.worstDriftSecPerKm * 1.60934).rounded())
            let unit = useMetricUnits ? "s/km" : "s/mi"
            items.append(
                TimeGainROIItem(
                    id: "roi-drift",
                    category: "TIRED-LEG RUNNING",
                    title: "Run stronger right after \(trigger.shortName)",
                    recoverableSeconds: save,
                    action: "Practice 3× (\(trigger.shortName) → \(runDist) steady run) drills to cut your +\(driftVal)\(unit) pace drop in half."
                )
            )
        }

        // 4. Slowest station vs plan target
        let stations = session.segments.filter { $0.kind.isStation }
        if let worst = stations.max(by: { $0.delta < $1.delta }), worst.delta > 10 {
            let save = max(15, (worst.delta * 0.65).rounded())
            items.append(
                TimeGainROIItem(
                    id: "roi-station",
                    category: "STATION TECHNIQUE",
                    title: "Trim extra rest breaks in \(worst.title)",
                    recoverableSeconds: save,
                    action: "Finished \(SplitlineFormatters.formatDelta(worst.delta)) off target. Keeping breaks to 5–6 seconds saves ~\(SplitlineFormatters.formatClock(save))."
                )
            )
        }

        if items.isEmpty {
            let paceBump = useMetricUnits ? "3s/km" : "5s/mi"
            let goalDist = useMetricUnits ? "10K" : "6.2 mi"
            items.append(
                TimeGainROIItem(
                    id: "roi-next-tier",
                    category: "SPEED BUILDING",
                    title: "Lower your \(goalDist) pace by \(paceBump)",
                    recoverableSeconds: 45,
                    action: "Your splits are already steady; building threshold running speed can shave ~0:45 off your race."
                )
            )
        }

        let sorted = items.sorted { $0.recoverableSeconds > $1.recoverableSeconds }
        let total = sorted.reduce(0.0) { $0 + $1.recoverableSeconds }
        return TimeGainROIBreakdown(totalRecoverableSeconds: total, items: sorted)
    }

    /// Evaluates year-round cardiovascular longevity, polarized quality, and bodyweight-relative power.
    public static func evaluateLongevity(
        profile: AthleteProfile,
        load: ConcurrentLoadSnapshot,
        sessions: [RaceSession],
        bodyHistory: [BodyMetricEntry]
    ) -> HybridLongevitySnapshot {
        let vo2 = load.latestVO2Max ?? profile.vo2Max
        let vo2Tier: String
        if let vo2 {
            if vo2 >= 54 {
                vo2Tier = "ELITE (\(String(format: "%.1f", vo2)))"
            } else if vo2 >= 46 {
                vo2Tier = "STRONG (\(String(format: "%.1f", vo2)))"
            } else if vo2 >= 39 {
                vo2Tier = "HEALTHY (\(String(format: "%.1f", vo2)))"
            } else {
                vo2Tier = "BUILDING (\(String(format: "%.1f", vo2)))"
            }
        } else {
            vo2Tier = "SYNC HEALTH / ADD VO2"
        }

        let gray = load.zoneMidPct
        let low = load.zoneLowPct
        let polarizedGrade: String
        if low >= 72 && gray <= 18 {
            polarizedGrade = "GREAT PACE MIX"
        } else if gray >= 32 {
            polarizedGrade = "TOO MUCH MODERATE (\(gray)%)"
        } else {
            polarizedGrade = "HARD-HEAVY MIX"
        }

        let recentRuns = sessions
            .filter { !$0.isDemoData && $0.category != .runWalk }
            .flatMap(\.segments)
            .filter { $0.kind.isRun && $0.distanceMeters >= 500 && ($0.averageHeartRate ?? 0) > 60 }
        let efLabel: String
        if recentRuns.count >= 2 {
            let ef = averageEF(for: recentRuns)
            efLabel = String(format: "%.2f m/beat", ef)
        } else {
            efLabel = SplitlineFormatters.formatPace(profile.threshold10kPaceSecPerKm + 42, useMetric: profile.useMetricUnits) + " Z2 EST"
        }

        let sortedWeights = bodyHistory.compactMap { entry -> (Date, Double)? in
            guard let w = entry.weightKg else { return nil }
            return (entry.date, w)
        }.sorted { $0.0 < $1.0 }
        let weightDelta: Double? = sortedWeights.count >= 2
            ? ((sortedWeights.last!.1 - sortedWeights.first!.1) * 10.0).rounded() / 10.0
            : nil

        let recommendation: String
        if gray >= 32 {
            recommendation = "\(gray)% of your week was in the moderate 'middle zone'. Keep easy runs below \(profile.heartRateZones.first(where: { $0.zone == 2 })?.upperBPM ?? 148) bpm so hard days feel fresher."
        } else if load.acwr > 1.35 {
            recommendation = "Workload ratio reached \(String(format: "%.2f", load.acwr)). Keep training steady for 5 days so joints and muscles catch up."
        } else if let vo2, vo2 < 45 {
            recommendation = "Add one weekly 4×4 min hard interval session (SkiErg or run) to lift cardio fitness (VO2max)."
        } else {
            recommendation = "Strong easy/hard mix (\(low)% easy pace) and \(String(format: "%.2f", profile.sledPushToBodyweightRatio))× body-weight sled power. Keep it up."
        }

        return HybridLongevitySnapshot(
            vo2Max: vo2,
            vo2TierLabel: vo2Tier,
            polarizedGrade: polarizedGrade,
            grayZonePercent: gray,
            aerobicEfficiencyLabel: efLabel,
            weightTrendDeltaKg: weightDelta,
            sledToBodyweightRatio: profile.sledPushToBodyweightRatio,
            topRecommendation: recommendation
        )
    }

    private static func averageEF(for runs: [RecordedSegment]) -> Double {
        var total = 0.0
        var count = 0
        for run in runs {
            guard run.actualDuration > 0, let hr = run.averageHeartRate, hr > 40 else { continue }
            let dist = run.distanceMeters > 0 ? Double(run.distanceMeters) : 1000.0
            let speed = dist / run.actualDuration
            total += (speed * 60.0) / Double(hr)
            count += 1
        }
        return count > 0 ? total / Double(count) : 0
    }

    private static func averagePaceSecPerKm(for runs: [RecordedSegment]) -> Double {
        let paces = runs.compactMap(\.paceSecPerKm)
        guard !paces.isEmpty else { return 0 }
        return paces.reduce(0, +) / Double(paces.count)
    }
}
