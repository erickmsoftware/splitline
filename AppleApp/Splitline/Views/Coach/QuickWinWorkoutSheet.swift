import SwiftUI
import SplitlineCore

struct QuickWinWorkoutSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    var body: some View {
        let habitWorkouts = StarterOnRampEngine.habitSaverWorkouts(
            useMetric: appState.profile.useMetricUnits,
            activeJoints: appState.profile.activeJointFlags
        )
        let runWalkPresets = StarterOnRampEngine.runWalkPresets()
        let health = appState.healthspanSnapshot

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    introCard

                    VStack(alignment: .leading, spacing: 10) {
                        MicroLabel("10-MINUTE HABIT SAVERS · HANDS-FREE AUDIO", color: SplitlineTheme.volt)
                        ForEach(habitWorkouts) { item in
                            habitCard(item)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        MicroLabel("COUCH-TO-HYBRID RUN / WALK TIMERS · AUTO AUDIO", color: SplitlineTheme.cyan)
                        ForEach(runWalkPresets) { preset in
                            runWalkCard(preset)
                        }
                    }

                    restPassCard(health)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Quick Win & Audio Coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var introCard: some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 10) {
                MicroLabel("STAY CONSISTENT EVEN ON BUSY DAYS", color: SplitlineTheme.mint)
                Text("Short guided workouts beat skipped weeks.")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text("All sessions below automatically cue transitions aloud over your headphones and duck music politely—just press Start and move.")
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)

                HairlineDivider()

                HStack(spacing: 6) {
                    ForEach(CoachVoiceStyle.allCases) { style in
                        let selected = appState.coachVoiceStyle == style
                        Button {
                            appState.coachVoiceStyle = style
                            appState.persist()
                        } label: {
                            Text(style.badge)
                                .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(selected ? SplitlineTheme.volt : SplitlineTheme.surfaceInset)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        appState.previewCoachVoice()
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                            .frame(width: 30, height: 28)
                            .background(SplitlineTheme.cyan.opacity(0.14))
                            .clipShape(Circle())
                    }
                    .buttonStyle(ChronoPressStyle())
                }
            }
        }
    }

    private func habitCard(_ item: HabitSaverWorkout) -> some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(item.badge)
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.obsidian)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(SplitlineTheme.mint)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                    Spacer()
                    Text("\(item.estimatedMinutes) MIN")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                }
                Text(item.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text(item.subtitle)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
                Text(item.equipmentNote)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.cyan)

                HardwareVoltButton(title: "Start Guided 10-Min Workout", systemImage: "headphones") {
                    appState.launchHabitSaverWorkout(item, fromSheet: true)
                    dismiss()
                }
            }
        }
    }

    private func runWalkCard(_ preset: GuidedRunWalkPreset) -> some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(preset.weekRange)
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(SplitlineTheme.cyan.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                    Spacer()
                    Text("\(preset.estimatedMinutes) MIN · \(preset.rounds) ROUNDS")
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.slate)
                }
                Text(preset.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text(preset.subtitle)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)

                HardwareGhostButton(
                    title: "Start Hands-Free Run/Walk",
                    systemImage: "play.fill",
                    tint: SplitlineTheme.cyan
                ) {
                    appState.launchRunWalkSession(preset, fromSheet: true)
                    dismiss()
                }
            }
        }
    }

    private func restPassCard(_ health: HealthspanSnapshot) -> some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MicroLabel("FORGIVING STREAK · RECOVERY PASS", color: SplitlineTheme.amber)
                    Spacer()
                    Text("\(health.restPassesRemainingThisMonth) / 2 LEFT THIS MO")
                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                        .foregroundStyle(SplitlineTheme.amber)
                }
                Text("Need a sick day, travel day, or extra rest? Activate a Recovery Pass to pause this week without losing your active streak.")
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)

                HardwareGhostButton(
                    title: health.hasUsedRestPassThisWeek ? "Recovery Pass Active This Week" : "Use Recovery Pass Today",
                    systemImage: health.hasUsedRestPassThisWeek ? "checkmark.shield.fill" : "pause.circle.fill",
                    tint: health.hasUsedRestPassThisWeek ? SplitlineTheme.mint : SplitlineTheme.amber
                ) {
                    appState.useWeeklyRestPass()
                    dismiss()
                }
                .disabled(health.hasUsedRestPassThisWeek || health.restPassesRemainingThisMonth <= 0)
            }
        }
    }
}
