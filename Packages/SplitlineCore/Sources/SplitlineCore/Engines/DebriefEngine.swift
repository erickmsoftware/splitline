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
        let roxDist = useMetricUnits ? "30 m" : "33 yd"
        let roxAction = roxDelta > 15
            ? "Rehearse jogging the final \(roxDist) out of every station and locking watch lap presses in one stride to shave ~\(Int(max(20, roxDelta * 0.7).rounded()))s."
            : "Transition time is race-sharp. Keep your first 80 m out of each station controlled so HR settles before hitting goal pace."

        // 2. Compromised Run Trigger Diagnostic
        let paceUnit = useMetricUnits ? "s/km" : "s/mi"
        let paceFactor = useMetricUnits ? 1.0 : 1.60934
        let triggerName = drift.worstTriggerStation?.displayName ?? "Mid-Race Stations"
        let driftRounded = Int((drift.worstDriftSecPerKm * paceFactor).rounded())
        let avgDriftRounded = Int((drift.averageDriftSecPerKm * paceFactor).rounded())
        let driftCallout = "\(driftRounded >= 0 ? "+" : "")\(driftRounded)\(paceUnit) worst fade"
        let driftHeadline = drift.worstTriggerStation != nil
            ? "\(triggerName) triggered your steepest run fade"
            : "Compromised run variance averaged \(avgDriftRounded)\(paceUnit)"
        let brickDist = useMetricUnits ? "800 m" : "0.5 mi"
        let driftAction = "Run a 4× (Heavy \(triggerName) → \(brickDist) at target pace) brick session once weekly to raise quad clearance under peak lactate."

        // 3. Pacing & Station Execution Split
        let firstHalfRuns = Array(runs.prefix(max(1, runs.count / 2)))
        let secondHalfRuns = Array(runs.dropFirst(max(1, runs.count / 2)))
        let firstPaces = firstHalfRuns.compactMap(\.paceSecPerKm)
        let secondPaces = secondHalfRuns.compactMap(\.paceSecPerKm)
        let firstAvg = firstPaces.isEmpty ? 0 : firstPaces.reduce(0, +) / Double(firstPaces.count)
        let secondAvg = secondPaces.isEmpty ? 0 : secondPaces.reduce(0, +) / Double(secondPaces.count)
        let halfFade = (!firstPaces.isEmpty && !secondPaces.isEmpty) ? (secondAvg - firstAvg) : 0

        let slowestStation = stations.max { $0.delta < $1.delta }
        let pacingCallout: String
        let pacingHeadline: String
        let pacingAction: String

        if halfFade > 14 {
            let halfFadeScaled = Int((halfFade * paceFactor).rounded())
            let bankRange = useMetricUnits ? "4–6 s/km" : "7–10 s/mi"
            let finalDist = useMetricUnits ? "2 km" : "1.2 mi"
            pacingCallout = "\(SplitlineFormatters.formatPace(firstAvg, useMetric: useMetricUnits)) → \(SplitlineFormatters.formatPace(secondAvg, useMetric: useMetricUnits))"
            pacingHeadline = "Opening runs \(halfFadeScaled)\(paceUnit) hotter than back half"
            pacingAction = "Bank \(bankRange) slower on Runs 1–2 to preserve glycogen late; negative-splitting the final \(finalDist) yields a faster finish."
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
