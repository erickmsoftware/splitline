import Foundation

// MARK: - First-Principles Physiology Diagnostics & Longevity Insights

public enum BottleneckDiagnosis: String, Codable, Hashable, Sendable {
    case centralAerobicDrift
    case peripheralMuscularFade
    case evenExecution
    case insufficientHRData

    public var badge: String {
        switch self {
        case .centralAerobicDrift: "AEROBIC DECOUPLING"
        case .peripheralMuscularFade: "MUSCULAR FATIGUE"
        case .evenExecution: "LOCKED EFFICIENCY"
        case .insufficientHRData: "ADD HR FOR DECOUPLING"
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
                headline: "Pair chest strap or Apple/Garmin HR to unlock decoupling",
                detail: "Efficiency Factor (Speed ÷ HR) separates aerobic heat/fueling fade from pure quad strength fatigue."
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
                headline: "Insufficient run telemetry for Efficiency Factor",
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
                headline: String(format: "%.1f%% aerobic decoupling (HR climbed +%.0f bpm while slowing)", roundedDecoupling, hr2 - hr1),
                detail: "Your cardiovascular cost drifted upward across the race—pointing to too-hot opening splits, indoor heat, or hydration deficit rather than isolated strength failure."
            )
        } else if (pace2 - pace1) >= 12.0 && (hr2 - hr1) < 2.0 {
            return CardiacDecouplingReport(
                firstHalfEF: ef1,
                secondHalfEF: ef2,
                decouplingPercent: roundedDecoupling,
                bottleneckType: .peripheralMuscularFade,
                headline: String(format: "Peripheral leg fade (+%.0fs/km slowdown at stable HR)", pace2 - pace1),
                detail: "Heart rate stayed stable while stride speed slowed—a classic signature of local quad/glute lactate buildup after sleds and lunges."
            )
        }

        return CardiacDecouplingReport(
            firstHalfEF: ef1,
            secondHalfEF: ef2,
            decouplingPercent: roundedDecoupling,
            bottleneckType: .evenExecution,
            headline: String(format: "%.1f%% decoupling — strong late-race running economy", max(0, roundedDecoupling)),
            detail: "Your Efficiency Factor (Speed ÷ HR) stayed resilient into the back half, confirming strong LT2 pacing discipline."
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
                        category: "FREE SPEED · ROXZONE",
                        title: "Jog final 25 m & chute exits",
                        recoverableSeconds: save,
                        action: "Average \(Int((totalRox / Double(rox.count)).rounded()))s/gate → cap at 22s to save \(SplitlineFormatters.formatClock(save)) with zero extra fitness."
                    )
                )
            }
        }

        // 2. Opening-run overpacing tax
        let runs = session.segments.filter { $0.kind.isRun }.sorted { $0.order < $1.order }
        if runs.count >= 4 {
            let first2Avg = runs.prefix(2).compactMap(\.paceSecPerKm).reduce(0, +) / 2.0
            let last2Avg = runs.suffix(2).compactMap(\.paceSecPerKm).reduce(0, +) / 2.0
            if last2Avg - first2Avg > 12 {
                let save = max(20, ((last2Avg - first2Avg) * Double(runs.count) * 0.25).rounded())
                items.append(
                    TimeGainROIItem(
                        id: "roi-pacing",
                        category: "PACING DISCIPLINE",
                        title: "Hold back 5s/km on Runs 1–2",
                        recoverableSeconds: save,
                        action: "Starting \(SplitlineFormatters.formatPace(first2Avg, useMetric: useMetricUnits)) faded to \(SplitlineFormatters.formatPace(last2Avg, useMetric: useMetricUnits)); flatter LT2 pacing saves ~\(SplitlineFormatters.formatClock(save))."
                    )
                )
            }
        }

        // 3. Compromised drift cost
        let drift = PacingEngine.analyzeDrift(session: session)
        if let trigger = drift.worstTriggerStation, drift.worstDriftSecPerKm >= 8 {
            let save = max(20, (drift.worstDriftSecPerKm * 2.5).rounded())
            items.append(
                TimeGainROIItem(
                    id: "roi-drift",
                    category: "COMPROMISED BRICK",
                    title: "Clear \(trigger.shortName) lactate faster",
                    recoverableSeconds: save,
                    action: "Run 3× (\(trigger.shortName) → 800 m threshold) bricks to cut +\(Int(drift.worstDriftSecPerKm.rounded()))s/km fade by half."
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
                    title: "Cut micro-pauses in \(worst.title)",
                    recoverableSeconds: save,
                    action: "Lost \(SplitlineFormatters.formatDelta(worst.delta)) vs target. Strict 5–6s timed breaks reclaim ~\(SplitlineFormatters.formatClock(save))."
                )
            )
        }

        if items.isEmpty {
            items.append(
                TimeGainROIItem(
                    id: "roi-next-tier",
                    category: "THRESHOLD PROGRESSION",
                    title: "Drop 10K threshold pace -3s/km",
                    recoverableSeconds: 45,
                    action: "Execution is already tight across segments; push Zone 4 threshold speed for a ~0:45 race PR."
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
            if vo2 >= 56 {
                vo2Tier = "SUPERIOR (\(String(format: "%.1f", vo2)))"
            } else if vo2 >= 49 {
                vo2Tier = "EXCELLENT (\(String(format: "%.1f", vo2)))"
            } else if vo2 >= 42 {
                vo2Tier = "ABOVE AVG (\(String(format: "%.1f", vo2)))"
            } else {
                vo2Tier = "BUILDING (\(String(format: "%.1f", vo2)))"
            }
        } else {
            vo2Tier = "SYNC HEALTH / ENTER VO2"
        }

        let gray = load.zoneMidPct
        let low = load.zoneLowPct
        let polarizedGrade: String
        if low >= 72 && gray <= 18 {
            polarizedGrade = "80/20 OPTIMAL"
        } else if gray >= 32 {
            polarizedGrade = "GRAY-ZONE HEAVY (\(gray)%)"
        } else {
            polarizedGrade = "THRESHOLD SKEWED"
        }

        let recentRuns = sessions.flatMap(\.segments).filter { $0.kind.isRun && ($0.averageHeartRate ?? 0) > 60 }
        let efLabel: String
        if recentRuns.count >= 2 {
            let ef = averageEF(for: recentRuns)
            efLabel = String(format: "%.3f m/s/beat", ef)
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
            recommendation = "\(gray)% of weekly work is stuck in Zone 3 'gray zone'. Slow easy runs below \(profile.heartRateZones.first(where: { $0.zone == 2 })?.upperBPM ?? 148) bpm and keep hard sets crisp."
        } else if load.acwr > 1.35 {
            recommendation = "ACWR hit \(String(format: "%.2f", load.acwr)). Hold aerobic duration steady for 5 days so tendons and connective tissue adapt."
        } else if let vo2, vo2 < 45 {
            recommendation = "Add one weekly 4×4 min aerobic power session (SkiErg or track) to lift VO2max and longevity ceiling."
        } else {
            recommendation = "Strong 80/20 balance (\(low)% Z1-2) and \(String(format: "%.2f", profile.sledPushToBodyweightRatio))× bodyweight sled power. Stay consistent."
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
