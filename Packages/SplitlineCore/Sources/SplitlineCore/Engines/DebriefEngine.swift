import Foundation

public enum DebriefEngine {
    /// Produces 3 deterministic, numeric performance diagnostics for any completed session.
    public static func analyze(session: RaceSession, useMetricUnits: Bool = true) -> [DebriefInsight] {
        let drift = PacingEngine.analyzeDrift(session: session)
        let runs = session.segments.filter { $0.kind.isRun }.sorted { $0.order < $1.order }
        let stations = session.segments.filter { $0.kind.isStation }
        let roxzones = session.segments.filter { $0.kind.isRoxzone }

        // 1. Roxzone Efficiency Diagnostic
        let roxCount = max(1, roxzones.count)
        let avgRox = drift.totalRoxzoneSeconds / Double(roxCount)
        let roxTarget = roxzones.reduce(0.0) { $0 + $1.targetDuration }
        let roxDelta = drift.totalRoxzoneSeconds - roxTarget
        let roxCallout = "\(SplitlineFormatters.formatClock(drift.totalRoxzoneSeconds)) total (\(Int(avgRox.rounded()))s avg)"
        let roxHeadline = roxDelta > 15
            ? "Roxzone transitions cost \(Int(roxDelta.rounded()))s over plan"
            : "Crisp transition discipline across \(roxCount) Roxzone gates"
        let roxAction = roxDelta > 15
            ? "Rehearse jogging the final 30 m out of every station and locking watch lap presses in one stride to shave ~\(Int(max(20, roxDelta * 0.7).rounded()))s."
            : "Transition time is race-sharp. Keep your first 80 m out of each station controlled so HR settles before hitting goal pace."

        // 2. Compromised Run Trigger Diagnostic
        let triggerName = drift.worstTriggerStation?.displayName ?? "Mid-Race Stations"
        let driftRounded = Int(drift.worstDriftSecPerKm.rounded())
        let driftCallout = "\(driftRounded >= 0 ? "+" : "")\(driftRounded)s/km worst fade"
        let driftHeadline = drift.worstTriggerStation != nil
            ? "\(triggerName) triggered your steepest run fade"
            : "Compromised run variance averaged \(Int(drift.averageDriftSecPerKm.rounded()))s/km"
        let driftAction = "Run a 4× (Heavy \(triggerName) → 800 m at target pace) brick session once weekly to raise quad clearance under peak lactate."

        // 3. Pacing & Station Execution Split
        let firstHalfRuns = Array(runs.prefix(max(1, runs.count / 2)))
        let secondHalfRuns = Array(runs.dropFirst(max(1, runs.count / 2)))
        let firstAvg = firstHalfRuns.compactMap(\.paceSecPerKm).reduce(0, +) / Double(max(1, firstHalfRuns.count))
        let secondAvg = secondHalfRuns.compactMap(\.paceSecPerKm).reduce(0, +) / Double(max(1, secondHalfRuns.count))
        let halfFade = secondAvg - firstAvg

        let slowestStation = stations.max { $0.delta < $1.delta }
        let pacingCallout: String
        let pacingHeadline: String
        let pacingAction: String

        if halfFade > 14 {
            pacingCallout = "\(SplitlineFormatters.formatPace(firstAvg, useMetric: useMetricUnits)) → \(SplitlineFormatters.formatPace(secondAvg, useMetric: useMetricUnits))"
            pacingHeadline = "Opening runs \(Int(halfFade.rounded()))s/km hotter than back half"
            pacingAction = "Bank 4-6s/km slower on Runs 1-2 to preserve glycogen for Runs 6-8; negative-splitting the final 2 km yields a faster net finish."
        } else if let st = slowestStation, st.delta > 12 {
            pacingCallout = "\(st.title) \(SplitlineFormatters.formatDelta(st.delta))"
            pacingHeadline = "\(st.title) was the largest single-station bottleneck"
            pacingAction = "Break \(st.title) into preset micro-sets (e.g., 25-rep or 25 m blocks with 5-second breath resets) to eliminate redline pauses."
        } else {
            pacingCallout = SplitlineFormatters.formatDelta(session.totalDelta)
            pacingHeadline = "Even effort distribution across runs and stations"
            pacingAction = "Your pacing curve is stable. Drop your next race plan target by 90 seconds and step into the next threshold tier."
        }

        return [
            DebriefInsight(
                id: "roxzone",
                category: "TRANSITION",
                headline: roxHeadline,
                metricCallout: roxCallout,
                actionPrescription: roxAction
            ),
            DebriefInsight(
                id: "compromised-drift",
                category: "COMPROMISED RUN",
                headline: driftHeadline,
                metricCallout: driftCallout,
                actionPrescription: driftAction
            ),
            DebriefInsight(
                id: "execution",
                category: "PACING & STATIONS",
                headline: pacingHeadline,
                metricCallout: pacingCallout,
                actionPrescription: pacingAction
            )
        ]
    }
}
