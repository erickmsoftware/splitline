import Charts
import SwiftUI
import SplitlineCore
import UniformTypeIdentifiers

struct LogsView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedFilter: RaceFormat? = nil
    @State private var showingFITImporter = false

    private var filteredSessions: [RaceSession] {
        guard let selectedFilter else { return appState.sessions }
        return appState.sessions.filter { $0.format == selectedFilter }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    filterChips

                    prBoardBanner

                    if appState.sessions.count >= 2 {
                        compareBanner
                    }

                    if filteredSessions.isEmpty {
                        ChronoPanel {
                            VStack(alignment: .leading, spacing: 8) {
                                MicroLabel("NO RECORDED SESSIONS")
                                Text("Run a workout on iPhone/Watch or import a Garmin .FIT file to see how your pace holds up across runs and transitions.")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }
                    } else {
                        ChronoPanel(padding: 0) {
                            VStack(spacing: 0) {
                                ForEach(Array(filteredSessions.enumerated()), id: \.element.id) { idx, session in
                                    NavigationLink {
                                        RaceDetailView(session: session)
                                    } label: {
                                        sessionRow(session)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button("Delete Session", role: .destructive) {
                                            appState.deleteSession(id: session.id)
                                        }
                                    }

                                    if idx < filteredSessions.count - 1 {
                                        HairlineDivider()
                                            .padding(.leading, 16)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Workouts & Splits")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if appState.sessions.count >= 2 {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Compare") {
                            appState.showingComparison = true
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        if appState.canLogAdditionalSession {
                            appState.showingVoiceLog = true
                        } else {
                            appState.showingPaywall = true
                        }
                    } label: {
                        Image(systemName: "mic.fill")
                    }
                    .foregroundStyle(SplitlineTheme.cyan)

                    Button {
                        showingFITImporter = true
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .foregroundStyle(SplitlineTheme.cyan)

                    Button {
                        if appState.canLogAdditionalSession {
                            appState.showingLogRace = true
                        } else {
                            appState.showingPaywall = true
                        }
                    } label: {
                        Label("Log", systemImage: "plus")
                            .font(.caption.weight(.bold))
                    }
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
            .fileImporter(
                isPresented: $showingFITImporter,
                allowedContentTypes: [UTType(filenameExtension: "fit") ?? .data],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let first = urls.first {
                    appState.importFITFile(url: first)
                }
            }
        }
    }

    private var fastestFullRaceID: UUID? {
        appState.sessions
            .filter { $0.format == .fullRace && $0.totalDuration > 0 }
            .min { $0.totalDuration < $1.totalDuration }?
            .id
    }

    private var prBoardBanner: some View {
        let overview = StationBenchmarkEngine.evaluate(
            sessions: appState.sessions,
            activePlan: appState.activePlan,
            division: appState.profile.division,
            manualPRs: appState.manualStationPRs
        )
        return Button {
            appState.showingBenchmarks = true
        } label: {
            ChronoPanel(padding: 13) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        MicroLabel("STATION PERSONAL BESTS · \(appState.profile.division.shortCode)", color: SplitlineTheme.volt)
                        Text(overview.overallTier.rawValue)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                    if let bestRace = overview.bestFullRaceSeconds {
                        Text(SplitlineFormatters.formatClock(bestRace, alwaysIncludeHours: bestRace >= 3600))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.mint)
                    }
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
        }
        .buttonStyle(ChronoPressStyle())
    }

    private var compareBanner: some View {
        let fullRaces = appState.sessions.filter { $0.format == .fullRace }.sorted { $0.date > $1.date }
        let chronological = fullRaces.sorted { $0.date < $1.date }
        let newest = fullRaces.first ?? appState.sessions[0]
        let older = fullRaces.count >= 2 ? fullRaces[1] : appState.sessions[1]
        let delta = newest.totalDuration - older.totalDuration

        return Button {
            appState.showingComparison = true
        } label: {
            ChronoPanel(elevated: true, padding: 13) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            MicroLabel("COMPARE WORKOUTS", color: SplitlineTheme.cyan)
                            Text("\(newest.title) vs \(older.title)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .lineLimit(1)
                        }
                        Spacer()
                        DeltaPill(seconds: delta)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(SplitlineTheme.slate)
                    }

                    if chronological.count >= 2 {
                        let durations = chronological.map(\.totalDuration).filter { $0.isFinite && $0 >= 0 }
                        let rawMin = durations.min() ?? 4000
                        let rawMax = durations.max() ?? 5000
                        let maxSec = rawMax + 60
                        let span = max(120, maxSec - max(0, rawMin - 60))
                        Chart {
                            ForEach(Array(chronological.enumerated()), id: \.element.id) { idx, item in
                                let fasterVal = maxSec - item.totalDuration
                                LineMark(
                                    x: .value("Race", idx),
                                    y: .value("Faster", fasterVal)
                                )
                                .foregroundStyle(SplitlineTheme.cyan)
                                .lineStyle(StrokeStyle(lineWidth: 2))

                                PointMark(
                                    x: .value("Race", idx),
                                    y: .value("Faster", fasterVal)
                                )
                                .foregroundStyle(item.id == fastestFullRaceID ? SplitlineTheme.volt : SplitlineTheme.cyan)
                                .symbolSize(item.id == fastestFullRaceID ? 50 : 28)
                            }
                        }
                        .chartYScale(domain: 0...span)
                        .chartXAxis(.hidden)
                        .chartYAxis(.hidden)
                        .frame(height: 38)
                    }
                }
            }
        }
        .buttonStyle(ChronoPressStyle())
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chipButton(title: "ALL", isSelected: selectedFilter == nil) {
                    selectedFilter = nil
                }
                ForEach(RaceFormat.allCases) { fmt in
                    chipButton(title: fmt.shortLabel(useMetric: appState.profile.useMetricUnits), isSelected: selectedFilter == fmt) {
                        selectedFilter = fmt
                    }
                }
            }
        }
    }

    private func chipButton(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                .foregroundStyle(isSelected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(isSelected ? SplitlineTheme.volt : SplitlineTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(isSelected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: 0.75)
                )
        }
        .buttonStyle(.plain)
    }

    private func sessionRow(_ session: RaceSession) -> some View {
        let drift = PacingEngine.analyzeDrift(session: session)
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(session.source.badgeText)
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(SplitlineTheme.cyan.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 4))

                    Text(session.division.shortCode)
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.slate)

                    if session.id == fastestFullRaceID {
                        Text("PR")
                            .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                            .foregroundStyle(SplitlineTheme.obsidian)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(SplitlineTheme.volt)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }

                    if session.isDemoData {
                        Text("SAMPLE")
                            .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                            .foregroundStyle(SplitlineTheme.amber)
                    }
                }

                Text(session.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)

                HStack(spacing: 10) {
                    Text(session.date.formatted(date: .abbreviated, time: .omitted))
                    Text("·")
                    let paceFactor = appState.profile.useMetricUnits ? 1.0 : 1.60934
                    let paceUnit = appState.profile.useMetricUnits ? "km" : "mi"
                    Text("PACE DROP +\(Int((drift.averageDriftSecPerKm * paceFactor).rounded()))s/\(paceUnit)")
                        .foregroundStyle(drift.averageDriftSecPerKm > 12 ? SplitlineTheme.ember : SplitlineTheme.mint)
                }
                .font(.caption)
                .foregroundStyle(SplitlineTheme.slate)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 5) {
                Text(SplitlineFormatters.formatClock(session.totalDuration, alwaysIncludeHours: session.totalDuration >= 3600))
                    .font(SplitlineTheme.chronoDigits(18, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(SplitlineTheme.chalk)
                DeltaPill(seconds: session.totalDelta)
            }

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(SplitlineTheme.slateMuted)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}
