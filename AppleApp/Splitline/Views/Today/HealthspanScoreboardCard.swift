import SwiftUI
import SplitlineCore

struct HealthspanScoreboardCard: View {
    @Environment(AppState.self) private var appState
    @Environment(\.locale) private var locale
    var showHubButton: Bool = true

    var body: some View {
        let health = appState.healthspanSnapshot
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        MicroLabel("WEEKLY HEALTH & LONGEVITY TARGET", color: SplitlineTheme.mint)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Text("\(L10n.t("Longevity Sweet Spot", locale: locale)) · \(health.longevitySweetSpotPercent)%")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }
                    Spacer(minLength: 4)
                    StatusBadge(text: "\(health.monthlyActiveMinutes)M · 30D", tint: SplitlineTheme.mint, filled: true)
                }

                HStack(spacing: 12) {
                    AnimatedProgressRing(
                        progress: Double(health.weeklyAerobicMinutes) / Double(max(1, health.aerobicGoalMinutes)),
                        tint: SplitlineTheme.mint,
                        size: 60,
                        lineWidth: 6.5,
                        centerText: "\(health.weeklyAerobicMinutes)",
                        centerSubtext: "/ \(health.aerobicGoalMinutes)m",
                        caption: "CARDIO BASE"
                    )

                    AnimatedProgressRing(
                        progress: Double(health.weeklyStrengthSessions) / Double(max(1, health.strengthGoalSessions)),
                        tint: SplitlineTheme.ember,
                        size: 60,
                        lineWidth: 6.5,
                        centerText: "\(health.weeklyStrengthSessions)",
                        centerSubtext: "/ \(health.strengthGoalSessions) sess",
                        caption: "STRENGTH"
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            MicroLabel("RESTING HR")
                            HStack(spacing: 4) {
                                Text("\(health.restingHRCurrent) bpm")
                                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                if let delta = health.restingHRDelta, delta != 0 {
                                    Text(delta < 0 ? "(\(delta))" : "(+\(delta))")
                                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                        .foregroundStyle(delta < 0 ? SplitlineTheme.mint : SplitlineTheme.amber)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            MicroLabel("CARDIO FITNESS")
                            Text(health.cardioFitnessLabel)
                                .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let firstWin = health.healthWins.first {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: firstWin.icon)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(colorForAccent(firstWin.accentKind))
                            .frame(width: 24, height: 24)
                            .background(colorForAccent(firstWin.accentKind).opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(firstWin.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Text(firstWin.detail)
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(SplitlineTheme.surfaceInset)
                    .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
                }

                if showHubButton {
                    Button {
                        appState.showingLongevityHub = true
                    } label: {
                        HStack {
                            Text(L10n.t("Open Longevity Hub →", locale: locale))
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.mint)
                            Spacer()
                            Text(L10n.t("Cardio Age & Grip", locale: locale))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.slate)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(SplitlineTheme.mint.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                    }
                    .buttonStyle(ChronoPressStyle())
                }
            }
        }
    }

    private func colorForAccent(_ kind: String) -> Color {
        switch kind {
        case "mint": SplitlineTheme.mint
        case "volt": SplitlineTheme.volt
        case "ember": SplitlineTheme.ember
        default: SplitlineTheme.cyan
        }
    }
}
