import SplitlineCore
import SwiftUI

// MARK: - Interactive 60fps Studio Dummy Form Card (All 16 Movement Archetypes)

struct VariationFormVisualCard: View {
    let swap: StationEquipmentSwap
    var showCompactHeader: Bool = false
    var onSpeakCue: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var manualPhaseIndex: Int = 0
    @State private var showingMistake: Bool = false
    @State private var isAutoPlaying: Bool = true
    @State private var isSlowMotion: Bool = false
    @State private var showMuscles: Bool = true
    @State private var playbackAnchor: Date = Date()

    private var activeTint: Color {
        if showingMistake { return SplitlineTheme.ember }
        return swap.isJointModified ? SplitlineTheme.mint : SplitlineTheme.volt
    }

    private var shouldAnimate: Bool {
        isAutoPlaying && !reduceMotion
    }

    private var choreography: ExerciseChoreography {
        ExerciseMotionLibrary.choreography(for: swap.movementPattern)
    }

    var body: some View {
        ChronoPanel(elevated: true, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                headerRow

                modeToggleBar

                TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !shouldAnimate)) { timeline in
                    let speed = isSlowMotion ? 0.5 : 1.0
                    let elapsed = timeline.date.timeIntervalSince(playbackAnchor) * speed
                    let cycleProgress = shouldAnimate
                        ? (elapsed / choreography.cycleDuration).truncatingRemainder(dividingBy: 1.0)
                        : nil
                    let livePhaseIdx: Int = {
                        guard let cp = cycleProgress else { return manualPhaseIndex }
                        return choreography.activePhaseIndex(at: cp, phaseCount: swap.phases.count)
                    }()
                    let livePose = cycleProgress.map { choreography.pose(at: $0, showingMistake: showingMistake) }
                        ?? choreography.staticPose(phaseIndex: manualPhaseIndex, showingMistake: showingMistake)

                    VStack(alignment: .leading, spacing: 12) {
                        ZStack(alignment: .topLeading) {
                            VariationBiomechanicsCanvas(
                                pattern: swap.movementPattern,
                                propStyle: swap.propStyle,
                                phaseIndex: manualPhaseIndex,
                                cycleProgress: cycleProgress,
                                showingMistake: showingMistake,
                                showMuscles: showMuscles,
                                tint: activeTint
                            )
                            .frame(height: 248)
                            .background(
                                LinearGradient(
                                    colors: [SplitlineTheme.obsidian, SplitlineTheme.surfaceInset],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous)
                                    .strokeBorder(activeTint.opacity(0.42), lineWidth: 1)
                            )

                            stageControlsOverlay(
                                telemetry: choreography.telemetrySummary(for: livePose, showingMistake: showingMistake, locale: locale),
                                progress: cycleProgress ?? (Double(manualPhaseIndex) / Double(max(1, swap.phases.count)))
                            )
                        }

                        if showingMistake {
                            mistakeDiagnosticBox
                        } else {
                            phaseScrubberAndCue(activeIndex: livePhaseIdx)
                        }
                    }
                }

                HairlineDivider()

