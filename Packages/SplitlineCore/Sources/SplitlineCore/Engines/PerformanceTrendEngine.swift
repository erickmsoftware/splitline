import Foundation

// MARK: - Rolling Finish Time Predictions & Division Percentile Benchmarks

public struct FinishPredictionPoint: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let date: Date
    public let sessionTitle: String
    public let predictedFullSeconds: TimeInterval
    public let sourceFormat: RaceFormat

    public init(
        id: UUID,
        date: Date,
        sessionTitle: String,
        predictedFullSeconds: TimeInterval,
        sourceFormat: RaceFormat
    ) {
        self.id = id
        self.date = date
        self.sessionTitle = sessionTitle
        self.predictedFullSeconds = predictedFullSeconds
        self.sourceFormat = sourceFormat
    }
}

public struct CategoryPercentileStanding: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let label: String
    public let code: String
    public let actualSeconds: TimeInterval?
    public let divisionMedianSeconds: TimeInterval
    public let topPercentile: Int?
    public let estimatedGainSeconds: TimeInterval

    public init(
        id: String,
        label: String,
        code: String,
        actualSeconds: TimeInterval?,
        divisionMedianSeconds: TimeInterval,
        topPercentile: Int?,
        estimatedGainSeconds: TimeInterval
    ) {
        self.id = id
        self.label = label
        self.code = code
        self.actualSeconds = actualSeconds
        self.divisionMedianSeconds = divisionMedianSeconds
        self.topPercentile = topPercentile
        self.estimatedGainSeconds = estimatedGainSeconds
    }
}

public struct PerformanceTrendSnapshot: Hashable, Codable, Sendable {
    public let currentPredictedFullSeconds: TimeInterval
    public let deltaVsGoalSeconds: TimeInterval
    public let deltaVsBaselineSeconds: TimeInterval?
    public let overallTopPercentile: Int
    public let historyPoints: [FinishPredictionPoint]
    public let categoryStandings: [CategoryPercentileStanding]
    public let biggestGainSummary: String
    public let bestFullRaceSessionID: UUID?

    public init(
        currentPredictedFullSeconds: TimeInterval,
        deltaVsGoalSeconds: TimeInterval,
        deltaVsBaselineSeconds: TimeInterval?,
        overallTopPercentile: Int,
        historyPoints: [FinishPredictionPoint],
        categoryStandings: [CategoryPercentileStanding],
        biggestGainSummary: String,
        bestFullRaceSessionID: UUID?
    ) {
        self.currentPredictedFullSeconds = currentPredictedFullSeconds
        self.deltaVsGoalSeconds = deltaVsGoalSeconds
        self.deltaVsBaselineSeconds = deltaVsBaselineSeconds
        self.overallTopPercentile = overallTopPercentile
        self.historyPoints = historyPoints
        self.categoryStandings = categoryStandings
        self.biggestGainSummary = biggestGainSummary
        self.bestFullRaceSessionID = bestFullRaceSessionID
    }
}

