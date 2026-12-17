import SwiftUI
import SplitlineCore

struct WatchLauncherView: View {
    @Bindable var controller: WatchSessionController
    @State private var showCoachGuide: Bool = false

    private let volt = Color(red: 0.839, green: 1.000, blue: 0.165)
    private let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)
    private let mint = Color(red: 0.204, green: 0.827, blue: 0.600)
    private let amber = Color(red: 0.961, green: 0.718, blue: 0.192)
    private let ember = Color(red: 1.000, green: 0.420, blue: 0.290)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 4) {
                    Rectangle()
                        .fill(volt)
                        .frame(width: 3, height: 12)
                    Text("SPLITLINE")
                        .font(.system(size: 11.5, weight: .heavy))
                        .tracking(1.4)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 2)
                    Button {
                        controller.toggleUnits()
                    } label: {
                        Text(controller.useMetricUnits ? "KM" : "MI")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(cyan)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(cyan.opacity(0.16))
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        controller.cycleDivision()
                    } label: {
                        Text(controller.syncedPlan.division.shortCode)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(volt)
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if let summary = controller.finishedSummaryClock {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("SAVED · SENT TO IPHONE")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(mint)
                                .lineLimit(1)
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
                            .minimumScaleFactor(0.75)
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
                    .padding(9)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                if controller.syncedMode == "ghost" || controller.syncedMode == "workout" {
                    let isGhost = controller.syncedMode == "ghost"
                    HStack(spacing: 6) {
                        Circle()
                            .fill(isGhost ? mint : cyan)
                            .frame(width: 6, height: 6)
                        Text(isGhost ? "PACING VS BEST" : "WORKOUT · \((controller.syncedLabel ?? "SYNCED").uppercased())")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(isGhost ? mint : cyan)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background((isGhost ? mint : cyan).opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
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

                    HStack(alignment: .center, spacing: 6) {
                        Text(SplitlineFormatters.formatClock(controller.syncedPlan.goalSeconds, alwaysIncludeHours: controller.syncedPlan.goalSeconds >= 3600))
                            .font(.system(size: 24, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 2)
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
                .padding(8)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                // 4-Format squircle grid (2x2 for zero wrapping on 40–49mm displays)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 5) {
                    ForEach([RaceFormat.fullRace, .halfSim, .compromisedIntervals, .doubles], id: \.self) { fmt in
                        let selected = controller.selectedFormat == fmt
                        Button {
                            controller.switchFormat(fmt)
                        } label: {
                            Text(fmt.shortLabel(useMetric: controller.useMetricUnits))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(selected ? .black : .white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(selected ? volt : Color.white.opacity(0.11))
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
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
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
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
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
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

                HStack(spacing: 5) {
                    Circle()
                        .fill(controller.lastSyncMessage.hasPrefix("Synced") ? mint : cyan)
                        .frame(width: 6, height: 6)
                    Text(controller.lastSyncMessage)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 6)
        }
        .background(Color.black.ignoresSafeArea())
        .sheet(isPresented: $showCoachGuide) {
            WatchCoachGuideView(division: controller.syncedPlan.division, useMetric: controller.useMetricUnits)
        }
    }

    private func coachToggleChip(_ label: String, active: Bool, activeColor: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(active ? .black : .secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(active ? activeColor : Color.white.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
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
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
