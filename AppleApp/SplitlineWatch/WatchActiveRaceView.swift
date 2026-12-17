import SwiftUI
import SplitlineCore

struct WatchActiveRaceView: View {
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Bindable var controller: WatchSessionController
    @State private var selectedPage: Int = 0
    @State private var showDiscardConfirm: Bool = false
    @State private var showFinishConfirm: Bool = false
    @State private var showStationGuide: Bool = false

    private let volt = Color(red: 0.839, green: 1.000, blue: 0.165)
    private let ember = Color(red: 1.000, green: 0.420, blue: 0.290)
    private let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)
    private let mint = Color(red: 0.204, green: 0.827, blue: 0.600)
    private let amber = Color(red: 0.961, green: 0.718, blue: 0.192)
    private let indigo = Color(red: 0.506, green: 0.549, blue: 0.973)

    private func color(for kind: SegmentKind) -> Color {
        switch kind {
        case .run: cyan
        case .roxzone: amber
        case .station: ember
        case .recovery: indigo
        }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
            let segElapsed = controller.segmentElapsed(at: timeline.date)
            let totalElapsed = controller.accumulatedBeforeSegment + segElapsed
            let completedDelta = controller.completedSegments.reduce(0.0) { $0 + $1.delta }
            let delta = completedDelta + max(0.0, segElapsed - controller.currentSegment.targetDuration)

            TabView(selection: $selectedPage) {
                primarySplitHUD(segElapsed: segElapsed, totalElapsed: totalElapsed, delta: delta)
                    .tag(0)

                paceAndZoneHUD(delta: delta)
                    .tag(1)

                coachAndSplitsHUD(at: timeline.date, segElapsed: segElapsed, delta: delta)
                    .tag(2)

                controlsHUD
                    .tag(3)
            }
            .tabViewStyle(.page)
            .containerBackground(Color.black, for: .tabView)
            .onChange(of: Int(timeline.date.timeIntervalSinceReferenceDate)) { _, _ in
                controller.evaluateLiveCoaching(at: timeline.date)
            }
        }
        .sheet(isPresented: $showStationGuide) {
            WatchCoachGuideView(
                division: controller.syncedPlan.division,
                useMetric: controller.useMetricUnits,
                initialStation: controller.relevantStation
            )
        }
        .confirmationDialog("Discard Race?", isPresented: $showDiscardConfirm, titleVisibility: .visible) {
            Button("Discard Session", role: .destructive) {
                controller.discardSession()
            }
            Button("Keep Going", role: .cancel) {}
        }
        .confirmationDialog("Finish & Save Workout?", isPresented: $showFinishConfirm, titleVisibility: .visible) {
            Button("Save Completed Splits") {
                controller.finishAndSaveSession()
            }
            Button("Keep Going", role: .cancel) {}
        }
    }

    private func primarySplitHUD(segElapsed: TimeInterval, totalElapsed: TimeInterval, delta: TimeInterval) -> some View {
        let seg = controller.currentSegment
        let accent = color(for: seg.kind)
        let stageFraction = min(1.0, max(0.0, segElapsed / max(1.0, seg.targetDuration)))

        return VStack(spacing: 4) {
            HStack {
                Text(controller.isPaused ? "PAUSED · \(seg.kind.code)" : "\(seg.kind.code) · \(controller.currentIndex + 1)/\(controller.syncedPlan.segments.count)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(controller.isPaused ? amber : accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer()
                Text(controller.syncedMode == "ghost" ? "PR \(SplitlineFormatters.formatDelta(delta))" : SplitlineFormatters.formatDelta(delta))
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(delta <= 0 ? mint : ember)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            // Stage target bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous).fill(Color.white.opacity(0.14))
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(segElapsed > seg.targetDuration ? ember : accent)
                        .frame(width: max(3, geo.size.width * stageFraction))
                }
            }
            .frame(height: 3)

            Text(seg.title.uppercased())
                .font(.system(size: 13.5, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text(SplitlineFormatters.formatClock(segElapsed))
                .font(.system(size: 35, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .foregroundStyle(isLuminanceReduced ? .white.opacity(0.85) : (controller.isPaused ? amber : .white))

            if !isLuminanceReduced, let alert = controller.activeCoachAlert {
                VStack(alignment: .leading, spacing: 2) {
                    Text(alert.title)
                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(toneColor(alert.tone))
                        .lineLimit(1)
                    Text(alert.detail)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(toneColor(alert.tone).opacity(0.16))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(toneColor(alert.tone).opacity(0.55), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                HStack {
                    Text("TOT \(SplitlineFormatters.formatClock(totalElapsed))")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    if controller.liveHeartRate > 0 {
                        Text("\(controller.liveHeartRate) BPM")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(isLuminanceReduced ? .white.opacity(0.75) : ember)
                    }
                }
            }

            Spacer(minLength: 2)

            if !isLuminanceReduced {
                Button {
                    controller.advanceStage()
                } label: {
                    Text(primaryButtonTitle)
                        .font(.system(size: 12.5, weight: .heavy))
                        .tracking(0.8)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(volt)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 6)
    }

    private var primaryButtonTitle: String {
        guard let next = controller.nextSegment else {
            return "FINISH ✓"
        }
        switch controller.currentSegment.kind {
        case .run:
            return next.kind.isRoxzone ? "ROXZONE →" : "NEXT: \(next.kind.code)"
        case .roxzone:
            return "START \(next.title.uppercased())"
        case .station, .recovery:
            return "NEXT: \(next.kind.code)"
        }
    }

    private func paceAndZoneHUD(delta: TimeInterval) -> some View {
        let seg = controller.currentSegment
        let hr = controller.liveHeartRate
        let zone = hrZone(for: hr)
        let projected = max(60, controller.syncedPlan.goalSeconds + delta)

        return VStack(alignment: .leading, spacing: 6) {
            Text(controller.syncedMode == "ghost" ? "PROJECTED VS PR" : "PROJECTED FINISH")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(volt)

            Text(SplitlineFormatters.formatClock(projected, alwaysIncludeHours: projected >= 3600))
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(delta <= 0 ? mint : ember)

            HStack {
                Text("TGT \(SplitlineFormatters.formatClock(seg.targetDuration))")
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(cyan)
                Spacer()
                if let penalty = seg.compromisedPenaltySecPerKm, penalty > 0 {
                    let scaledPenalty = controller.useMetricUnits ? penalty : (penalty * 1.60934)
                    let unitSuffix = controller.useMetricUnits ? "s/km" : "s/mi"
                    Text("+\(Int(scaledPenalty.rounded()))\(unitSuffix)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ember)
                }
            }

            // 5-Zone HR Bar
            HStack(spacing: 3) {
                ForEach(1...5, id: \.self) { z in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(z <= zone ? zoneColor(z) : Color.white.opacity(0.15))
                        .frame(height: 8)
                }
            }

            Text(hr > 0 ? "ZONE \(zone) · \(hr) BPM" : "HR SENSOR READY")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(zoneColor(zone))

            if let next = controller.nextSegment {
                Text("NEXT: \(next.title) (\(SplitlineFormatters.formatClock(next.targetDuration)))")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 6)
    }

    private func coachAndSplitsHUD(at now: Date, segElapsed: TimeInterval, delta: TimeInterval) -> some View {
        let directive = controller.currentCoachingDirective(at: now, cumulativeDelta: delta)
        let toneTint = toneColor(directive.tone)
        let recent = Array(controller.completedSegments.suffix(3).reversed())
        let roxSum = controller.completedSegments.filter { $0.kind.isRoxzone }.reduce(0.0) { $0 + $1.actualDuration }

        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(directive.badge)
                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(toneTint)
                    Spacer()
                    Button {
                        showStationGuide = true
                    } label: {
                        Text("GUIDE →")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(cyan)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    .buttonStyle(.plain)
                }

                Text(directive.headline)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 3) {
                    Text("FORM CUE")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(cyan)
                    Text(directive.formCue)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 2) {
                    Text("NO-REP / RULE")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(amber)
                    Text(directive.noRepGuard)
                        .font(.system(size: 10))
                        .foregroundStyle(amber)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(amber.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 8))

                HStack {
                    Text("RECENT SPLITS")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(volt)
                    Spacer()
                    if roxSum > 0 {
                        Text("ROX \(SplitlineFormatters.formatClock(roxSum))")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(amber)
                    }
                }

                if recent.isEmpty {
                    Text("Complete a stage to see split ledger.")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(recent) { sp in
                        HStack {
                            Text(sp.kind.code)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(color(for: sp.kind))
                            Spacer()
                            Text(SplitlineFormatters.formatClock(sp.actualDuration))
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            Text(SplitlineFormatters.formatDelta(sp.delta))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(sp.delta <= 0 ? mint : ember)
                        }
                    }
                }
            }
            .padding(.horizontal, 6)
        }
    }

    private var controlsHUD: some View {
        ScrollView {
            VStack(spacing: 6) {
                Button {
                    controller.togglePause()
                } label: {
                    Text(controller.isPaused ? "RESUME" : "PAUSE")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(controller.isPaused ? mint : amber)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    controller.undoLastSplit()
                    selectedPage = 0
                } label: {
                    Text("UNDO LAST SPLIT")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(controller.completedSegments.isEmpty)

                Button {
                    showFinishConfirm = true
                } label: {
                    Text("END & SAVE")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(mint)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)

                HStack(spacing: 4) {
                    Button {
                        controller.toggleCoachAlerts()
                    } label: {
                        Text("COACH: \(controller.coachAlertsEnabled ? "ON" : "OFF")")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(controller.coachAlertsEnabled ? .black : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(controller.coachAlertsEnabled ? cyan : Color.white.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        controller.toggleVoiceCoach()
                    } label: {
                        Text("VOICE: \(controller.voiceCoachEnabled ? "ON" : "OFF")")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(controller.voiceCoachEnabled ? .black : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(controller.voiceCoachEnabled ? volt : Color.white.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    controller.toggleUnits()
                } label: {
                    Text("UNITS: \(controller.useMetricUnits ? "METRIC (KM)" : "IMPERIAL (MI)")")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    showDiscardConfirm = true
                } label: {
                    Text("DISCARD")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ember)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(ember.opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 8)
        }
    }

    private func hrZone(for bpm: Int) -> Int {
        let z5 = controller.redlineThresholdBPM
        return switch bpm {
        case ..<(z5 - 55): 1
        case (z5 - 55)..<(z5 - 35): 2
        case (z5 - 35)..<(z5 - 15): 3
        case (z5 - 15)..<z5: 4
        default: 5
        }
    }

    private func toneColor(_ tone: WatchCoachTone) -> Color {
        switch tone {
        case .optimal: mint
        case .caution: amber
        case .alert: ember
        case .info: cyan
        }
    }

    private func zoneColor(_ z: Int) -> Color {
        switch z {
        case 1: .gray
        case 2: cyan
        case 3: mint
        case 4: amber
        default: ember
        }
    }
}
