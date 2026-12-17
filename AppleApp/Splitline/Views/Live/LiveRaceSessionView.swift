import AudioToolbox
import SwiftUI
import SplitlineCore
import UIKit

struct LiveRaceSessionView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    let plan: RacePlan
    var autoAdvanceIntervals: Bool = false
    var forceVoiceCoach: Bool = false

    @State private var currentIndex: Int = 0
    @State private var accumulatedBeforeSegment: TimeInterval = 0
    @State private var currentSegmentStart: Date = Date()
    @State private var pausedAccumulatedInSegment: TimeInterval = 0
    @State private var isPaused: Bool = false
    @State private var completedSegments: [RecordedSegment] = []
    @State private var showFinishConfirm = false
    @State private var activeFormTutorial: StationTutorial?
    @State private var isFinishing = false
    @State private var didFinishNormally = false
    @State private var advanceTrigger: Int = 0
    @State private var stageBurstTrigger: Int = 0
    @State private var audioCuesEnabled: Bool = true
    @State private var voiceCoachEnabled: Bool = false
    @State private var metronomeEnabled: Bool = false
    @State private var cadenceBPM: Int = 22
    @State private var liveAutoAdvanceEnabled: Bool = false
    @State private var spokeShockSettleIndices: Set<Int> = []
    @State private var spokeMidCueIndices: Set<Int> = []
    @State private var spokeHalfwayIndices: Set<Int> = []
    @State private var spokeTenSecIndices: Set<Int> = []
    @State private var lastCountdownSecond: Int = -1
    @State private var stationRepSets: Int = 0
    @State private var liveActivity = LiveActivityManager()
    @State private var isEyesUpFocusMode: Bool = false

    private var currentPlanSegment: RaceSegmentPlan {
        plan.segments[min(currentIndex, max(0, plan.segments.count - 1))]
    }

    private var nextPlanSegment: RaceSegmentPlan? {
        let next = currentIndex + 1
        return next < plan.segments.count ? plan.segments[next] : nil
    }

    private var activeRunStrategy: CompromisedRunSplitStrategy? {
        PacingEngine.compromisedRunStrategy(
            for: currentPlanSegment,
            in: plan,
            useMetricUnits: appState.profile.useMetricUnits
        )
    }

    private var activeCadenceProfile: StationCadenceProfile {
        StationCadenceProfile.recommended(for: currentPlanSegment.kind)
    }

    private func cumulativeLiveDelta(segElapsed: TimeInterval) -> TimeInterval {
        let completedDelta = completedSegments.reduce(0.0) { $0 + $1.delta }
        let currentOverrun = max(0.0, segElapsed - currentPlanSegment.targetDuration)
        return completedDelta + currentOverrun
    }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                let isCompactHeight = geo.size.height < 710
                TimelineView(.periodic(from: .now, by: 0.2)) { timeline in
                    let segElapsed = segmentElapsed(at: timeline.date)
                    let totalElapsed = accumulatedBeforeSegment + segElapsed
                    let liveDelta = cumulativeLiveDelta(segElapsed: segElapsed)

                    VStack(spacing: isCompactHeight ? 5 : 8) {
                        topBar(totalElapsed: totalElapsed, liveDelta: liveDelta)
                        if isEyesUpFocusMode {
                            eyesUpAudioStrip
                            Spacer(minLength: 4)
                            eyesUpFocusStageDisplay(segElapsed: segElapsed, liveDelta: liveDelta)
                            Spacer(minLength: 4)
                            if let next = nextPlanSegment {
                                HStack(spacing: 8) {
                                    MicroLabel("UP NEXT")
                                    Text(next.title.uppercased())
                                        .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(SplitlineFormatters.formatClock(next.targetDuration))
                                        .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.slate)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(SplitlineTheme.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            controlDeck(at: timeline.date, isCompactHeight: isCompactHeight)
                        } else {
                            progressStrip
                            eyesUpAudioStrip
                            projectedFinishRow(liveDelta: liveDelta)

                            Spacer(minLength: 2)

                            activeStageDisplay(segElapsed: segElapsed, isCompactHeight: isCompactHeight)

                            if currentPlanSegment.kind.isRun,
                               appState.compromised300mCuesEnabled,
                               let strategy = activeRunStrategy {
                                compromisedShockStrip(strategy: strategy, segElapsed: segElapsed)
                            } else if appState.guidedModeEnabled || currentPlanSegment.kind.stationValue != nil || currentPlanSegment.kind.isRecovery {
                                liveCoachCueStrip
                            }

                            Spacer(minLength: 2)

                            recentSplitStrip
                            nextPreviewBar
                            controlDeck(at: timeline.date, isCompactHeight: isCompactHeight)
                        }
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
            voiceCoachEnabled = forceVoiceCoach || autoAdvanceIntervals || appState.voiceCoachEnabledDefault
            metronomeEnabled = appState.cadenceMetronomeEnabled
            cadenceBPM = activeCadenceProfile.bpm

            if metronomeEnabled {
                appState.voiceCoach.startMetronome(bpm: cadenceBPM, accentEvery: activeCadenceProfile.accentEvery)
            }
            if voiceCoachEnabled {
                let startLine = AudioCoachScriptBuilder.stageStartPhrase(
                    segment: currentPlanSegment,
                    strategy: appState.compromised300mCuesEnabled ? activeRunStrategy : nil,
                    cumulativeDelta: 0,
                    style: appState.coachVoiceStyle,
                    languageCode: appState.appLanguage.speechLanguageCode,
                    useMetric: appState.profile.useMetricUnits
                )
                speakLine(startLine)
                prewarmUpcomingCues()
            } else {
                prewarmUpcomingCues()
            }
            liveActivity.start(plan: plan, segmentIndex: 0, startDate: currentSegmentStart)
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            if didFinishNormally {
                appState.voiceCoach.stopMetronome()
            } else {
                appState.voiceCoach.stopAll()
            }
            appState.activeLiveEquipmentOverride = nil
            appState.activeLiveJointsOverride = nil
            liveActivity.end()
        }
        .confirmationDialog(L10n.t("Finish Session Early?", locale: locale), isPresented: $showFinishConfirm, titleVisibility: .visible) {
            Button(L10n.t("Save Completed Splits", locale: locale)) { finishAndSave(at: Date()) }
            Button(L10n.t("Discard Session", locale: locale), role: .destructive) {
                appState.voiceCoach.stopAll()
                dismiss()
            }
            Button(L10n.t("Resume", locale: locale), role: .cancel) {}
        }
        .sheet(item: $activeFormTutorial) { tutorial in
            StationTutorialSheet(
                tutorial: tutorial,
                isInsideLiveSession: true,
                initialEquipment: liveEquipment,
                initialJoints: liveJoints
            )
            .environment(appState)
            .environment(\.locale, appState.effectiveLocale)
            .preferredColorScheme(.dark)
        }
    }

    private func segmentElapsed(at now: Date) -> TimeInterval {
        if isPaused {
            return pausedAccumulatedInSegment
        }
        return pausedAccumulatedInSegment + max(0, now.timeIntervalSince(currentSegmentStart))
    }

    // MARK: - Top Bar & Eyes-Up Audio Strip

    private func topBar(totalElapsed: TimeInterval, liveDelta: TimeInterval) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                MicroLabel("TOTAL ELAPSED")
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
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

            Button(L10n.t("END", locale: locale)) {
                showFinishConfirm = true
            }
            .font(SplitlineTheme.chronoDigits(12, weight: .bold))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(SplitlineTheme.ember)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(SplitlineTheme.ember.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(SplitlineTheme.ember.opacity(0.32), lineWidth: 0.75)
            )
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

    private var eyesUpAudioStrip: some View {
        let cadenceUnit = activeCadenceProfile.unitLabel
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
            Button {
                voiceCoachEnabled.toggle()
                if voiceCoachEnabled {
                    let startLine = AudioCoachScriptBuilder.stageStartPhrase(
                        segment: currentPlanSegment,
                        strategy: appState.compromised300mCuesEnabled ? activeRunStrategy : nil,
                        cumulativeDelta: cumulativeLiveDelta(segElapsed: segmentElapsed(at: Date())),
                        style: appState.coachVoiceStyle,
                        languageCode: appState.appLanguage.speechLanguageCode,
                        useMetric: appState.profile.useMetricUnits
                    )
                    speakLine(startLine)
                } else {
                    appState.voiceCoach.stopSpeaking()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: voiceCoachEnabled ? "waveform" : "waveform.slash")
                        .font(.system(size: 10.5, weight: .bold))
                    Text(voiceCoachEnabled ? appState.coachVoiceStyle.badge : L10n.t("VOICE OFF", locale: locale))
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .foregroundStyle(voiceCoachEnabled ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(voiceCoachEnabled ? SplitlineTheme.cyan : SplitlineTheme.surface)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Menu {
                ForEach(CoachVoiceStyle.allCases) { style in
                    Button {
                        appState.coachVoiceStyle = style
                        appState.persist()
                        voiceCoachEnabled = true
                        appState.previewCoachVoice(style: style)
                    } label: {
                        HStack {
                            Text(L10n.t(style.displayName, locale: locale))
                            if appState.coachVoiceStyle == style {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(SplitlineTheme.cyan)
                    .padding(6.5)
                    .background(SplitlineTheme.surface)
                    .clipShape(Circle())
            }
            .accessibilityLabel(L10n.t("Coaching Style", locale: locale))

            HStack(spacing: 3) {
                Button {
                    toggleMetronome()
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "metronome.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text(metronomeEnabled ? "\(cadenceBPM) \(cadenceUnit)" : L10n.t("CADENCE", locale: locale))
                            .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(metronomeEnabled ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(metronomeEnabled ? SplitlineTheme.volt : SplitlineTheme.surface)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                if metronomeEnabled {
                    Button {
                        stepCadence(-2)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .frame(width: 26, height: 26)
                            .background(SplitlineTheme.surfaceElevated)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Decrease cadence")

                    Button {
                        stepCadence(2)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .frame(width: 26, height: 26)
                            .background(SplitlineTheme.surfaceElevated)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Increase cadence")
                }
            }

            Spacer(minLength: 2)

            Button {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) {
                    isEyesUpFocusMode.toggle()
                }
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: isEyesUpFocusMode ? "scope" : "viewfinder")
                        .font(.system(size: 10, weight: .bold))
                    Text(isEyesUpFocusMode ? L10n.t("FULL", locale: locale) : L10n.t("FOCUS", locale: locale))
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                }
                .foregroundStyle(isEyesUpFocusMode ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                .padding(.horizontal, 7)
                .padding(.vertical, 5)
                .background(isEyesUpFocusMode ? SplitlineTheme.volt : SplitlineTheme.surface)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            if autoAdvanceIntervals {
                Button {
                    liveAutoAdvanceEnabled.toggle()
                } label: {
                    Text(liveAutoAdvanceEnabled ? "AUTO" : "MAN")
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(liveAutoAdvanceEnabled ? SplitlineTheme.mint : SplitlineTheme.slate)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .background(liveAutoAdvanceEnabled ? SplitlineTheme.mint.opacity(0.15) : SplitlineTheme.surface)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            Button {
                audioCuesEnabled.toggle()
            } label: {
                Image(systemName: audioCuesEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(audioCuesEnabled ? SplitlineTheme.volt : SplitlineTheme.slate)
                    .padding(7)
                    .background(SplitlineTheme.surface)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(audioCuesEnabled ? "Mute audio cues" : "Enable audio cues")
        }
        }
    }

    private func projectedFinishRow(liveDelta: TimeInterval) -> some View {
        let projected = max(60, plan.goalSeconds + liveDelta)
        let roxTotal = completedSegments.filter { $0.kind.isRoxzone }.reduce(0.0) { $0 + $1.actualDuration }

        return HStack(spacing: 6) {
            Text("PROJ \(SplitlineFormatters.formatClock(projected, alwaysIncludeHours: projected >= 3600))")
                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(liveDelta <= 0 ? SplitlineTheme.mint : SplitlineTheme.ember)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Text("GOAL \(SplitlineFormatters.formatClock(plan.goalSeconds, alwaysIncludeHours: plan.goalSeconds >= 3600))")
                .font(SplitlineTheme.chronoDigits(11, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(SplitlineTheme.slate)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if roxTotal > 0 {
                Text("· ROX \(SplitlineFormatters.formatClock(roxTotal))")
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.amber)
                    .lineLimit(1)
            }
        }
    }

    // MARK: - Center Stage Chrono Dial

    private func activeStageDisplay(segElapsed: TimeInterval, isCompactHeight: Bool) -> some View {
        let seg = currentPlanSegment
        let accent = SplitlineTheme.accent(for: seg.kind)
        let ringColor = segElapsed > seg.targetDuration ? SplitlineTheme.ember : accent
        let progress = min(1.0, max(0.0, segElapsed / max(1.0, seg.targetDuration)))
        let ringSize: CGFloat = isCompactHeight ? 154 : 196
        let outerFrame: CGFloat = isCompactHeight ? 174 : 218
        let tickRadius: CGFloat = -(ringSize * 0.54)

        return VStack(spacing: isCompactHeight ? 4 : 8) {
            HStack(spacing: 6) {
                PulsingBeacon(tint: accent, size: 7)
                SegmentCodeBadge(kind: seg.kind)
                Text("\(currentIndex + 1)/\(plan.segments.count)")
                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                    .foregroundStyle(SplitlineTheme.slate)
                    .lineLimit(1)
                if let station = seg.kind.stationValue {
                    Button {
                        activeFormTutorial = BeginnerAcademyEngine
                            .stationTutorials(for: appState.profile.division, useMetric: appState.profile.useMetricUnits)
                            .first(where: { $0.station == station })
                    } label: {
                        Label(L10n.t("Form", locale: locale), systemImage: "figure.strengthtraining.traditional")
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .foregroundStyle(SplitlineTheme.cyan)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(SplitlineTheme.cyan.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        stationRepSets += 1
                    } label: {
                        Text("SET \(stationRepSets)")
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            .lineLimit(1)
                            .foregroundStyle(SplitlineTheme.volt)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(SplitlineTheme.volt.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Text(seg.title.uppercased())
                .font(.system(size: isCompactHeight ? 21 : 25, weight: .heavy))
                .tracking(0.6)
                .foregroundStyle(accent)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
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
                        .font(SplitlineTheme.heroDigits(isCompactHeight ? 40 : 52))
                        .monospacedDigit()
                        .foregroundStyle(isPaused ? SplitlineTheme.amber : SplitlineTheme.chalk)
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)
                    Text(seg.specLabel.uppercased())
                        .font(SplitlineTheme.chronoDigits(10, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.slate)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                .padding(.horizontal, 14)
            }
            .frame(width: outerFrame, height: outerFrame)

            HStack(spacing: 14) {
                Text("TARGET \(SplitlineFormatters.formatClock(seg.targetDuration))")
                    .font(SplitlineTheme.chronoDigits(12, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.slate)
                if segElapsed > seg.targetDuration {
                    Text("OVER +\(Int((segElapsed - seg.targetDuration).rounded()))s")
                        .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                        .foregroundStyle(SplitlineTheme.ember)
                } else {
                    Text("REM \(SplitlineFormatters.formatClock(seg.targetDuration - segElapsed))")
                        .font(SplitlineTheme.chronoDigits(12, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.mint)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
    }

    // MARK: - First-300m Shock Absorber / Station Form Cue Strip

    private func compromisedShockStrip(strategy: CompromisedRunSplitStrategy, segElapsed: TimeInterval) -> some View {
        let inShockWindow = segElapsed < strategy.shockPhaseTargetSeconds
        let phaseTint = inShockWindow ? SplitlineTheme.amber : SplitlineTheme.mint
        let useMetric = appState.profile.useMetricUnits
        let shockProgress = min(1.0, max(0.0, segElapsed / max(1.0, strategy.shockPhaseTargetSeconds)))

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                StatusBadge(
                    text: inShockWindow ? L10n.t("300M SHOCK RESET", locale: locale) : L10n.t("CRUISE PHASE", locale: locale),
                    tint: phaseTint,
                    filled: true
                )
                Text(inShockWindow ? strategy.shockHeadline.uppercased() : L10n.t("LEGS SETTLED · LOCK RHYTHM", locale: locale))
                    .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: 4)

                Text(
                    SplitlineFormatters.formatPace(
                        inShockWindow ? strategy.shockPaceSecPerKm : strategy.cruisePaceSecPerKm,
                        useMetric: useMetric
                    )
                )
                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                .foregroundStyle(phaseTint)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            }

            if inShockWindow {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.09))
                        Capsule()
                            .fill(phaseTint)
                            .frame(width: max(6, geo.size.width * shockProgress))
                    }
                }
                .frame(height: 3.5)
            }

            Text(inShockWindow ? strategy.shockCue : strategy.settleCue)
                .font(.caption)
                .foregroundStyle(SplitlineTheme.chalk.opacity(0.92))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(SplitlineTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(phaseTint.opacity(0.40), lineWidth: 0.85)
        )
    }

    private var liveEquipment: GymEquipmentProfile {
        if let override = appState.activeLiveEquipmentOverride {
            return override
        }
        if plan.category == .habitSaver && plan.name.localizedCaseInsensitiveContains("Living Room") {
            return .bodyweightPark
        }
        return appState.profile.equipmentProfile
    }

    private var liveJoints: [JointCheckArea] {
        appState.activeLiveJointsOverride ?? appState.profile.activeJointFlags
    }

    private var liveCoachCueStrip: some View {
        let station = currentPlanSegment.kind.stationValue
        let hasSwap = liveEquipment != .officialHyrox || !liveJoints.isEmpty
        let cue: String = {
            if let station, hasSwap {
                let swap = EquipmentSwapEngine.swap(
                    for: station,
                    equipment: liveEquipment,
                    division: appState.profile.division,
                    useMetric: appState.profile.useMetricUnits,
                    activeJoints: liveJoints
                )
                return "\(swap.coachingCue) (\(swap.breathingCue))"
            }
            return BeginnerAcademyEngine.liveCoachCue(for: currentPlanSegment.kind)
        }()

        return HStack(alignment: .center, spacing: 10) {
            if let station {
                let swap = EquipmentSwapEngine.swap(
                    for: station,
                    equipment: liveEquipment,
                    division: appState.profile.division,
                    useMetric: appState.profile.useMetricUnits,
                    activeJoints: liveJoints
                )
                Button {
                    activeFormTutorial = BeginnerAcademyEngine
                        .stationTutorials(for: appState.profile.division, useMetric: appState.profile.useMetricUnits)
                        .first(where: { $0.station == station })
                } label: {
                    let accent = swap.isJointModified ? SplitlineTheme.mint : SplitlineTheme.volt
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: isPaused || reduceMotion)) { timeline in
                        let dur = ExerciseMotionLibrary.choreography(for: swap.movementPattern).cycleDuration
                        let cp = (isPaused || reduceMotion)
                            ? nil
                            : (timeline.date.timeIntervalSinceReferenceDate / dur).truncatingRemainder(dividingBy: 1.0)
                        VariationBiomechanicsCanvas(
                            pattern: swap.movementPattern,
                            propStyle: swap.propStyle,
                            phaseIndex: 1,
                            cycleProgress: cp,
                            showingMistake: false,
                            showMuscles: true,
                            tint: accent,
                            compactMode: true
                        )
                        .frame(width: 56, height: 56)
                        .background(SplitlineTheme.obsidian)
                        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                                .strokeBorder(accent.opacity(0.45), lineWidth: 0.9)
                        )
                    }
                }
                .buttonStyle(ChronoPressStyle())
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
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                DeltaPill(seconds: last.delta)
                Spacer(minLength: 4)
                if roxTotal > 0 {
                    Text("TZ SUM \(SplitlineFormatters.formatClock(roxTotal))")
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.amber)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .background(SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }

    @ViewBuilder
    private var nextPreviewBar: some View {
        if let next = nextPlanSegment {
            ChronoPanel(padding: 11) {
                HStack(spacing: 8) {
                    MicroLabel("UP NEXT")
                    SegmentCodeBadge(kind: next.kind)
                    Text(next.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                    Spacer(minLength: 4)
                    Text(SplitlineFormatters.formatClock(next.targetDuration))
                        .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
        } else {
            ChronoPanel(padding: 11) {
                HStack {
                    MicroLabel("FINAL STAGE", color: SplitlineTheme.volt)
                    Spacer()
                    Text("TAP FINISH TO LOCK RACE TIME")
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
        }
    }

    private func controlDeck(at now: Date, isCompactHeight: Bool) -> some View {
        VStack(spacing: isCompactHeight ? 6 : 9) {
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
                        .tracking(1.0)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    Image(systemName: currentIndex + 1 < plan.segments.count ? "arrow.right" : "checkmark")
                        .font(.system(size: 15, weight: .heavy))
                }
                .foregroundStyle(SplitlineTheme.obsidian)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.vertical, isEyesUpFocusMode ? 22 : (isCompactHeight ? 13 : 16))
                .background(SplitlineTheme.volt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            if appState.guidedModeEnabled {
                Text("Tap once whenever you finish a run, transition, or station")
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
    }

    private func eyesUpFocusStageDisplay(segElapsed: TimeInterval, liveDelta: TimeInterval) -> some View {
        let seg = currentPlanSegment
        let accent = SplitlineTheme.accent(for: seg.kind)
        let isOver = segElapsed > seg.targetDuration

        return VStack(spacing: 12) {
            HStack(spacing: 6) {
                SegmentCodeBadge(kind: seg.kind)
                Text("\(currentIndex + 1)/\(plan.segments.count)")
                    .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                    .foregroundStyle(SplitlineTheme.slate)
                if voiceCoachEnabled {
                    Text(appState.voiceCoach.activeEngineUsed.rawValue)
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(SplitlineTheme.cyan.opacity(0.14))
                        .clipShape(Capsule())
                }
            }

            Text(seg.title.uppercased())
                .font(.system(size: 28, weight: .heavy))
                .tracking(0.8)
                .foregroundStyle(accent)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(SplitlineFormatters.formatClock(segElapsed))
                .font(SplitlineTheme.heroDigits(68))
                .monospacedDigit()
                .foregroundStyle(isPaused ? SplitlineTheme.amber : (isOver ? SplitlineTheme.ember : SplitlineTheme.chalk))
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            HStack(spacing: 14) {
                Text("TARGET \(SplitlineFormatters.formatClock(seg.targetDuration))")
                    .font(SplitlineTheme.chronoDigits(13, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.slate)
                Text("DELTA \(SplitlineFormatters.formatDelta(liveDelta))")
                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                    .foregroundStyle(liveDelta <= 0 ? SplitlineTheme.mint : SplitlineTheme.ember)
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
        case .station, .recovery:
            return "NEXT: \(next.title.uppercased())"
        }
    }

    // MARK: - Actions & Audio Sync

    private func speakLine(_ text: String, playEarcon: Bool = true) {
        appState.voiceCoach.speak(
            text,
            languageCode: appState.appLanguage.speechLanguageCode,
            style: appState.coachVoiceStyle,
            timbre: appState.coachVoiceTimbre,
            preferredVoiceID: appState.selectedVoiceIdentifier,
            persona: appState.activeNeuralPersona,
            backendPreference: appState.neuralVoiceBackend,
            playEarcon: playEarcon
        )
    }

    private func prewarmUpcomingCues() {
        let langCode = appState.appLanguage.speechLanguageCode
        let style = appState.coachVoiceStyle
        let useMetric = appState.profile.useMetricUnits
        var cues: [String] = []

        let lookaheadEnd = min(plan.segments.count, currentIndex + 3)
        for idx in currentIndex..<lookaheadEnd {
            let seg = plan.segments[idx]
            let strategy = seg.kind.isRun && appState.compromised300mCuesEnabled
                ? PacingEngine.compromisedRunStrategy(for: seg, in: plan, useMetricUnits: useMetric)
                : nil

            cues.append(
                AudioCoachScriptBuilder.stageStartPhrase(
                    segment: seg,
                    strategy: strategy,
                    cumulativeDelta: 0,
                    style: style,
                    languageCode: langCode,
                    useMetric: useMetric
                )
            )
            if let strategy {
                cues.append(
                    AudioCoachScriptBuilder.shockSettlePhrase(
                        strategy: strategy,
                        style: style,
                        languageCode: langCode,
                        useMetric: useMetric
                    )
                )
            }
            if seg.kind.isStation {
                let adaptedSwap: StationEquipmentSwap? = seg.kind.stationValue.flatMap { station in
                    let hasOverride = liveEquipment != .officialHyrox || !liveJoints.isEmpty
                    guard hasOverride else { return nil }
                    return EquipmentSwapEngine.swap(
                        for: station,
                        equipment: liveEquipment,
                        division: appState.profile.division,
                        useMetric: useMetric,
                        activeJoints: liveJoints
                    )
                }
                if let midCue = AudioCoachScriptBuilder.midStationFormCue(
                    segment: seg,
                    fallbackCue: BeginnerAcademyEngine.liveCoachCue(for: seg.kind),
                    adaptedSwap: adaptedSwap,
                    style: style,
                    languageCode: langCode
                ) {
                    cues.append(midCue)
                }
            }
            let nextSeg = (idx + 1 < plan.segments.count) ? plan.segments[idx + 1] : nil
            cues.append(
                AudioCoachScriptBuilder.tenSecondWarningPhrase(
                    nextSegment: nextSeg,
                    style: style,
                    languageCode: langCode
                )
            )
        }

        appState.voiceCoach.prewarmCues(
            cues,
            languageCode: langCode,
            style: style,
            persona: appState.activeNeuralPersona,
            backendPreference: appState.neuralVoiceBackend
        )
    }

    private func toggleMetronome() {
        metronomeEnabled.toggle()
        if metronomeEnabled && !isPaused {
            let prof = activeCadenceProfile
            cadenceBPM = prof.bpm
            appState.voiceCoach.startMetronome(bpm: cadenceBPM, accentEvery: prof.accentEvery)
        } else {
            appState.voiceCoach.stopMetronome()
        }
    }

    private func stepCadence(_ delta: Int) {
        let prof = activeCadenceProfile
        cadenceBPM = max(prof.minBPM, min(prof.maxBPM, cadenceBPM + delta))
        if metronomeEnabled && !isPaused {
            appState.voiceCoach.updateMetronome(bpm: cadenceBPM, accentEvery: prof.accentEvery)
        }
    }

    private func togglePause(at now: Date) {
        if isPaused {
            currentSegmentStart = now
            isPaused = false
            if metronomeEnabled {
                appState.voiceCoach.startMetronome(bpm: cadenceBPM, accentEvery: activeCadenceProfile.accentEvery)
            }
        } else {
            pausedAccumulatedInSegment += max(0, now.timeIntervalSince(currentSegmentStart))
            isPaused = true
            appState.voiceCoach.stopSpeaking()
            appState.voiceCoach.stopMetronome()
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

            let nextProf = activeCadenceProfile
            cadenceBPM = nextProf.bpm
            if metronomeEnabled {
                appState.voiceCoach.updateMetronome(bpm: cadenceBPM, accentEvery: nextProf.accentEvery)
            }

            playCue(for: currentPlanSegment.kind)
            if voiceCoachEnabled {
                let completedDelta = completedSegments.reduce(0.0) { $0 + $1.delta }
                let phrase = AudioCoachScriptBuilder.stageStartPhrase(
                    segment: currentPlanSegment,
                    strategy: appState.compromised300mCuesEnabled ? activeRunStrategy : nil,
                    cumulativeDelta: completedDelta,
                    style: appState.coachVoiceStyle,
                    languageCode: appState.appLanguage.speechLanguageCode,
                    useMetric: appState.profile.useMetricUnits
                )
                speakLine(phrase)
            }
            prewarmUpcomingCues()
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
        spokeShockSettleIndices.remove(currentIndex)
        spokeMidCueIndices.remove(currentIndex)
        spokeHalfwayIndices.remove(currentIndex)
        spokeTenSecIndices.remove(currentIndex)
        lastCountdownSecond = -1
        cadenceBPM = activeCadenceProfile.bpm
        if metronomeEnabled && !isPaused {
            appState.voiceCoach.updateMetronome(bpm: cadenceBPM, accentEvery: activeCadenceProfile.accentEvery)
        }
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
        didFinishNormally = true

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
        appState.voiceCoach.stopMetronome()
        if voiceCoachEnabled {
            let line = AudioCoachScriptBuilder.finishPhrase(
                totalSeconds: session.totalDuration,
                style: appState.coachVoiceStyle,
                languageCode: appState.appLanguage.speechLanguageCode
            )
            speakLine(line)
        } else {
            appState.voiceCoach.stopAll()
        }
        liveActivity.end()
        if audioCuesEnabled {
            AudioServicesPlaySystemSound(1025)
        }
        appState.activeLiveEquipmentOverride = nil
        appState.activeLiveJointsOverride = nil
        appState.completeLiveSession(session)
    }

    private func handleTimedIntervalCues(at now: Date) {
        guard !isPaused, !isFinishing else { return }
        let seg = currentPlanSegment
        guard seg.targetDuration >= 5 else { return }
        let elapsed = segmentElapsed(at: now)
        let remaining = seg.targetDuration - elapsed
        let langCode = appState.appLanguage.speechLanguageCode

        if voiceCoachEnabled {
            // 1. First-300m Shock Absorber -> Cruise settle cue
            if seg.kind.isRun,
               appState.compromised300mCuesEnabled,
               let strategy = activeRunStrategy,
               elapsed >= strategy.shockPhaseTargetSeconds,
               remaining > 16,
               !spokeShockSettleIndices.contains(currentIndex) {
                spokeShockSettleIndices.insert(currentIndex)
                let settleLine = AudioCoachScriptBuilder.shockSettlePhrase(
                    strategy: strategy,
                    style: appState.coachVoiceStyle,
                    languageCode: langCode,
                    useMetric: appState.profile.useMetricUnits
                )
                speakLine(settleLine)
            }
            // 2. Mid-station form reminder at 40% elapsed
            else if seg.kind.isStation,
                    seg.targetDuration >= 45,
                    elapsed >= seg.targetDuration * 0.40,
                    !spokeMidCueIndices.contains(currentIndex) {
                spokeMidCueIndices.insert(currentIndex)
                let fallback = BeginnerAcademyEngine.liveCoachCue(for: seg.kind)
                let adaptedSwap: StationEquipmentSwap? = seg.kind.stationValue.flatMap { station in
                    let hasOverride = liveEquipment != .officialHyrox || !liveJoints.isEmpty
                    guard hasOverride else { return nil }
                    return EquipmentSwapEngine.swap(
                        for: station,
                        equipment: liveEquipment,
                        division: appState.profile.division,
                        useMetric: appState.profile.useMetricUnits,
                        activeJoints: liveJoints
                    )
                }
                if let cueLine = AudioCoachScriptBuilder.midStationFormCue(
                    segment: seg,
                    fallbackCue: fallback,
                    adaptedSwap: adaptedSwap,
                    style: appState.coachVoiceStyle,
                    languageCode: langCode
                ) {
                    speakLine(cueLine)
                }
            }
            // 3. Halfway telemetry cue
            else if seg.targetDuration >= 50,
                    elapsed >= seg.targetDuration * 0.55,
                    !spokeHalfwayIndices.contains(currentIndex) {
                spokeHalfwayIndices.insert(currentIndex)
                let delta = cumulativeLiveDelta(segElapsed: elapsed)
                let halfLine = AudioCoachScriptBuilder.halfwayPhrase(
                    segment: seg,
                    cumulativeDelta: delta,
                    style: appState.coachVoiceStyle,
                    languageCode: langCode
                )
                speakLine(halfLine)
            }
            // 4. 10-second transition prep
            else if seg.targetDuration >= 30,
                    remaining <= 10.5 && remaining > 0,
                    !spokeTenSecIndices.contains(currentIndex) {
                spokeTenSecIndices.insert(currentIndex)
                let warnLine = AudioCoachScriptBuilder.tenSecondWarningPhrase(
                    nextSegment: nextPlanSegment,
                    style: appState.coachVoiceStyle,
                    languageCode: langCode
                )
                speakLine(warnLine)
            }

            if liveAutoAdvanceEnabled {
                let secLeft = Int(ceil(remaining))
                if (1...3).contains(secLeft) && secLeft != lastCountdownSecond {
                    lastCountdownSecond = secLeft
                    speakLine("\(secLeft)", playEarcon: false)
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
