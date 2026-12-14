import Charts
import SwiftUI
import SplitlineCore

struct StationBenchmarksView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var editingStation: HybridStation?
    @State private var ergTestSeconds: Double = 240
    @State private var wallBallRepsTarget: Int = 100
    @State private var wallBallTestSeconds: Double = 265

    private var overview: BenchmarkOverview {
        StationBenchmarkEngine.evaluate(
            sessions: appState.sessions,
            activePlan: appState.activePlan,
            division: appState.profile.division,
            manualPRs: appState.manualStationPRs
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    heroRankCard(overview)
                    finishTrendChartCard
                    divisionPercentilesCard
                    stationMatrixCard(overview)
                    calculatorsCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("PRs & Benchmarks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(SplitlineTheme.volt)
                }
            }
            .sheet(item: $editingStation) { station in
                StationPREditorSheet(
                    station: station,
                    division: appState.profile.division,
                    useMetric: appState.profile.useMetricUnits,
                    existingDuration: appState.manualStationPRs[station.rawValue]
                        ?? overview.records.first(where: { $0.station == station })?.bestDuration
                        ?? 210,
                    onSave: { newDuration in
                        appState.setManualStationPR(station, duration: newDuration)
                    }
                )
                .preferredColorScheme(.dark)
            }
        }
    }

    private func heroRankCard(_ ov: BenchmarkOverview) -> some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        MicroLabel("\(appState.profile.division.displayName) · BENCHMARK STANDING", color: SplitlineTheme.volt)
                        Text(ov.overallTier.rawValue)
                            .font(.title3.weight(.heavy))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                }

                HStack(spacing: 0) {
                    metricCell(
                        label: "BEST RACE",
                        value: ov.bestFullRaceSeconds.map { SplitlineFormatters.formatClock($0, alwaysIncludeHours: $0 >= 3600) } ?? "--:--",
                        tint: SplitlineTheme.volt
                    )
                    metricCell(
                        label: appState.profile.useMetricUnits ? "BEST 1 KM" : "BEST 0.62 MI",
                        value: ov.best1kRunSeconds.map { SplitlineFormatters.formatPace($0, useMetric: appState.profile.useMetricUnits) } ?? "--:--",
                        tint: SplitlineTheme.cyan
                    )
                    metricCell(
                        label: "BEST ROX",
                        value: ov.bestRoxzoneSeconds.map { SplitlineFormatters.formatClock($0) } ?? "--:--",
                        tint: SplitlineTheme.amber
                    )
                }

                if ov.strongestStation != nil || ov.biggestOpportunityStation != nil {
                    HairlineDivider()
                    HStack(spacing: 12) {
                        if let best = ov.strongestStation {
                            Label("Peak: \(best.shortName)", systemImage: "arrow.up.right.circle.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.mint)
                        }
                        Spacer()
                        if let opp = ov.biggestOpportunityStation {
                            Label("Focus: \(opp.shortName)", systemImage: "target")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.ember)
                        }
                    }
                }

                if let bestID = appState.performanceTrend.bestFullRaceSessionID,
                   let bestSession = appState.sessions.first(where: { $0.id == bestID }) {
                    HairlineDivider()
                    HardwareVoltButton(title: "Push Ghost PR to Watch", systemImage: "figure.run") {
                        appState.pushGhostPRToWatches(session: bestSession)
                    }
                }
            }
        }
    }

    private var finishTrendChartCard: some View {
        let trend = appState.performanceTrend
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MicroLabel("PREDICTED FINISH TRAJECTORY", color: SplitlineTheme.cyan)
                    Spacer()
                    Text("TOP \(trend.overallTopPercentile)%")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.mint)
                }

                if trend.historyPoints.isEmpty {
                    Text("Complete a race or half sim to unlock predicted finish time trends.")
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                } else {
                    Chart {
                        RuleMark(y: .value("Goal", appState.profile.goalFinishSeconds / 60.0))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .foregroundStyle(SplitlineTheme.volt.opacity(0.65))

                        ForEach(trend.historyPoints) { pt in
                            AreaMark(
                                x: .value("Date", pt.date),
                                y: .value("Minutes", pt.predictedFullSeconds / 60.0)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [SplitlineTheme.cyan.opacity(0.28), .clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("Date", pt.date),
                                y: .value("Minutes", pt.predictedFullSeconds / 60.0)
                            )
                            .foregroundStyle(SplitlineTheme.cyan)
                            .lineStyle(StrokeStyle(lineWidth: 2))

                            PointMark(
                                x: .value("Date", pt.date),
                                y: .value("Minutes", pt.predictedFullSeconds / 60.0)
                            )
                            .foregroundStyle(SplitlineTheme.volt)
                        }
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                            AxisValueLabel(format: .dateTime.month().day())
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading) { val in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.4)).foregroundStyle(SplitlineTheme.hairline)
                            if let mins = val.as(Double.self) {
                                AxisValueLabel("\(Int(mins))m")
                                    .font(.caption2)
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }
                    }
                    .frame(height: 150)

                    HStack {
                        Text("CURRENT PREDICTION")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text(SplitlineFormatters.formatClock(trend.currentPredictedFullSeconds, alwaysIncludeHours: true))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)
                    }
                }
            }
        }
    }

    private var divisionPercentilesCard: some View {
        let trend = appState.performanceTrend
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                MicroLabel("\(appState.profile.division.displayName) PERCENTILES", color: SplitlineTheme.volt)

                ForEach(trend.categoryStandings) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.label)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Spacer()
                            if let pct = item.topPercentile {
                                Text("TOP \(pct)%")
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .foregroundStyle(pct <= 20 ? SplitlineTheme.mint : (pct <= 45 ? SplitlineTheme.cyan : SplitlineTheme.amber))
                            } else {
                                Text("--")
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }
                        HStack {
                            Text(item.actualSeconds.map { "Best: \(SplitlineFormatters.formatClock($0, alwaysIncludeHours: $0 >= 3600))" } ?? "No benchmark yet")
                            Spacer()
                            Text("Med: \(SplitlineFormatters.formatClock(item.divisionMedianSeconds, alwaysIncludeHours: item.divisionMedianSeconds >= 3600))")
                        }
                        .font(.caption2.monospaced())
                        .foregroundStyle(SplitlineTheme.slate)
                    }
                    if item.id != trend.categoryStandings.last?.id {
                        HairlineDivider()
                    }
                }

                Text(trend.biggestGainSummary)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(SplitlineTheme.cyan)
            }
        }
    }

    private func metricCell(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            MicroLabel(label)
            Text(value)
                .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func stationMatrixCard(_ ov: BenchmarkOverview) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                MicroLabel("8-STATION PR MATRIX · TAP ROW TO LOG PR")
                Spacer()
            }

            ChronoPanel(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(ov.records.enumerated()), id: \.element.id) { idx, rec in
                        Button {
                            editingStation = rec.station
                        } label: {
                            HStack(spacing: 10) {
                                SegmentCodeBadge(kind: .station(rec.station))

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(rec.station.displayName)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(SplitlineTheme.chalk)
                                        Text(rec.sourceLabel)
                                            .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                                            .foregroundStyle(rec.sourceLabel == "MANUAL PR" ? SplitlineTheme.volt : SplitlineTheme.slate)
                                    }

                                    HStack(spacing: 6) {
                                        Text(appState.profile.division.stationSpec(for: rec.station, useMetric: appState.profile.useMetricUnits))
                                            .font(.caption2)
                                            .foregroundStyle(SplitlineTheme.slate)
                                        if let pct = rec.percentileEstimate {
                                            Text("· TOP \(pct)%")
                                                .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                                .foregroundStyle(pct <= 18 ? SplitlineTheme.mint : SplitlineTheme.cyan)
                                        }
                                    }
                                }

                                Spacer()

                                VStack(alignment: .trailing, spacing: 3) {
                                    Text(rec.bestDuration.map { SplitlineFormatters.formatClock($0) } ?? "LOG PR")
                                        .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                                        .foregroundStyle(rec.bestDuration == nil ? SplitlineTheme.volt : SplitlineTheme.chalk)
                                    if let delta = rec.deltaVsPlan {
                                        DeltaPill(seconds: delta)
                                    }
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < ov.records.count - 1 {
                            HairlineDivider().padding(.leading, 62)
                        }
                    }
                }
            }
        }
    }

    private var calculatorsCard: some View {
        let split500 = StationBenchmarkEngine.erg500mSplit(for1000mDuration: ergTestSeconds)
        let wallSets = StationBenchmarkEngine.wallBallRepPlan(reps: wallBallRepsTarget, targetSeconds: wallBallTestSeconds)

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("ERG & WALL BALL PACE LAB", color: SplitlineTheme.cyan)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("1,000 m Erg Target")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text("\(SplitlineFormatters.formatClock(ergTestSeconds)) → \(SplitlineFormatters.formatClock(split500)) /500m")
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)
                    }
                    Slider(value: $ergTestSeconds, in: 165...360, step: 2)
                        .tint(SplitlineTheme.cyan)
                }

                HairlineDivider()

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Picker("Reps", selection: $wallBallRepsTarget) {
                            Text("75 Reps").tag(75)
                            Text("100 Reps").tag(100)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 160)

                        Spacer()
                        Text(SplitlineFormatters.formatClock(wallBallTestSeconds))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.ember)
                    }
                    Slider(value: $wallBallTestSeconds, in: 160...420, step: 5)
                        .tint(SplitlineTheme.ember)
                    Text("Set Plan: \(wallSets.map(String.init).joined(separator: " · ")) reps")
                        .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                        .foregroundStyle(SplitlineTheme.amber)
                }
            }
        }
    }
}

