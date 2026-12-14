import SwiftUI
import SplitlineCore

private struct DoublesShareImageItem: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct DoublesStrategistSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var preset: DoublesSplitPreset = .even5050
    @State private var styleA: AthleteArchetype = .balancedHybrid
    @State private var styleB: AthleteArchetype = .balancedHybrid
    @State private var customShares: [HybridStation: Int] = [:]
    @State private var shareImageItem: DoublesShareImageItem?

    private var gamePlan: DoublesGamePlan {
        DoublesStrategyEngine.buildGamePlan(
            partnerAName: appState.doublesPartnerAName,
            partnerBName: appState.doublesPartnerBName,
            styleA: styleA,
            styleB: styleB,
            division: appState.profile.division,
            goalSeconds: appState.profile.goalFinishSeconds * 0.91,
            useMetric: appState.profile.useMetricUnits,
            preset: preset,
            customShares: customShares
        )
    }

    var body: some View {
        @Bindable var state = appState

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    teamRosterCard(state: $state)
                    presetSelector
                    summaryBanner
                    stationAllocationsList
                    VStack(spacing: 10) {
                        HardwareVoltButton(title: "Start Doubles Live Timer", systemImage: "play.fill") {
                            appState.persist()
                            appState.launchDoublesGamePlan(gamePlan, fromSheet: true)
                            dismiss()
                        }
                        HardwareGhostButton(title: "Share Doubles Game Plan PNG", systemImage: "square.and.arrow.up", tint: SplitlineTheme.cyan) {
                            renderShareCard()
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Doubles Partner Planner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        appState.persist()
                        dismiss()
                    }
                    .font(.body.weight(.bold))
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
            .onChange(of: styleA) { _, _ in
                if preset != .custom {
                    customShares = DoublesStrategyEngine.recommendedShares(preset: preset, styleA: styleA, styleB: styleB)
                }
            }
            .onChange(of: styleB) { _, _ in
                if preset != .custom {
                    customShares = DoublesStrategyEngine.recommendedShares(preset: preset, styleA: styleA, styleB: styleB)
                }
            }
            .sheet(item: $shareImageItem) { item in
                ActivityShareSheet(items: [item.image])
            }
        }
        .preferredColorScheme(.dark)
    }

    private func teamRosterCard(state: Bindable<AppState>) -> some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("PARTNER NAMES & STRENGTHS", color: SplitlineTheme.volt)

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("PARTNER A")
                            .font(SplitlineTheme.microHeader(9))
                            .foregroundStyle(SplitlineTheme.volt)
                        TextField("You", text: state.doublesPartnerAName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .padding(8)
                            .background(SplitlineTheme.obsidian)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Picker("Style A", selection: $styleA) {
                            ForEach(AthleteArchetype.allCases) { arch in
                                Text(arch.displayName).tag(arch)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(SplitlineTheme.volt)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("PARTNER B")
                            .font(SplitlineTheme.microHeader(9))
                            .foregroundStyle(SplitlineTheme.cyan)
                        TextField("Partner", text: state.doublesPartnerBName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .padding(8)
                            .background(SplitlineTheme.obsidian)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Picker("Style B", selection: $styleB) {
                            ForEach(AthleteArchetype.allCases) { arch in
                                Text(arch.displayName).tag(arch)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(SplitlineTheme.cyan)
                    }
                }
            }
        }
    }

    private var presetSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            MicroLabel("TEAM STRATEGY PRESET")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(DoublesSplitPreset.allCases) { option in
                        let selected = preset == option
                        Button {
                            preset = option
                            if option != .custom {
                                customShares = DoublesStrategyEngine.recommendedShares(preset: option, styleA: styleA, styleB: styleB)
                            }
                        } label: {
                            Text(option.displayName)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(selected ? SplitlineTheme.volt : SplitlineTheme.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(selected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: 0.75)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var summaryBanner: some View {
        let gp = gamePlan
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    MicroLabel("\(gp.division.shortCode) · TARGET \(SplitlineFormatters.formatClock(gp.goalSeconds, alwaysIncludeHours: true))", color: SplitlineTheme.cyan)
                    Spacer()
                    Text("RUNS SHARED")
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.mint)
                }
                Text(gp.teamSummary)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.chalk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var stationAllocationsList: some View {
        let gp = gamePlan
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                MicroLabel("STATION-BY-STATION WORK SPLIT")
                Spacer()
                Text("\(gp.partnerAName) / \(gp.partnerBName)")
                    .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                    .foregroundStyle(SplitlineTheme.cyan)
                    .lineLimit(1)
            }
            ForEach(gp.allocations) { alloc in
                ChronoPanel {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(alloc.station.displayName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Spacer()
                            Text("\(alloc.partnerASharePercent)% / \(alloc.partnerBSharePercent)%")
                                .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                                .foregroundStyle(SplitlineTheme.volt)
                        }

                        GeometryReader { geo in
                            let usable = max(12, geo.size.width - 2)
                            HStack(spacing: 2) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(SplitlineTheme.volt)
                                    .frame(width: max(6, usable * Double(alloc.partnerASharePercent) / 100.0))
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(SplitlineTheme.cyan)
                            }
                        }
                        .frame(height: 6)

                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(gp.partnerAName.uppercased())
                                    .font(SplitlineTheme.microHeader(8.5))
                                    .foregroundStyle(SplitlineTheme.volt)
                                Text(alloc.partnerAWorkLabel)
                                    .font(SplitlineTheme.chronoDigits(12.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            HStack(spacing: 6) {
                                Button {
                                    preset = .custom
                                    customShares[alloc.station] = max(10, alloc.partnerASharePercent - 10)
                                } label: {
                                    Text("-10")
                                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(SplitlineTheme.surfaceInset)
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    preset = .custom
                                    customShares[alloc.station] = min(90, alloc.partnerASharePercent + 10)
                                } label: {
                                    Text("+10")
                                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(SplitlineTheme.surfaceInset)
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(gp.partnerBName.uppercased())
                                    .font(SplitlineTheme.microHeader(8.5))
                                    .foregroundStyle(SplitlineTheme.cyan)
                                Text(alloc.partnerBWorkLabel)
                                    .font(SplitlineTheme.chronoDigits(12.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        }

                        Text(alloc.handoffCue)
                            .font(.caption2)
                            .foregroundStyle(SplitlineTheme.slate)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    @MainActor
    private func renderShareCard() {
        let gp = gamePlan
        let card = VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Rectangle().fill(SplitlineTheme.volt).frame(width: 3, height: 14)
                    Text("SPLITLINE DOUBLES PLAN")
                        .font(.system(size: 13, weight: .heavy))
                        .tracking(1.6)
                        .foregroundStyle(SplitlineTheme.chalk)
                }
                Spacer()
                Text(SplitlineFormatters.formatClock(gp.goalSeconds, alwaysIncludeHours: true))
                    .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
            }
            Text("\(gp.partnerAName) + \(gp.partnerBName) · \(gp.division.displayName)")
                .font(.headline.weight(.bold))
                .foregroundStyle(SplitlineTheme.cyan)
            Text(gp.teamSummary)
                .font(.caption)
                .foregroundStyle(SplitlineTheme.slate)
            HairlineDivider()
            ForEach(gp.allocations) { item in
                HStack {
                    Text(item.station.shortName)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .frame(width: 90, alignment: .leading)
                    Text(item.partnerAWorkLabel)
                        .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                    Spacer()
                    Text(item.partnerBWorkLabel)
                        .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                }
            }
        }
        .padding(18)
        .frame(width: 390)
        .background(SplitlineTheme.pureBlack)

        let renderer = ImageRenderer(content: card.preferredColorScheme(.dark))
        renderer.scale = 3.0
        if let image = renderer.uiImage {
            shareImageItem = DoublesShareImageItem(image: image)
        }
    }
}
