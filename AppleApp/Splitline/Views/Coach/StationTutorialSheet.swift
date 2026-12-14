import SwiftUI
import SplitlineCore

struct StationTutorialSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let tutorial: StationTutorial
    var isInsideLiveSession: Bool = false

    @State private var selectedStepIndex: Int = 0
    @State private var selectedEquipment: GymEquipmentProfile = .officialHyrox

    private var visualGuide: StationVisualGuide {
        StationVisualGuideEngine.guide(
            for: tutorial.station,
            division: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )
    }

    private var activeSwap: StationEquipmentSwap {
        EquipmentSwapEngine.swap(
            for: tutorial.station,
            equipment: selectedEquipment,
            division: appState.profile.division,
            useMetric: appState.profile.useMetricUnits,
            activeJoints: appState.profile.activeJointFlags
        )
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
                    StationFormHeroCard(
                        tutorial: tutorial,
                        guide: visualGuide,
                        selectedStepIndex: $selectedStepIndex
                    )
                    standardCard
                    if selectedEquipment != .officialHyrox || activeSwap.isJointModified {
                        VariationFormVisualCard(swap: activeSwap)
                    }
                    equipmentSubstitutionsCard
                    executionStepsCard
                    FormPassVsNoRepCard(guide: visualGuide, useMetric: appState.profile.useMetricUnits)
                    noRepTrapsCard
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
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
            .onAppear {
                selectedEquipment = appState.profile.equipmentProfile
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerCard: some View {
        ChronoPanel(elevated: true) {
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
                    Text(tutorial.difficultyBadge)
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                        .lineLimit(1)
                }

                Text(tutorial.station.displayName)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)

                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("OFFICIAL SPEC (\(appState.profile.division.shortCode))")
                        Text(tutorial.officialSpec)
                            .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        MicroLabel("PLAN TARGET")
                        Text(SplitlineFormatters.formatClock(planTargetDuration))
                            .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(SplitlineTheme.chalk)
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

    private var equipmentSubstitutionsCard: some View {
        let swap = activeSwap
        return ChronoPanel(elevated: swap.isJointModified || selectedEquipment != .officialHyrox) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    MicroLabel("TRAIN ANYWHERE · GYM VARIATIONS", color: SplitlineTheme.mint)
                    Spacer()
                    if swap.isJointModified {
                        StatusBadge(text: "JOINT-SAFE", tint: SplitlineTheme.mint, filled: true)
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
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
                                    .minimumScaleFactor(0.8)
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

                if selectedEquipment == .officialHyrox && !swap.isJointModified {
                    VariationFormVisualCard(swap: swap, showCompactHeader: true)
                }
            }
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
                HardwareVoltButton(title: "Drill This Station", systemImage: "play.fill") {
                    let station = tutorial.station
                    appState.launchStationDrill(
                        station: station,
                        equipmentOverride: selectedEquipment,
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
