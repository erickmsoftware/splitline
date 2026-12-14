import SwiftUI
import SplitlineCore

struct HealthspanScoreboardCard: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        let health = appState.healthspanSnapshot
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        MicroLabel("WEEKLY HEALTH & LONGEVITY TARGET", color: SplitlineTheme.mint)
                        Text("Longevity Sweet Spot · \(health.longevitySweetSpotPercent)%")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    Spacer()
                    StatusBadge(text: "\(health.monthlyActiveMinutes)M · 30D", tint: SplitlineTheme.mint, filled: true)
                }

                HStack(spacing: 16) {
                    ringMetric(
                        title: "CARDIO BASE",
                        current: "\(health.weeklyAerobicMinutes)",
                        goal: "/ \(health.aerobicGoalMinutes)m",
                        fraction: Double(health.weeklyAerobicMinutes) / Double(max(1, health.aerobicGoalMinutes)),
                        tint: SplitlineTheme.mint
                    )

                    ringMetric(
                        title: "STRENGTH",
                        current: "\(health.weeklyStrengthSessions)",
                        goal: "/ \(health.strengthGoalSessions) sess",
                        fraction: Double(health.weeklyStrengthSessions) / Double(max(1, health.strengthGoalSessions)),
                        tint: SplitlineTheme.ember
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            MicroLabel("RESTING HR")
                            HStack(spacing: 4) {
                                Text("\(health.restingHRCurrent) bpm")
                                    .font(SplitlineTheme.chronoDigits(13.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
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
                                .minimumScaleFactor(0.8)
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
            }
        }
    }

    private func ringMetric(
        title: String,
        current: String,
        goal: String,
        fraction: Double,
        tint: Color
    ) -> some View {
        let clamped = min(1.0, max(0.05, fraction))
        return VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 7)
                    .frame(width: 68, height: 68)
                Circle()
                    .trim(from: 0, to: clamped)
                    .stroke(tint, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 68, height: 68)
                VStack(spacing: 0) {
                    Text(current)
                        .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                    Text(goal)
                        .font(SplitlineTheme.chronoDigits(9, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
            Text(title)
                .font(SplitlineTheme.microHeader(9))
                .foregroundStyle(tint)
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
