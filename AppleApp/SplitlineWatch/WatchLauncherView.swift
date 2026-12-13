import SwiftUI
import SplitlineCore

struct WatchLauncherView: View {
    @Bindable var controller: WatchSessionController
    @State private var showCoachGuide: Bool = false

    private let volt = Color(red: 0.831, green: 1.0, blue: 0.0)
    private let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)
    private let mint = Color(red: 0.180, green: 0.898, blue: 0.616)
    private let amber = Color(red: 0.961, green: 0.718, blue: 0.0)
    private let ember = Color(red: 1.0, green: 0.341, blue: 0.133)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Rectangle()
                        .fill(volt)
                        .frame(width: 3, height: 12)
                    Text("SPLITLINE")
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(1.6)
                    Spacer()
                    Button {
                        controller.cycleDivision()
                    } label: {
                        Text(controller.syncedPlan.division.shortCode)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(volt)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    .buttonStyle(.plain)
                }

                if let summary = controller.finishedSummaryClock {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("SAVED · SENT TO IPHONE")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(mint)
                            Spacer()
                            if let delta = controller.finishedSummaryDelta {
                                Text(SplitlineFormatters.formatDelta(delta))
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(delta <= 0 ? mint : ember)
                            }
                        }
                        Text(summary)
                            .font(.system(size: 24, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                        if let rox = controller.finishedRoxzoneClock {
                            Text("ROXZONE \(rox)")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(amber)
                        }
                        if let takeaway = controller.finishedCoachTakeaway {
                            Text(takeaway)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(cyan)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("GOAL FINISH")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(controller.syncedPlan.segments.count) STG")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(cyan)
                    }

                    HStack(alignment: .center) {
                        Text(SplitlineFormatters.formatClock(controller.syncedPlan.goalSeconds, alwaysIncludeHours: controller.syncedPlan.goalSeconds >= 3600))
                            .font(.system(size: 26, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                        Spacer()
                        HStack(spacing: 4) {
                            goalStepButton("-2m") {
                                controller.adjustGoalMinutes(-2)
                            }
                            goalStepButton("+2m") {
                                controller.adjustGoalMinutes(2)
                            }
                        }
                    }
                }

                // 4-Format selector grid (2x2 for zero wrapping)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 4) {
                    ForEach([RaceFormat.fullRace, .halfSim, .compromisedIntervals, .doubles], id: \.self) { fmt in
                        let selected = controller.selectedFormat == fmt
                        Button {
                            controller.switchFormat(fmt)
                        } label: {
                            Text(fmt.shortLabel)
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(selected ? .black : .white)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(selected ? volt : Color.white.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button {
                    controller.startSession()
                } label: {
                    Text("START WORKOUT")
                        .font(.system(size: 13, weight: .heavy))
                        .tracking(1.0)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(volt)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)

                Button {
                    showCoachGuide = true
                } label: {
                    Text("COACH GUIDE")
                        .font(.system(size: 11.5, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(cyan)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(cyan.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                HStack(spacing: 5) {
                    coachToggleChip("COACH: \(controller.coachAlertsEnabled ? "ON" : "OFF")", active: controller.coachAlertsEnabled, activeColor: mint) {
                        controller.toggleCoachAlerts()
                    }
                    coachToggleChip("VOICE: \(controller.voiceCoachEnabled ? "ON" : "OFF")", active: controller.voiceCoachEnabled, activeColor: cyan) {
                        controller.toggleVoiceCoach()
                    }
                }

                Text(controller.lastSyncMessage)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 6)
        }
        .background(Color.black.ignoresSafeArea())
        .sheet(isPresented: $showCoachGuide) {
            WatchCoachGuideView(division: controller.syncedPlan.division)
        }
    }

    private func coachToggleChip(_ label: String, active: Bool, activeColor: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(active ? .black : .secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(active ? activeColor : Color.white.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }

    private func goalStepButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 5))
        }
        .buttonStyle(.plain)
    }
}
