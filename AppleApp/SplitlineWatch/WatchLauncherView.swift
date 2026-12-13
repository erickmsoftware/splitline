import SwiftUI
import SplitlineCore

struct WatchLauncherView: View {
    @Bindable var controller: WatchSessionController

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Rectangle()
                        .fill(Color(red: 0.831, green: 1.0, blue: 0.0))
                        .frame(width: 3, height: 12)
                    Text("SPLITLINE")
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(1.6)
                    Spacer()
                    Text(controller.syncedPlan.division.shortCode)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(red: 0.831, green: 1.0, blue: 0.0))
                }

                if let summary = controller.finishedSummaryClock {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAVED & SENT TO IPHONE")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color(red: 0.18, green: 0.90, blue: 0.62))
                        Text(summary)
                            .font(.system(size: 26, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("GOAL FINISH")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Text(SplitlineFormatters.formatClock(controller.syncedPlan.goalSeconds, alwaysIncludeHours: controller.syncedPlan.goalSeconds >= 3600))
                        .font(.system(size: 30, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                }

                // Format selector pills
                HStack(spacing: 4) {
                    ForEach([RaceFormat.fullRace, .halfSim, .compromisedIntervals], id: \.self) { fmt in
                        let selected = controller.selectedFormat == fmt
                        Button {
                            controller.switchFormat(fmt)
                        } label: {
                            Text(fmt.shortLabel)
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(selected ? .black : .white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(selected ? Color(red: 0.831, green: 1.0, blue: 0.0) : Color.white.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button {
                    controller.startSession()
                } label: {
                    Text("START RACE")
                        .font(.system(size: 13, weight: .heavy))
                        .tracking(1.1)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color(red: 0.831, green: 1.0, blue: 0.0))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)

                Text(controller.lastSyncMessage)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 6)
        }
        .background(Color.black.ignoresSafeArea())
    }
}