private struct StationPREditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let station: HybridStation
    let division: RaceDivision
    let useMetric: Bool
    let existingDuration: TimeInterval
    let onSave: (TimeInterval?) -> Void

    @State private var seconds: Double = 210

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                ChronoPanel(elevated: true) {
                    VStack(alignment: .leading, spacing: 8) {
                        MicroLabel(division.stationSpec(for: station, useMetric: useMetric), color: SplitlineTheme.ember)
                        Text(station.displayName)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                        Text(SplitlineFormatters.formatClock(seconds))
                            .font(SplitlineTheme.heroDigits(46))
                            .monospacedDigit()
                            .foregroundStyle(SplitlineTheme.volt)
                    }
                }

                Slider(value: $seconds, in: 45...600, step: 2)
                    .tint(SplitlineTheme.volt)

                HStack(spacing: 10) {
                    HardwareGhostButton(title: "-5s") { seconds = max(45, seconds - 5) }
                    HardwareGhostButton(title: "+5s") { seconds = min(600, seconds + 5) }
                }

                Spacer()

                HardwareVoltButton(title: "Save Station PR") {
                    onSave(seconds)
                    dismiss()
                }

                Button("Clear Manual Override") {
                    onSave(nil)
                    dismiss()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(SplitlineTheme.slate)
            }
            .padding(16)
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Log \(station.shortName) PR")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
            .onAppear { seconds = existingDuration }
        }
    }
}
