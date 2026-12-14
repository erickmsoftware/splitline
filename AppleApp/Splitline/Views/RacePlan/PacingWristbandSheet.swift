import SwiftUI
import SplitlineCore

private struct WristbandShareItem: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct PacingWristbandSheet: View {
    @Environment(\.dismiss) private var dismiss
    let plan: RacePlan
    let useMetric: Bool

    @State private var shareItem: WristbandShareItem?

    private var cumulativeRows: [(segment: RaceSegmentPlan, cumulative: TimeInterval)] {
        var runningTotal: TimeInterval = 0
        return plan.segments.map { seg in
            runningTotal += seg.targetDuration
            return (seg, runningTotal)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    wristbandPreview
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(SplitlineTheme.hairlineStrong, lineWidth: 1)
                        )

                    HardwareVoltButton(title: "Save / Share Pacing Band PNG", systemImage: "square.and.arrow.up") {
                        renderBandImage()
                    }
                }
                .padding(16)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Race-Day Pacing Band")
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

    private var wristbandPreview: some View {
        let activeOnly = cumulativeRows.filter { !$0.segment.kind.isRoxzone }

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Rectangle().fill(SplitlineTheme.volt).frame(width: 3, height: 14)
                    Text("SPLITLINE PACING BAND")
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(1.8)
                        .foregroundStyle(SplitlineTheme.chalk)
                }
                Spacer()
                Text(plan.division.shortCode)
                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(plan.name.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SplitlineTheme.slate)
                    .lineLimit(1)
                Spacer()
                Text("GOAL \(SplitlineFormatters.formatClock(plan.goalSeconds, alwaysIncludeHours: plan.goalSeconds >= 3600))")
                    .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
            }

            HairlineDivider()

            HStack {
                Text("STAGE")
                    .frame(width: 44, alignment: .leading)
                Text("SPEC")
                Spacer()
                Text("SPLIT")
                    .frame(width: 54, alignment: .trailing)
                Text("@ CLOCK")
                    .frame(width: 68, alignment: .trailing)
            }
            .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
            .foregroundStyle(SplitlineTheme.slate)

            VStack(spacing: 5) {
                ForEach(activeOnly, id: \.segment.id) { item in
                    let seg = item.segment
                    HStack {
                        Text(seg.kind.code)
                            .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                            .foregroundStyle(SplitlineTheme.accent(for: seg.kind))
                            .frame(width: 44, alignment: .leading)

                        Text(seg.kind.isStation ? "\(seg.title) (\(seg.specLabel))" : seg.title)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(1)

                        Spacer()

                        Text(SplitlineFormatters.formatClock(seg.targetDuration))
                            .font(SplitlineTheme.chronoDigits(11, weight: .semibold))
                            .foregroundStyle(SplitlineTheme.slate)
                            .frame(width: 54, alignment: .trailing)

                        Text(SplitlineFormatters.formatClock(item.cumulative, alwaysIncludeHours: item.cumulative >= 3600))
                            .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .frame(width: 68, alignment: .trailing)
                    }
                    .padding(.vertical, 2)
                }
            }

            HairlineDivider()

            HStack {
                Text("AVG RUN \(SplitlineFormatters.formatPace(plan.averageRunPaceSecPerKm, useMetric: useMetric))")
                Spacer()
                Text("ROXZONE BUDGET \(SplitlineFormatters.formatClock(plan.totalRoxzoneTarget))")
            }
            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
            .foregroundStyle(SplitlineTheme.amber)
        }
        .padding(16)
        .background(SplitlineTheme.pureBlack)
    }

    @MainActor
    private func renderBandImage() {
        let renderer = ImageRenderer(
            content: wristbandPreview
                .frame(width: 390)
                .preferredColorScheme(.dark)
        )
        renderer.scale = 3.0
        if let image = renderer.uiImage {
            shareItem = WristbandShareItem(image: image)
        }
    }
}