public enum PerformanceTrendEngine: Sendable {
    public static func evaluate(
        sessions: [RaceSession],
        profile: AthleteProfile,
        activePlan: RacePlan,
        manualPRs: [Int: TimeInterval] = [:]
    ) -> PerformanceTrendSnapshot {
        let realSessions = sessions.filter { !$0.isDemoData }
        let pool = realSessions.isEmpty ? sessions : realSessions
        let eligible = pool
            .filter {
                ($0.category == .officialRaceSim || $0.category == .trainingBrick || $0.category == .doublesRace)
                && $0.totalDuration >= 180
            }
            .sorted { $0.date < $1.date }

        let historyPoints: [FinishPredictionPoint] = eligible.compactMap { session in
            guard let equivalent = fullRaceEquivalentSeconds(for: session) else { return nil }
            return FinishPredictionPoint(
                id: session.id,
                date: session.date,
                sessionTitle: session.title,
                predictedFullSeconds: equivalent.rounded(),
                sourceFormat: session.format
            )
        }

        let currentPrediction: TimeInterval
        if let latest = historyPoints.last {
            if historyPoints.count >= 2 {
                let prev = historyPoints[historyPoints.count - 2].predictedFullSeconds
                currentPrediction = ((latest.predictedFullSeconds * 0.72) + (prev * 0.28)).rounded()
            } else {
                currentPrediction = latest.predictedFullSeconds
            }
        } else {
            currentPrediction = profile.goalFinishSeconds
        }

        let deltaVsGoal = (currentPrediction - profile.goalFinishSeconds).rounded()
        let deltaVsBaseline: TimeInterval? = historyPoints.count >= 2
            ? (currentPrediction - historyPoints.first!.predictedFullSeconds).rounded()
            : nil

        let completeFullRaces = eligible.filter {
            $0.format == .fullRace
            && $0.totalDuration >= 1800
            && $0.segments.filter(\.kind.isStation).count >= 8
        }
        let bestFullSession = completeFullRaces.min { $0.totalDuration < $1.totalDuration }

        let medianTotal = divisionMedianTotalSeconds(for: profile.division)
        let medianRun = medianTotal * 0.50
        let medianStations = medianTotal * 0.415
        let medianRox = medianTotal * 0.085

        let latestFullOrBest = bestFullSession ?? completeFullRaces.last
        let runActual: TimeInterval? = if let ref = latestFullOrBest, ref.totalRunDuration >= 900 {
            ref.totalRunDuration
        } else {
            nil
        }

        let roxActual: TimeInterval? = if let ref = latestFullOrBest, ref.totalRoxzoneDuration >= 60 {
            ref.totalRoxzoneDuration
        } else {
            nil
        }

        let benchmark = StationBenchmarkEngine.evaluate(
            sessions: sessions,
            activePlan: activePlan,
            division: profile.division,
            manualPRs: manualPRs
        )
        var stationActual: TimeInterval? = nil
        if let ref = latestFullOrBest, ref.totalStationDuration >= 600 {
            stationActual = ref.totalStationDuration
        } else {
            let knownPRs = benchmark.records.compactMap(\.bestDuration)
            if knownPRs.count >= 4 {
                let sumKnown = knownPRs.reduce(0, +)
                stationActual = ((sumKnown / Double(knownPRs.count)) * 8.0).rounded()
            }
        }

        let totalStanding = CategoryPercentileStanding(
            id: "pct-total",
            label: "Full Race Total",
            code: "ALL",
            actualSeconds: bestFullSession?.totalDuration ?? currentPrediction,
            divisionMedianSeconds: medianTotal,
            topPercentile: percentileEstimate(actual: bestFullSession?.totalDuration ?? currentPrediction, median: medianTotal, eliteRatio: 0.72),
            estimatedGainSeconds: max(0, currentPrediction - profile.goalFinishSeconds).rounded()
        )
        let runStanding = CategoryPercentileStanding(
            id: "pct-run",
            label: profile.useMetricUnits ? "8×1km Compromised Run" : "8×0.62mi Compromised Run",
            code: "RUN",
            actualSeconds: runActual,
            divisionMedianSeconds: medianRun,
            topPercentile: runActual.map { percentileEstimate(actual: $0, median: medianRun, eliteRatio: 0.75) },
            estimatedGainSeconds: runActual.map { max(0, $0 - (medianRun * 0.90)).rounded() } ?? 0
        )
        let stationStanding = CategoryPercentileStanding(
            id: "pct-stn",
            label: "8 Stations Total",
            code: "STN",
            actualSeconds: stationActual,
            divisionMedianSeconds: medianStations,
            topPercentile: stationActual.map { percentileEstimate(actual: $0, median: medianStations, eliteRatio: 0.70) },
            estimatedGainSeconds: stationActual.map { max(0, $0 - (medianStations * 0.88)).rounded() } ?? 0
        )
        let roxStanding = CategoryPercentileStanding(
            id: "pct-rox",
            label: "Roxzone Transitions",
            code: "ROX",
            actualSeconds: roxActual,
            divisionMedianSeconds: medianRox,
            topPercentile: roxActual.map { percentileEstimate(actual: $0, median: medianRox, eliteRatio: 0.52) },
            estimatedGainSeconds: roxActual.map { max(0, $0 - (medianRox * 0.70)).rounded() } ?? 0
        )

        let standings = [totalStanding, runStanding, stationStanding, roxStanding]
        let overallPct = totalStanding.topPercentile ?? 45

        let gainSummary: String
        if let roxAct = roxActual, roxAct > (medianRox * 0.85) {
            let saveSec = max(45, (roxAct - (medianRox * 0.72)).rounded())
            gainSummary = "Jogging Roxzone cuts ~\(SplitlineFormatters.formatClock(saveSec)) immediately."
        } else if let opp = benchmark.biggestOpportunityStation {
            gainSummary = "Focus \(opp.displayName) pacing — highest upside station for \(profile.division.shortCode)."
        } else {
            gainSummary = "Running Top \(overallPct)% in \(profile.division.displayName)."
        }

        return PerformanceTrendSnapshot(
            currentPredictedFullSeconds: currentPrediction,
            deltaVsGoalSeconds: deltaVsGoal,
            deltaVsBaselineSeconds: deltaVsBaseline,
            overallTopPercentile: overallPct,
            historyPoints: historyPoints,
            categoryStandings: standings,
            biggestGainSummary: gainSummary,
            bestFullRaceSessionID: bestFullSession?.id
        )
    }

    private static func fullRaceEquivalentSeconds(for session: RaceSession) -> TimeInterval? {
        guard session.totalDuration >= 180 else { return nil }
        let raw: TimeInterval = switch session.format {
        case .fullRace:
            session.totalDuration >= 1800 ? session.totalDuration : (session.totalDuration * 2.0)
        case .halfSim:
            session.totalDuration * 2.04
        case .compromisedIntervals:
            session.totalDuration * 2.30
        case .doubles:
            session.totalDuration * 1.09
        }
        return min(9600, max(2700, raw))
    }

    private static func divisionMedianTotalSeconds(for division: RaceDivision) -> TimeInterval {
        switch division {
        case .openMen: 4920      // 1:22:00
        case .openWomen: 5340    // 1:29:00
        case .proMen: 4380       // 1:13:00
        case .proWomen: 4860     // 1:21:00
        case .doublesMen: 4260   // 1:11:00
        case .doublesWomen: 4680 // 1:18:00
        case .doublesMixed: 4500 // 1:15:00
        case .relay: 3840        // 1:04:00
        }
    }

    private static func percentileEstimate(actual: TimeInterval, median: TimeInterval, eliteRatio: Double) -> Int {
        let elite = max(60, median * eliteRatio)
        if actual <= elite { return 5 }
        if actual <= median {
            let frac = (actual - elite) / max(1, median - elite)
            return min(50, max(5, Int((5.0 + (frac * 45.0)).rounded())))
        }
        let slowCap = median * 1.40
        let frac = min(1.0, (actual - median) / max(1, slowCap - median))
        return min(96, max(50, Int((50.0 + (frac * 46.0)).rounded())))
    }
}
