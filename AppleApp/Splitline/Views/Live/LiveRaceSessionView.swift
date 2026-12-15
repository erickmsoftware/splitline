import AudioToolbox
import AVFoundation
import SwiftUI
import SplitlineCore
import UIKit

struct LiveRaceSessionView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let plan: RacePlan
    var autoAdvanceIntervals: Bool = false

    @State private var currentIndex: Int = 0
    @State private var accumulatedBeforeSegment: TimeInterval = 0
    @State private var currentSegmentStart: Date = Date()
    @State private var pausedAccumulatedInSegment: TimeInterval = 0
    @State private var isPaused: Bool = false
    @State private var completedSegments: [RecordedSegment] = []
    @State private var showFinishConfirm = false
    @State private var activeFormTutorial: StationTutorial?
    @State private var isFinishing = false
    @State private var advanceTrigger: Int = 0
    @State private var stageBurstTrigger: Int = 0
    @State private var audioCuesEnabled: Bool = true
    @State private var voiceCoachEnabled: Bool = false
    @State private var liveAutoAdvanceEnabled: Bool = false
    @State private var spokeHalfwayIndices: Set<Int> = []
    @State private var spokeTenSecIndices: Set<Int> = []
    @State private var lastCountdownSecond: Int = -1
    @State private var stationRepSets: Int = 0
    @State private var speechCoach = LiveSpeechCoach()
    @State private var liveActivity = LiveActivityManager()

    private var currentPlanSegment: RaceSegmentPlan {
        plan.segments[min(currentIndex, max(0, plan.segments.count - 1))]
    }

    private var nextPlanSegment: RaceSegmentPlan? {
        let next = currentIndex + 1
        return next < plan.segments.count ? plan.segments[next] : nil
    }

    private func cumulativeLiveDelta(segElapsed: TimeInterval) -> TimeInterval {
        let completedDelta = completedSegments.reduce(0.0) { $0 + $1.delta }
        let currentOverrun = max(0.0, segElapsed - currentPlanSegment.targetDuration)
        return completedDelta + currentOverrun
    }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                let isCompactHeight = geo.size.height < 700
                TimelineView(.periodic(from: .now, by: 0.2)) { timeline in
                    let segElapsed = segmentElapsed(at: timeline.date)
                    let totalElapsed = accumulatedBeforeSegment + segElapsed
                    let liveDelta = cumulativeLiveDelta(segElapsed: segElapsed)

                    VStack(spacing: isCompactHeight ? 6 : 10) {
                        topBar(totalElapsed: totalElapsed, liveDelta: liveDelta)
                        progressStrip
                        projectedFinishRow(liveDelta: liveDelta)
                        Spacer(minLength: 2)
                        activeStageDisplay(segElapsed: segElapsed, isCompactHeight: isCompactHeight)
                        if appState.guidedModeEnabled || currentPlanSegment.kind.stationValue != nil || currentPlanSegment.kind.isRecovery {
                            liveCoachCueStrip
                        }
                        Spacer(minLength: 2)
                        recentSplitStrip
                        nextPreviewBar
                        controlDeck(at: timeline.date, isCompactHeight: isCompactHeight)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, isCompactHeight ? 6 : 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(SplitlineTheme.pureBlack.ignoresSafeArea())
                    .onChange(of: timeline.date) { _, now in
                        handleTimedIntervalCues(at: now)
                    }
                }
            }

            CelebrationBurstView(trigger: stageBurstTrigger)
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: advanceTrigger)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            liveAutoAdvanceEnabled = autoAdvanceIntervals
            if autoAdvanceIntervals {
                voiceCoachEnabled = true
                speechCoach.speak("Starting \(currentPlanSegment.title). Smooth relaxed pace.")
            }
            liveActivity.start(plan: plan, segmentIndex: 0, startDate: currentSegmentStart)
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            speechCoach.stop()
            liveActivity.end()
        }
        .confirmationDialog("Finish Session Early?", isPresented: $showFinishConfirm, titleVisibility: .visible) {
            Button("Save Completed Splits") { finishAndSave(at: Date()) }
            Button("Discard Session", role: .destructive) { dismiss() }
            Button("Resume", role: .cancel) {}
        }
        .sheet(item: $activeFormTutorial) { tutorial in
            StationTutorialSheet(tutorial: tutorial, isInsideLiveSession: true)
                .environment(appState)
                .preferredColorScheme(.dark)
        }
    }

    private func segmentElapsed(at now: Date) -> TimeInterval {
        if isPaused {
            return pausedAccumulatedInSegment
        }
        return pausedAccumulatedInSegment + max(0, now.timeIntervalSince(currentSegmentStart))
    }

    private func topBar(totalElapsed: TimeInterval, liveDelta: TimeInterval) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                MicroLabel("TOTAL ELAPSED")
                Text(SplitlineFormatters.formatClock(totalElapsed, alwaysIncludeHours: totalElapsed >= 3600))
                    .font(SplitlineTheme.chronoDigits(19, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(SplitlineTheme.chalk)
                    .fixedSize(horizontal: true, vertical: false)
            }

            Spacer(minLength: 4)

            DeltaPill(seconds: liveDelta)
                .fixedSize(horizontal: true, vertical: false)

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                if autoAdvanceIntervals {
                    Button {
                        liveAutoAdvanceEnabled.toggle()
                    } label: {
                        Text(liveAutoAdvanceEnabled ? "AUTO" : "MANUAL")
                            .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                            .foregroundStyle(liveAutoAdvanceEnabled ? SplitlineTheme.mint : SplitlineTheme.slate)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 6)
                            .background(liveAutoAdvanceEnabled ? SplitlineTheme.mint.opacity(0.15) : SplitlineTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                }

                Button {
                    voiceCoachEnabled.toggle()
                    if voiceCoachEnabled {
                        speechCoach.speak("Voice coach enabled. \(currentPlanSegment.title).")
                    } else {
                        speechCoach.stop()
                    }
                } label: {
                    Image(systemName: "waveform")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(voiceCoachEnabled ? SplitlineTheme.cyan : SplitlineTheme.slate)
                        .padding(7)
                        .background(voiceCoachEnabled ? SplitlineTheme.cyan.opacity(0.16) : SplitlineTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }

                Button {
                    audioCuesEnabled.toggle()
                } label: {
                    Image(systemName: audioCuesEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(audioCuesEnabled ? SplitlineTheme.volt : SplitlineTheme.slate)
                        .padding(7)
                        .background(SplitlineTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }

                Button("END") {
                    showFinishConfirm = true
                }
                .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(SplitlineTheme.ember)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(SplitlineTheme.ember.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
        }
    }

    private var progressStrip: some View {
        HStack(spacing: 3) {
            ForEach(Array(plan.segments.enumerated()), id: \.element.id) { idx, seg in
                let accent = SplitlineTheme.accent(for: seg.kind)
                RoundedRectangle(cornerRadius: 2)
                    .fill(
                        idx < currentIndex ? accent :
                        idx == currentIndex ? SplitlineTheme.volt :
                        Color.white.opacity(0.12)
                    )
                    .frame(height: idx == currentIndex ? 7 : 4)
            }
        }
    }

    private func projectedFinishRow(liveDelta: TimeInterval) -> some View {
        let projected = max(60, plan.goalSeconds + liveDelta)
        let roxTotal = completedSegments.filter { $0.kind.isRoxzone }.reduce(0.0) { $0 + $1.actualDuration }

        return HStack {
            Text("PROJ \(SplitlineFormatters.formatClock(projected, alwaysIncludeHours: projected >= 3600))")
                .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(liveDelta <= 0 ? SplitlineTheme.mint : SplitlineTheme.ember)
            Spacer()
            Text("GOAL \(SplitlineFormatters.formatClock(plan.goalSeconds, alwaysIncludeHours: plan.goalSeconds >= 3600))")
                .font(SplitlineTheme.chronoDigits(11, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(SplitlineTheme.slate)
            if roxTotal > 0 {
                Text("· ROX \(SplitlineFormatters.formatClock(roxTotal))")
                    .font(SplitlineTheme.chronoDigits(11, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.amber)
            }
        }
    }

    private func activeStageDisplay(segElapsed: TimeInterval, isCompactHeight: Bool) -> some View {
        let seg = currentPlanSegment
        let accent = SplitlineTheme.accent(for: seg.kind)
        let ringColor = segElapsed > seg.targetDuration ? SplitlineTheme.ember : accent
        let progress = min(1.0, max(0.0, segElapsed / max(1.0, seg.targetDuration)))
        let ringSize: CGFloat = isCompactHeight ? 172 : 202
        let outerFrame: CGFloat = isCompactHeight ? 194 : 226
        let tickRadius: CGFloat = -(ringSize * 0.54)

        return VStack(spacing: isCompactHeight ? 6 : 10) {
            HStack(spacing: 8) {
                PulsingBeacon(tint: accent, size: 7)
                SegmentCodeBadge(kind: seg.kind)
                Text("STAGE \(currentIndex + 1) OF \(plan.segments.count)")
                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                    .foregroundStyle(SplitlineTheme.slate)
                if let station = seg.kind.stationValue {
                    Button {
                        activeFormTutorial = BeginnerAcademyEngine
                            .stationTutorials(for: appState.profile.division, useMetric: appState.profile.useMetricUnits)
                            .first(where: { $0.station == station })
                    } label: {
                        Label("Form", systemImage: "figure.strengthtraining.traditional")
                            .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(SplitlineTheme.cyan.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        stationRepSets += 1
                    } label: {
                        Text("SET \(stationRepSets)")
                            .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(SplitlineTheme.volt.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Text(seg.title.uppercased())
                .font(.system(size: isCompactHeight ? 23 : 27, weight: .heavy))
                .tracking(0.8)
                .foregroundStyle(accent)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .id(currentIndex)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))

            ZStack {
                ForEach(0..<60, id: \.self) { tick in
                    Rectangle()
                        .fill(Color.white.opacity(tick % 5 == 0 ? 0.24 : 0.08))
                        .frame(width: tick % 5 == 0 ? 1.5 : 1.0, height: tick % 5 == 0 ? 7 : 4)
                        .offset(y: tickRadius)
                        .rotationEffect(.degrees(Double(tick) * 6.0))
                }

                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 7)
                    .frame(width: ringSize, height: ringSize)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(ringColor, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: ringSize, height: ringSize)
                    .animation(.linear(duration: 0.2), value: progress)

                VStack(spacing: 4) {
                    Text(SplitlineFormatters.formatClock(segElapsed))
                        .font(SplitlineTheme.heroDigits(isCompactHeight ? 44 : 54))
                        .monospacedDigit()
                        .foregroundStyle(isPaused ? SplitlineTheme.amber : SplitlineTheme.chalk)
                        .minimumScaleFactor(0.78)
                        .lineLimit(1)
                    Text(seg.specLabel.uppercased())
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.slate)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .padding(.horizontal, 16)
            }
            .frame(width: outerFrame, height: outerFrame)

            HStack(spacing: 14) {
                Text("TARGET \(SplitlineFormatters.formatClock(seg.targetDuration))")
                    .font(SplitlineTheme.chronoDigits(12.5, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.slate)
                if segElapsed > seg.targetDuration {
                    Text("OVER +\(Int((segElapsed - seg.targetDuration).rounded()))s")
                        .font(SplitlineTheme.chronoDigits(12.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.ember)
                } else {
                    Text("REM \(SplitlineFormatters.formatClock(seg.targetDuration - segElapsed))")
                        .font(SplitlineTheme.chronoDigits(12.5, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.mint)
                }
            }
        }
    }

    private var liveCoachCueStrip: some View {
        let station = currentPlanSegment.kind.stationValue
        let hasSwap = appState.profile.equipmentProfile != .officialHyrox || !appState.profile.activeJointFlags.isEmpty
        let cue: String = {
            if let station, hasSwap {
                let swap = EquipmentSwapEngine.swap(
                    for: station,
                    equipment: appState.profile.equipmentProfile,
                    division: appState.profile.division,
                    useMetric: appState.profile.useMetricUnits,
                    activeJoints: appState.profile.activeJointFlags
                )
                return "\(swap.coachingCue) (\(swap.breathingCue))"
            }
            return BeginnerAcademyEngine.liveCoachCue(for: currentPlanSegment.kind)
        }()

        return HStack(alignment: .center, spacing: 10) {
            if let station {
                Button {
                    activeFormTutorial = BeginnerAcademyEngine
                        .stationTutorials(for: appState.profile.division, useMetric: appState.profile.useMetricUnits)
                        .first(where: { $0.station == station })
                } label: {
                    if hasSwap {
                        let swap = EquipmentSwapEngine.swap(
                            for: station,
                            equipment: appState.profile.equipmentProfile,
                            division: appState.profile.division,
                            useMetric: appState.profile.useMetricUnits,
                            activeJoints: appState.profile.activeJointFlags
                        )
                        VariationMiniDiagramBadge(pattern: swap.movementPattern, isJointModified: swap.isJointModified)
                            .scaleEffect(0.75)
                            .frame(width: 38, height: 36)
                    } else {
                        let guide = StationVisualGuideEngine.guide(
                            for: station,
                            division: appState.profile.division,
                            useMetric: appState.profile.useMetricUnits
                        )
                        Image(guide.assetName)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 48, height: 36)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(SplitlineTheme.cyan.opacity(0.45), lineWidth: 0.75)
                            )
                    }
                }
                .buttonStyle(.plain)
            } else {
                StatusBadge(text: "COACH", tint: SplitlineTheme.cyan, filled: true)
            }

            Text(cue)
                .font(.caption)
                .foregroundStyle(SplitlineTheme.chalk.opacity(0.92))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(SplitlineTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(SplitlineTheme.cyan.opacity(0.28), lineWidth: 0.75)
        )
    }

    @ViewBuilder
    private var recentSplitStrip: some View {
        if let last = completedSegments.last {
            let roxTotal = completedSegments.filter { $0.kind.isRoxzone }.reduce(0.0) { $0 + $1.actualDuration }
            HStack(spacing: 8) {
                Text("LAST: \(last.kind.code) \(SplitlineFormatters.formatClock(last.actualDuration))")
                    .font(SplitlineTheme.chronoDigits(11, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.chalk)
                DeltaPill(seconds: last.delta)
                Spacer()
                if roxTotal > 0 {
                    Text("TZ SUM \(SplitlineFormatters.formatClock(roxTotal))")
                        .font(SplitlineTheme.chronoDigits(11, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.amber)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }

    @ViewBuilder
    private var nextPreviewBar: some View {
        if let next = nextPlanSegment {
            ChronoPanel(padding: 12) {
                HStack {
                    MicroLabel("UP NEXT")
                    SegmentCodeBadge(kind: next.kind)
                    Text(next.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.chalk)
                    Spacer()
                    Text(SplitlineFormatters.formatClock(next.targetDuration))
                        .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
        } else {
            ChronoPanel(padding: 12) {
                HStack {
                    MicroLabel("FINAL STAGE", color: SplitlineTheme.volt)
                    Spacer()
                    Text("TAP FINISH TO LOCK RACE TIME")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                }
            }
        }
    }

    private func controlDeck(at now: Date, isCompactHeight: Bool) -> some View {
        VStack(spacing: isCompactHeight ? 7 : 10) {
            HStack(spacing: 10) {
                HardwareGhostButton(
                    title: "Undo Split",
                    systemImage: "arrow.uturn.backward",
                    tint: completedSegments.isEmpty ? SplitlineTheme.slateMuted : SplitlineTheme.chalk
                ) {
                    undoLastSplit(at: now)
                }
                .disabled(completedSegments.isEmpty)

                HardwareGhostButton(
                    title: isPaused ? "Resume" : "Pause",
                    systemImage: isPaused ? "play.fill" : "pause.fill",
                    tint: isPaused ? SplitlineTheme.mint : SplitlineTheme.amber
                ) {
                    togglePause(at: now)
                }
            }

            Button {
                advanceSegment(at: now)
            } label: {
                HStack {
                    Text(primaryAdvanceButtonTitle)
                        .font(.system(size: 15, weight: .heavy))
                        .tracking(1.1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Image(systemName: currentIndex + 1 < plan.segments.count ? "arrow.right" : "checkmark")
                        .font(.system(size: 15, weight: .heavy))
                }
                .foregroundStyle(SplitlineTheme.obsidian)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.vertical, isCompactHeight ? 14 : 17)
                .background(SplitlineTheme.volt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            if appState.guidedModeEnabled {
                Text("Tap once whenever you finish a run, transition, or station")
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)
                    .lineLimit(1)
            }
        }
    }

    private var primaryAdvanceButtonTitle: String {
        guard let next = nextPlanSegment else {
            return "FINISH & SAVE WORKOUT"
        }
        switch currentPlanSegment.kind {
        case .run:
            return next.kind.isRoxzone ? "ENTER TRANSITION" : "NEXT: \(next.title.uppercased())"
        case .roxzone:
            return "START \(next.title.uppercased())"
        case .station:
            return "NEXT: \(next.title.uppercased())"
        case .recovery:
            return "NEXT: \(next.title.uppercased())"
        }
    }

    private func togglePause(at now: Date) {
        if isPaused {
            currentSegmentStart = now
            isPaused = false
        } else {
            pausedAccumulatedInSegment += max(0, now.timeIntervalSince(currentSegmentStart))
            isPaused = true
            speechCoach.stop()
        }
        syncLiveActivity(at: now)
    }

    private func advanceSegment(at now: Date) {
        advanceTrigger += 1
        let actual = max(1, segmentElapsed(at: now))
        let seg = currentPlanSegment

        let recorded = RecordedSegment(
            id: seg.id,
            order: seg.order,
            kind: seg.kind,
            title: seg.title,
            specLabel: seg.specLabel,
            distanceMeters: seg.distanceMeters,
            targetDuration: seg.targetDuration,
            actualDuration: actual.rounded(),
            averageHeartRate: nil
        )
        completedSegments.append(recorded)
        accumulatedBeforeSegment += actual

        if currentIndex + 1 < plan.segments.count {
            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.84)) {
                currentIndex += 1
            }
            stageBurstTrigger += 1
            pausedAccumulatedInSegment = 0
            currentSegmentStart = now
            isPaused = false
            stationRepSets = 0
            lastCountdownSecond = -1
            playCue(for: currentPlanSegment.kind)
            if voiceCoachEnabled {
                let completedDelta = completedSegments.reduce(0.0) { $0 + $1.delta }
                let deltaRounded = Int(completedDelta.rounded())
                let deltaPhrase: String
                if abs(deltaRounded) < 3 {
                    deltaPhrase = "On target pace."
                } else if deltaRounded < 0 {
                    deltaPhrase = "\(abs(deltaRounded)) seconds ahead."
                } else {
                    deltaPhrase = "\(deltaRounded) seconds behind."
                }
                let nextTargetMin = Int(currentPlanSegment.targetDuration) / 60
                let nextTargetSec = Int(currentPlanSegment.targetDuration) % 60
                let targetPhrase = nextTargetMin > 0
                    ? "Target \(nextTargetMin) minutes \(nextTargetSec) seconds."
                    : "Target \(nextTargetSec) seconds."
                speechCoach.speak("\(currentPlanSegment.title). \(targetPhrase) \(deltaPhrase)")
            }
            syncLiveActivity(at: now)
        } else {
            finishAndSave(at: now)
        }
    }

    private func undoLastSplit(at now: Date) {
        guard let last = completedSegments.popLast() else { return }
        let wasPaused = isPaused
        let currentSegmentElapsed = segmentElapsed(at: now)
        currentIndex = max(0, currentIndex - 1)
        accumulatedBeforeSegment = max(0, accumulatedBeforeSegment - last.actualDuration)
        pausedAccumulatedInSegment = last.actualDuration + currentSegmentElapsed
        currentSegmentStart = now
        isPaused = wasPaused
        stationRepSets = 0
        spokeHalfwayIndices.remove(currentIndex)
        spokeTenSecIndices.remove(currentIndex)
        lastCountdownSecond = -1
        advanceTrigger += 1
        syncLiveActivity(at: now)
    }

    private func syncLiveActivity(at now: Date) {
        let segElapsed = segmentElapsed(at: now)
        let delta = cumulativeLiveDelta(segElapsed: segElapsed)
        let effectiveStart = now.addingTimeInterval(-pausedAccumulatedInSegment)
        liveActivity.update(
            plan: plan,
            segmentIndex: currentIndex,
            stageStartDate: effectiveStart,
            cumulativeDelta: delta,
            isPaused: isPaused,
            pausedElapsed: segElapsed
        )
    }

    private func finishAndSave(at now: Date) {
        guard !isFinishing else { return }
        isFinishing = true

        if completedSegments.count == currentIndex && currentIndex < plan.segments.count {
            let remainingElapsed = segmentElapsed(at: now)
            if remainingElapsed >= 2 || completedSegments.isEmpty {
                let seg = currentPlanSegment
                completedSegments.append(
                    RecordedSegment(
                        id: seg.id,
                        order: seg.order,
                        kind: seg.kind,
                        title: seg.title,
                        specLabel: seg.specLabel,
                        distanceMeters: seg.distanceMeters,
                        targetDuration: seg.targetDuration,
                        actualDuration: max(1, remainingElapsed.rounded())
                    )
                )
            }
        }

        let targetSum = completedSegments.reduce(0.0) { $0 + $1.targetDuration }
        let session = RaceSession(
            title: "\(plan.name) · \(plan.format.shortLabel(useMetric: appState.profile.useMetricUnits))",
            date: Date(),
            division: plan.division,
            format: plan.format,
            source: .iPhoneLive,
            targetDuration: max(1, targetSum),
            segments: completedSegments,
            category: plan.category
        )
        speechCoach.stop()
        liveActivity.end()
        if audioCuesEnabled {
            AudioServicesPlaySystemSound(1025)
        }
        appState.completeLiveSession(session)
    }

    private func handleTimedIntervalCues(at now: Date) {
        guard !isPaused, !isFinishing else { return }
        let seg = currentPlanSegment
        guard seg.targetDuration >= 5 else { return }
        let elapsed = segmentElapsed(at: now)
        let remaining = seg.targetDuration - elapsed

        if voiceCoachEnabled {
            if seg.targetDuration >= 45 && elapsed >= seg.targetDuration * 0.5 && !spokeHalfwayIndices.contains(currentIndex) {
                spokeHalfwayIndices.insert(currentIndex)
                speechCoach.speak("Halfway through \(seg.title). Stay relaxed.")
            } else if seg.targetDuration >= 30 && remaining <= 10.5 && remaining > 0 && !spokeTenSecIndices.contains(currentIndex) {
                spokeTenSecIndices.insert(currentIndex)
                if let next = nextPlanSegment {
                    speechCoach.speak("10 seconds left. Next up: \(next.title).")
                } else {
                    speechCoach.speak("10 seconds to finish.")
                }
            }
            if liveAutoAdvanceEnabled {
                let secLeft = Int(ceil(remaining))
                if (1...3).contains(secLeft) && secLeft != lastCountdownSecond {
                    lastCountdownSecond = secLeft
                    speechCoach.speak("\(secLeft)")
                }
            }
        }

        if liveAutoAdvanceEnabled && elapsed >= seg.targetDuration {
            lastCountdownSecond = -1
            advanceSegment(at: now)
        }
    }

    private func playCue(for kind: SegmentKind) {
        guard audioCuesEnabled else { return }
        switch kind {
        case .roxzone:
            AudioServicesPlaySystemSound(1057)
        case .run, .station:
            AudioServicesPlaySystemSound(1104)
        case .recovery:
            AudioServicesPlaySystemSound(1103)
        }
    }
}

@MainActor
private final class LiveSpeechCoach: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var configuredSession = false

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String) {
        if !configuredSession {
            configuredSession = true
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers, .mixWithOthers])
                try session.setActive(true)
            } catch {
                // Non-fatal on Simulator or restricted audio contexts
            }
        }
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = 0.51
        utterance.volume = 0.92
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        deactivateAudioSessionIfNeeded()
    }

    private func deactivateAudioSessionIfNeeded() {
        guard configuredSession else { return }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        configuredSession = false
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, !self.synthesizer.isSpeaking else { return }
            self.deactivateAudioSessionIfNeeded()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, !self.synthesizer.isSpeaking else { return }
            self.deactivateAudioSessionIfNeeded()
        }
    }
}
