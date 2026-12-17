import Charts
import SwiftUI
import SplitlineCore

struct RaceDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.locale) private var locale
    let session: RaceSession

    @State private var selectedRunCode: String?
    @State private var insights: [DebriefInsight] = []
    @State private var isRunningGemini = false
    @State private var showingShareSheet = false
    @State private var exportedFITURL: URL?
    @State private var notesDraft: String = ""
    @State private var rpeValue: Int = 8
    @State private var isEditingNotes = false
    @State private var expandedSegmentID: String?

    private var drift: CompromisedDriftSummary {
        PacingEngine.analyzeDrift(session: session)
    }

    private var runSegments: [RecordedSegment] {
        session.segments.filter { $0.kind.isRun }.sorted { $0.order < $1.order }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                heroSummaryPanel
                if !session.isDemoData {
                    PostWorkoutCheckInCard(session: session)
                }
                compromisedDriftChartCard
                cardiacDecouplingAndROICard
                tacticalDebriefCard
                sessionNotesAndCalibrateCard
                fullSegmentTable
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(SplitlineTheme.obsidian.ignoresSafeArea())
        .navigationTitle(session.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    if !session.isDemoData && !appState.storeKit.effectiveProAccess {
                        appState.showingPaywall = true
                    } else if let url = appState.garminBridge.exportFITFile(for: session) {
                        exportedFITURL = url
                    }
                } label: {
                    Image(systemName: "arrow.down.doc")
                }
                .foregroundStyle(SplitlineTheme.chalk)
                .accessibilityLabel("Export Garmin FIT")

                Button {
                    showingShareSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .foregroundStyle(SplitlineTheme.volt)
                .accessibilityLabel("Share Race Splits")
            }
        }
        .onAppear {
            if insights.isEmpty {
                insights = DebriefEngine.analyze(session: session, useMetricUnits: appState.profile.useMetricUnits)
            }
            notesDraft = session.notes ?? ""
            rpeValue = session.rpe ?? 8
        }
        .onChange(of: appState.profile.useMetricUnits) { _, newMetric in
            insights = DebriefEngine.analyze(session: session, useMetricUnits: newMetric)
        }
        .sheet(isPresented: $showingShareSheet) {
            ShareSplitCardView(session: session, drift: drift)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(item: Binding(
            get: { exportedFITURL.map { ExportedFileItem(url: $0) } },
            set: { if $0 == nil { exportedFITURL = nil } }
        )) { item in
            ActivityShareSheet(items: [item.url])
        }
    }

    private var heroSummaryPanel: some View {
        let total = max(1, session.totalDuration)
        let runPct = min(1, max(0, session.totalRunDuration / total))
        let stPct = min(1, max(0, session.totalStationDuration / total))
        let roxPct = min(1, max(0, session.totalRoxzoneDuration / total))

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        MicroLabel("\(session.division.displayName) · \(session.source.badgeText)", color: SplitlineTheme.volt)
                        Text(SplitlineFormatters.formatClock(session.totalDuration, alwaysIncludeHours: session.totalDuration >= 3600))
                            .font(SplitlineTheme.heroDigits(44))
                            .monospacedDigit()
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 6) {
                        DeltaPill(seconds: session.totalDelta)
                        if let avgHR = session.averageHeartRate {
                            Text("AVG \(avgHR) BPM")
                                .font(SplitlineTheme.chronoDigits(11, weight: .semibold))
                                .foregroundStyle(SplitlineTheme.slate)
                        }
                    }
                }

                // 3-segment proportional time allocation bar
                GeometryReader { geo in
                    let usableWidth = max(0, geo.size.width - 4)
                    HStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(SplitlineTheme.cyan)
                            .frame(width: max(0, usableWidth * runPct))
                        RoundedRectangle(cornerRadius: 3)
                            .fill(SplitlineTheme.ember)
                            .frame(width: max(0, usableWidth * stPct))
                        RoundedRectangle(cornerRadius: 3)
                            .fill(SplitlineTheme.amber)
                            .frame(width: max(0, usableWidth * roxPct))
                    }
                }
                .frame(height: 8)

                HStack(spacing: 10) {
                    allocationMetric(
                        label: "RUNS · \(Int((runPct * 100).rounded()))%",
                        value: SplitlineFormatters.formatClock(session.totalRunDuration),
                        tint: SplitlineTheme.cyan
                    )
                    allocationMetric(
                        label: "STATIONS · \(Int((stPct * 100).rounded()))%",
                        value: SplitlineFormatters.formatClock(session.totalStationDuration),
                        tint: SplitlineTheme.ember
                    )
                    allocationMetric(
                        label: "TRANSITIONS · \(Int((roxPct * 100).rounded()))%",
                        value: SplitlineFormatters.formatClock(session.totalRoxzoneDuration),
                        tint: SplitlineTheme.amber
                    )
                }
            }
        }
    }

    private func allocationMetric(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            MicroLabel(label, color: tint)
                .lineLimit(1)
                .minimumScaleFactor(0.70)
            Text(value)
                .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(SplitlineTheme.chalk)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var compromisedDriftChartCard: some View {
        let unitFactor = appState.profile.useMetricUnits ? 1.0 : 1.60934
        let unitLabel = appState.profile.useMetricUnits ? "km" : "mi"
        let displayDrift = Int((drift.averageDriftSecPerKm * unitFactor).rounded())

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("RUN PACE FADE")
                        Text("How Your Pace Held Up After Stations")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                    Text("+\(displayDrift)s/\(unitLabel) AVG DROP")
                        .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                        .foregroundStyle(drift.averageDriftSecPerKm > 10 ? SplitlineTheme.ember : SplitlineTheme.mint)
                }

                if runSegments.count >= 2 {
                    let paces = runSegments.compactMap(\.paceSecPerKm).filter { $0.isFinite && $0 >= 0 }.map { $0 * unitFactor }
                    let rawMin = paces.min() ?? (240 * unitFactor)
                    let rawMax = paces.max() ?? (330 * unitFactor)
                    let minPace = max(0, rawMin - 20)
                    let maxPace = max(minPace + 30, rawMax + 20)
                    let baselineDisplay = drift.run1PaceSecPerKm * unitFactor

                    Chart {
                        RuleMark(y: .value("Run 1 Baseline", min(maxPace, max(minPace, baselineDisplay))))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .foregroundStyle(SplitlineTheme.volt.opacity(0.65))

                        ForEach(runSegments) { run in
                            let rawPace = run.paceSecPerKm ?? drift.run1PaceSecPerKm
                            let displayPace = rawPace * unitFactor
                            BarMark(
                                x: .value("Run", run.kind.code),
                                yStart: .value("Baseline", minPace),
                                yEnd: .value("Pace", max(minPace, displayPace)),
                                width: .fixed(20)
                            )
                            .foregroundStyle(
                                rawPace - drift.run1PaceSecPerKm > 12
                                    ? SplitlineTheme.ember
                                    : SplitlineTheme.cyan
                            )
                            .cornerRadius(4)
                        }
                    }
                    .chartYScale(domain: minPace...maxPace)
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
                    .chartXSelection(value: $selectedRunCode)
                    .frame(height: 175)

                    if let selectedCode = selectedRunCode,
                       let match = runSegments.first(where: { $0.kind.code == selectedCode }),
                       let pace = match.paceSecPerKm {
                        let prevStation = session.segments
                            .filter { $0.order < match.order && $0.kind.isStation }
                            .max { $0.order < $1.order }
                        let fadeDisplay = Int(((pace - drift.run1PaceSecPerKm) * unitFactor).rounded())
                        HStack {
                            Text("\(match.title): \(SplitlineFormatters.formatPace(pace, useMetric: appState.profile.useMetricUnits))")
                                .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                .foregroundStyle(SplitlineTheme.volt)
                            Spacer()
                            if let st = prevStation {
                                Text("After \(st.title) (+\(fadeDisplay)s/\(unitLabel))")
                                    .font(.caption)
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }
                        .padding(8)
                        .background(SplitlineTheme.obsidian)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else if let trigger = drift.worstTriggerStation {
                        let worstDisplay = Int((drift.worstDriftSecPerKm * unitFactor).rounded())
                        Text("Peak fade occurred after \(trigger.displayName) (+\(worstDisplay)s/\(unitLabel) vs Run 1).")
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                    }
                } else {
                    Text(L10n.t("Record at least 2 run segments in a workout to graph compromised pace drift.", locale: locale))
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
        }
    }

    private var cardiacDecouplingAndROICard: some View {
        let decoupling = FirstPrinciplesDiagnosticsEngine.analyzeCardiacDecoupling(session: session)
        let roi = FirstPrinciplesDiagnosticsEngine.analyzeTimeGainROI(
            session: session,
            division: session.division,
            useMetricUnits: appState.profile.useMetricUnits
        )
        let badgeTint: Color = switch decoupling.bottleneckType {
        case .centralAerobicDrift: SplitlineTheme.amber
        case .peripheralMuscularFade: SplitlineTheme.ember
        case .evenExecution: SplitlineTheme.mint
        case .insufficientHRData: SplitlineTheme.slate
        }

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("ENDURANCE VS. LEG FATIGUE", color: badgeTint)
                    Spacer()
                    Text(decoupling.bottleneckType.badge)
                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                        .foregroundStyle(SplitlineTheme.obsidian)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(badgeTint)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }

                Text(decoupling.headline)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)

                Text(decoupling.detail)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)

                if decoupling.firstHalfEF > 0 {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 10) {
                            Text("1ST HALF EF \(String(format: "%.2f", decoupling.firstHalfEF))")
                            Text("→")
                            Text("2ND HALF EF \(String(format: "%.2f", decoupling.secondHalfEF))")
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("1ST HALF EFFICIENCY \(String(format: "%.2f", decoupling.firstHalfEF))")
                            Text("2ND HALF EFFICIENCY \(String(format: "%.2f", decoupling.secondHalfEF))")
                        }
                    }
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.cyan)
                }

                HairlineDivider()

                HStack {
                    MicroLabel("FASTEST WAYS TO CUT TIME", color: SplitlineTheme.volt)
                    Spacer()
                    Text("SAVE ~\(SplitlineFormatters.formatClock(roi.totalRecoverableSeconds))")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                }

                ForEach(roi.items.prefix(3)) { item in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(item.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Spacer()
                            Text("-\(SplitlineFormatters.formatClock(item.recoverableSeconds))")
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.mint)
                        }
                        Text(item.action)
                            .font(.caption2)
                            .foregroundStyle(SplitlineTheme.slate)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var tacticalDebriefCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("COACH TAKEAWAYS", color: SplitlineTheme.volt)
                        Text("Top 3 Ways to Improve")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                    if !appState.geminiApiKey.isEmpty {
                        Button {
                            if !appState.storeKit.effectiveProAccess {
                                appState.showingPaywall = true
                                return
                            }
                            Task {
                                isRunningGemini = true
                                insights = await GeminiCoachingClient.analyzeSession(
                                    session,
                                    apiKey: appState.geminiApiKey,
                                    useMetricUnits: appState.profile.useMetricUnits
                                )
                                isRunningGemini = false
                            }
                        } label: {
                            Text(isRunningGemini ? "ANALYZING..." : "GEMINI DEEP PASS")
                                .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                .foregroundStyle(SplitlineTheme.obsidian)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(SplitlineTheme.volt)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                        .disabled(isRunningGemini)
                    }
                }

                ForEach(Array(insights.enumerated()), id: \.element.id) { idx, insight in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text("0\(idx + 1) · \(insight.category)")
                                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                            Spacer()
                            Text(insight.metricCallout)
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.amber)
                        }
                        Text(insight.headline)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                        Text(insight.actionPrescription)
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if idx < insights.count - 1 {
                        HairlineDivider()
                    }
                }
            }
        }
    }

    private var sessionNotesAndCalibrateCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("NOTES & NEXT RACE GOAL", color: SplitlineTheme.cyan)
                    Spacer()
                    Button(isEditingNotes ? "Save Note" : "Edit") {
                        if isEditingNotes {
                            appState.updateSessionMetadata(id: session.id, notes: notesDraft, rpe: rpeValue)
                            appState.showToast("Session log updated")
                        }
                        isEditingNotes.toggle()
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SplitlineTheme.volt)
                }

                HStack {
                    Text("Effort Rating (1–10)")
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                    Spacer()
                    Text("\(rpeValue) / 10")
                        .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                }

                if isEditingNotes {
                    Stepper("Adjust Effort (\(rpeValue)/10)", value: $rpeValue, in: 1...10)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)

                    TextField("Pacing, sled grip, or fueling notes...", text: $notesDraft, axis: .vertical)
                        .lineLimit(2...4)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.chalk)
                        .padding(10)
                        .background(SplitlineTheme.obsidian)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                } else if !notesDraft.isEmpty {
                    Text(notesDraft)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.chalk.opacity(0.9))
                } else {
                    Text("Tap Edit to record effort rating and post-race notes.")
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slateMuted)
                }

                HairlineDivider()

                HardwareGhostButton(
                    title: L10n.t("Set Next Goal 2% Faster", locale: locale),
                    systemImage: "slider.horizontal.3",
                    tint: SplitlineTheme.volt
                ) {
                    appState.calibratePlanFromSession(session)
                    appState.selectedDetailSession = nil
                    appState.newlyCompletedSession = nil
                    appState.selectedTab = .plan
                }

                let isSheet = appState.selectedDetailSession != nil || appState.newlyCompletedSession != nil
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        HardwareGhostButton(
                            title: L10n.t("Pace vs. This Run (Watch)", locale: locale),
                            systemImage: "applewatch",
                            tint: SplitlineTheme.mint
                        ) {
                            if !appState.storeKit.effectiveProAccess && isSheet {
                                appState.pushGhostPRToWatches(session: session, fromSheet: true)
                                appState.selectedDetailSession = nil
                                appState.newlyCompletedSession = nil
                            } else {
                                appState.pushGhostPRToWatches(session: session)
                            }
                        }

                        HardwareGhostButton(
                            title: L10n.t("Race vs. This Time", locale: locale),
                            systemImage: "play.fill",
                            tint: SplitlineTheme.cyan
                        ) {
                            appState.launchGhostPRSession(session: session, fromSheet: isSheet)
                            appState.selectedDetailSession = nil
                            appState.newlyCompletedSession = nil
                        }
                    }

                    VStack(spacing: 8) {
                        HardwareGhostButton(
                            title: L10n.t("Pace vs. This Run (Watch)", locale: locale),
                            systemImage: "applewatch",
                            tint: SplitlineTheme.mint
                        ) {
                            if !appState.storeKit.effectiveProAccess && isSheet {
                                appState.pushGhostPRToWatches(session: session, fromSheet: true)
                                appState.selectedDetailSession = nil
                                appState.newlyCompletedSession = nil
                            } else {
                                appState.pushGhostPRToWatches(session: session)
                            }
                        }

                        HardwareGhostButton(
                            title: L10n.t("Race vs. This Time", locale: locale),
                            systemImage: "play.fill",
                            tint: SplitlineTheme.cyan
                        ) {
                            appState.launchGhostPRSession(session: session, fromSheet: isSheet)
                            appState.selectedDetailSession = nil
                            appState.newlyCompletedSession = nil
                        }
                    }
                }
            }
        }
    }

    private var cumulativeBySegmentID: [String: TimeInterval] {
        var acc: TimeInterval = 0
        var map: [String: TimeInterval] = [:]
        for seg in session.segments {
            acc += seg.actualDuration
            map[seg.id] = acc
        }
        return map
    }

    private var fullSegmentTable: some View {
        let cumulativeMap = cumulativeBySegmentID
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                MicroLabel("FULL SPLIT BREAKDOWN")
                Spacer()
                Text("Tap row for split insights")
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)
            }
            ChronoPanel(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(session.segments.enumerated()), id: \.element.id) { idx, seg in
                        let isExpanded = expandedSegmentID == seg.id
                        VStack(alignment: .leading, spacing: 0) {
                            Button {
                                withAnimation(.snappy(duration: 0.22)) {
                                    expandedSegmentID = isExpanded ? nil : seg.id
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    SegmentCodeBadge(kind: seg.kind)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(seg.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(SplitlineTheme.chalk)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                        HStack(spacing: 8) {
                                            Text("TGT \(SplitlineFormatters.formatClock(seg.targetDuration))")
                                            if let hr = seg.averageHeartRate {
                                                Text("·")
                                                Text("\(hr) BPM")
                                            }
                                        }
                                        .font(SplitlineTheme.chronoDigits(10.5))
                                        .foregroundStyle(SplitlineTheme.slate)
                                    }

                                    Spacer()

                                    DeltaPill(seconds: seg.delta)

                                    Text(SplitlineFormatters.formatClock(seg.actualDuration))
                                        .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                                        .monospacedDigit()
                                        .foregroundStyle(SplitlineTheme.chalk)
                                        .frame(width: 56, alignment: .trailing)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if isExpanded {
                                splitDiagnosticDrawer(seg: seg, cumulativeActual: cumulativeMap[seg.id])
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }

                        if idx < session.segments.count - 1 {
                            HairlineDivider().padding(.leading, 62)
                        }
                    }
                }
            }
        }
    }

    private func splitDiagnosticDrawer(seg: RecordedSegment, cumulativeActual: TimeInterval?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                if let cum = cumulativeActual {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("CUMULATIVE CLOCK")
                        Text(SplitlineFormatters.formatClock(cum, alwaysIncludeHours: cum >= 3600))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                }
                Spacer()
                if let pace = seg.paceSecPerKm {
                    VStack(alignment: .trailing, spacing: 2) {
                        MicroLabel("AVG PACE")
                        Text(SplitlineFormatters.formatPace(pace, useMetric: appState.profile.useMetricUnits))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                    }
                } else {
                    VStack(alignment: .trailing, spacing: 2) {
                        MicroLabel("DELTA VS TARGET")
                        Text(SplitlineFormatters.formatDelta(seg.delta))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(seg.delta <= 0 ? SplitlineTheme.mint : SplitlineTheme.ember)
                    }
                }
            }

            if !seg.specLabel.isEmpty {
                Text(seg.specLabel)
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SplitlineTheme.surfaceElevated)
    }
}

private struct ExportedFileItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
