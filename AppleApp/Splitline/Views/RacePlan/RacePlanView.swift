import SwiftUI
import SplitlineCore

struct RacePlanView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var editingSegment: RaceSegmentPlan?
    @State private var goalSliderSeconds: Double = 4380
    @State private var showingWristband = false
    @State private var showMyGymPlan = false
    @State private var showingSetupControls = false
    @State private var expandedSegmentID: String?

    private var displayedPlan: RacePlan {
        showMyGymPlan ? appState.adaptedActivePlan : appState.activePlan
    }

    private var activePlanOverrideCount: Int {
        appState.activePlan.segments.filter(\.isCustomOverride).count
    }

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
                    VStack(alignment: .leading, spacing: 20) {
                        goalHeroPanel
                        configControls
                        timingSheet
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 16)
                }

                stickyActionBar
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle(L10n.t("Race Plan", locale: locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        appState.showingPlaybook = true
                    } label: {
                        Label(L10n.t("Race Prep", locale: locale), systemImage: "list.clipboard")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(SplitlineTheme.cyan)
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if activePlanOverrideCount > 0 {
                        Button(L10n.t("Reset", locale: locale)) {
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
                    .accessibilityLabel("HYROX Guide & Glossary")
                    Button {
                        showingWristband = true
                    } label: {
                        Image(systemName: "rectangle.and.paperclip")
                    }
                    .foregroundStyle(SplitlineTheme.volt)
                    .accessibilityLabel("Pacing Wristband")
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
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
            }
            .sheet(isPresented: $showingWristband) {
                PacingWristbandSheet(plan: displayedPlan, useMetric: appState.profile.useMetricUnits)
                    .environment(\.locale, appState.effectiveLocale)
                    .preferredColorScheme(.dark)
            }
        }
    }

    private var goalHeroPanel: some View {
        let plan = appState.activePlan
        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        MicroLabel("TARGET FINISH · \(plan.format.shortLabel(useMetric: appState.profile.useMetricUnits))", color: SplitlineTheme.volt)
                        Text(SplitlineFormatters.formatClock(goalSliderSeconds, alwaysIncludeHours: goalSliderSeconds >= 3600))
                            .font(SplitlineTheme.heroDigits(44))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.74)
                            .foregroundStyle(SplitlineTheme.chalk)
                            .contentTransition(.numericText())
                    }
                    Spacer(minLength: 4)
                    HStack(spacing: 6) {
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
                HStack(spacing: 6) {
                    summaryCell(label: "\(runCount)× RUNS", value: SplitlineFormatters.formatClock(plan.totalRunTarget), tint: SplitlineTheme.cyan)
                    summaryCell(label: "STATIONS", value: SplitlineFormatters.formatClock(plan.totalStationTarget), tint: SplitlineTheme.ember)
                    summaryCell(label: "CHUTES", value: SplitlineFormatters.formatClock(plan.totalRoxzoneTarget), tint: SplitlineTheme.amber)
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
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            Text(value)
                .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(tint)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var configControls: some View {
        @Bindable var state = appState

        return VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.85)) {
                    showingSetupControls.toggle()
                }
            } label: {
                ChronoPanel(padding: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)

                        Text("\(appState.selectedFormat.shortLabel(useMetric: appState.profile.useMetricUnits)) · \(appState.profile.division.shortCode) · \(appState.profile.archetype.displayName)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)

                        Spacer(minLength: 4)

                        Text(L10n.t(showingSetupControls ? "Done" : "Tune", locale: locale))
                            .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                        Image(systemName: showingSetupControls ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                    }
                }
            }
            .buttonStyle(ChronoPressStyle())

            if showingSetupControls {
                ChronoPanel(padding: 12) {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("Format", selection: $state.selectedFormat) {
                            ForEach(RaceFormat.allCases) { fmt in
                                Text(fmt.shortLabel(useMetric: appState.profile.useMetricUnits)).tag(fmt)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: appState.selectedFormat) { _, _ in
                            appState.rebuildPlanAndLoad()
                        }

                        Menu {
                            ForEach(RaceDivision.allCases) { div in
                                Button(div.displayName) {
                                    appState.profile.division = div
                                    appState.rebuildPlanAndLoad()
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                MicroLabel("DIVISION")
                                Spacer()
                                Text(appState.profile.division.displayName)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.78)
                                Text("· \(appState.profile.division.stationSpec(for: .sledPush, useMetric: appState.profile.useMetricUnits))")
                                    .font(.caption)
                                    .foregroundStyle(SplitlineTheme.slate)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.78)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.volt)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(SplitlineTheme.surfaceInset)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75))
                        }

                        MicroLabel("PACING STYLE")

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
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var cumulativeMap: [String: TimeInterval] {
        var acc: TimeInterval = 0
        var map: [String: TimeInterval] = [:]
        for seg in displayedPlan.segments {
            acc += seg.targetDuration
            map[seg.id] = acc
        }
        return map
    }

    private var timingSheet: some View {
        let planToShow = displayedPlan
        let cumulativeByID = cumulativeMap
        let hasActiveSwaps = appState.profile.equipmentProfile != .officialHyrox || !appState.profile.activeJointFlags.isEmpty

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    Circle().fill(SplitlineTheme.cyan).frame(width: 6, height: 6)
                    Text("Run")
                }
                HStack(spacing: 4) {
                    Circle().fill(SplitlineTheme.ember).frame(width: 6, height: 6)
                    Text("Station")
                }
                HStack(spacing: 4) {
                    Circle().fill(SplitlineTheme.amber).frame(width: 6, height: 6)
                    Text("Transition")
                }
                Spacer()
                Button("Glossary") {
                    appState.showingGlossary = true
                }
                .font(.caption2.weight(.bold))
                .foregroundStyle(SplitlineTheme.cyan)
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(SplitlineTheme.slate)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            HStack(spacing: 8) {
                MicroLabel("STAGE-BY-STAGE PLAN")
                    .lineLimit(1)
                Spacer()
                HStack(spacing: 3) {
                    modeChip(title: "Race Spec", active: !showMyGymPlan) {
                        showMyGymPlan = false
                    }
                    modeChip(title: hasActiveSwaps ? "My Gym •" : "My Gym", active: showMyGymPlan) {
                        showMyGymPlan = true
                    }
                }
                .padding(2)
                .background(SplitlineTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }

            ChronoPanel(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(planToShow.segments.enumerated()), id: \.element.id) { idx, seg in
                        let isExpanded = expandedSegmentID == seg.id
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(spacing: 8) {
                                Button {
                                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) {
                                        expandedSegmentID = isExpanded ? nil : seg.id
                                    }
                                } label: {
                                    HStack(spacing: 10) {
                                        SegmentCodeBadge(kind: seg.kind)

                                        VStack(alignment: .leading, spacing: 2) {
                                            HStack(spacing: 6) {
                                                Text(seg.title)
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundStyle(SplitlineTheme.chalk)
                                                    .lineLimit(1)
                                                if seg.isCustomOverride {
                                                    StatusBadge(text: "LOCKED", tint: SplitlineTheme.volt)
                                                }
                                            }
                                            Text(seg.specLabel)
                                                .font(.caption2)
                                                .foregroundStyle(SplitlineTheme.slate)
                                                .lineLimit(1)
                                        }

                                        Spacer()

                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text(SplitlineFormatters.formatClock(seg.targetDuration))
                                                .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                                                .monospacedDigit()
                                                .foregroundStyle(SplitlineTheme.chalk)
                                            if let penalty = seg.compromisedPenaltySecPerKm, penalty >= 2 {
                                                let hasShock = PacingEngine.compromisedRunStrategy(for: seg, in: planToShow, useMetricUnits: appState.profile.useMetricUnits)?.precedingStation != nil
                                                Text(hasShock ? "+\(Int(penalty.rounded()))s · 300m reset" : "+\(Int(penalty.rounded()))s drift")
                                                    .font(SplitlineTheme.chronoDigits(9.5, weight: .semibold))
                                                    .foregroundStyle(SplitlineTheme.ember)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.75)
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
                                        stationRowThumbnail(station: station, hasActiveSwaps: hasActiveSwaps)
                                    }
                                    .buttonStyle(ChronoPressStyle())
                                    .accessibilityLabel("View \(seg.title) form guide")
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)

                            if isExpanded {
                                expandedSegmentDetail(
                                    seg: seg,
                                    planToShow: planToShow,
                                    cumulativeSeconds: cumulativeByID[seg.id]
                                )
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }

                        if idx < planToShow.segments.count - 1 {
                            HairlineDivider()
                                .padding(.leading, 62)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func stationRowThumbnail(station: HybridStation, hasActiveSwaps: Bool) -> some View {
        if showMyGymPlan && hasActiveSwaps {
            let swap = EquipmentSwapEngine.swap(
                for: station,
                equipment: appState.profile.equipmentProfile,
                division: appState.profile.division,
                useMetric: appState.profile.useMetricUnits,
                activeJoints: appState.profile.activeJointFlags
            )
            VariationMiniDiagramBadge(
                pattern: swap.movementPattern,
                propStyle: swap.propStyle,
                isJointModified: swap.isJointModified
            )
            .scaleEffect(0.68)
            .frame(width: 34, height: 32)
        } else {
            let guide = StationVisualGuideEngine.guide(
                for: station,
                division: appState.profile.division,
                useMetric: appState.profile.useMetricUnits
            )
            Color.clear
                .frame(width: 44, height: 30)
                .overlay {
                    Image(guide.assetName)
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(SplitlineTheme.hairlineStrong, lineWidth: 0.75)
                )
        }
    }

    @ViewBuilder
    private func expandedSegmentDetail(
        seg: RaceSegmentPlan,
        planToShow: RacePlan,
        cumulativeSeconds: TimeInterval?
    ) -> some View {
        let strategy = seg.kind.isRun
            ? PacingEngine.compromisedRunStrategy(
                for: seg,
                in: planToShow,
                useMetricUnits: appState.profile.useMetricUnits
            )
            : nil

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                if let cum = cumulativeSeconds {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("CUMULATIVE CHECKPOINT")
                        Text(SplitlineFormatters.formatClock(cum, alwaysIncludeHours: cum >= 3600))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                }
                Spacer()
                if let pace = strategy?.cruisePaceSecPerKm {
                    VStack(alignment: .trailing, spacing: 2) {
                        MicroLabel("CRUISE PACE TARGET")
                        Text(SplitlineFormatters.formatPace(pace, useMetric: appState.profile.useMetricUnits))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                    }
                }
            }

            if let strategy {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("FIRST 300M RESET", color: SplitlineTheme.amber)
                        Text("\(SplitlineFormatters.formatClock(strategy.shockPhaseTargetSeconds)) · \(SplitlineFormatters.formatPace(strategy.shockPaceSecPerKm, useMetric: appState.profile.useMetricUnits))")
                            .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        MicroLabel("CRUISE PHASE", color: SplitlineTheme.mint)
                        Text(SplitlineFormatters.formatClock(strategy.cruisePhaseTargetSeconds))
                            .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                }
                .padding(8)
                .background(SplitlineTheme.obsidian.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack(spacing: 8) {
                Button {
                    if !appState.storeKit.effectiveProAccess && !seg.isCustomOverride && activePlanOverrideCount >= 1 {
                        appState.showToast("Splitline Pro unlocks unlimited segment locks")
                        appState.showingPaywall = true
                    } else {
                        editingSegment = seg
                    }
                } label: {
                    Label(L10n.t("Adjust Target", locale: locale), systemImage: "slider.horizontal.3")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.volt)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(SplitlineTheme.volt.opacity(0.14))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                if let station = seg.kind.stationValue {
                    Button {
                        appState.selectedTutorial = BeginnerAcademyEngine
                            .stationTutorials(for: appState.profile.division, useMetric: appState.profile.useMetricUnits)
                            .first(where: { $0.station == station })
                    } label: {
                        Label(L10n.t("Form Guide", locale: locale), systemImage: "figure.strengthtraining.traditional")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.cyan)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(SplitlineTheme.cyan.opacity(0.14))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SplitlineTheme.surfaceElevated)
    }

    private func modeChip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(active ? SplitlineTheme.volt : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var stickyActionBar: some View {
        HStack(spacing: 10) {
            HardwareGhostButton(title: L10n.t("Sync Watches", locale: locale), systemImage: "applewatch.radiowaves.left.and.right") {
                appState.syncPlanToWatches()
            }
            HardwareVoltButton(title: L10n.t("Run This Plan", locale: locale), systemImage: "play.fill") {
                appState.launchLiveSession()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(SplitlineTheme.obsidian.opacity(0.96))
        .overlay(alignment: .top) { HairlineDivider() }
    }
}
