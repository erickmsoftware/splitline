import SwiftUI
import SplitlineCore

struct HyroxGlossarySheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    private let terms = BeginnerAcademyEngine.glossaryTerms()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    colorKeyCard
                    glossaryCards
                    quickActionsCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("HYROX Quick Guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var colorKeyCard: some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("COLOR KEY ACROSS SPLITLINE", color: SplitlineTheme.volt)
                Text(appState.profile.useMetricUnits
                    ? "One repeating rhythm: 8 × 1 km Runs paired with 8 Stations."
                    : "One repeating rhythm: 8 × 0.62 mi Runs paired with 8 Stations.")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 8) {
                    colorRow(
                        badge: "CYAN",
                        title: appState.profile.useMetricUnits ? "8 × 1 km Runs" : "8 × 0.62 mi Runs",
                        detail: "Over half of race time. Splitline slows later run targets for leg fatigue.",
                        tint: SplitlineTheme.cyan
                    )
                    colorRow(
                        badge: "EMBER",
                        title: "8 Workout Stations",
                        detail: "SkiErg, Sled Push, Sled Pull, Burpee Broad Jump, Row, Farmers, Lunges, Wall Balls.",
                        tint: SplitlineTheme.ember
                    )
                    colorRow(
                        badge: "AMBER",
                        title: "Roxzone Transitions",
                        detail: "The corridor between track and stations. The race clock keeps ticking here.",
                        tint: SplitlineTheme.amber
                    )
                }
            }
        }
    }

    private func colorRow(badge: String, title: String, detail: String, tint: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(badge)
                .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                .foregroundStyle(SplitlineTheme.obsidian)
                .frame(width: 52, height: 22)
                .background(tint)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var glossaryCards: some View {
        VStack(alignment: .leading, spacing: 10) {
            MicroLabel("PLAIN-ENGLISH HYROX GLOSSARY")
            ForEach(terms) { item in
                ChronoPanel(padding: 13) {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Text(item.term)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Spacer()
                            Text(item.tag)
                                .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(SplitlineTheme.cyan.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                .lineLimit(1)
                        }

                        Text(item.plainEnglish)
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.chalk.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)

                        Text("WHY IT MATTERS: \(item.whyItMatters)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.volt)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var quickActionsCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                MicroLabel("EXPLORE NEXT", color: SplitlineTheme.cyan)
                HStack(spacing: 10) {
                    HardwareGhostButton(title: "Open Basics", systemImage: "book.closed") {
                        dismiss()
                        appState.openCoach(sectionIndex: 2)
                    }
                    HardwareVoltButton(title: "Setup Wizard", systemImage: "slider.horizontal.3") {
                        appState.enqueuePresentation(.onboarding)
                        dismiss()
                    }
                }
            }
        }
    }
}
