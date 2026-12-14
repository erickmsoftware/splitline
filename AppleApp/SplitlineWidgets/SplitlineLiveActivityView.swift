import ActivityKit
import SplitlineCore
import SwiftUI
import WidgetKit

struct SplitlineLiveActivity: Widget {
    private let obsidian = Color(red: 0.031, green: 0.035, blue: 0.047)
    private let volt = Color(red: 0.839, green: 1.000, blue: 0.165)
    private let ember = Color(red: 1.000, green: 0.420, blue: 0.290)
    private let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)
    private let mint = Color(red: 0.204, green: 0.827, blue: 0.600)
    private let amber = Color(red: 0.961, green: 0.718, blue: 0.192)
    private let indigo = Color(red: 0.506, green: 0.549, blue: 0.973)

    private func categoryColor(_ category: String) -> Color {
        switch category {
        case "run": cyan
        case "roxzone": amber
        case "recovery": indigo
        default: ember
        }
    }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SplitlineLiveAttributes.self) { context in
            let accent = categoryColor(context.state.stageCategory)
            let deltaColor = context.state.cumulativeDeltaSec <= 0 ? mint : ember

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(context.state.stageCode)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(accent.opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 4))

                    Text(context.state.stageTitle.uppercased())
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Spacer()

                    Text("STAGE \(context.state.stageIndex + 1)/\(context.attributes.totalStages)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                HStack(alignment: .firstTextBaseline) {
                    if context.state.isPaused {
                        Text(SplitlineFormatters.formatClock(TimeInterval(context.state.pausedElapsedSec)))
                            .font(.system(size: 32, weight: .bold, design: .monospaced))
                            .foregroundStyle(amber)
                    } else {
                        Text(context.state.stageStartDate, style: .timer)
                            .font(.system(size: 32, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("TARGET \(SplitlineFormatters.formatClock(TimeInterval(context.state.targetDurationSec)))")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.secondary)
                        Text(SplitlineFormatters.formatDelta(TimeInterval(context.state.cumulativeDeltaSec)))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(deltaColor)
                    }
                }
            }
            .padding(14)
            .activityBackgroundTint(obsidian)
            .activitySystemActionForegroundColor(volt)
        } dynamicIsland: { context in
            let accent = categoryColor(context.state.stageCategory)
            let deltaColor = context.state.cumulativeDeltaSec <= 0 ? mint : ember

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Text(context.state.stageCode)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(accent)
                        Text(context.state.stageTitle)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.isPaused {
                        Text("PAUSED")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(amber)
                    } else {
                        Text(context.state.stageStartDate, style: .timer)
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(volt)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text("\(context.state.stageSpec) · STAGE \(context.state.stageIndex + 1)/\(context.attributes.totalStages)")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(SplitlineFormatters.formatDelta(TimeInterval(context.state.cumulativeDeltaSec)))
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(deltaColor)
                    }
                }
            } compactLeading: {
                Text(context.state.stageCode)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
            } compactTrailing: {
                if context.state.isPaused {
                    Text("II")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(amber)
                } else {
                    Text(context.state.stageStartDate, style: .timer)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(volt)
                        .frame(minWidth: 50, alignment: .trailing)
                }
            } minimal: {
                Text(context.state.stageCode)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(volt)
            }
        }
    }
}
