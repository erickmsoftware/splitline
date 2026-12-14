import SwiftUI
import SplitlineCore

struct OnboardingFlowView: View {
    @Environment(AppState.self) private var appState
    @State private var step: Int = 0
    @State private var goalSeconds: Double = 4680
    @State private var useSmartEstimator: Bool = true
    @State private var fiveKMinutes: Double = 25.0
    @State private var strengthBackground: StrengthBackground = .balancedGym

    private var currentEstimate: FirstRaceEstimate {
        BeginnerAcademyEngine.estimateFirstRace(
            fiveKSeconds: fiveKMinutes * 60.0,
            strength: strengthBackground,
            division: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )
    }

    private var effectiveGoalSeconds: Double {
        if useSmartEstimator && appState.profile.experienceLevel.isBeginnerTier {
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
            archetype: useSmartEstimator && appState.profile.experienceLevel.isBeginnerTier
                ? currentEstimate.recommendedArchetype
                : appState.profile.archetype,
            useMetricUnits: appState.profile.useMetricUnits
        )
    }

    var body: some View {
        @Bindable var state = appState

        VStack(spacing: 0) {
            topProgressBar

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch step {
                    case 0:
                        experienceStep
                    case 1:
                        raceTargetStep(state: $state)
                    case 2:
                        watchEcosystemStep
                    default:
                        blueprintPreviewStep
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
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

    private var topProgressBar: some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Rectangle().fill(SplitlineTheme.volt).frame(width: 3, height: 14)
                    Text("WELCOME TO SPLITLINE")
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(1.6)
                        .foregroundStyle(SplitlineTheme.chalk)
                }
                Spacer()
                Text("0\(step + 1) / 04")
                    .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
            }

            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { idx in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(idx <= step ? SplitlineTheme.volt : Color.white.opacity(0.12))
                        .frame(height: 3)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    // MARK: - Step 01: Experience & Welcome

    private var experienceStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                MicroLabel("STEP 01 · YOUR STARTING POINT", color: SplitlineTheme.volt)
                Text("How familiar are you with HYROX?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text("We tailor guidance, pacing calculators, and tutorials around your experience level.")
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 10) {
                ForEach(AthleteExperienceLevel.allCases) { level in
                    let selected = appState.profile.experienceLevel == level
                    Button {
                        appState.setExperienceLevel(level)
                        useSmartEstimator = level.isBeginnerTier
                    } label: {
                        ChronoPanel(elevated: selected, padding: 14) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(level.badge)
                                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                        .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.cyan)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(selected ? SplitlineTheme.volt : SplitlineTheme.cyan.opacity(0.14))
                                        .clipShape(RoundedRectangle(cornerRadius: 5))
                                    Spacer()
                                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(selected ? SplitlineTheme.volt : SplitlineTheme.slateMuted)
                                }

                                Text(level.displayName)
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.chalk)

                                Text(level.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(SplitlineTheme.slate)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(selected ? SplitlineTheme.volt : Color.clear, lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(ChronoPressStyle())
                }
            }

            if appState.profile.experienceLevel.isBeginnerTier {
                ChronoPanel(padding: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        MicroLabel("HOW HYROX WORKS", color: SplitlineTheme.cyan)
                        HStack(spacing: 8) {
                            quickFactChip(appState.profile.useMetricUnits ? "8 × 1 KM RUNS" : "8 × 0.62 MI RUNS", SplitlineTheme.cyan)
                            quickFactChip("8 STATIONS", SplitlineTheme.ember)
                            quickFactChip("ANY GYM", SplitlineTheme.mint)
                        }
                        Text(appState.profile.experienceLevel == .startingFresh
                             ? "Start at your own pace with our 12-week Couch to Hybrid on-ramp, run-walk audio cues, and standard gym swaps — no official sleds needed."
                             : "You alternate running \(appState.profile.useMetricUnits ? "1 km" : "0.62 mi") and completing a functional workout station (SkiErg, Sleds, Burpees, Row, Carries, Lunges, Wall Balls). Guided Mode walks you through every step.")
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func quickFactChip(_ text: String, _ tint: Color) -> some View {
        Text(text)
            .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(tint.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    // MARK: - Step 02: Division, Race Timing & Smart Goal

    private func raceTargetStep(state: Bindable<AppState>) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                MicroLabel("STEP 02 · RACE GOAL & DIVISION", color: SplitlineTheme.volt)
                Text("Choose your race setup.")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text("Not sure what goal time to pick? Use our 5K estimator—no guesswork needed.")
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ChronoPanel {
                VStack(alignment: .leading, spacing: 12) {
                    MicroLabel("EVENT NAME")
                    TextField("Target Race Name", text: state.profile.targetRaceName)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .padding(10)
                        .background(SplitlineTheme.obsidian)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    MicroLabel("TARGET TIMELINE")
                    HStack(spacing: 8) {
                        timelineQuickChip("8 Weeks Out", days: 56)
                        timelineQuickChip("12 Weeks Out", days: 84)
                        timelineQuickChip("Just Training", days: 42)
                    }

                    HStack {
                        MicroLabel("DIVISION")
                        Spacer()
                        if appState.profile.experienceLevel.isBeginnerTier {
                            Text("OPEN RECOMMENDED FOR 1ST RACE")
                                .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                                .foregroundStyle(SplitlineTheme.mint)
                        }
                    }

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(RaceDivision.allCases) { div in
                            let selected = appState.profile.division == div
                            let isDoubles = div == .doublesMen || div == .doublesWomen || div == .doublesMixed
                            let isPro = div == .proMen || div == .proWomen
                            Button {
                                appState.profile.division = div
                            } label: {
                                VStack(spacing: 2) {
                                    Text(div.displayName)
                                        .font(.caption.weight(.bold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                        .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                    Text(isPro ? "Heavy Pro Weights" : (isDoubles ? "Split With Partner" : "Standard Weights"))
                                        .font(.system(size: 9.5, weight: .medium))
                                        .foregroundStyle(selected ? SplitlineTheme.obsidian.opacity(0.75) : SplitlineTheme.slate)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(selected ? SplitlineTheme.volt : SplitlineTheme.obsidian)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(selected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: 0.75)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            ChronoPanel {
                VStack(alignment: .leading, spacing: 10) {
                    MicroLabel("WHERE DO YOU TRAIN?", color: SplitlineTheme.mint)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(GymEquipmentProfile.allCases) { gym in
                            let selected = appState.profile.equipmentProfile == gym
                            Button {
                                appState.setEquipmentProfile(gym)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 5) {
                                        Image(systemName: gym.systemImage)
                                            .font(.caption.weight(.bold))
                                        Text(gym.shortBadge)
                                            .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    }
                                    .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                    Text(gym.displayName)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(selected ? SplitlineTheme.obsidian.opacity(0.85) : SplitlineTheme.slate)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(selected ? SplitlineTheme.mint : SplitlineTheme.obsidian)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(selected ? SplitlineTheme.mint : SplitlineTheme.hairline, lineWidth: 0.75)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            ChronoPanel {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        MicroLabel("YOUR STATS & GOAL (TAILORS FUEL & PACING)", color: SplitlineTheme.cyan)
                        Spacer()
                        Picker("Units", selection: state.profile.useMetricUnits) {
                            Text("KM/KG").tag(true)
                            Text("MI/LB").tag(false)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 120)
                    }

                    Picker("Mode", selection: state.profile.trainingMode) {
                        ForEach(TrainingMode.allCases) { m in
                            Text(m.shortBadge).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text(appState.profile.trainingMode.subtitle)
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Height")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.slate)
                            Spacer()
                            Text(appState.profile.formattedHeight)
                                .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                        }
                        Slider(value: state.profile.heightCm, in: 145...210, step: 1)
                            .tint(SplitlineTheme.chalk)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Weight")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.slate)
                            Spacer()
                            Text(appState.profile.formattedWeight)
                                .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }
                        Slider(value: state.profile.weightKg, in: 45...130, step: 0.5)
                            .tint(SplitlineTheme.cyan)
                    }

                    Stepper("Age (\(appState.profile.ageYears) yrs)", value: state.profile.ageYears, in: 16...80)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }

            ChronoPanel(elevated: true) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        goalModePill("Estimate From 5K", active: useSmartEstimator) {
                            useSmartEstimator = true
                        }
                        goalModePill("Custom Finish Time", active: !useSmartEstimator) {
                            useSmartEstimator = false
                        }
                    }

                    if useSmartEstimator {
                        let est = currentEstimate
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                MicroLabel("ESTIMATED FIRST FINISH", color: SplitlineTheme.volt)
                                Text(SplitlineFormatters.formatClock(est.estimatedFinishSeconds, alwaysIncludeHours: true))
                                    .font(SplitlineTheme.heroDigits(40))
                                    .monospacedDigit()
                                    .foregroundStyle(SplitlineTheme.volt)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                MicroLabel("RUN PACE")
                                Text(SplitlineFormatters.formatPace(est.projectedRun1kmSeconds, useMetric: appState.profile.useMetricUnits))
                                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Your Comfortable 5K Time")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text(SplitlineFormatters.formatClock(fiveKMinutes * 60.0))
                                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                            }
                            Slider(value: $fiveKMinutes, in: 18...40, step: 0.5)
                                .tint(SplitlineTheme.volt)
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
                                        .background(selected ? SplitlineTheme.cyan : SplitlineTheme.obsidian)
                                        .clipShape(RoundedRectangle(cornerRadius: 7))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    } else {
                        MicroLabel("GOAL FINISH TIME", color: SplitlineTheme.volt)
                        Text(SplitlineFormatters.formatClock(goalSeconds, alwaysIncludeHours: goalSeconds >= 3600))
                            .font(SplitlineTheme.heroDigits(44))
                            .monospacedDigit()
                            .foregroundStyle(SplitlineTheme.chalk)

                        Slider(value: $goalSeconds, in: 3420...6900, step: 30)
                            .tint(SplitlineTheme.volt)
                            .sensoryFeedback(.selection, trigger: Int(goalSeconds))
                            .onChange(of: goalSeconds) { _, newVal in
                                appState.profile.goalFinishSeconds = newVal
                            }

                        HStack {
                            Text("57:00 ELITE")
                            Spacer()
                            Text("1:15:00 SUB-75")
                            Spacer()
                            Text("1:55:00 FINISH")
                        }
                        .font(SplitlineTheme.chronoDigits(10))
                        .foregroundStyle(SplitlineTheme.slate)
                    }
                }
            }
        }
    }

    private func timelineQuickChip(_ title: String, days: Int) -> some View {
        let isNear = abs(appState.profile.daysToRace - days) <= 3
        return Button {
            appState.profile.targetRaceDate = Calendar.current.date(byAdding: .day, value: days, to: Date()) ?? Date()
        } label: {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(isNear ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isNear ? SplitlineTheme.cyan : SplitlineTheme.obsidian)
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
    }

    private func goalModePill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(active ? SplitlineTheme.volt : SplitlineTheme.obsidian)
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Step 03: Phone or Watch Hardware

    private var watchEcosystemStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                MicroLabel("STEP 03 · PHONE OR WATCH", color: SplitlineTheme.volt)
                Text("How will you time workouts?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text("Use your Apple Watch, Garmin watch, or just your iPhone with Live Stage Cues—you can change this anytime.")
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 10) {
                ecosystemTile(
                    pref: .iPhoneOnly,
                    title: "iPhone Only (No Watch Needed)",
                    subtitle: "Full screen Live Timer + Guided Form Cues",
                    bullets: [
                        "Hands-free voice coach announces stage transitions & target pace",
                        "Instant post-workout debrief & beginner training streak tracking"
                    ],
                    badge: "GREAT FOR BEGINNERS"
                )

                ecosystemTile(
                    pref: .both,
                    title: "Apple Watch + Garmin",
                    subtitle: "Dual-watch training & race-day coverage",
                    bullets: [
                        "Push split targets to watchOS via WatchConnectivity",
                        "Send compact JSON plan packets & parse Garmin .FIT laps"
                    ],
                    badge: "DUAL ECOSYSTEM"
                )

                ecosystemTile(
                    pref: .garmin,
                    title: "Garmin Connect IQ",
                    subtitle: "Forerunner, Fenix, Epix & Venu AMOLED",
                    bullets: [
                        "Physical LAP button stage advances for sweaty/chalky hands",
                        "Custom FIT fields for Roxzone Total & Compromised Drift"
                    ],
                    badge: "PHYSICAL BUTTONS"
                )

                ecosystemTile(
                    pref: .appleWatch,
                    title: "Apple Watch / Ultra",
                    subtitle: "Standalone watchOS 11 + Apple Health",
                    bullets: [
                        "Live HKWorkoutSession HR zones & Action-Button friendly HUD",
                        "Automatic Apple Health HRV & 7-day concurrent load sync"
                    ],
                    badge: "WATCHOS 11"
                )
            }
        }
    }

    private func ecosystemTile(
        pref: WatchEcosystemPreference,
        title: String,
        subtitle: String,
        bullets: [String],
        badge: String
    ) -> some View {
        let selected = appState.profile.watchEcosystem == pref
        return Button {
            appState.profile.watchEcosystem = pref
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text(badge)
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(selected ? SplitlineTheme.volt : SplitlineTheme.cyan)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background((selected ? SplitlineTheme.volt : SplitlineTheme.cyan).opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? SplitlineTheme.volt : SplitlineTheme.slateMuted)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                }

                HairlineDivider()

                VStack(alignment: .leading, spacing: 4) {
                    ForEach(bullets, id: \.self) { bullet in
                        HStack(alignment: .top, spacing: 6) {
                            Text("·")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(SplitlineTheme.volt)
                            Text(bullet)
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.chalk.opacity(0.85))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selected ? SplitlineTheme.surfaceElevated : SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: selected ? 1.5 : 0.75)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Step 04: Ready-to-Run Blueprint

    private var blueprintPreviewStep: some View {
        let plan = previewPlan
        let isBeginner = appState.profile.experienceLevel == .firstTimer

        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                MicroLabel("STEP 04 · READY TO TRAIN", color: SplitlineTheme.volt)
                Text(isBeginner ? "Your first HYROX plan is ready." : "Your 24-stage blueprint is locked.")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text("\(plan.division.displayName) · \(appState.profile.watchEcosystem.shortLabel)")
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
            }

            ChronoPanel(elevated: true) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            MicroLabel("TARGET FINISH")
                            Text(SplitlineFormatters.formatClock(plan.goalSeconds, alwaysIncludeHours: true))
                                .font(SplitlineTheme.heroDigits(40))
                                .monospacedDigit()
                                .foregroundStyle(SplitlineTheme.volt)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            MicroLabel("AVG 1 KM RUN")
                            Text(SplitlineFormatters.formatPace(plan.averageRunPaceSecPerKm, useMetric: appState.profile.useMetricUnits))
                                .font(SplitlineTheme.chronoDigits(18, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }
                    }

                    HairlineDivider()

                    HStack(spacing: 0) {
                        budgetColumn("8× RUNS", SplitlineFormatters.formatClock(plan.totalRunTarget), SplitlineTheme.cyan)
                        budgetColumn("8 STATIONS", SplitlineFormatters.formatClock(plan.totalStationTarget), SplitlineTheme.ember)
                        budgetColumn("TRANSITIONS", SplitlineFormatters.formatClock(plan.totalRoxzoneTarget), SplitlineTheme.amber)
                    }
                }
            }

            ChronoPanel {
                VStack(alignment: .leading, spacing: 10) {
                    MicroLabel("YOUR FIRST 3 STEPS IN SPLITLINE", color: SplitlineTheme.cyan)
                    firstStepRow("01", "Learn all 8 station standards", "Open Coach → Tutorials for step-by-step form cues and judge rules.")
                    firstStepRow("02", "Follow Week 1 of your 8-Week Plan", "Start with comfortable SkiErg + Zone 2 run bricks tailored to your pace.")
                    firstStepRow("03", "Practice with Live Guided Cues", "Track any drill or sim on iPhone or watch with calm coaching prompts.")
                }
            }
        }
    }

    private func firstStepRow(_ code: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(code)
                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                .foregroundStyle(SplitlineTheme.obsidian)
                .frame(width: 26, height: 22)
                .background(SplitlineTheme.volt)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func budgetColumn(_ label: String, _ value: String, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            MicroLabel(label, color: tint)
            Text(value)
                .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(SplitlineTheme.chalk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var bottomControls: some View {
        HStack(spacing: 10) {
            if step > 0 {
                HardwareGhostButton(title: "Back") {
                    withAnimation(.snappy(duration: 0.2)) { step -= 1 }
                }
            }
            HardwareVoltButton(title: step < 3 ? "Continue" : "Start My Journey") {
                if step < 3 {
                    withAnimation(.snappy(duration: 0.2)) { step += 1 }
                } else {
                    if useSmartEstimator && appState.profile.experienceLevel.isBeginnerTier {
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
