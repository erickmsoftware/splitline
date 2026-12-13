import SwiftUI
import SplitlineCore

struct OnboardingFlowView: View {
    @Environment(AppState.self) private var appState
    @State private var step: Int = 0
    @State private var goalSeconds: Double = 4380

    private var previewPlan: RacePlan {
        PacingEngine.generatePlan(
            name: appState.profile.targetRaceName,
            goalSeconds: goalSeconds,
            division: appState.profile.division,
            format: .fullRace,
            archetype: appState.profile.archetype,
            useMetricUnits: appState.profile.useMetricUnits
        )
    }

    var body: some View {
        @Bindable var state = appState

        VStack(spacing: 0) {
            topProgressBar

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if step == 0 {
                        raceTargetStep(state: $state)
                    } else if step == 1 {
                        watchEcosystemStep
                    } else {
                        blueprintPreviewStep
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 28)
            }

            bottomControls
        }
        .background(SplitlineTheme.obsidian.ignoresSafeArea())
        .onAppear {
            goalSeconds = appState.profile.goalFinishSeconds
        }
    }

    private var topProgressBar: some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Rectangle().fill(SplitlineTheme.volt).frame(width: 3, height: 14)
                    Text("SPLITLINE CALIBRATION")
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(1.8)
                        .foregroundStyle(SplitlineTheme.chalk)
                }
                Spacer()
                Text("0\(step + 1) / 03")
                    .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
            }

            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { idx in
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

    private func raceTargetStep(state: Bindable<AppState>) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                MicroLabel("STEP 01 · RACE TARGET", color: SplitlineTheme.volt)
                Text("Set your race division and finish target.")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text("Official station weights and your 24-stage compromised pacing curve adapt immediately.")
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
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

                    MicroLabel("DIVISION")
                        .padding(.top, 4)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach([RaceDivision.openMen, .openWomen, .proMen, .proWomen, .doublesMen, .doublesMixed]) { div in
                            let selected = appState.profile.division == div
                            Button {
                                appState.profile.division = div
                            } label: {
                                Text(div.displayName)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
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

            ChronoPanel(elevated: true) {
                VStack(alignment: .leading, spacing: 10) {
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

    private var watchEcosystemStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                MicroLabel("STEP 02 · HARDWARE", color: SplitlineTheme.volt)
                Text("Select your race-day wrist hardware.")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text("Splitline syncs compact target splits directly to your wrist and reads back post-race telemetry.")
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
            }

            VStack(spacing: 12) {
                ecosystemTile(
                    pref: .both,
                    title: "Apple Watch + Garmin",
                    subtitle: "Dual-watch training & race-day coverage",
                    bullets: [
                        "Push split targets to watchOS via WatchConnectivity",
                        "Send compact JSON plan packets & parse Garmin .FIT laps"
                    ],
                    badge: "RECOMMENDED"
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
            VStack(alignment: .leading, spacing: 10) {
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

    private var blueprintPreviewStep: some View {
        let plan = previewPlan
        let run1 = plan.segments.first { $0.kind == .run(1) }
        let run3 = plan.segments.first { $0.kind == .run(3) }
        let run8 = plan.segments.first { $0.kind == .run(8) }
        let sledPush = plan.segments.first { $0.kind == .station(.sledPush) }

        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                MicroLabel("STEP 03 · 24-STAGE BLUEPRINT", color: SplitlineTheme.volt)
                Text("Your race execution budget is locked.")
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
                            MicroLabel("AVG RUN")
                            Text(SplitlineFormatters.formatPace(plan.averageRunPaceSecPerKm, useMetric: appState.profile.useMetricUnits))
                                .font(SplitlineTheme.chronoDigits(18, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }
                    }

                    HairlineDivider()

                    HStack(spacing: 0) {
                        budgetColumn("8× RUNS", SplitlineFormatters.formatClock(plan.totalRunTarget), SplitlineTheme.cyan)
                        budgetColumn("8 STATIONS", SplitlineFormatters.formatClock(plan.totalStationTarget), SplitlineTheme.ember)
                        budgetColumn("ROXZONE", SplitlineFormatters.formatClock(plan.totalRoxzoneTarget), SplitlineTheme.amber)
                    }
                }
            }

            ChronoPanel {
                VStack(alignment: .leading, spacing: 10) {
                    MicroLabel("COMPROMISED PACE PREVIEW")
                    if let run1 {
                        previewRow("R1", "Run 1 (Fresh Baseline)", SplitlineFormatters.formatClock(run1.targetDuration), SplitlineTheme.cyan)
                    }
                    if let sledPush {
                        previewRow("SP", "Sled Push (\(sledPush.specLabel))", SplitlineFormatters.formatClock(sledPush.targetDuration), SplitlineTheme.ember)
                    }
                    if let run3 {
                        previewRow("R3", "Run 3 (Post-Sled Compromised)", SplitlineFormatters.formatClock(run3.targetDuration), SplitlineTheme.cyan)
                    }
                    if let run8 {
                        previewRow("R8", "Run 8 (Post-Lunges Final)", SplitlineFormatters.formatClock(run8.targetDuration), SplitlineTheme.ember)
                    }
                }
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

    private func previewRow(_ code: String, _ title: String, _ clock: String, _ tint: Color) -> some View {
        HStack {
            Text(code)
                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 30, alignment: .leading)
            Text(title)
                .font(.subheadline)
                .foregroundStyle(SplitlineTheme.chalk)
            Spacer()
            Text(clock)
                .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(SplitlineTheme.chalk)
        }
    }

    private var bottomControls: some View {
        HStack(spacing: 10) {
            if step > 0 {
                HardwareGhostButton(title: "Back") {
                    withAnimation(.snappy(duration: 0.2)) { step -= 1 }
                }
            }
            HardwareVoltButton(title: step < 2 ? "Continue" : "Enter Command Deck") {
                if step < 2 {
                    withAnimation(.snappy(duration: 0.2)) { step += 1 }
                } else {
                    appState.profile.goalFinishSeconds = goalSeconds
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
