import SwiftUI
import SplitlineCore

struct RacePlanView: View {
    @Environment(AppState.self) private var appState
    @State private var editingSegment: RaceSegmentPlan?
    @State private var goalSliderSeconds: Double = 4380
    @State private var showingWristband = false

    private var goalRange: ClosedRange<Double> {
        switch appState.selectedFormat {
        case .fullRace: 3240...7200       // 54m - 120m
        case .doubles: 2880...6600        // 48m - 110m
        case .halfSim: 1500...3900        // 25m - 65m
        case .compromisedIntervals: 1200...3300
        }
    }

    var body: some View {
        @Bindable var state = appState

        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        goalHeroPanel
                        configControls
                        timingSheet
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 96)
                }

                stickyActionBar
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Race Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        appState.showingPlaybook = true
                    } label: {
                        Label("Race Prep", systemImage: "list.clipboard")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(SplitlineTheme.cyan)
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !appState.customOverrides.isEmpty {
                        Button("Reset") {
                            appState.clearAllOverrides()
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.ember)
                    }
                    Button {
                        appState.showingGlossary = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .foregroundStyle(SplitlineTheme.cyan)
                    Button {
                        showingWristband = true
                    } label: {
                        Image(systemName: "rectangle.and.paperclip")
                    }
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
            .onAppear {
                goalSliderSeconds = appState.activePlan.goalSeconds
            }
            .onChange(of: appState.activePlan.goalSeconds) { _, newValue in
                goalSliderSeconds = newValue
            }
            .sheet(item: $editingSegment) { seg in
                SegmentOverrideSheet(segment: seg) { newDuration in
                    appState.setOverride(segmentID: seg.id, duration: newDuration)
                }
                .preferredColorScheme(.dark)
            }
            .sheet(isPresented: $showingWristband) {
                PacingWristbandSheet(plan: appState.activePlan, useMetric: appState.profile.useMetricUnits)
                    .preferredColorScheme(.dark)
            }
        }
    }

    private var goalHeroPanel: some View {
        let plan = appState.activePlan
        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        MicroLabel("TARGET FINISH · \(plan.format.shortLabel)", color: SplitlineTheme.volt)
                        Text(SplitlineFormatters.formatClock(goalSliderSeconds, alwaysIncludeHours: goalSliderSeconds >= 3600))
                            .font(SplitlineTheme.heroDigits(46))
                            .monospacedDigit()
                            .foregroundStyle(SplitlineTheme.chalk)
                            .contentTransition(.numericText())
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        stepButton(label: "-30s") {
                            let next = max(goalRange.lowerBound, goalSliderSeconds - 30)
                            goalSliderSeconds = next
                            appState.updateGoalSeconds(next)
                        }
                        stepButton(label: "+30s") {
                            let next = min(goalRange.upperBound, goalSliderSeconds + 30)
                            goalSliderSeconds = next
                            appState.updateGoalSeconds(next)
                        }
                    }
                }

                Slider(value: $goalSliderSeconds, in: goalRange, step: 30) {
                    Text("Goal Finish Time")
                } onEditingChanged: { editing in
                    if !editing {
                        appState.updateGoalSeconds(goalSliderSeconds)
                    }
                }
                .tint(SplitlineTheme.volt)
                .sensoryFeedback(.selection, trigger: Int(goalSliderSeconds))

                RaceAnatomyRibbon(plan: plan)

                HairlineDivider()

                let runCount = plan.segments.filter { $0.kind.isRun }.count
                HStack(spacing: 0) {
                    summaryCell(label: "\(runCount)× RUNS", value: SplitlineFormatters.formatClock(plan.totalRunTarget), tint: SplitlineTheme.cyan)
                    summaryCell(label: "STATIONS", value: SplitlineFormatters.formatClock(plan.totalStationTarget), tint: SplitlineTheme.ember)
                    summaryCell(label: "TRANSITIONS", value: SplitlineFormatters.formatClock(plan.totalRoxzoneTarget), tint: SplitlineTheme.amber)
                    summaryCell(
                        label: "AVG RUN",
                        value: SplitlineFormatters.formatPace(plan.averageRunPaceSecPerKm, useMetric: appState.profile.useMetricUnits),
                        tint: SplitlineTheme.volt
                    )
                }
            }
        }
    }

    private func stepButton(label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                .foregroundStyle(SplitlineTheme.chalk)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(SplitlineTheme.obsidian)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(SplitlineTheme.hairlineStrong, lineWidth: 0.75))
        }
        .buttonStyle(.plain)
    }

    private func summaryCell(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            MicroLabel(label)
            Text(value)
                .font(SplitlineTheme.chronoDigits(13.5, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var configControls: some View {
        @Bindable var state = appState

        return VStack(alignment: .leading, spacing: 10) {
            Picker("Format", selection: $state.selectedFormat) {
                ForEach(RaceFormat.allCases) { fmt in
                    Text(fmt.shortLabel).tag(fmt)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: appState.selectedFormat) { _, _ in
                appState.rebuildPlanAndLoad()
            }

            VStack(spacing: 10) {
                Menu {
                    ForEach(RaceDivision.allCases) { div in
                        Button(div.displayName) {
                            appState.profile.division = div
                            appState.rebuildPlanAndLoad()
                        }
                    }
                } label: {
                    HStack {
                        MicroLabel("DIVISION")
                        Spacer()
                        Text(appState.profile.division.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.chalk)
                        Text("· \(appState.profile.division.stationSpec(for: .sledPush, useMetric: appState.profile.useMetricUnits))")
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.volt)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(SplitlineTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75))
                }

                MicroLabel("PACING STYLE (RUN VS. STATION BALANCE)")

                Picker("Archetype", selection: $state.profile.archetype) {
                    ForEach(AthleteArchetype.allCases) { arch in
                        Text(arch.displayName).tag(arch)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: appState.profile.archetype) { _, _ in
                    appState.rebuildPlanAndLoad()
                }
            }
        }
    }

    private var cumulativeMap: [String: TimeInterval] {
        var acc: TimeInterval = 0
        var map: [String: TimeInterval] = [:]
        for seg in appState.activePlan.segments {
            acc += seg.targetDuration
            map[seg.id] = acc
        }
        return map
    }

    private var timingSheet: some View {
        let cumulativeByID = cumulativeMap
        return VStack(alignment: .leading, spacing: 8) {
            if appState.guidedModeEnabled {
                HStack(spacing: 8) {
                    Text("BLUE Runs · ORANGE Stations · AMBER Transitions (Roxzone) · Tap any stage to adjust its target.")
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Button("Key") {
                        appState.showingGlossary = true
                    }
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.cyan)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(SplitlineTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack {
                MicroLabel("STAGE-BY-STAGE PLAN · TAP TO EDIT")
                Spacer()
                Text("\(appState.activePlan.segments.count) STAGES")
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.slate)
            }

            ChronoPanel(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(appState.activePlan.segments.enumerated()), id: \.element.id) { idx, seg in
                        HStack(spacing: 8) {
                            Button {
                                if !appState.storeKit.effectiveProAccess && !seg.isCustomOverride && appState.customOverrides.count >= 1 {
                                    appState.showToast("Splitline Pro unlocks unlimited segment locks")
                                    appState.showingPaywall = true
                                } else {
                                    editingSegment = seg
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    SegmentCodeBadge(kind: seg.kind)

                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(seg.title)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(SplitlineTheme.chalk)
                                            if seg.isCustomOverride {
                                                Text("LOCKED")
                                                    .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                                                    .foregroundStyle(SplitlineTheme.volt)
                                                    .padding(.horizontal, 4)
                                                    .padding(.vertical, 1)
                                                    .background(SplitlineTheme.volt.opacity(0.14))
                                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                                            }
                                        }
                                        Text(seg.specLabel)
                                            .font(.caption2)
                                            .foregroundStyle(SplitlineTheme.slate)
                                    }

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text(SplitlineFormatters.formatClock(seg.targetDuration))
                                            .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                                            .monospacedDigit()
                                            .foregroundStyle(SplitlineTheme.chalk)
                                        if let penalty = seg.compromisedPenaltySecPerKm, penalty >= 2 {
                                            Text("+\(Int(penalty.rounded()))s drift")
                                                .font(SplitlineTheme.chronoDigits(10, weight: .semibold))
                                                .foregroundStyle(SplitlineTheme.ember)
                                        } else if let cum = cumulativeByID[seg.id] {
                                            Text("@ \(SplitlineFormatters.formatClock(cum, alwaysIncludeHours: cum >= 3600))")
                                                .font(SplitlineTheme.chronoDigits(10, weight: .semibold))
                                                .foregroundStyle(SplitlineTheme.slate)
                                        }
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if let station = seg.kind.stationValue {
                                Button {
                                    appState.selectedTutorial = BeginnerAcademyEngine
                                        .stationTutorials(for: appState.profile.division, useMetric: appState.profile.useMetricUnits)
                                        .first(where: { $0.station == station })
                                } label: {
                                    Image(systemName: "figure.strengthtraining.traditional")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.cyan)
                                        .frame(width: 28, height: 28)
                                        .background(SplitlineTheme.cyan.opacity(0.14))
                                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("View \(seg.title) form guide")
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)

                        if idx < appState.activePlan.segments.count - 1 {
                            HairlineDivider()
                                .padding(.leading, 62)
                        }
                    }
                }
            }
        }
    }

    private var stickyActionBar: some View {
        HStack(spacing: 10) {
            HardwareGhostButton(title: "Sync Watches", systemImage: "applewatch.radiowaves.left.and.right") {
                appState.syncPlanToWatches()
            }
            HardwareVoltButton(title: "Run This Plan", systemImage: "play.fill") {
                appState.launchLiveSession()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(SplitlineTheme.obsidian.opacity(0.96))
        .overlay(alignment: .top) { HairlineDivider() }
    }
}
