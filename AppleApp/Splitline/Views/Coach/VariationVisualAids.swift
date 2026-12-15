import SplitlineCore
import SwiftUI

// MARK: - Interactive 60fps Studio Dummy Form Card (All 16 Movement Archetypes)

struct VariationFormVisualCard: View {
    let swap: StationEquipmentSwap
    var showCompactHeader: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
                        let count = max(1, swap.phases.count)
                        let pos = cp < 0 ? cp + 1.0 : cp
                        return min(count - 1, Int(floor(pos * Double(count))))
                    }()

                    VStack(alignment: .leading, spacing: 12) {
                        ZStack(alignment: .topLeading) {
                            VariationBiomechanicsCanvas(
                                pattern: swap.movementPattern,
                                phaseIndex: manualPhaseIndex,
                                cycleProgress: cycleProgress,
                                showingMistake: showingMistake,
                                showMuscles: showMuscles,
                                tint: activeTint
                            )
                            .frame(height: 196)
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

                            stageControlsOverlay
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

    private var stageControlsOverlay: some View {
        HStack(spacing: 6) {
            Text(showingMistake ? choreography.mistakeCallout : choreography.goodCallout)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(activeTint)
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(SplitlineTheme.obsidian.opacity(0.84))
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                .lineLimit(1)

            Spacer(minLength: 4)

            Button {
                showMuscles.toggle()
            } label: {
                Text("MUSCLES")
                    .font(SplitlineTheme.chronoDigits(8.5, weight: .bold))
                    .foregroundStyle(showMuscles ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                    .padding(.horizontal, 7)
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
                    .padding(.horizontal, 7)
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
                    Text(isAutoPlaying ? "LIVE" : "PLAY")
                        .font(SplitlineTheme.chronoDigits(8.5, weight: .bold))
                }
                .foregroundStyle(isAutoPlaying ? SplitlineTheme.obsidian : SplitlineTheme.volt)
                .padding(.horizontal, 8)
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
                title: "GOOD FORM",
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
                title: "FIX MISTAKE",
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
                            Label("Step Pose", systemImage: "forward.frame.fill")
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
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                MetricWell(label: "Tempo", value: swap.tempoLabel, accent: SplitlineTheme.volt)
                MetricWell(label: "Breathing", value: swap.breathingCue, accent: SplitlineTheme.cyan)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    MicroLabel("MUSCLES:")
                    ForEach(swap.focusMuscles, id: \.self) { muscle in
                        StatusBadge(text: muscle, tint: SplitlineTheme.cyan)
                    }
                }
            }
        }
    }
}

// MARK: - Compact Anatomical Dummy Thumbnail for Swap Rows & Coaching Lists

struct VariationMiniDiagramBadge: View {
    let pattern: MovementVisualArchetype
    var isJointModified: Bool = false

    private var accent: Color {
        isJointModified ? SplitlineTheme.mint : SplitlineTheme.cyan
    }

    var body: some View {
        VariationBiomechanicsCanvas(
            pattern: pattern,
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
    let phaseIndex: Int
    var cycleProgress: Double? = nil
    let showingMistake: Bool
    var showMuscles: Bool = true
    let tint: Color
    var compactMode: Bool = false

    var body: some View {
        Canvas { ctx, size in
            if !compactMode {
                drawBlueprintGrid(ctx: &ctx, size: size)
            }
            let floorY = compactMode ? size.height - 6 : size.height - 20
            var floor = Path()
            floor.move(to: CGPoint(x: compactMode ? 6 : 14, y: floorY))
            floor.addLine(to: CGPoint(x: size.width - (compactMode ? 6 : 14), y: floorY))
            ctx.stroke(floor, with: .color(SplitlineTheme.chalk.opacity(0.28)), lineWidth: compactMode ? 1 : 1.5)

            let choreo = ExerciseMotionLibrary.choreography(for: pattern)
            let progress = cycleProgress ?? (Double(phaseIndex) / Double(max(1, choreo.keyframes.count)))
            let pose = cycleProgress != nil
                ? choreo.pose(at: progress, showingMistake: showingMistake)
                : choreo.staticPose(phaseIndex: phaseIndex, showingMistake: showingMistake)

            let renderer = SideProfileDummyRenderer(
                size: size,
                floorY: floorY,
                compactMode: compactMode,
                showingMistake: showingMistake,
                showMuscles: showMuscles,
                accentColor: tint,
                activeMuscles: choreo.primaryMuscles
            )

            // Draw studio props behind/underneath + synchronized with pose
            ExerciseMotionLibrary.drawProps(
                for: pattern,
                pose: pose,
                cycleProgress: progress,
                showingMistake: showingMistake,
                size: size,
                floorY: floorY,
                compactMode: compactMode,
                renderer: renderer,
                tint: tint,
                in: &ctx
            )

            let reticleJoint = showingMistake ? choreo.faultJoint(pose) : choreo.highlightJoint(pose)
            renderer.draw(pose: pose, highlightJoint: reticleJoint, in: &ctx)
        }
    }

    private func drawBlueprintGrid(ctx: inout GraphicsContext, size: CGSize) {
        var grid = Path()
        let step: CGFloat = 20
        var x: CGFloat = step
        while x < size.width {
            grid.move(to: CGPoint(x: x, y: 0))
            grid.addLine(to: CGPoint(x: x, y: size.height))
            x += step
        }
        var y: CGFloat = step
        while y < size.height {
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
            y += step
        }
        ctx.stroke(grid, with: .color(Color.white.opacity(0.035)), lineWidth: 0.5)
    }
}
