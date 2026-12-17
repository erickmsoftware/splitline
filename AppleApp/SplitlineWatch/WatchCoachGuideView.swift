import SwiftUI
import SplitlineCore

struct WatchCoachGuideView: View {
    let division: RaceDivision
    var useMetric: Bool = true
    var initialStation: HybridStation? = nil
    @Environment(\.dismiss) private var dismiss

    private let volt = Color(red: 0.839, green: 1.000, blue: 0.165)
    private let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)
    private let ember = Color(red: 1.000, green: 0.420, blue: 0.290)

    private var tutorials: [StationTutorial] {
        BeginnerAcademyEngine.stationTutorials(for: division, useMetric: useMetric)
    }

    var body: some View {
        NavigationStack {
            List {
                if let initial = initialStation,
                   let matched = tutorials.first(where: { $0.station == initial }) {
                    Section("CURRENT / NEXT STATION") {
                        NavigationLink {
                            WatchStationDetailView(tutorial: matched, division: division, useMetric: useMetric)
                        } label: {
                            stationRow(matched, highlight: true)
                        }
                    }
                }

                Section("PRE-RACE READINESS") {
                    VStack(alignment: .leading, spacing: 4) {
                        readinessLine(
                            "R1 Restraint",
                            useMetric ? "Run 1 at 10s/km slower than 5K pace." : "Run 1 at 16s/mi slower than 5K pace."
                        )
                        readinessLine("Roxzone", "Keep a light jog — clock never stops.")
                        readinessLine(
                            "Exhale Reset",
                            useMetric ? "Drop shoulders before each 1 km exit." : "Drop shoulders before each 0.62 mi exit."
                        )
                    }
                    .padding(.vertical, 2)
                }

                Section("8 STATIONS · \(division.shortCode)") {
                    ForEach(tutorials) { tutorial in
                        NavigationLink {
                            WatchStationDetailView(tutorial: tutorial, division: division, useMetric: useMetric)
                        } label: {
                            stationRow(tutorial, highlight: false)
                        }
                    }
                }
            }
            .navigationTitle("Coach Guide")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func readinessLine(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(volt)
            Text(detail)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
        }
    }

    private func stationRow(_ tutorial: StationTutorial, highlight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text("\(tutorial.orderNumber). \(tutorial.station.shortName)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(highlight ? volt : .white)
                Spacer()
                Text(tutorial.station.compactCode)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(ember)
            }
            Text(LiveWatchCoachEngine.divisionSpec(for: tutorial.station, division: division, useMetric: useMetric))
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundStyle(cyan)
        }
    }
}

private struct WatchStationDetailView: View {
    let tutorial: StationTutorial
    let division: RaceDivision
    let useMetric: Bool

    private let volt = Color(red: 0.831, green: 1.0, blue: 0.0)
    private let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)
    private let amber = Color(red: 0.961, green: 0.718, blue: 0.0)
    private let ember = Color(red: 1.0, green: 0.341, blue: 0.133)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(LiveWatchCoachEngine.divisionSpec(for: tutorial.station, division: division, useMetric: useMetric))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(volt)

                Text(tutorial.difficultyBadge)
                    .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                    .foregroundStyle(cyan)

                coachBlock(title: "PACING RULE", color: cyan) {
                    Text(tutorial.beginnerPacingRule)
                        .font(.system(size: 11))
                        .foregroundStyle(.white)
                }

                coachBlock(title: "FORM STEPS", color: volt) {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(tutorial.executionSteps.enumerated()), id: \.offset) { idx, step in
                            Text("\(idx + 1). \(step)")
                                .font(.system(size: 10.5))
                                .foregroundStyle(.white)
                        }
                    }
                }

                coachBlock(title: "JUDGE NO-REP TRAPS", color: ember) {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(tutorial.judgeNoRepTraps, id: \.self) { trap in
                            Text("• \(trap)")
                                .font(.system(size: 10.5))
                                .foregroundStyle(amber)
                        }
                    }
                }
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 12)
        }
        .navigationTitle(tutorial.station.shortName)
    }

    private func coachBlock<Content: View>(title: String, color: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 9.5, weight: .heavy))
                .foregroundStyle(color)
            content()
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
