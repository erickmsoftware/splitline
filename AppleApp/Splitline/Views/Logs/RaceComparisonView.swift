import Charts
import SwiftUI
import SplitlineCore

struct RaceComparisonView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var newerID: UUID?
    @State private var olderID: UUID?

    private var candidateSessions: [RaceSession] {
        appState.sessions.sorted { $0.date > $1.date }
    }

    private var newerSession: RaceSession? {
        if let newerID, let found = candidateSessions.first(where: { $0.id == newerID }) {
            return found
        }
        let fullRaces = candidateSessions.filter { $0.format == .fullRace }
        return fullRaces.first ?? candidateSessions.first
    }

    private var olderSession: RaceSession? {
        let newerIDResolved = newerSession?.id
        if let olderID, olderID != newerIDResolved,
           let found = candidateSessions.first(where: { $0.id == olderID }) {
            return found
        }
        let fullRaces = candidateSessions.filter { $0.format == .fullRace && $0.id != newerIDResolved }
        if let first = fullRaces.first { return first }
        return candidateSessions.first(where: { $0.id != newerIDResolved })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    sessionPickers

                    if let newer = newerSession, let older = olderSession {
                        let summary = RaceComparisonEngine.compare(newer: newer, older: older)
                        heroDeltaPanel(summary)
                        runCurveOverlayCard(summary)
                        segmentDiffTable(summary)
                    } else {
                        ChronoPanel {
                            Text("Record or import at least two sessions to compare splits head-to-head.")
                                .font(.subheadline)
                                .foregroundStyle(SplitlineTheme.slate)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Head-to-Head Splits")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(SplitlineTheme.volt)
                }
            }
            .onAppear {
                if newerID == nil { newerID = newerSession?.id }
                if olderID == nil { olderID = olderSession?.id }
            }
        }
    }

    private var sessionPickers: some View {
        HStack(spacing: 10) {
            sessionPickerMenu(title: "NEWER", session: newerSession, tint: SplitlineTheme.volt) { chosen in
                newerID = chosen.id
                if olderID == chosen.id {
                    olderID = candidateSessions.first(where: { $0.id != chosen.id })?.id
                }
            }
            sessionPickerMenu(title: "BASELINE", session: olderSession, tint: SplitlineTheme.cyan) { chosen in
                olderID = chosen.id
                if newerID == chosen.id {
                    newerID = candidateSessions.first(where: { $0.id != chosen.id })?.id
                }
            }
        }
    }

    private func sessionPickerMenu(title: String, session: RaceSession?, tint: Color, onSelect: @escaping (RaceSession) -> Void) -> some View {
        Menu {
            ForEach(candidateSessions) { item in
                Button("\(item.title) (\(SplitlineFormatters.formatClock(item.totalDuration)))") {
                    onSelect(item)
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                MicroLabel(title, color: tint)
                Text(session?.title ?? "Select")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .lineLimit(1)
                if let session {
                    Text(SplitlineFormatters.formatClock(session.totalDuration, alwaysIncludeHours: session.totalDuration >= 3600))
                        .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75))
        }
    }

    private func heroDeltaPanel(_ summary: RaceComparisonSummary) -> some View {
        let improved = summary.totalDelta <= 0
        let accent = improved ? SplitlineTheme.mint : SplitlineTheme.ember

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        MicroLabel("NET PROGRESSION", color: accent)
                        Text("\(SplitlineFormatters.formatDelta(summary.totalDelta)) \(improved ? "FASTER" : "SLOWER")")
                            .font(SplitlineTheme.heroDigits(34))
                            .monospacedDigit()
                            .foregroundStyle(accent)
                    }
                    Spacer()
                }

                HStack(spacing: 0) {
                    deltaColumn("RUNS", summary.runDelta)
                    deltaColumn("STATIONS", summary.stationDelta)
                    deltaColumn("ROXZONE", summary.roxzoneDelta)
                }

                HairlineDivider()

                HStack {
                    MicroLabel("BIGGEST GAIN", color: SplitlineTheme.volt)
                    Spacer()
                    Text("\(summary.biggestGainLabel) (\(SplitlineFormatters.formatDelta(summary.biggestGainSeconds)))")
                        .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                        .foregroundStyle(SplitlineTheme.mint)
                }
            }
        }
    }

    private func deltaColumn(_ label: String, _ delta: TimeInterval) -> some View {
        let color = delta <= 0 ? SplitlineTheme.mint : SplitlineTheme.ember
        return VStack(alignment: .leading, spacing: 3) {
            MicroLabel(label)
            Text(SplitlineFormatters.formatDelta(delta))
                .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func runCurveOverlayCard(_ summary: RaceComparisonSummary) -> some View {
        let runRows = summary.rows.filter { $0.kind.isRun }
        let unitFactor = appState.profile.useMetricUnits ? 1.0 : 1.60934
        let unitSuffix = appState.profile.useMetricUnits ? "km" : "mi"
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("RUN PACE OVERLAY · FASTER ↓")
                        Text("Newer (Volt) vs. Baseline (Cyan)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                    let driftDelta = Int((summary.driftDeltaSecPerKm * unitFactor).rounded())
                    Text("DRIFT \(driftDelta <= 0 ? "" : "+")\(driftDelta)s/\(unitSuffix)")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(driftDelta <= 0 ? SplitlineTheme.mint : SplitlineTheme.ember)
                }

                if runRows.count >= 2 {
                    let allDurations = runRows.flatMap { [$0.newerDuration * unitFactor, $0.olderDuration * unitFactor] }.filter { $0.isFinite && $0 >= 0 }
                    let rawMin = allDurations.min() ?? 240
                    let rawMax = allDurations.max() ?? 330
                    let minY = max(0, rawMin - 18)
                    let maxY = max(minY + 30, rawMax + 18)

                    Chart {
                        ForEach(runRows) { row in
                            LineMark(
                                x: .value("Run", row.code),
                                y: .value("Baseline", row.olderDuration * unitFactor),
                                series: .value("Session", "Baseline")
                            )
                            .foregroundStyle(SplitlineTheme.cyan.opacity(0.8))
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 3]))
                            .symbol(.circle)

                            LineMark(
                                x: .value("Run", row.code),
                                y: .value("Newer", row.newerDuration * unitFactor),
                                series: .value("Session", "Newer")
                            )
                            .foregroundStyle(SplitlineTheme.volt)
                            .lineStyle(StrokeStyle(lineWidth: 2.5))
                            .symbol(.square)
                        }
                    }
                    .chartYScale(domain: minY...maxY)
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                .foregroundStyle(SplitlineTheme.hairline)
                            AxisValueLabel {
                                if let sec = value.as(Double.self) {
                                    Text(SplitlineFormatters.formatClock(sec))
                                        .font(SplitlineTheme.chronoDigits(10))
                                        .foregroundStyle(SplitlineTheme.slate)
                                }
                            }
                        }
                    }
                    .chartXAxis {
                        AxisMarks { value in
                            AxisValueLabel {
                                if let code = value.as(String.self) {
                                    Text(code)
                                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                }
                            }
                        }
                    }
                    .frame(height: 165)
                }
            }
        }
    }

    private func segmentDiffTable(_ summary: RaceComparisonSummary) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            MicroLabel("STAGE-BY-STAGE DELTA")
            ChronoPanel(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(summary.rows.enumerated()), id: \.element.id) { idx, row in
                        HStack(spacing: 10) {
                            SegmentCodeBadge(kind: row.kind)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                Text("OLD \(SplitlineFormatters.formatClock(row.olderDuration)) → NEW \(SplitlineFormatters.formatClock(row.newerDuration))")
                                    .font(SplitlineTheme.chronoDigits(10.5))
                                    .foregroundStyle(SplitlineTheme.slate)
                            }

                            Spacer()

                            DeltaPill(seconds: row.deltaSeconds)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)

                        if idx < summary.rows.count - 1 {
                            HairlineDivider().padding(.leading, 62)
                        }
                    }
                }
            }
        }
    }
}