                footerSpecsRow
            }
        }
        .onChange(of: swap.id) { _, _ in
            manualPhaseIndex = 0
            showingMistake = false
            isAutoPlaying = true
            playbackAnchor = Date()
        }
        .sensoryFeedback(.selection, trigger: manualPhaseIndex)
        .sensoryFeedback(.selection, trigger: showingMistake)
    }

    private func stageControlsOverlay(telemetry: String, progress: Double) -> some View {
        let breath = choreography.breathingCue(at: progress, locale: locale)

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(activeTint)
                        .frame(width: 5, height: 5)
                    Text(telemetry)
                        .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(SplitlineTheme.obsidian.opacity(0.86))
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(activeTint.opacity(0.32), lineWidth: 0.75)
                )
                .lineLimit(1)
                .minimumScaleFactor(0.72)

                Spacer(minLength: 4)

                Button {
                    showMuscles.toggle()
                } label: {
                    Text(L10n.t("MUSCLES", locale: locale))
                        .font(SplitlineTheme.chronoDigits(8.5, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .foregroundStyle(showMuscles ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(showMuscles ? SplitlineTheme.cyan : SplitlineTheme.obsidian.opacity(0.84))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    isSlowMotion.toggle()
                    playbackAnchor = Date()
                } label: {
                    Text(isSlowMotion ? "0.5×" : "1×")
                        .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                        .foregroundStyle(isSlowMotion ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(isSlowMotion ? SplitlineTheme.amber : SplitlineTheme.obsidian.opacity(0.84))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    isAutoPlaying.toggle()
                    if isAutoPlaying {
                        playbackAnchor = Date()
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: isAutoPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 8.5, weight: .bold))
                        Text(L10n.t(isAutoPlaying ? "LIVE" : "PLAY", locale: locale))
                            .font(SplitlineTheme.chronoDigits(8.5, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .foregroundStyle(isAutoPlaying ? SplitlineTheme.obsidian : SplitlineTheme.volt)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(isAutoPlaying ? activeTint : SplitlineTheme.obsidian.opacity(0.86))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(activeTint.opacity(0.45), lineWidth: 0.75)
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(L10n.t(showingMistake ? choreography.faultLabel : choreography.goodFormLabel, locale: locale))
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(activeTint)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.5)
                        .background(SplitlineTheme.obsidian.opacity(0.84))
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if !showingMistake {
                        HStack(spacing: 4) {
                            Image(systemName: "wind")
                                .font(.system(size: 8.5, weight: .bold))
                            Text(breath.text)
                                .font(SplitlineTheme.chronoDigits(8, weight: .bold))
                        }
                        .foregroundStyle(breath.isExhale ? SplitlineTheme.volt : SplitlineTheme.cyan)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.5)
                        .background(SplitlineTheme.obsidian.opacity(0.84))
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder((breath.isExhale ? SplitlineTheme.volt : SplitlineTheme.cyan).opacity(0.35), lineWidth: 0.6)
                        )
                        .lineLimit(1)
                    }
                }

                // Continuous studio cycle progress bar
                GeometryReader { geo in
                    let p = min(1.0, max(0.02, progress))
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.10))
                        Capsule()
                            .fill(activeTint)
                            .frame(width: max(6, geo.size.width * p))
                    }
                }
                .frame(height: 2.5)
            }
        }
        .padding(8)
    }

    private var headerRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                StatusBadge(
                    text: swap.movementPattern.shortTag,
                    tint: swap.isJointModified ? SplitlineTheme.mint : SplitlineTheme.cyan
                )
                if swap.isJointModified {
                    StatusBadge(text: "JOINT-SAFE", tint: SplitlineTheme.mint, filled: true)
                }
                Spacer()
                if let onSpeakCue {
                    Button {
                        onSpeakCue()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 9.5, weight: .bold))
                            Text(L10n.t("Hear Cue", locale: locale))
                                .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(SplitlineTheme.cyan)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(SplitlineTheme.cyan.opacity(0.14))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                StatusBadge(
                    text: showingMistake ? "FAULT CHECK" : "STUDIO DUMMY",
                    tint: activeTint,
                    filled: true
                )
            }

            if !showCompactHeader {
                HStack(alignment: .firstTextBaseline) {
                    Text(swap.substituteTitle)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Text(swap.substituteSpec)
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
    }

    private var modeToggleBar: some View {
        HStack(spacing: 6) {
            modeButton(
                title: L10n.t("GOOD FORM", locale: locale),
                icon: "checkmark.circle.fill",
                isActive: !showingMistake,
                tint: swap.isJointModified ? SplitlineTheme.mint : SplitlineTheme.volt
            ) {
                withAnimation(.snappy(duration: 0.2)) {
                    showingMistake = false
                    playbackAnchor = Date()
                }
            }

            modeButton(
                title: L10n.t("COMMON FAULT", locale: locale),
                icon: "exclamationmark.triangle.fill",
                isActive: showingMistake,
                tint: SplitlineTheme.ember
            ) {
                withAnimation(.snappy(duration: 0.2)) {
                    showingMistake = true
                    playbackAnchor = Date()
                }
            }
        }
    }

    private func modeButton(
        title: String,
        icon: String,
        isActive: Bool,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption2.weight(.bold))
                Text(title)
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isActive ? SplitlineTheme.obsidian : SplitlineTheme.slate)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(isActive ? tint : SplitlineTheme.surfaceInset)
            .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                    .strokeBorder(isActive ? tint : SplitlineTheme.hairline, lineWidth: 0.75)
            )
        }
        .buttonStyle(ChronoPressStyle())
    }

    private func phaseScrubberAndCue(activeIndex: Int) -> some View {
        let clamped = swap.phases.isEmpty ? 0 : max(0, min(swap.phases.count - 1, activeIndex))
        let activePhase: MovementPhaseGuide? = swap.phases.isEmpty ? nil : swap.phases[clamped]

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ForEach(Array(swap.phases.enumerated()), id: \.element.id) { idx, phase in
                    let isSelected = idx == clamped
                    Button {
                        isAutoPlaying = false
                        withAnimation(.snappy(duration: 0.2)) {
                            manualPhaseIndex = idx
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(phase.code)
                                .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            Text(phase.headline)
                                .font(.caption2.weight(.bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .foregroundStyle(isSelected ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 7)
                        .background(isSelected ? activeTint : SplitlineTheme.surfaceInset)
                        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                                .strokeBorder(isSelected ? activeTint : SplitlineTheme.hairline, lineWidth: 0.6)
                        )
                    }
                    .buttonStyle(ChronoPressStyle())
                }
            }

            if let activePhase {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(activePhase.alignmentTag)
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            .foregroundStyle(activeTint)
                        Spacer()
                        Button {
                            isAutoPlaying = false
                            withAnimation(.snappy(duration: 0.2)) {
                                manualPhaseIndex = (clamped + 1) % max(1, swap.phases.count)
                            }
                        } label: {
                            Label(L10n.t("Step Pose", locale: locale), systemImage: "forward.frame.fill")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }
                        .buttonStyle(.plain)
                    }

                    Text(activePhase.cue)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.chalk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .background(SplitlineTheme.surfaceInset)
                .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
            }
        }
    }

    private var mistakeDiagnosticBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SplitlineTheme.ember)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 2) {
                    MicroLabel("AVOID THIS FAULT", color: SplitlineTheme.ember)
                    Text(swap.commonMistake)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.chalk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "arrow.up.right.circle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SplitlineTheme.mint)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 2) {
                    MicroLabel("INSTANT FIX", color: SplitlineTheme.mint)
                    Text(swap.fixCue)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.mint)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(10)
        .background(SplitlineTheme.surfaceInset)
        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                .strokeBorder(SplitlineTheme.ember.opacity(0.35), lineWidth: 0.75)
        )
    }

    private var footerSpecsRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                MetricWell(label: "Tempo", value: swap.tempoLabel, accent: SplitlineTheme.volt)
                MetricWell(label: "Breathing", value: swap.breathingShortLabel, accent: SplitlineTheme.cyan)
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .top, spacing: 6) {
                    Text(L10n.t("Setup", locale: locale).uppercased())
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.mint)
                        .frame(width: 56, alignment: .leading)
                    Text(swap.setupChecklist)
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.chalk.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(alignment: .top, spacing: 6) {
                    Text(L10n.t("Breath", locale: locale).uppercased())
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                        .frame(width: 56, alignment: .leading)
                    Text(swap.breathingCue)
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(alignment: .top, spacing: 6) {
                    Text(L10n.t("Scaling", locale: locale).uppercased())
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.amber)
                        .frame(width: 56, alignment: .leading)
                    Text(swap.scalingTip)
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SplitlineTheme.surfaceInset)
            .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))

            HStack(alignment: .center, spacing: 12) {
                // Compact Front & Back Anatomical Muscle Silhouettes
                HStack(spacing: 4) {
                    FrontBodyMapDummyView(
                        highlightMode: .targetMuscles(
                            primary: choreography.primaryMuscles,
                            secondary: choreography.secondaryMuscles,
                            accent: activeTint
                        ),
                        selectedZone: .constant(.quads),
                        isPosterior: .constant(false),
                        showLabels: false,
                        compact: true
                    )
                    .frame(width: 34, height: 54)

                    FrontBodyMapDummyView(
                        highlightMode: .targetMuscles(
                            primary: choreography.primaryMuscles,
                            secondary: choreography.secondaryMuscles,
                            accent: activeTint
                        ),
                        selectedZone: .constant(.glutes),
                        isPosterior: .constant(true),
                        showLabels: false,
                        compact: true
                    )
                    .frame(width: 34, height: 54)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(SplitlineTheme.surfaceInset)
                .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                        .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
                )

                VStack(alignment: .leading, spacing: 5) {
                    MicroLabel("TARGET MUSCLES")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(swap.focusMuscles, id: \.self) { muscle in
                                StatusBadge(text: muscle, tint: SplitlineTheme.cyan)
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Compact Anatomical Dummy Thumbnail for Swap Rows & Coaching Lists

struct VariationMiniDiagramBadge: View {
    let pattern: MovementVisualArchetype
    var propStyle: VariationPropStyle? = nil
    var isJointModified: Bool = false

    private var accent: Color {
        isJointModified ? SplitlineTheme.mint : SplitlineTheme.cyan
    }

    var body: some View {
        VariationBiomechanicsCanvas(
            pattern: pattern,
            propStyle: propStyle,
            phaseIndex: 1,
            cycleProgress: nil,
            showingMistake: false,
            showMuscles: false,
            tint: accent,
            compactMode: true
        )
        .frame(width: 48, height: 48)
        .background(SplitlineTheme.obsidian)
        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                .strokeBorder(accent.opacity(0.35), lineWidth: 0.75)
        )
    }
}

// MARK: - Anatomical Studio Dummy Canvas (60fps Continuous or Static Pose)

struct VariationBiomechanicsCanvas: View {
    let pattern: MovementVisualArchetype
    var propStyle: VariationPropStyle? = nil
    let phaseIndex: Int
    var cycleProgress: Double? = nil
    let showingMistake: Bool
    var showMuscles: Bool = true
    let tint: Color
    var compactMode: Bool = false

    var body: some View {
        Canvas { ctx, size in
            let floorY = compactMode ? size.height - 5 : size.height - 38
            let choreo = ExerciseMotionLibrary.choreography(for: pattern)
            let progress = cycleProgress ?? (Double(phaseIndex) / Double(max(1, choreo.keyframes.count)))
            let pose = cycleProgress != nil
                ? choreo.pose(at: progress, showingMistake: showingMistake)
                : choreo.staticPose(phaseIndex: phaseIndex, showingMistake: showingMistake)
            let resolvedProp = propStyle ?? EquipmentSwapEngine.defaultPropStyle(for: pattern, equipment: .officialHyrox)
            let pulse = showingMistake ? 0.85 : choreo.concentricActivation(at: progress)

            let renderer = SideProfileDummyRenderer(
                size: size,
                floorY: floorY,
                stageHeightMeters: choreo.stageHeightMeters,
                stageWidthMeters: choreo.stageWidthMeters,
                stageOffsetX: choreo.stageOffsetX,
                facing: 1.0,
                primaryMuscles: choreo.primaryMuscles,
                secondaryMuscles: choreo.secondaryMuscles,
                accentTint: tint,
                showMuscles: showMuscles,
                isFaultFrame: showingMistake,
                compactMode: compactMode,
                activationPulse: pulse
            )

            if compactMode {
                var floor = Path()
                floor.move(to: CGPoint(x: 6, y: floorY))
                floor.addLine(to: CGPoint(x: size.width - 6, y: floorY))
                ctx.stroke(floor, with: .color(SplitlineTheme.chalk.opacity(0.28)), lineWidth: 1)
            } else {
                SideProfileDummyRenderer.drawStudioStage(
                    ctx: &ctx,
                    size: size,
                    floorY: floorY,
                    accentTint: tint,
                    ppm: renderer.ppm,
                    originX: renderer.stageOrigin.x
                )
            }

            // Draw synchronized background props (racks, machines, sled, bench, mat)
            ExerciseMotionLibrary.drawBackgroundProps(
                ctx: &ctx,
                pattern: pattern,
                propStyle: resolvedProp,
                pose: pose,
                renderer: renderer,
                accent: tint,
                cycleProgress: progress,
                compact: compactMode
            )

            let trail = cycleProgress != nil
                ? choreo.kineticTrailSamples(at: progress, showingMistake: showingMistake)
                : []

            // Render sculpted 3D-lit IK anatomical dummy + biomechanical lasers + motion trail
            renderer.draw(
                ctx: &ctx,
                pose: pose,
                formGuides: choreo.formGuides,
                faultPointMetric: showingMistake ? choreo.faultJoint(pose) : nil,
                kineticTrail: trail
            )

            // Draw synchronized foreground handheld props (dumbbells, kettlebells, sandbag, ball, rope)
            ExerciseMotionLibrary.drawForegroundProps(
                ctx: &ctx,
                pattern: pattern,
                propStyle: resolvedProp,
                pose: pose,
                renderer: renderer,
                accent: tint,
                cycleProgress: progress,
                compact: compactMode
            )
        }
    }
}
