import SwiftUI
import SplitlineCore

struct StationTutorialSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    let tutorial: StationTutorial
    var isInsideLiveSession: Bool = false
    var initialEquipment: GymEquipmentProfile? = nil
    var initialJoints: [JointCheckArea]? = nil

    @State private var selectedStepIndex: Int = 0
    @State private var selectedEquipment: GymEquipmentProfile = .officialHyrox
    @State private var previewJointFlags: Set<JointCheckArea> = []
    @State private var showOfficialComparison: Bool = false

    private var visualGuide: StationVisualGuide {
        StationVisualGuideEngine.guide(
            for: tutorial.station,
            division: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )
    }

    private var activeJointArray: [JointCheckArea] {
        JointCheckArea.allCases.filter { $0 != .allGood && previewJointFlags.contains($0) }
    }

    private var activeSwap: StationEquipmentSwap {
        EquipmentSwapEngine.swap(
            for: tutorial.station,
            equipment: selectedEquipment,
            division: appState.profile.division,
            useMetric: appState.profile.useMetricUnits,
            activeJoints: activeJointArray
        )
    }

    private var variationCatalog: [StationVariationOption] {
        EquipmentSwapEngine.variationCatalog(
            for: tutorial.station,
            division: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )
    }

    private var isVariationActive: Bool {
        selectedEquipment != .officialHyrox || !activeJointArray.isEmpty
    }

    private var differsFromProfile: Bool {
        let profileJoints = Set(appState.profile.activeJointFlags.filter { $0 != .allGood })
        let currentJoints = Set(activeJointArray)
        return selectedEquipment != appState.profile.equipmentProfile || currentJoints != profileJoints
    }

    private var isMastered: Bool {
        appState.completedLessonIDs.contains(tutorial.id)
    }

    private var planTargetDuration: TimeInterval {
        if let existing = appState.activePlan.segments.first(where: { $0.kind.stationValue == tutorial.station })?.targetDuration {
            return existing
        }
        let fullPlan = PacingEngine.generatePlan(
            name: appState.profile.targetRaceName,
            goalSeconds: appState.profile.goalFinishSeconds,
            division: appState.profile.division,
            format: .fullRace,
            archetype: appState.profile.archetype,
            useMetricUnits: appState.profile.useMetricUnits
        )
        return fullPlan.segments.first(where: { $0.kind.stationValue == tutorial.station })?.targetDuration
            ?? (180 * tutorial.station.baselineShareWeight * appState.profile.division.stationDifficultyFactor)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerCard
                    variationControlDeck

                    if isVariationActive {
                        VariationFormVisualCard(swap: activeSwap) {
                            appState.speakVariationWalkthrough(activeSwap)
                        }
                        variationExecutionBlueprintCard
                        officialComparisonDisclosure
                    } else {
                        StationFormHeroCard(
                            tutorial: tutorial,
                            guide: visualGuide,
                            selectedStepIndex: $selectedStepIndex
                        )
                        standardCard
                        VariationFormVisualCard(swap: activeSwap) {
                            appState.speakVariationWalkthrough(activeSwap)
                        }
                        executionStepsCard
                        FormPassVsNoRepCard(guide: visualGuide, useMetric: appState.profile.useMetricUnits)
                        noRepTrapsCard
                    }

                    pacingAndDrillCard
                    actionBar
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Station \(String(format: "%02d", tutorial.orderNumber)) · \(tutorial.station.shortName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("Done", locale: locale)) {
                        dismiss()
                    }
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
            .onAppear {
                selectedEquipment = initialEquipment ?? appState.selectedTutorialEquipment ?? appState.profile.equipmentProfile
                let sourceJoints = initialJoints ?? appState.profile.activeJointFlags
                previewJointFlags = Set(sourceJoints.filter { $0 != .allGood })
            }
            .onDisappear {
                if !isInsideLiveSession {
                    appState.stopCoachingCue()
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerCard: some View {
        let swap = activeSwap
        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(String(format: "STN %02d · %@", tutorial.orderNumber, tutorial.station.compactCode))
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.ember)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(SplitlineTheme.ember.opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    Spacer()
                    if isVariationActive {
                        StatusBadge(
                            text: swap.isJointModified ? "JOINT-SAFE" : selectedEquipment.shortBadge,
                            tint: swap.isJointModified ? SplitlineTheme.mint : SplitlineTheme.cyan,
                            filled: false
                        )
                    }
                    Text(tutorial.difficultyBadge)
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }

                Text(isVariationActive ? swap.substituteTitle : tutorial.station.displayName)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)

                if isVariationActive {
                    Text("\(tutorial.station.displayName) · \(swap.movementPattern.shortTag)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.slate)
                }

                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel(isVariationActive ? "VARIATION SPEC (\(appState.profile.division.shortCode))" : "OFFICIAL SPEC (\(appState.profile.division.shortCode))")
                        Text(isVariationActive ? swap.substituteSpec : tutorial.officialSpec)
                            .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        MicroLabel(isVariationActive ? "VARIATION TARGET" : "PLAN TARGET")
                        Text(isVariationActive ? swap.targetDurationLabel : SplitlineFormatters.formatClock(planTargetDuration))
                            .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
        }
    }

    private var standardCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 8) {
                MicroLabel("OFFICIAL MOVEMENT STANDARD", color: SplitlineTheme.cyan)
                Text(tutorial.movementStandard)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.chalk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var variationControlDeck: some View {
        let swap = activeSwap
        let jointChips: [(area: JointCheckArea, titleKey: String)] = [
            (.allGood, "All Impact"),
            (.knees, "Knees"),
            (.lowerBack, "Low Back"),
            (.shoulders, "Shoulders")
        ]

        return ChronoPanel(elevated: swap.isJointModified || selectedEquipment != .officialHyrox) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    MicroLabel("Variation Guide", color: SplitlineTheme.mint)
                    Spacer()
                    if swap.isJointModified {
                        StatusBadge(text: "JOINT-SAFE", tint: SplitlineTheme.mint, filled: true)
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible(minimum: 0), spacing: 6), GridItem(.flexible(minimum: 0), spacing: 6)], spacing: 6) {
                    ForEach(GymEquipmentProfile.allCases) { gym in
                        let isSelected = selectedEquipment == gym
                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                selectedEquipment = gym
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: gym.systemImage)
                                    .font(.caption.weight(.bold))
                                Text(gym.shortBadge)
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.76)
                            }
                            .foregroundStyle(isSelected ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 8)
                            .background(isSelected ? SplitlineTheme.volt : SplitlineTheme.surfaceInset)
                            .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                                    .strokeBorder(isSelected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: 0.75)
                            )
                        }
                        .buttonStyle(ChronoPressStyle())
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(jointChips, id: \.area) { chip in
                            let isChipSelected = chip.area == .allGood
                                ? previewJointFlags.isEmpty
                                : previewJointFlags.contains(chip.area)
                            Button {
                                withAnimation(.snappy(duration: 0.2)) {
                                    if chip.area == .allGood {
                                        previewJointFlags.removeAll()
                                    } else if previewJointFlags.contains(chip.area) {
                                        previewJointFlags.remove(chip.area)
                                    } else {
                                        previewJointFlags.insert(chip.area)
                                    }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: chip.area == .allGood ? "checkmark.shield" : "bandage")
                                        .font(.caption2.weight(.bold))
                                    Text(L10n.t(chip.titleKey, locale: locale))
                                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                }
                                .foregroundStyle(isChipSelected ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(isChipSelected ? SplitlineTheme.mint : SplitlineTheme.surfaceInset)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule()
                                        .strokeBorder(isChipSelected ? SplitlineTheme.mint : SplitlineTheme.hairline, lineWidth: 0.75)
                                )
                            }
                            .buttonStyle(ChronoPressStyle())
                        }
                    }
                }

                if !variationCatalog.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(variationCatalog) { option in
                                let matchesOption = option.equipment == selectedEquipment
                                    && Set(option.jointFlags) == Set(activeJointArray)
                                Button {
                                    withAnimation(.snappy(duration: 0.2)) {
                                        selectedEquipment = option.equipment
                                        previewJointFlags = Set(option.jointFlags.filter { $0 != .allGood })
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Text(option.categoryTag)
                                            .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                            .foregroundStyle(matchesOption ? SplitlineTheme.obsidian.opacity(0.8) : SplitlineTheme.cyan)
                                        Text(option.swap.movementPattern.shortTag)
                                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                            .foregroundStyle(matchesOption ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(matchesOption ? SplitlineTheme.cyan : SplitlineTheme.surfaceInset)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(matchesOption ? SplitlineTheme.cyan : SplitlineTheme.hairline, lineWidth: 0.75)
                                    )
                                }
                                .buttonStyle(ChronoPressStyle())
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(swap.substituteTitle)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                    HStack(spacing: 8) {
                        Text(swap.substituteSpec)
                            .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text("·")
                            .foregroundStyle(SplitlineTheme.slate)
                        Text(swap.targetDurationLabel)
                            .font(SplitlineTheme.chronoDigits(11, weight: .semibold))
                            .foregroundStyle(SplitlineTheme.cyan)
                            .lineLimit(1)
                    }
                    Text(swap.coachingCue)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)
                    if let jointNote = swap.jointNote {
                        Text(jointNote)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.amber)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if differsFromProfile && !isInsideLiveSession {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            appState.profile.activeJointFlags = activeJointArray
                            appState.setEquipmentProfile(selectedEquipment)
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption.weight(.bold))
                            Text(L10n.t("Apply to My Profile", locale: locale))
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        }
                        .foregroundStyle(SplitlineTheme.obsidian)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(SplitlineTheme.mint)
                        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                    }
                    .buttonStyle(ChronoPressStyle())
                }
            }
        }
    }

    private var variationExecutionBlueprintCard: some View {
        let swap = activeSwap
        let phases = swap.phases

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("VARIATION EXECUTION BLUEPRINT", color: SplitlineTheme.volt)
                    Spacer()
                    StatusBadge(text: swap.movementPattern.shortTag, tint: SplitlineTheme.cyan, filled: false)
                }

                ForEach(Array(phases.enumerated()), id: \.offset) { idx, phase in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(String(format: "%02d", idx + 1))
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.obsidian)
                                .frame(width: 24, height: 20)
                                .background(SplitlineTheme.volt)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            Text(phase.headline)
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Spacer(minLength: 4)
                            StatusBadge(text: phase.alignmentTag, tint: SplitlineTheme.cyan, filled: false)
                        }
                        Text(phase.cue)
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(SplitlineTheme.surfaceInset.opacity(0.65))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                if !swap.setupChecklist.isEmpty || !swap.scalingTip.isEmpty {
                    HairlineDivider()
                }
                if !swap.setupChecklist.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "wrench.and.screwdriver.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(SplitlineTheme.mint)
                            .padding(.top, 2)
                        VStack(alignment: .leading, spacing: 2) {
                            MicroLabel("Setup", color: SplitlineTheme.mint)
                            Text(swap.setupChecklist)
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.slate)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if !swap.scalingTip.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "dial.low.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(SplitlineTheme.amber)
                            .padding(.top, 2)
                        VStack(alignment: .leading, spacing: 2) {
                            MicroLabel("Scaling", color: SplitlineTheme.amber)
                            Text(swap.scalingTip)
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.slate)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }

    private var officialComparisonDisclosure: some View {
        ChronoPanel {
            DisclosureGroup(isExpanded: $showOfficialComparison) {
                VStack(alignment: .leading, spacing: 14) {
                    StationFormHeroCard(
                        tutorial: tutorial,
                        guide: visualGuide,
                        selectedStepIndex: $selectedStepIndex
                    )
                    standardCard
                    executionStepsCard
                    FormPassVsNoRepCard(guide: visualGuide, useMetric: appState.profile.useMetricUnits)
                    noRepTrapsCard
                }
                .padding(.top, 10)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                    Text(L10n.t("Compare Official HYROX Standard", locale: locale))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                }
            }
            .tint(SplitlineTheme.cyan)
        }
    }

    private var executionStepsCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("3-STEP EXECUTION BLUEPRINT", color: SplitlineTheme.volt)
                ForEach(Array(tutorial.executionSteps.enumerated()), id: \.offset) { idx, cue in
                    let isSelected = idx == selectedStepIndex
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            selectedStepIndex = idx
                        }
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Text(String(format: "%02d", idx + 1))
                                .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                .foregroundStyle(isSelected ? SplitlineTheme.obsidian : SplitlineTheme.volt)
                                .frame(width: 26, height: 22)
                                .background(isSelected ? SplitlineTheme.volt : SplitlineTheme.volt.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            Text(cue)
                                .font(.subheadline)
                                .foregroundStyle(isSelected ? SplitlineTheme.chalk : SplitlineTheme.slate)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(isSelected ? SplitlineTheme.volt.opacity(0.08) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var noRepTrapsCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SplitlineTheme.ember)
                    MicroLabel("JUDGE NO-REP & PENALTY TRAPS", color: SplitlineTheme.ember)
                }

                ForEach(tutorial.judgeNoRepTraps, id: \.self) { trap in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(SplitlineTheme.ember)
                            .frame(width: 5, height: 5)
                            .padding(.top, 6)
                        Text(trap)
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var pacingAndDrillCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("BEGINNER PACING RULE", color: SplitlineTheme.mint)
                Text(tutorial.beginnerPacingRule)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .fixedSize(horizontal: false, vertical: true)

                HairlineDivider()

                HStack {
                    MicroLabel("SCALING PRACTICE DRILL", color: SplitlineTheme.amber)
                    Spacer()
                    Text("\(tutorial.estimatedMinutes) MIN")
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.amber)
                }

                Text(tutorial.scalingDrillTitle)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)

                Text(tutorial.scalingDrillDetail)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            HardwareGhostButton(
                title: isMastered ? "Mastered" : "Mark Mastered",
                systemImage: isMastered ? "checkmark.seal.fill" : "checkmark.circle",
                tint: isMastered ? SplitlineTheme.mint : SplitlineTheme.cyan
            ) {
                appState.toggleLessonCompleted(tutorial.id)
            }

            if isInsideLiveSession {
                HardwareVoltButton(title: "Back to Timer", systemImage: "timer") {
                    dismiss()
                }
            } else {
                HardwareVoltButton(
                    title: isVariationActive ? "Drill Variation" : "Drill This Station",
                    systemImage: "play.fill"
                ) {
                    let station = tutorial.station
                    appState.launchStationDrill(
                        station: station,
                        equipmentOverride: selectedEquipment,
                        jointFlagsOverride: activeJointArray,
                        includeCompromisedRun: station != .wallBalls,
                        fromSheet: true
                    )
                    dismiss()
                }
            }
        }
        .padding(.top, 4)
    }
}
