import SwiftUI
import SplitlineCore

private struct SplitCardShareItem: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct ShareSplitCardView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    let session: RaceSession
    let drift: CompromisedDriftSummary

    @State private var shareItem: SplitCardShareItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    cardPreview
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(SplitlineTheme.hairlineStrong, lineWidth: 1)
                        )

                    HardwareVoltButton(title: "Export Split Card PNG", systemImage: "square.and.arrow.up") {
                        renderCardImage()
                    }
                }
                .padding(16)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Share Split Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
            .sheet(item: $shareItem) { item in
                ActivityShareSheet(items: [item.image])
            }
        }
    }

    private var cardPreview: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Rectangle().fill(SplitlineTheme.volt).frame(width: 3, height: 14)
                    Text("SPLITLINE")
                        .font(.system(size: 13, weight: .heavy))
                        .tracking(2)
                        .foregroundStyle(SplitlineTheme.chalk)
                }
                Spacer()
                Text(session.division.shortCode)
                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(session.title.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SplitlineTheme.slate)
                Text(SplitlineFormatters.formatClock(session.totalDuration, alwaysIncludeHours: session.totalDuration >= 3600))
                    .font(SplitlineTheme.heroDigits(46))
                    .monospacedDigit()
                    .foregroundStyle(SplitlineTheme.chalk)
            }

            let runCount = session.segments.filter { $0.kind.isRun }.count
            HStack(spacing: 12) {
                cardStat(title: "\(runCount)× RUNS", value: SplitlineFormatters.formatClock(session.totalRunDuration), color: SplitlineTheme.cyan)
                cardStat(title: "STATIONS", value: SplitlineFormatters.formatClock(session.totalStationDuration), color: SplitlineTheme.ember)
                cardStat(title: "ROXZONE", value: SplitlineFormatters.formatClock(session.totalRoxzoneDuration), color: SplitlineTheme.amber)
            }

            HairlineDivider()

            // Compact 8-station / 8-run grid
            let runsAndStations = session.segments.filter { !$0.kind.isRoxzone }.prefix(16)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach(Array(runsAndStations)) { seg in
                    HStack {
                        Text(seg.kind.code)
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            .foregroundStyle(SplitlineTheme.accent(for: seg.kind))
                            .frame(width: 26, alignment: .leading)
                        Text(seg.title)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(SplitlineTheme.slate)
                            .lineLimit(1)
                        Spacer()
                        Text(SplitlineFormatters.formatClock(seg.actualDuration))
                            .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                }
            }

            HairlineDivider()

            let paceFactor = appState.profile.useMetricUnits ? 1.0 : 1.60934
            let paceUnit = appState.profile.useMetricUnits ? "km" : "mi"
            HStack {
                Text("COMPROMISED DRIFT +\(Int((drift.averageDriftSecPerKm * paceFactor).rounded()))s/\(paceUnit)")
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .foregroundStyle(SplitlineTheme.ember)
                Spacer()
                Text(session.source.badgeText)
                    .font(SplitlineTheme.chronoDigits(10, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.slate)
            }
        }
        .padding(18)
        .background(SplitlineTheme.pureBlack)
    }

    private func cardStat(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                .foregroundStyle(color)
            Text(value)
                .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                .foregroundStyle(SplitlineTheme.chalk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @MainActor
    private func renderCardImage() {
        let renderer = ImageRenderer(
            content: cardPreview
                .frame(width: 390)
                .preferredColorScheme(.dark)
        )
        renderer.scale = 3.0
        if let image = renderer.uiImage {
            shareItem = SplitCardShareItem(image: image)
        }
    }
}
