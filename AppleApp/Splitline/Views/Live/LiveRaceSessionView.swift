import AudioToolbox
import SwiftUI
import SplitlineCore

struct LiveRaceSessionView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let plan: RacePlan

    @State private var currentIndex: Int = 0
    @State private var accumulatedBeforeSegment: TimeInterval = 0
    @State private var currentSegmentStart: Date = Date()
    @State private var pausedAccumulatedInSegment: TimeInterval = 0
    @State private var isPaused: Bool = false
    @State private var completedSegments: [RecordedSegment] = []
    @State private var showFinishConfirm = false
    @State private var advanceTrigger: Int = 0
    @State private var audioCuesEnabled: Bool = true
    @State private var liveActivity = LiveActivityManager()

    private var currentPlanSegment: RaceSegmentPlan {
        plan.segments[min(currentIndex, max(0, plan.segments.count - 1))]
    }

    private var nextPlanSegment: RaceSegmentPlan? {
        let next = currentIndex + 1
        return next < plan.segments.count ? plan.segments[next] : nil
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.2)) { timeline in
            let segElapsed = segmentElapsed(at: timeline.date)
            let totalElapsed = accumulatedBeforeSegment + segElapsed
            let targetUpToNow = plan.segments.prefix(currentIndex + 1).reduce(0.0) { $0 + $1.targetDuration }
            let liveDelta = totalElapsed - targetUpToNow

            VStack(spacing: 16) {
                topBar(totalElapsed: totalElapsed, liveDelta: liveDelta)
                progressStrip
                Spacer()
                activeStageDisplay(segElapsed: segElapsed)
                Spacer()
                nextPreviewBar
                controlDeck(at: timeline.date)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(SplitlineTheme.pureBlack.ignoresSafeArea())
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: advanceTrigger)
        .onAppear {
            liveActivity.start(plan: plan, segmentIndex: 0, startDate: currentSegmentStart)
        }
        .onDisappear {
            liveActivity.end()
        }
        .confirmationDialog("Finish Session Early?", isPresented: $showFinishConfirm, titleVisibility: .visible) {
            Button("Save Completed Splits") { finishAndSave(at: Date()) }
            Button("Discard Session", role: .destructive) { dismiss() }
            Button("Resume", role: .cancel) {}
        }
    }

    private func segmentElapsed(at now: Date) -> TimeInterval {
        if isPaused {
            return pausedAccumulatedInSegment
        }
        return pausedAccumulatedInSegment + max(0, now.timeIntervalSince(currentSegmentStart))
    }

    private func topBar(totalElapsed: TimeInterval, liveDelta: TimeInterval) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                MicroLabel("TOTAL ELAPSED")
                Text(SplitlineFormatters.formatClock(totalElapsed, alwaysIncludeHours: totalElapsed >= 3600))
                    .font(SplitlineTheme.chronoDigits(20, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(SplitlineTheme.chalk)
            }

            Spacer()

            DeltaPill(seconds: liveDelta)

            Spacer()

            HStack(spacing: 8) {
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

    private func activeStageDisplay(segElapsed: TimeInterval) -> some View {
        let seg = currentPlanSegment
        let accent = SplitlineTheme.accent(for: seg.kind)

        return VStack(spacing: 12) {
            HStack(spacing: 8) {
                SegmentCodeBadge(kind: seg.kind)
                Text("STAGE \(currentIndex + 1) OF \(plan.segments.count)")
                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                    .foregroundStyle(SplitlineTheme.slate)
            }

            Text(seg.title.uppercased())
                .font(.system(size: 30, weight: .heavy))
                .tracking(0.8)
                .foregroundStyle(accent)
                .multilineTextAlignment(.center)

            Text(seg.specLabel)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(SplitlineTheme.chalk.opacity(0.85))

            Text(SplitlineFormatters.formatClock(segElapsed))
                .font(SplitlineTheme.heroDigits(68))
                .monospacedDigit()
                .foregroundStyle(isPaused ? SplitlineTheme.amber : SplitlineTheme.chalk)
                .padding(.vertical, 6)

            HStack(spacing: 14) {
                Text("TARGET \(SplitlineFormatters.formatClock(seg.targetDuration))")
                    .font(SplitlineTheme.chronoDigits(13, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.slate)
                if segElapsed > seg.targetDuration {
                    Text("OVER +\(Int((segElapsed - seg.targetDuration).rounded()))s")
                        .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                        .foregroundStyle(SplitlineTheme.ember)
                } else {
                    Text("REM \(SplitlineFormatters.formatClock(seg.targetDuration - segElapsed))")
                        .font(SplitlineTheme.chronoDigits(13, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.mint)
                }
            }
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

    private func controlDeck(at now: Date) -> some View {
        VStack(spacing: 10) {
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
                    Text(currentIndex + 1 < plan.segments.count ? "ADVANCE STAGE" : "FINISH & SAVE")
                        .font(.system(size: 16, weight: .heavy))
                        .tracking(1.4)
                    Image(systemName: currentIndex + 1 < plan.segments.count ? "arrow.right" : "checkmark")
                        .font(.system(size: 16, weight: .heavy))
                }
                .foregroundStyle(SplitlineTheme.obsidian)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(SplitlineTheme.volt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func togglePause(at now: Date) {
        if isPaused {
            currentSegmentStart = now
            isPaused = false
        } else {
            pausedAccumulatedInSegment += max(0, now.timeIntervalSince(currentSegmentStart))
            isPaused = true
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
            currentIndex += 1
            pausedAccumulatedInSegment = 0
            currentSegmentStart = now
            isPaused = false
            playCue(for: currentPlanSegment.kind)
            syncLiveActivity(at: now)
        } else {
            finishAndSave(at: now)
        }
    }

    private func undoLastSplit(at now: Date) {
        guard let last = completedSegments.popLast() else { return }
        currentIndex = max(0, currentIndex - 1)
        accumulatedBeforeSegment = max(0, accumulatedBeforeSegment - last.actualDuration)
        pausedAccumulatedInSegment = last.actualDuration + segmentElapsed(at: now)
        currentSegmentStart = now
        isPaused = false
        advanceTrigger += 1
        syncLiveActivity(at: now)
    }

    private func syncLiveActivity(at now: Date) {
        let targetUpToNow = plan.segments.prefix(currentIndex + 1).reduce(0.0) { $0 + $1.targetDuration }
        let totalElapsed = accumulatedBeforeSegment + segmentElapsed(at: now)
        let delta = totalElapsed - targetUpToNow
        let effectiveStart = now.addingTimeInterval(-pausedAccumulatedInSegment)
        liveActivity.update(
            plan: plan,
            segmentIndex: currentIndex,
            stageStartDate: effectiveStart,
            cumulativeDelta: delta,
            isPaused: isPaused,
            pausedElapsed: segmentElapsed(at: now)
        )
    }

    private func finishAndSave(at now: Date) {
        if completedSegments.count == currentIndex && currentIndex < plan.segments.count {
            let remainingElapsed = segmentElapsed(at: now)
            if remainingElapsed >= 2 {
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
                        actualDuration: remainingElapsed.rounded()
                    )
                )
            }
        }

        let targetSum = completedSegments.reduce(0.0) { $0 + $1.targetDuration }
        let session = RaceSession(
            title: "\(plan.name) · \(plan.format.shortLabel)",
            date: Date(),
            division: plan.division,
            format: plan.format,
            source: .iPhoneLive,
            targetDuration: max(1, targetSum),
            segments: completedSegments
        )
        appState.saveCompletedSession(session)
        if audioCuesEnabled {
            AudioServicesPlaySystemSound(1025)
        }
        liveActivity.end()
        dismiss()
    }

    private func playCue(for kind: SegmentKind) {
        guard audioCuesEnabled else { return }
        switch kind {
        case .roxzone:
            AudioServicesPlaySystemSound(1057)
        case .run, .station:
            AudioServicesPlaySystemSound(1104)
        }
    }
}
