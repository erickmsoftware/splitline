import SwiftUI
import SplitlineCore

struct OnboardingFlowView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    @State private var step: Int = 0
    @State private var isMovingForward: Bool = true
    @State private var goalSeconds: Double = 4680
    @State private var useSmartEstimator: Bool = true
    @State private var fiveKMinutes: Double = 25.0
    @State private var strengthBackground: StrengthBackground = .balancedGym
    @State private var revealCelebration: Int = 0

    private var currentEstimate: FirstRaceEstimate {
        BeginnerAcademyEngine.estimateFirstRace(
            fiveKSeconds: fiveKMinutes * 60.0,
            strength: strengthBackground,
            division: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )
    }

    private var effectiveGoalSeconds: Double {
        if useSmartEstimator {
            return currentEstimate.estimatedFinishSeconds
        }
        return goalSeconds
    }

    private var previewPlan: RacePlan {
        PacingEngine.generatePlan(
            name: appState.profile.targetRaceName,
            goalSeconds: effectiveGoalSeconds,
            division: appState.profile.division,
            format: .fullRace,
            archetype: useSmartEstimator
                ? currentEstimate.recommendedArchetype
                : appState.profile.archetype,
            useMetricUnits: appState.profile.useMetricUnits
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            topProgressBar

            ScrollView {
                Group {
                    switch step {
                    case 0:
                        experienceStep
                    case 1:
                        raceTargetStep
                    case 2:
                        watchEcosystemStep
                    default:
                        blueprintPreviewStep
                    }
                }
                .id(step)
                .transition(stepTransition)
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }

            bottomControls
        }
        .background(SplitlineTheme.obsidian.ignoresSafeArea())
        .onAppear {
            goalSeconds = appState.profile.goalFinishSeconds
            useSmartEstimator = appState.profile.experienceLevel.isBeginnerTier
        }
    }

    private var stepTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .move(edge: isMovingForward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: isMovingForward ? .leading : .trailing).combined(with: .opacity)
        )
    }

    private var topProgressBar: some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Rectangle().fill(SplitlineTheme.volt).frame(width: 3, height: 14)
                    Text(L10n.t("SPLITLINE SETUP", locale: locale))
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(1.6)
                        .foregroundStyle(SplitlineTheme.chalk)
                }
                Spacer()
                Menu {
                    ForEach(SplitlineLanguage.allCases) { lang in
                        Button {
                            appState.setAppLanguage(lang)
                        } label: {
                            HStack {
                                Text("\(lang.flag) \(lang.displayName)")
                                if appState.appLanguage == lang {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "globe")
                            .font(.system(size: 10, weight: .bold))
                        Text(appState.appLanguage.shortBadge)
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                    }
                    .foregroundStyle(SplitlineTheme.cyan)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(SplitlineTheme.surface)
                    .clipShape(Capsule())
                    .overlay(Capsule().strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75))
                }

                Text("0\(step + 1) / 04")
                    .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
                    .contentTransition(.numericText())
            }

            GeometryReader { geo in
                let fraction = Double(step + 1) / 4.0
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2.5)
                        .fill(Color.white.opacity(0.10))
                    RoundedRectangle(cornerRadius: 2.5)
                        .fill(SplitlineTheme.volt)
                        .frame(width: max(12, geo.size.width * fraction))
                        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.82), value: step)
                }
            }
            .frame(height: 4)
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    // MARK: - Step 01: Pick Your Vibe

    private var experienceStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            AnimatedArenaLoopView(useMetric: appState.profile.useMetricUnits, compact: true)

            VStack(alignment: .leading, spacing: 4) {
                MicroLabel("STEP 01 · YOUR STARTING POINT", color: SplitlineTheme.volt)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                Text(L10n.t("Pick your hybrid training vibe.", locale: locale))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }

            VStack(spacing: 10) {
                ForEach(AthleteExperienceLevel.allCases) { level in
                    let selected = appState.profile.experienceLevel == level
                    let icon = iconForExperience(level)
                    let tint = tintForExperience(level)

                    Button {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.82)) {
                            appState.setExperienceLevel(level)
                            useSmartEstimator = level.isBeginnerTier
                        }
                    } label: {
                        ChronoPanel(elevated: selected, padding: 14) {
                            HStack(spacing: 12) {
                                Image(systemName: icon)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(selected ? SplitlineTheme.obsidian : tint)
                                    .frame(width: 42, height: 42)
                                    .background(selected ? SplitlineTheme.volt : tint.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(level.localizedDisplayName(locale: locale))
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(SplitlineTheme.chalk)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.76)
                                        Text(level.localizedBadge(locale: locale))
                                            .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                                            .foregroundStyle(selected ? SplitlineTheme.volt : tint)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(tint.opacity(0.14))
                                            .clipShape(RoundedRectangle(cornerRadius: 4))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.76)
                                    }

                                    Text(level.localizedSubtitle(locale: locale))
                                        .font(.caption)
                                        .foregroundStyle(SplitlineTheme.slate)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }

                                Spacer(minLength: 4)

                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(selected ? SplitlineTheme.volt : SplitlineTheme.slateMuted)
                            }
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.lg, style: .continuous)
                                .strokeBorder(selected ? SplitlineTheme.volt : Color.clear, lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(ChronoPressStyle())
                }
            }
        }
        .sensoryFeedback(.selection, trigger: appState.profile.experienceLevel)
    }

    private func iconForExperience(_ level: AthleteExperienceLevel) -> String {
        switch level {
        case .startingFresh: "leaf.fill"
        case .firstTimer: "figure.run"
        case .returning: "flame.fill"
        case .competitive: "bolt.fill"
        }
    }

    private func tintForExperience(_ level: AthleteExperienceLevel) -> Color {
        switch level {
        case .startingFresh: SplitlineTheme.mint
        case .firstTimer: SplitlineTheme.cyan
        case .returning: SplitlineTheme.amber
        case .competitive: SplitlineTheme.ember
        }
    }

    // MARK: - Step 02: Where You Train & Target Pace

    private var raceTargetStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                MicroLabel("STEP 02 · SETUP & TARGET", color: SplitlineTheme.volt)
                Text("Gym gear & finish goal.")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
            }

            ChronoPanel(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    MicroLabel("WHERE DO YOU TRAIN?", color: SplitlineTheme.mint)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(GymEquipmentProfile.allCases) { gym in
                            let selected = appState.profile.equipmentProfile == gym
                            Button {
                                withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) {
                                    appState.setEquipmentProfile(gym)
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: gym.systemImage)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.mint)
                                        .frame(width: 30, height: 30)
                                        .background(selected ? Color.black.opacity(0.14) : SplitlineTheme.mint.opacity(0.14))
                                        .clipShape(RoundedRectangle(cornerRadius: 7))

                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(gym.shortBadge)
                                            .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                            .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                        Text(gym.displayName)
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(selected ? SplitlineTheme.obsidian.opacity(0.8) : SplitlineTheme.slate)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(10)
                                .background(selected ? SplitlineTheme.mint : SplitlineTheme.surfaceInset)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .strokeBorder(selected ? SplitlineTheme.mint : SplitlineTheme.hairline, lineWidth: 0.75)
                                )
                            }
                            .buttonStyle(ChronoPressStyle())
                        }
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: appState.profile.equipmentProfile)

            ChronoPanel(elevated: true, padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        MicroLabel("DIVISION", color: SplitlineTheme.cyan)
                        Spacer()
                        Text(appState.profile.division.stationSpec(for: .sledPush, useMetric: appState.profile.useMetricUnits))
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            .foregroundStyle(SplitlineTheme.slate)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(RaceDivision.allCases) { div in
                                let selected = appState.profile.division == div
                                Button {
                                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                                        appState.profile.division = div
                                    }
                                } label: {
                                    Text(div.displayName)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 7)
                                        .background(selected ? SplitlineTheme.volt : SplitlineTheme.surfaceInset)
                                        .clipShape(Capsule())
                                        .overlay(
                                            Capsule()
                                                .strokeBorder(selected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: 0.75)
                                        )
                                }
                                .buttonStyle(ChronoPressStyle())
                            }
                        }
                    }

                    HairlineDivider()

                    HStack(spacing: 6) {
                        goalModePill("Estimate From 5K", active: useSmartEstimator) {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) {
                                useSmartEstimator = true
                            }
                        }
                        goalModePill("Custom Finish Time", active: !useSmartEstimator) {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) {
                                useSmartEstimator = false
                            }
                        }
                    }

                    if useSmartEstimator {
                        let est = currentEstimate
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                MicroLabel("PROJECTED FINISH", color: SplitlineTheme.volt)
                                Text(SplitlineFormatters.formatClock(est.estimatedFinishSeconds, alwaysIncludeHours: true))
                                    .font(SplitlineTheme.heroDigits(38))
                                    .monospacedDigit()
                                    .foregroundStyle(SplitlineTheme.volt)
                                    .contentTransition(.numericText())
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                MicroLabel("RUN PACE")
                                Text(SplitlineFormatters.formatPace(est.projectedRun1kmSeconds, useMetric: appState.profile.useMetricUnits))
                                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                                    .contentTransition(.numericText())
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("5K Run Time")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text(SplitlineFormatters.formatClock(fiveKMinutes * 60.0))
                                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .contentTransition(.numericText())
                            }
                            Slider(value: $fiveKMinutes, in: 18...40, step: 0.5)
                                .tint(SplitlineTheme.volt)
                                .sensoryFeedback(.selection, trigger: Int(fiveKMinutes * 2))
                        }

                        HStack(spacing: 6) {
                            ForEach(StrengthBackground.allCases) { bg in
                                let selected = strengthBackground == bg
                                Button {
                                    strengthBackground = bg
                                } label: {
                                    Text(bg == .runningFirst ? "Runner" : (bg == .balancedGym ? "Balanced" : "Strength"))
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(selected ? SplitlineTheme.cyan : SplitlineTheme.surfaceInset)
                                        .clipShape(RoundedRectangle(cornerRadius: 7))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    } else {
                        MicroLabel("GOAL FINISH TIME", color: SplitlineTheme.volt)
                        Text(SplitlineFormatters.formatClock(goalSeconds, alwaysIncludeHours: goalSeconds >= 3600))
                            .font(SplitlineTheme.heroDigits(42))
                            .monospacedDigit()
                            .foregroundStyle(SplitlineTheme.chalk)
                            .contentTransition(.numericText())

                        Slider(value: $goalSeconds, in: 3420...6900, step: 30)
                            .tint(SplitlineTheme.volt)
                            .sensoryFeedback(.selection, trigger: Int(goalSeconds))
                            .onChange(of: goalSeconds) { _, newVal in
                                appState.profile.goalFinishSeconds = newVal
                            }

                        HStack {
                            Text("57:00 FAST")
                            Spacer()
                            Text("1:15:00 TARGET")
                            Spacer()
                            Text("1:55:00 FINISH")
                        }
                        .font(SplitlineTheme.chronoDigits(9.5))
                        .foregroundStyle(SplitlineTheme.slate)
                    }
                }
            }
        }
    }

    private func goalModePill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(L10n.t(title, locale: locale))
                .font(.caption2.weight(.bold))
                .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 6)
                .padding(.vertical, 8)
                .background(active ? SplitlineTheme.volt : SplitlineTheme.surfaceInset)
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Step 03: Your Gear

    private var watchEcosystemStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                MicroLabel("STEP 03 · YOUR GEAR", color: SplitlineTheme.volt)
                Text("How will you time sessions?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
            }

            VStack(spacing: 10) {
                gearTile(
                    pref: .iPhoneOnly,
                    icon: "iphone",
                    tint: SplitlineTheme.mint,
                    title: "iPhone Only",
                    tagline: "Hands-free voice timer & form guides on screen"
                )
                gearTile(
                    pref: .appleWatch,
                    icon: "applewatch",
                    tint: SplitlineTheme.cyan,
                    title: "Apple Watch / Ultra",
                    tagline: "Live heart-rate zones, haptics & Apple Health sync"
                )
                gearTile(
                    pref: .garmin,
                    icon: "figure.run.circle.fill",
                    tint: SplitlineTheme.amber,
                    title: "Garmin Connect IQ",
                    tagline: "Physical LAP-button splits & .FIT telemetry import"
                )
                gearTile(
                    pref: .both,
                    icon: "applewatch.radiowaves.left.and.right",
                    tint: SplitlineTheme.volt,
                    title: "Apple Watch + Garmin",
                    tagline: "Full dual-watch pacing sync & backup coverage"
                )
            }
        }
        .sensoryFeedback(.selection, trigger: appState.profile.watchEcosystem)
    }

    private func gearTile(
        pref: WatchEcosystemPreference,
        icon: String,
        tint: Color,
        title: String,
        tagline: String
    ) -> some View {
        let selected = appState.profile.watchEcosystem == pref
        return Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.82)) {
                appState.profile.watchEcosystem = pref
            }
        } label: {
            ChronoPanel(elevated: selected, padding: 14) {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(selected ? SplitlineTheme.obsidian : tint)
                        .frame(width: 44, height: 44)
                        .background(selected ? SplitlineTheme.volt : tint.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                        Text(tagline)
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                            .lineLimit(2)
                    }

                    Spacer(minLength: 4)

                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(selected ? SplitlineTheme.volt : SplitlineTheme.slateMuted)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: SplitlineTheme.Radius.lg, style: .continuous)
                    .strokeBorder(selected ? SplitlineTheme.volt : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(ChronoPressStyle())
    }

    // MARK: - Step 04: Celebratory Blueprint Reveal

    private var blueprintPreviewStep: some View {
        let plan = previewPlan
        let tutorials = BeginnerAcademyEngine.stationTutorials(
            for: plan.division,
            useMetric: appState.profile.useMetricUnits
        )

        return ZStack {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    MicroLabel("STEP 04 · READY TO TRAIN", color: SplitlineTheme.mint)
                    Text("Your blueprint is locked.")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                    Text("\(plan.division.displayName) · \(appState.profile.equipmentProfile.shortBadge) · \(appState.profile.watchEcosystem.shortLabel)")
                        .font(.subheadline)
                        .foregroundStyle(SplitlineTheme.slate)
                }

                ChronoPanel(elevated: true) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 14) {
                            AnimatedProgressRing(
                                progress: 1.0,
                                tint: SplitlineTheme.volt,
                                size: 74,
                                lineWidth: 7,
                                centerText: "READY",
                                centerSubtext: plan.division.shortCode
                            )

                            VStack(alignment: .leading, spacing: 2) {
                                MicroLabel("TARGET FINISH", color: SplitlineTheme.volt)
                                Text(SplitlineFormatters.formatClock(plan.goalSeconds, alwaysIncludeHours: true))
                                    .font(SplitlineTheme.heroDigits(36))
                                    .monospacedDigit()
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.78)
                                Text("Avg run \(SplitlineFormatters.formatPace(plan.averageRunPaceSecPerKm, useMetric: appState.profile.useMetricUnits))")
                                    .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                            }
                            Spacer(minLength: 0)
                        }

                        RaceAnatomyRibbon(plan: plan)

                        HStack(spacing: 0) {
                            budgetColumn("8× RUNS", SplitlineFormatters.formatClock(plan.totalRunTarget), SplitlineTheme.cyan)
                            budgetColumn("8 STATIONS", SplitlineFormatters.formatClock(plan.totalStationTarget), SplitlineTheme.ember)
                            budgetColumn("CHUTES", SplitlineFormatters.formatClock(plan.totalRoxzoneTarget), SplitlineTheme.amber)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    MicroLabel("YOUR 8 STATIONS PREVIEW", color: SplitlineTheme.cyan)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(tutorials) { tutorial in
                                let guide = StationVisualGuideEngine.guide(
                                    for: tutorial.station,
                                    division: plan.division,
                                    useMetric: appState.profile.useMetricUnits
                                )
                                let activeSwap = (appState.profile.equipmentProfile == .officialHyrox && appState.profile.activeJointFlags.isEmpty)
                                    ? nil
                                    : EquipmentSwapEngine.swap(
                                        for: tutorial.station,
                                        equipment: appState.profile.equipmentProfile,
                                        division: plan.division,
                                        useMetric: appState.profile.useMetricUnits,
                                        activeJoints: appState.profile.activeJointFlags
                                    )
                                StationHeroBannerCard(
                                    tutorial: tutorial,
                                    guide: guide,
                                    swap: activeSwap,
                                    isMastered: false,
                                    compactCarousel: true
                                )
                            }
                        }
                    }
                }
            }

            CelebrationBurstView(trigger: revealCelebration)
        }
        .onAppear {
            revealCelebration += 1
        }
        .sensoryFeedback(.success, trigger: revealCelebration)
    }

    private func budgetColumn(_ label: String, _ value: String, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            MicroLabel(label, color: tint)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
            Text(value)
                .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(SplitlineTheme.chalk)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var bottomControls: some View {
        HStack(spacing: 10) {
            if step > 0 {
                HardwareGhostButton(title: "Back") {
                    isMovingForward = false
                    withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.85)) {
                        step -= 1
                    }
                }
            }
            HardwareVoltButton(title: step < 3 ? "Continue" : "Let's Train", systemImage: step < 3 ? "arrow.right" : "bolt.fill") {
                if step < 3 {
                    isMovingForward = true
                    withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.85)) {
                        step += 1
                    }
                } else {
                    if useSmartEstimator {
                        let est = currentEstimate
                        appState.profile.goalFinishSeconds = est.estimatedFinishSeconds
                        appState.profile.archetype = est.recommendedArchetype
                    } else {
                        appState.profile.goalFinishSeconds = goalSeconds
                    }
                    appState.guidedModeEnabled = appState.profile.experienceLevel.isBeginnerTier
                    appState.dismissedStarterCard = false
                    appState.rebuildPlanAndLoad()
                    appState.completeOnboarding()
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(SplitlineTheme.obsidian)
        .overlay(alignment: .top) { HairlineDivider() }
    }
}
