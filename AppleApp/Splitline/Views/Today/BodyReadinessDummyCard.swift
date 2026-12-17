import SplitlineCore
import SwiftUI

struct BodyReadinessDummyCard: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    @State private var selectedZone: DummyMuscleZone = .quads
    @State private var isPosterior: Bool = false

    private var muscleScores: [DummyMuscleZone: Int] {
        computeMuscleScores()
    }

    var body: some View {
        let scores = muscleScores
        let selectedScore = scores[selectedZone] ?? 80
        let zoneTint = color(for: selectedScore)
        let activeJoints = appState.profile.activeJointFlags.filter { $0 != .allGood }

        ChronoPanel(elevated: true, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("BODY READINESS & FATIGUE MAP", color: SplitlineTheme.cyan)
                        Text("Tap a muscle zone to inspect recovery")
                            .font(.caption2)
                            .foregroundStyle(SplitlineTheme.slate)
                    }
                    Spacer()

                    HStack(spacing: 3) {
                        flipChip("FRONT", active: !isPosterior) {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                                isPosterior = false
                                if selectedZone.isPosteriorPrimary {
                                    selectedZone = .quads
                                }
                            }
                        }
                        flipChip("BACK", active: isPosterior) {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                                isPosterior = true
                                if selectedZone == .quads || selectedZone == .chest {
                                    selectedZone = .hamstrings
                                }
                            }
                        }
                    }
                    .padding(2)
                    .background(SplitlineTheme.surfaceInset)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }

                HStack(alignment: .center, spacing: 10) {
                    FrontBodyMapDummyView(
                        muscleScores: scores,
                        activeJointFlags: appState.profile.activeJointFlags,
                        selectedZone: $selectedZone,
                        isPosterior: $isPosterior
                    )
                    .frame(width: 132, height: 212)
                    .padding(6)
                    .background(SplitlineTheme.surfaceInset)
                    .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous)
                            .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
                    )

                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 6) {
                            StatusBadge(
                                text: selectedScore >= 75 ? "FRESH" : (selectedScore >= 52 ? "LOADED" : "RECOVER"),
                                tint: zoneTint,
                                filled: true
                            )
                            Spacer(minLength: 2)
                            Text("\(selectedScore)%")
                                .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                                .foregroundStyle(zoneTint)
                                .contentTransition(.numericText())
                                .lineLimit(1)
                        }

                        Text(selectedZone.localizedName(locale: locale))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)

                        PrecisionLoadBar(
                            label: "FRESHNESS",
                            value: selectedScore,
                            tint: zoneTint
                        )

                        Text(insightText(for: selectedZone, score: selectedScore))
                            .font(.caption2)
                            .foregroundStyle(SplitlineTheme.slate)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 4) {
                            ForEach(stationsStressing(selectedZone), id: \.self) { code in
                                Text(code)
                                    .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.ember)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(SplitlineTheme.ember.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                        }

                        Button {
                            appState.showingEquipmentSheet = true
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: activeJoints.isEmpty ? "shield" : "shield.lefthalf.filled")
                                    .font(.system(size: 10, weight: .bold))
                                Text(activeJoints.isEmpty ? L10n.t("Joint Shield", locale: locale) : "\(activeJoints.count) \(L10n.t("Joint Shield", locale: locale))")
                                    .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .foregroundStyle(activeJoints.isEmpty ? SplitlineTheme.cyan : SplitlineTheme.amber)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .frame(maxWidth: .infinity)
                            .background((activeJoints.isEmpty ? SplitlineTheme.cyan : SplitlineTheme.amber).opacity(0.13))
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        }
                        .buttonStyle(ChronoPressStyle())
                    }
                }

                HStack(spacing: 12) {
                    legendDot("Fresh", color: SplitlineTheme.mint)
                    legendDot("Loaded", color: SplitlineTheme.amber)
                    legendDot("Recover", color: SplitlineTheme.ember)
                    Spacer()
                    if !activeJoints.isEmpty {
                        legendDot("Joint Shield", color: SplitlineTheme.amber)
                    }
                }
            }
        }
    }

    private func flipChip(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(L10n.t(title, locale: locale))
                .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(active ? SplitlineTheme.volt : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func legendDot(_ title: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(L10n.t(title, locale: locale))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(SplitlineTheme.slate)
        }
    }

    private func color(for score: Int) -> Color {
        if score >= 75 { return SplitlineTheme.mint }
        if score >= 52 { return SplitlineTheme.amber }
        return SplitlineTheme.ember
    }

    private func computeMuscleScores() -> [DummyMuscleZone: Int] {
        let snap = appState.loadSnapshot
        let baseReadiness = Double(snap.readinessScore)
        let runStrain = Double(snap.runLoad7d) * 0.24
        let strengthStrain = Double(snap.strengthLoad7d) * 0.26
        let eccentricPenalty = max(0.0, Double(78 - snap.eccentricRecoveryScore) * 0.55)

        var scores: [DummyMuscleZone: Double] = [
            .quads: baseReadiness - runStrain * 0.65 - eccentricPenalty,
            .calves: baseReadiness - runStrain * 0.85,
            .hamstrings: baseReadiness - runStrain * 0.55 - strengthStrain * 0.35,
            .glutes: baseReadiness - runStrain * 0.45 - eccentricPenalty * 0.70,
            .core: baseReadiness - strengthStrain * 0.50 - runStrain * 0.20,
            .upperBack: baseReadiness - strengthStrain * 0.75,
            .shoulders: baseReadiness - strengthStrain * 0.70,
            .chest: baseReadiness - strengthStrain * 0.55,
            .armsGrip: baseReadiness - strengthStrain * 0.80
        ]

        // Apply extra fatigue from recent logged sessions in the past 48h
        let twoDaysAgo = Date().addingTimeInterval(-48 * 3600)
        for session in appState.sessions.prefix(3) where session.date >= twoDaysAgo && !session.isDemoData {
            for seg in session.segments {
                switch seg.kind {
                case .run:
                    scores[.calves, default: 80] -= 4
                    scores[.quads, default: 80] -= 3
                case .station(let st):
                    switch st {
                    case .skiErg, .sledPull, .row:
                        scores[.upperBack, default: 80] -= 7
                        scores[.armsGrip, default: 80] -= 7
                    case .sledPush, .sandbagLunges:
                        scores[.quads, default: 80] -= 9
                        scores[.glutes, default: 80] -= 7
                    case .burpeeBroadJump:
                        scores[.chest, default: 80] -= 7
                        scores[.shoulders, default: 80] -= 6
                    case .farmersCarry:
                        scores[.armsGrip, default: 80] -= 9
                        scores[.core, default: 80] -= 5
                    case .wallBalls:
                        scores[.quads, default: 80] -= 7
                        scores[.shoulders, default: 80] -= 7
                    }
                default:
                    break
                }
            }
        }

        // Reflect active Joint Shield sensitivities cleanly
        for flag in appState.profile.activeJointFlags {
            switch flag {
            case .allGood: break
            case .knees:
                scores[.quads] = min(scores[.quads, default: 75], 58)
            case .lowerBack:
                scores[.core] = min(scores[.core, default: 75], 60)
                scores[.hamstrings] = min(scores[.hamstrings, default: 75], 64)
            case .shoulders:
                scores[.shoulders] = min(scores[.shoulders, default: 75], 58)
            case .calvesAchilles:
                scores[.calves] = min(scores[.calves, default: 75], 54)
            }
        }

        return scores.mapValues { Int(min(98, max(28, $0)).rounded()) }
    }

    private func stationsStressing(_ zone: DummyMuscleZone) -> [String] {
        switch zone {
        case .shoulders: ["WB", "BBJ", "SP"]
        case .chest: ["BBJ", "SP"]
        case .upperBack: ["SK", "SL", "RW"]
        case .core: ["SP", "SL", "FC", "LN"]
        case .glutes: ["SP", "LN", "SL", "WB"]
        case .quads: ["SP", "LN", "WB", "RUN"]
        case .hamstrings: ["RUN", "SL", "SK"]
        case .calves: ["RUN", "SP", "BBJ"]
        case .armsGrip: ["FC", "SL", "SK", "RW"]
        }
    }

    private func insightText(for zone: DummyMuscleZone, score: Int) -> String {
        if score < 55 {
            return "High local strain. Favor Joint-Safe swaps, Zone 2 cardio, or extra mobility today."
        }
        switch zone {
        case .quads: return "Key driver for Sled Push, Lunges & compromised Runs 5–8."
        case .glutes: return "Powers upright lunge drive and protects knees on heavy sleds."
        case .calves: return "Takes peak impact across 8× runs and broad-jump landings."
        case .hamstrings: return "Absorbs running stride & posterior chain hinge on SkiErg."
        case .upperBack: return "Primary pull engine for SkiErg, RowErg, and Sled Rope Pull."
        case .armsGrip: return "Limits late-race Farmers Carry & rope pulls when fatigued."
        case .shoulders: return "Fatigue rises fast after Burpees into 100 Wall Balls."
        case .chest: return "Keep elbows stacked during floor push-ups on Burpee Broad Jumps."
        case .core: return "Braces spine across Sled Pull, Lunges & heavy carries."
        }
    }
}
