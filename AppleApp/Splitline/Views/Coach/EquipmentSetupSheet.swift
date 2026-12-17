import SwiftUI
import SplitlineCore

struct EquipmentSetupSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var expandedStation: HybridStation? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerCard
                    equipmentSelectorGrid
                    jointShieldSection
                    liveStationSwapPreview
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Train Anywhere Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.body.weight(.bold))
                        .foregroundStyle(SplitlineTheme.volt)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerCard: some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 6) {
                MicroLabel("SMART WORKOUT ADAPTATION", color: SplitlineTheme.volt)
                Text("Match workouts to what you have right now.")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text("Every plan, station drill, and starter workout swaps seamlessly for your gym, living room, or park—plus joint-safe alternatives when anything feels sore.")
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var equipmentSelectorGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            MicroLabel("WHERE ARE YOU TRAINING?")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(GymEquipmentProfile.allCases) { eq in
                    let selected = appState.profile.equipmentProfile == eq
                    Button {
                        appState.setEquipmentProfile(eq)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: eq.systemImage)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.cyan)
                                    .frame(width: 28, height: 28)
                                    .background(selected ? SplitlineTheme.volt : SplitlineTheme.cyan.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                Spacer()
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .font(.subheadline)
                                    .foregroundStyle(selected ? SplitlineTheme.volt : SplitlineTheme.slateMuted)
                            }
                            Text(eq.displayName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Text(eq.subtitle)
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
                        .background(selected ? SplitlineTheme.surfaceElevated : SplitlineTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(selected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: selected ? 1.5 : 0.75)
                        )
                    }
                    .buttonStyle(ChronoPressStyle())
                }
            }
        }
    }

    private var jointShieldSection: some View {
        let activeSet = Set(appState.profile.activeJointFlags.filter { $0 != .allGood })
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MicroLabel("JOINT-SAFE SHIELD", color: SplitlineTheme.mint)
                    Spacer()
                    Text(activeSet.isEmpty ? "FULL IMPACT" : "\(activeSet.count) ACTIVE")
                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                        .foregroundStyle(activeSet.isEmpty ? SplitlineTheme.slate : SplitlineTheme.mint)
                }
                Text("Tap any sore area below—Splitline automatically replaces jumping, heavy sleds, or overhead work with joint-friendly moves.")
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(JointCheckArea.allCases) { area in
                        let isSelected = (area == .allGood && activeSet.isEmpty) || activeSet.contains(area)
                        Button {
                            appState.toggleJointFlag(area)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: area.systemImage)
                                    .font(.caption.weight(.bold))
                                Text(area.displayName)
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                                Spacer()
                            }
                            .foregroundStyle(isSelected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 9)
                            .background(isSelected ? (area == .allGood ? SplitlineTheme.mint : SplitlineTheme.amber) : SplitlineTheme.obsidian)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(isSelected ? Color.clear : SplitlineTheme.hairline, lineWidth: 0.75)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var liveStationSwapPreview: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                MicroLabel("LIVE 8-STATION CONVERSION")
                Spacer()
                Text(appState.profile.equipmentProfile.shortBadge)
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
            }

            ChronoPanel(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(HybridStation.allCases.enumerated()), id: \.element.id) { idx, st in
                        let swapped = EquipmentSwapEngine.swap(
                            for: st,
                            equipment: appState.profile.equipmentProfile,
                            division: appState.profile.division,
                            useMetric: appState.profile.useMetricUnits,
                            activeJoints: appState.profile.activeJointFlags
                        )
                        let isExpanded = expandedStation == st
                        VStack(alignment: .leading, spacing: 10) {
                            Button {
                                withAnimation(.snappy(duration: 0.22)) {
                                    expandedStation = isExpanded ? nil : st
                                }
                            } label: {
                                HStack(alignment: .center, spacing: 10) {
                                    VariationMiniDiagramBadge(
                                        pattern: swapped.movementPattern,
                                        propStyle: swapped.propStyle,
                                        isJointModified: swapped.isJointModified
                                    )

                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 6) {
                                            Text(st.shortName)
                                                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                                .foregroundStyle(SplitlineTheme.slate)
                                                .lineLimit(1)
                                            if swapped.isJointModified {
                                                StatusBadge(text: "JOINT-SAFE", tint: SplitlineTheme.mint, filled: true)
                                            }
                                            Spacer()
                                            Text(swapped.substituteSpec)
                                                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                                .foregroundStyle(SplitlineTheme.cyan)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.8)
                                        }
                                        Text(swapped.substituteTitle)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(SplitlineTheme.chalk)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                        Text(swapped.coachingCue)
                                            .font(.caption2)
                                            .foregroundStyle(SplitlineTheme.slate)
                                            .lineLimit(isExpanded ? nil : 2)
                                            .multilineTextAlignment(.leading)
                                    }

                                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(SplitlineTheme.slateMuted)
                                }
                            }
                            .buttonStyle(.plain)

                            if isExpanded {
                                VariationFormVisualCard(swap: swapped, showCompactHeader: true) {
                                    appState.speakVariationWalkthrough(swapped)
                                }
                            }
                        }
                        .padding(12)
                        if idx < HybridStation.allCases.count - 1 {
                            HairlineDivider()
                        }
                    }
                }
            }
        }
    }
}
