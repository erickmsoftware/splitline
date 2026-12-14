import SwiftUI
import SplitlineCore

struct RacePlaybookView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    enum PlaybookTab: String, CaseIterable, Identifiable {
        case fueling = "FUELING"
        case stations = "STATIONS"
        case checklist = "CHECKLIST"

        var id: String { rawValue }
    }

    @State private var selectedTab: PlaybookTab = .fueling

    private var playbook: RacePlaybook {
        RacePlaybookEngine.build(for: appState.activePlan, profile: appState.profile)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    heroSummary(playbook)

                    Picker("Playbook Section", selection: $selectedTab) {
                        ForEach(PlaybookTab.allCases) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch selectedTab {
                    case .fueling:
                        fuelingSection(playbook)
                    case .stations:
                        stationsSection(playbook)
                    case .checklist:
                        checklistSection(playbook)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Race Playbook")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(SplitlineTheme.volt)
                }
            }
        }
    }

    private func heroSummary(_ pb: RacePlaybook) -> some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        MicroLabel("\(pb.division.shortCode) · \(pb.bodyCalibrationBadge)", color: SplitlineTheme.volt)
                        Text(pb.planName)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text(SplitlineFormatters.formatClock(pb.goalSeconds, alwaysIncludeHours: pb.goalSeconds >= 3600))
                        .font(SplitlineTheme.chronoDigits(20, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(SplitlineTheme.volt)
                }

                HairlineDivider()

                HStack(spacing: 0) {
                    summaryCell(label: "TOTAL CARBS", value: "\(pb.totalCarbsGrams) g", tint: SplitlineTheme.cyan)
                    summaryCell(label: "SODIUM", value: "\(pb.totalSodiumMg) mg", tint: SplitlineTheme.amber)
                    summaryCell(label: "CAFFEINE", value: pb.caffeineMgWindow, tint: SplitlineTheme.mint)
                }
            }
        }
    }

    private func summaryCell(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            MicroLabel(label)
            Text(value)
                .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func fuelingSection(_ pb: RacePlaybook) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ChronoPanel {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        MicroLabel("24-HOUR GLYCOGEN & PLASMA PRE-LOAD", color: SplitlineTheme.cyan)
                        Spacer()
                        Button("Edit Weight") {
                            appState.enqueuePresentation(.bodyMetrics)
                            dismiss()
                        }
                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                    }
                    HStack(spacing: 16) {
                        summaryCell(
                            label: appState.profile.useMetricUnits ? "24H CARBS (~7.5g/kg)" : "24H CARBS (~3.4g/lb)",
                            value: "\(pb.dayBeforeCarbGrams) g",
                            tint: SplitlineTheme.volt
                        )
                        summaryCell(
                            label: appState.profile.useMetricUnits ? "24H FLUID (~40mL/kg)" : "24H FLUID (~0.6oz/lb)",
                            value: appState.profile.useMetricUnits
                                ? "\(pb.dayBeforeFluidMl) ml"
                                : "\(Int((Double(pb.dayBeforeFluidMl) / 29.5735).rounded())) fl oz",
                            tint: SplitlineTheme.cyan
                        )
                    }
                }
            }

            MicroLabel("RACE-DAY TIMELINE GATES · \(pb.fuelingGates.count) CHECKPOINTS")
            ChronoPanel(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(pb.fuelingGates.enumerated()), id: \.element.id) { idx, gate in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(gate.timingLabel)
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .foregroundStyle(gate.timingLabel.hasPrefix("T-") ? SplitlineTheme.cyan : SplitlineTheme.volt)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background((gate.timingLabel.hasPrefix("T-") ? SplitlineTheme.cyan : SplitlineTheme.volt).opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                Spacer()
                                Text("\(gate.carbGrams)g CHO · \(gate.sodiumMg)mg Na")
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .semibold))
                                    .foregroundStyle(SplitlineTheme.amber)
                            }
                            Text(gate.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Text(gate.protocolDetail)
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.slate)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)

                        if idx < pb.fuelingGates.count - 1 {
                            HairlineDivider()
                        }
                    }
                }
            }

            ChronoPanel {
                VStack(alignment: .leading, spacing: 6) {
                    MicroLabel("0–2H POST-RACE RECOVERY", color: SplitlineTheme.mint)
                    Text(pb.postRaceRecoverySummary)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                    Text("HYROX heavy eccentric work (sleds, lunges, wall balls) spikes muscle damage—pair immediate carbs, protein, and sodium to kick-start repair.")
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func stationsSection(_ pb: RacePlaybook) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            MicroLabel("OFFICIAL STATION EXECUTION & REP BREAKDOWN")
            ForEach(pb.stationTactics) { tactic in
                ChronoPanel {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            SegmentCodeBadge(kind: .station(tactic.station))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tactic.station.displayName)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                Text(tactic.specLabel)
                                    .font(.caption2)
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(SplitlineFormatters.formatClock(tactic.targetDuration))
                                    .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.volt)
                                if let erg500 = tactic.ergSplit500m {
                                    Text("\(SplitlineFormatters.formatClock(erg500)) /500m")
                                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.cyan)
                                }
                            }
                        }

                        HairlineDivider()

                        Text(tactic.repBreakdown)
                            .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.amber)

                        if let damper = tactic.damperHint {
                            Text(damper)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }

                        Text(tactic.pacingCue)
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func checklistSection(_ pb: RacePlaybook) -> some View {
        let completedCount = pb.gearChecklist.filter { appState.checklistCompletedIDs.contains($0.id) }.count

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                MicroLabel("RACE MORNING GEAR CHECK · \(completedCount)/\(pb.gearChecklist.count)")
                Spacer()
                if completedCount > 0 {
                    Button("Reset") {
                        appState.resetChecklist()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.ember)
                }
            }

            ChronoPanel(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(pb.gearChecklist.enumerated()), id: \.element.id) { idx, item in
                        let checked = appState.checklistCompletedIDs.contains(item.id)
                        Button {
                            appState.toggleChecklistItem(item.id)
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(checked ? SplitlineTheme.mint : SplitlineTheme.slate)
                                    .padding(.top, 2)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.category)
                                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                        .foregroundStyle(checked ? SplitlineTheme.mint : SplitlineTheme.volt)
                                    Text(item.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(checked ? SplitlineTheme.slate : SplitlineTheme.chalk)
                                        .strikethrough(checked, color: SplitlineTheme.slate)
                                    Text(item.detail)
                                        .font(.caption)
                                        .foregroundStyle(SplitlineTheme.slate)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                Spacer()
                            }
                            .padding(14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < pb.gearChecklist.count - 1 {
                            HairlineDivider().padding(.leading, 46)
                        }
                    }
                }
            }
        }
    }
}
