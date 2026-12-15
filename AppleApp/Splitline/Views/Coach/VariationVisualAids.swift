import SwiftUI
import SplitlineCore

// MARK: - Interactive Variation Biomechanics Card (All 16 Movement Archetypes)

struct VariationFormVisualCard: View {
    let swap: StationEquipmentSwap
    var showCompactHeader: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phaseIndex: Int = 0
    @State private var showingMistake: Bool = false
    @State private var isAutoPlaying: Bool = true

    private var activeTint: Color {
        if showingMistake { return SplitlineTheme.ember }
        return swap.isJointModified ? SplitlineTheme.mint : SplitlineTheme.volt
    }

    private var activePhase: MovementPhaseGuide? {
        guard !swap.phases.isEmpty else { return nil }
        let idx = max(0, min(swap.phases.count - 1, phaseIndex))
        return swap.phases[idx]
    }

    var body: some View {
        ChronoPanel(elevated: true, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                headerRow

                modeToggleBar

                ZStack(alignment: .topTrailing) {
                    VariationBiomechanicsCanvas(
                        pattern: swap.movementPattern,
                        phaseIndex: phaseIndex,
                        showingMistake: showingMistake,
                        tint: activeTint
                    )
                    .frame(height: 184)
                    .background(SplitlineTheme.obsidian)
                    .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous)
                            .strokeBorder(activeTint.opacity(0.40), lineWidth: 1)
                    )

                    if !showingMistake && swap.phases.count > 1 {
                        Button {
                            isAutoPlaying.toggle()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: isAutoPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 8.5, weight: .bold))
                                Text(isAutoPlaying ? "LIVE DEMO" : "PAUSED")
                                    .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                            }
                            .foregroundStyle(isAutoPlaying ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(isAutoPlaying ? activeTint : SplitlineTheme.surfaceElevated.opacity(0.92))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .strokeBorder(activeTint.opacity(0.45), lineWidth: 0.75)
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(8)
                    }
                }

                if showingMistake {
                    mistakeDiagnosticBox
                } else {
                    phaseScrubberAndCue
                }

                HairlineDivider()

                footerSpecsRow
            }
        }
        .onChange(of: swap.id) { _, _ in
            phaseIndex = 0
            showingMistake = false
            isAutoPlaying = true
        }
        .task(id: "\(swap.id)-\(isAutoPlaying)-\(showingMistake)-\(reduceMotion)") {
            guard isAutoPlaying && !showingMistake && !reduceMotion && swap.phases.count > 1 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.5))
                guard !Task.isCancelled else { break }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    phaseIndex = (phaseIndex + 1) % max(1, swap.phases.count)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: phaseIndex)
        .sensoryFeedback(.selection, trigger: showingMistake)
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
                    text: showingMistake ? "FAULT CHECK" : "GOOD FORM",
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
                withAnimation(.snappy(duration: 0.2)) { showingMistake = false }
            }

            modeButton(
                title: "FIX MISTAKE",
                icon: "exclamationmark.triangle.fill",
                isActive: showingMistake,
                tint: SplitlineTheme.ember
            ) {
                withAnimation(.snappy(duration: 0.2)) { showingMistake = true }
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

    private var phaseScrubberAndCue: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ForEach(Array(swap.phases.enumerated()), id: \.element.id) { idx, phase in
                    let isSelected = idx == phaseIndex
                    Button {
                        isAutoPlaying = false
                        withAnimation(.snappy(duration: 0.2)) {
                            phaseIndex = idx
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
                            withAnimation(.snappy(duration: 0.2)) {
                                phaseIndex = (phaseIndex + 1) % max(1, swap.phases.count)
                            }
                        } label: {
                            Label("Next Step", systemImage: "forward.frame.fill")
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

// MARK: - Compact Vector Thumbnail for Swap Rows & Coaching Lists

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
            showingMistake: false,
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

// MARK: - Biomechanics Vector Canvas

struct VariationBiomechanicsCanvas: View {
    let pattern: MovementVisualArchetype
    let phaseIndex: Int
    let showingMistake: Bool
    let tint: Color
    var compactMode: Bool = false

    private struct ArticulatedPose {
        var ankle: CGPoint
        var knee: CGPoint
        var hip: CGPoint
        var shoulder: CGPoint
        var head: CGPoint
        var elbow: CGPoint
        var hand: CGPoint
        var backAnkle: CGPoint? = nil
        var backKnee: CGPoint? = nil
    }

    var body: some View {
        Canvas { ctx, size in
            if !compactMode {
                drawBlueprintGrid(ctx: &ctx, size: size)
            }
            let floorY = compactMode ? size.height - 6 : size.height - 22
            var floor = Path()
            floor.move(to: CGPoint(x: compactMode ? 6 : 16, y: floorY))
            floor.addLine(to: CGPoint(x: size.width - (compactMode ? 6 : 16), y: floorY))
            ctx.stroke(floor, with: .color(SplitlineTheme.chalk.opacity(0.28)), lineWidth: compactMode ? 1 : 1.5)

            drawMovement(ctx: &ctx, size: size, floorY: floorY)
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

    private func drawPose(
        _ pose: ArticulatedPose,
        in ctx: inout GraphicsContext,
        bodyColor: Color,
        highlightJoint: CGPoint? = nil
    ) {
        let lw: CGFloat = compactMode ? 2.2 : 3.2
        let headRadius: CGFloat = compactMode ? 3.8 : 7.0

        // Rear leg if staggered
        if let bk = pose.backKnee, let ba = pose.backAnkle {
            var rearLeg = Path()
            rearLeg.move(to: pose.hip)
            rearLeg.addLine(to: bk)
            rearLeg.addLine(to: ba)
            ctx.stroke(
                rearLeg,
                with: .color(bodyColor.opacity(0.45)),
                style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
            )
        }

        // Primary leg + torso
        var core = Path()
        core.move(to: pose.ankle)
        core.addLine(to: pose.knee)
        core.addLine(to: pose.hip)
        core.addLine(to: pose.shoulder)
        ctx.stroke(
            core,
            with: .color(bodyColor),
            style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
        )

        // Arm chain
        var arm = Path()
        arm.move(to: pose.shoulder)
        arm.addLine(to: pose.elbow)
        arm.addLine(to: pose.hand)
        ctx.stroke(
            arm,
            with: .color(bodyColor.opacity(0.92)),
            style: StrokeStyle(lineWidth: lw * 0.88, lineCap: .round, lineJoin: .round)
        )

        // Head
        let headRect = CGRect(
            x: pose.head.x - headRadius,
            y: pose.head.y - headRadius,
            width: headRadius * 2,
            height: headRadius * 2
        )
        ctx.fill(Path(ellipseIn: headRect), with: .color(bodyColor))

        // Key joint reticle
        if !compactMode {
            for pt in [pose.hip, pose.shoulder, pose.knee] {
                let r: CGFloat = 3.2
                ctx.fill(
                    Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                    with: .color(tint)
                )
            }
            if let highlightJoint {
                let hr: CGFloat = 8
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: highlightJoint.x - hr, y: highlightJoint.y - hr, width: hr * 2, height: hr * 2)),
                    with: .color(showingMistake ? SplitlineTheme.ember : SplitlineTheme.volt),
                    lineWidth: 1.5
                )
            }
        }
    }

    private func drawForceVector(
        from start: CGPoint,
        to end: CGPoint,
        in ctx: inout GraphicsContext,
        color: Color
    ) {
        guard !compactMode else { return }
        var line = Path()
        line.move(to: start)
        line.addLine(to: end)
        ctx.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 3]))

        let angle = atan2(end.y - start.y, end.x - start.x)
        let tipLen: CGFloat = 7
        var head = Path()
        head.move(to: end)
        head.addLine(to: CGPoint(x: end.x - tipLen * cos(angle - 0.5), y: end.y - tipLen * sin(angle - 0.5)))
        head.move(to: end)
        head.addLine(to: CGPoint(x: end.x - tipLen * cos(angle + 0.5), y: end.y - tipLen * sin(angle + 0.5)))
        ctx.stroke(head, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }

    private func drawCalloutLabel(
        _ text: String,
        at point: CGPoint,
        color: Color,
        in ctx: inout GraphicsContext
    ) {
        guard !compactMode else { return }
        let label = Text(text)
            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
            .foregroundColor(color)
        ctx.draw(label, at: point)
    }

    private func drawMovement(ctx: inout GraphicsContext, size: CGSize, floorY: CGFloat) {
        let w = size.width
        let h = size.height
        let bodyColor = showingMistake ? SplitlineTheme.ember : SplitlineTheme.chalk
        let phase = max(0, min(2, phaseIndex))
        let propColor = SplitlineTheme.cyan

        func pt(_ nx: CGFloat, _ ny: CGFloat) -> CGPoint {
            CGPoint(x: w * nx, y: floorY - h * ny)
        }

        switch pattern {
        case .skiPull:
            // SkiErg tower on left
            var tower = Path()
            tower.move(to: pt(0.24, 0.02))
            tower.addLine(to: pt(0.24, 0.78))
            tower.addLine(to: pt(0.33, 0.74))
            ctx.stroke(tower, with: .color(propColor), lineWidth: compactMode ? 1.8 : 2.8)

            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.56, 0.02), knee: pt(0.45, 0.24), hip: pt(0.64, 0.34),
                    shoulder: pt(0.48, 0.52), head: pt(0.41, 0.60), elbow: pt(0.39, 0.45), hand: pt(0.34, 0.39)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.56, 0.02), knee: pt(0.54, 0.24), hip: pt(0.58, 0.45),
                    shoulder: pt(0.52, 0.68), head: pt(0.50, 0.78), elbow: pt(0.42, 0.76), hand: pt(0.34, 0.72)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.56, 0.02), knee: pt(0.52, 0.24), hip: pt(0.62, 0.40),
                    shoulder: pt(0.48, 0.56), head: pt(0.44, 0.65), elbow: pt(0.44, 0.42), hand: pt(0.46, 0.32)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.56, 0.02), knee: pt(0.54, 0.24), hip: pt(0.58, 0.44),
                    shoulder: pt(0.54, 0.66), head: pt(0.53, 0.76), elbow: pt(0.44, 0.60), hand: pt(0.36, 0.58)
                )
            }
            // Ski cords
            var cord = Path()
            cord.move(to: pt(0.33, 0.74))
            cord.addLine(to: pose.hand)
            ctx.stroke(cord, with: .color(SplitlineTheme.volt.opacity(0.85)), lineWidth: 1.5)
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: showingMistake ? pose.knee : pose.hip)
            drawForceVector(from: pt(0.36, 0.68), to: pt(0.46, 0.34), in: &ctx, color: tint)
            drawCalloutLabel(showingMistake ? "NO DEEP SQUAT" : "HINGE · LATS PULL", at: pt(0.75, 0.70), color: tint, in: &ctx)

        case .sledDrive:
            // Weighted sled right
            var sled = Path()
            sled.move(to: pt(0.56, 0.02))
            sled.addLine(to: pt(0.82, 0.02))
            sled.move(to: pt(0.60, 0.02))
            sled.addLine(to: pt(0.60, 0.48))
            sled.move(to: pt(0.76, 0.02))
            sled.addLine(to: pt(0.76, 0.38))
            ctx.stroke(sled, with: .color(propColor), lineWidth: compactMode ? 2 : 3)
            let plate = CGRect(x: pt(0.63, 0.16).x, y: pt(0.63, 0.16).y, width: w * 0.11, height: h * 0.12)
            ctx.fill(Path(roundedRect: plate, cornerRadius: 2), with: .color(propColor.opacity(0.4)))

            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.34, 0.02), knee: pt(0.36, 0.24), hip: pt(0.38, 0.45),
                    shoulder: pt(0.43, 0.66), head: pt(0.44, 0.76), elbow: pt(0.51, 0.56), hand: pt(0.60, 0.46)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.24, 0.02), knee: pt(0.32, 0.22), hip: pt(0.38, 0.36),
                    shoulder: pt(0.49, 0.48), head: pt(0.52, 0.57), elbow: pt(0.54, 0.47), hand: pt(0.60, 0.45),
                    backAnkle: pt(0.34, 0.02), backKnee: pt(0.40, 0.20)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.22, 0.02), knee: pt(0.35, 0.22), hip: pt(0.38, 0.34),
                    shoulder: pt(0.49, 0.45), head: pt(0.52, 0.54), elbow: pt(0.55, 0.45), hand: pt(0.60, 0.42),
                    backAnkle: pt(0.36, 0.05), backKnee: pt(0.44, 0.26)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.26, 0.02), knee: pt(0.34, 0.20), hip: pt(0.39, 0.33),
                    shoulder: pt(0.49, 0.44), head: pt(0.52, 0.52), elbow: pt(0.55, 0.43), hand: pt(0.60, 0.40)
                )
            }
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: showingMistake ? pose.shoulder : pose.hip)
            drawForceVector(from: pt(0.26, 0.50), to: pt(0.54, 0.50), in: &ctx, color: tint)
            drawCalloutLabel(showingMistake ? "HIPS TOO HIGH" : "45° LOCKED DRIVE", at: pt(0.32, 0.78), color: tint, in: &ctx)

        case .sledRopePull:
            var sled = Path()
            sled.move(to: pt(0.16, 0.02))
            sled.addLine(to: pt(0.34, 0.02))
            sled.move(to: pt(0.25, 0.02))
            sled.addLine(to: pt(0.25, 0.22))
            ctx.stroke(sled, with: .color(propColor), lineWidth: compactMode ? 2 : 3)

            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.72, 0.02), knee: pt(0.70, 0.24), hip: pt(0.73, 0.44),
                    shoulder: pt(0.60, 0.58), head: pt(0.54, 0.65), elbow: pt(0.53, 0.44), hand: pt(0.48, 0.32)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.62, 0.02), knee: pt(0.58, 0.22), hip: pt(0.70, 0.34),
                    shoulder: pt(0.72, 0.58), head: pt(0.71, 0.68), elbow: pt(0.62, 0.49), hand: pt(0.54, 0.46)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.62, 0.02), knee: pt(0.58, 0.22), hip: pt(0.72, 0.35),
                    shoulder: pt(0.76, 0.58), head: pt(0.76, 0.68), elbow: pt(0.78, 0.50), hand: pt(0.68, 0.50)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.64, 0.02), knee: pt(0.60, 0.22), hip: pt(0.74, 0.36),
                    shoulder: pt(0.78, 0.58), head: pt(0.77, 0.68), elbow: pt(0.66, 0.52), hand: pt(0.56, 0.48),
                    backAnkle: pt(0.76, 0.02), backKnee: pt(0.74, 0.20)
                )
            }
            var rope = Path()
            rope.move(to: pt(0.32, 0.14))
            rope.addLine(to: pose.hand)
            ctx.stroke(rope, with: .color(SplitlineTheme.amber), lineWidth: 2)
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.shoulder)
            drawForceVector(from: pt(0.52, 0.56), to: pt(0.74, 0.56), in: &ctx, color: tint)
            drawCalloutLabel(showingMistake ? "ROUNDED LUMBAR" : "GLUTES + LATS ROW", at: pt(0.44, 0.78), color: tint, in: &ctx)

        case .burpeeJump:
            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.32, 0.04), knee: pt(0.44, 0.12), hip: pt(0.52, 0.26),
                    shoulder: pt(0.58, 0.36), head: pt(0.62, 0.45), elbow: pt(0.54, 0.22), hand: pt(0.52, 0.04)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.22, 0.04), knee: pt(0.35, 0.05), hip: pt(0.48, 0.07),
                    shoulder: pt(0.64, 0.09), head: pt(0.72, 0.11), elbow: pt(0.62, 0.16), hand: pt(0.66, 0.04)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.46, 0.02), knee: pt(0.52, 0.18), hip: pt(0.42, 0.22),
                    shoulder: pt(0.55, 0.34), head: pt(0.58, 0.44), elbow: pt(0.52, 0.18), hand: pt(0.54, 0.04)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.48, 0.22), knee: pt(0.56, 0.34), hip: pt(0.58, 0.48),
                    shoulder: pt(0.68, 0.64), head: pt(0.72, 0.73), elbow: pt(0.76, 0.72), hand: pt(0.84, 0.76)
                )
            }
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.hip)
            drawForceVector(from: pt(0.42, 0.22), to: pt(0.76, 0.64), in: &ctx, color: tint)
            drawCalloutLabel(showingMistake ? "NO SINGLE-LEG HOP" : "WIDE FEET · 2-FT HOP", at: pt(0.44, 0.80), color: tint, in: &ctx)

        case .stepBackBurpee:
            // Incline bench option on right
            let bench = CGRect(x: pt(0.60, 0.22).x, y: pt(0.60, 0.22).y, width: w * 0.18, height: h * 0.20)
            ctx.stroke(Path(roundedRect: bench, cornerRadius: 4), with: .color(propColor.opacity(0.6)), lineWidth: 1.5)

            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.24, 0.03), knee: pt(0.36, 0.08), hip: pt(0.48, 0.07),
                    shoulder: pt(0.62, 0.24), head: pt(0.66, 0.34), elbow: pt(0.62, 0.14), hand: pt(0.62, 0.22)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.24, 0.03), knee: pt(0.36, 0.10), hip: pt(0.48, 0.17),
                    shoulder: pt(0.61, 0.26), head: pt(0.66, 0.35), elbow: pt(0.62, 0.24), hand: pt(0.62, 0.22)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.50, 0.03), knee: pt(0.55, 0.20), hip: pt(0.44, 0.26),
                    shoulder: pt(0.58, 0.36), head: pt(0.62, 0.45), elbow: pt(0.60, 0.28), hand: pt(0.62, 0.22),
                    backAnkle: pt(0.30, 0.03), backKnee: pt(0.38, 0.16)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.52, 0.03), knee: pt(0.53, 0.24), hip: pt(0.51, 0.44),
                    shoulder: pt(0.52, 0.66), head: pt(0.52, 0.76), elbow: pt(0.52, 0.76), hand: pt(0.52, 0.84)
                )
            }
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.hip)
            drawCalloutLabel(showingMistake ? "HIPS SAGGING" : "QUIET STEP · ZERO IMPACT", at: pt(0.42, 0.84), color: tint, in: &ctx)

        case .ergRow:
            // Rail & flywheel
            var rail = Path()
            rail.move(to: pt(0.20, 0.14))
            rail.addLine(to: pt(0.80, 0.14))
            ctx.stroke(rail, with: .color(propColor.opacity(0.6)), lineWidth: 2.5)
            ctx.stroke(Path(ellipseIn: CGRect(x: pt(0.22, 0.36).x - 12, y: pt(0.22, 0.36).y - 12, width: 24, height: 24)), with: .color(propColor), lineWidth: 2)

            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.30, 0.14), knee: pt(0.38, 0.32), hip: pt(0.50, 0.18),
                    shoulder: pt(0.48, 0.38), head: pt(0.46, 0.48), elbow: pt(0.55, 0.34), hand: pt(0.44, 0.36)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.30, 0.14), knee: pt(0.32, 0.34), hip: pt(0.40, 0.18),
                    shoulder: pt(0.37, 0.42), head: pt(0.36, 0.52), elbow: pt(0.30, 0.40), hand: pt(0.26, 0.38)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.30, 0.14), knee: pt(0.46, 0.22), hip: pt(0.58, 0.18),
                    shoulder: pt(0.58, 0.42), head: pt(0.58, 0.52), elbow: pt(0.46, 0.40), hand: pt(0.36, 0.38)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.30, 0.14), knee: pt(0.50, 0.18), hip: pt(0.64, 0.18),
                    shoulder: pt(0.72, 0.40), head: pt(0.74, 0.50), elbow: pt(0.78, 0.32), hand: pt(0.64, 0.32)
                )
            }
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.knee)
            drawForceVector(from: pt(0.42, 0.58), to: pt(0.66, 0.58), in: &ctx, color: tint)
            drawCalloutLabel(showingMistake ? "ARMS PULL EARLY" : "LEGS · HIPS · ARMS", at: pt(0.54, 0.78), color: tint, in: &ctx)

        case .bentRowHinge:
            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.44, 0.02), knee: pt(0.46, 0.22), hip: pt(0.42, 0.44),
                    shoulder: pt(0.58, 0.48), head: pt(0.66, 0.46), elbow: pt(0.60, 0.32), hand: pt(0.60, 0.18)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.44, 0.02), knee: pt(0.46, 0.22), hip: pt(0.40, 0.44),
                    shoulder: pt(0.58, 0.52), head: pt(0.64, 0.58), elbow: pt(0.58, 0.35), hand: pt(0.58, 0.20)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.44, 0.02), knee: pt(0.46, 0.22), hip: pt(0.40, 0.44),
                    shoulder: pt(0.58, 0.52), head: pt(0.64, 0.58), elbow: pt(0.46, 0.54), hand: pt(0.48, 0.40)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.44, 0.02), knee: pt(0.46, 0.22), hip: pt(0.40, 0.44),
                    shoulder: pt(0.58, 0.52), head: pt(0.64, 0.58), elbow: pt(0.44, 0.56), hand: pt(0.46, 0.42)
                )
            }
            // DB / KB weight at hand
            let db = CGRect(x: pose.hand.x - 8, y: pose.hand.y - 4, width: 16, height: 8)
            ctx.fill(Path(roundedRect: db, cornerRadius: 2), with: .color(propColor))
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: showingMistake ? pose.shoulder : pose.elbow)
            drawForceVector(from: pt(0.60, 0.22), to: pt(0.46, 0.48), in: &ctx, color: tint)
            drawCalloutLabel(showingMistake ? "SPINE ROUNDING" : "FLAT BACK · ELBOW IN", at: pt(0.52, 0.78), color: tint, in: &ctx)

        case .farmersWalk:
            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.46, 0.02), knee: pt(0.48, 0.24), hip: pt(0.48, 0.46),
                    shoulder: pt(0.55, 0.68), head: pt(0.58, 0.76), elbow: pt(0.56, 0.52), hand: pt(0.58, 0.36)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.46, 0.02), knee: pt(0.47, 0.24), hip: pt(0.47, 0.46),
                    shoulder: pt(0.47, 0.68), head: pt(0.47, 0.78), elbow: pt(0.47, 0.52), hand: pt(0.47, 0.35)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.42, 0.02), knee: pt(0.44, 0.24), hip: pt(0.48, 0.46),
                    shoulder: pt(0.50, 0.68), head: pt(0.50, 0.78), elbow: pt(0.49, 0.52), hand: pt(0.49, 0.36),
                    backAnkle: pt(0.56, 0.03), backKnee: pt(0.54, 0.23)
                )
            }
            let bell = CGRect(x: pose.hand.x - 6, y: pose.hand.y, width: 12, height: 14)
            ctx.fill(Path(roundedRect: bell, cornerRadius: 3), with: .color(propColor))
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.shoulder)
            drawForceVector(from: pt(0.32, 0.60), to: pt(0.68, 0.60), in: &ctx, color: tint)
            drawCalloutLabel(showingMistake ? "HUNCHED LEAN" : "RIBS STACKED · PACKED LATS", at: pt(0.50, 0.86), color: tint, in: &ctx)

        case .walkingLunge:
            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.56, 0.02), knee: pt(0.68, 0.24), hip: pt(0.44, 0.36),
                    shoulder: pt(0.54, 0.56), head: pt(0.58, 0.64), elbow: pt(0.50, 0.64), hand: pt(0.46, 0.62),
                    backAnkle: pt(0.24, 0.02), backKnee: pt(0.34, 0.14)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.54, 0.02), knee: pt(0.54, 0.26), hip: pt(0.44, 0.42),
                    shoulder: pt(0.44, 0.66), head: pt(0.44, 0.76), elbow: pt(0.42, 0.68), hand: pt(0.46, 0.72),
                    backAnkle: pt(0.30, 0.02), backKnee: pt(0.38, 0.20)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.58, 0.02), knee: pt(0.58, 0.22), hip: pt(0.40, 0.26),
                    shoulder: pt(0.40, 0.52), head: pt(0.40, 0.62), elbow: pt(0.38, 0.54), hand: pt(0.42, 0.58),
                    backAnkle: pt(0.22, 0.02), backKnee: pt(0.38, 0.03)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.52, 0.02), knee: pt(0.52, 0.26), hip: pt(0.52, 0.48),
                    shoulder: pt(0.52, 0.70), head: pt(0.52, 0.80), elbow: pt(0.50, 0.72), hand: pt(0.54, 0.76)
                )
            }
            let bag = CGRect(x: pose.shoulder.x - 14, y: pose.shoulder.y - 6, width: 22, height: 10)
            ctx.fill(Path(roundedRect: bag, cornerRadius: 4), with: .color(propColor))
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.backKnee ?? pose.knee)
            drawCalloutLabel(showingMistake ? "KNEE PAST TOE / SHORT" : "90°/90° · CLEAN FLOOR KISS", at: pt(0.50, 0.84), color: tint, in: &ctx)

        case .splitSquatStepUp:
            let stepBox = CGRect(x: pt(0.50, 0.16).x, y: pt(0.50, 0.16).y, width: w * 0.24, height: h * 0.16)
            ctx.fill(Path(roundedRect: stepBox, cornerRadius: 3), with: .color(propColor.opacity(0.35)))
            ctx.stroke(Path(roundedRect: stepBox, cornerRadius: 3), with: .color(propColor), lineWidth: 1.5)

            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.54, 0.16), knee: pt(0.70, 0.30), hip: pt(0.42, 0.34),
                    shoulder: pt(0.52, 0.54), head: pt(0.56, 0.62), elbow: pt(0.48, 0.42), hand: pt(0.52, 0.34),
                    backAnkle: pt(0.28, 0.02), backKnee: pt(0.34, 0.18)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.58, 0.16), knee: pt(0.58, 0.34), hip: pt(0.42, 0.38),
                    shoulder: pt(0.43, 0.60), head: pt(0.43, 0.70), elbow: pt(0.42, 0.44), hand: pt(0.42, 0.34),
                    backAnkle: pt(0.28, 0.02), backKnee: pt(0.34, 0.16)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.58, 0.16), knee: pt(0.58, 0.38), hip: pt(0.56, 0.56),
                    shoulder: pt(0.56, 0.74), head: pt(0.56, 0.83), elbow: pt(0.54, 0.60), hand: pt(0.54, 0.48)
                )
            }
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.knee)
            drawCalloutLabel(showingMistake ? "KNEE SHEAR OVER TOE" : "VERTICAL SHIN · HEEL DRIVE", at: pt(0.45, 0.86), color: tint, in: &ctx)

        case .wallBallThruster:
            var rig = Path()
            rig.move(to: pt(0.80, 0.02))
            rig.addLine(to: pt(0.80, 0.86))
            ctx.stroke(rig, with: .color(SplitlineTheme.chalk.opacity(0.55)), lineWidth: 3)
            let ringCenter = pt(0.76, 0.76)
            ctx.stroke(Path(ellipseIn: CGRect(x: ringCenter.x - 10, y: ringCenter.y - 10, width: 20, height: 20)), with: .color(SplitlineTheme.volt), lineWidth: 2)

            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.44, 0.02), knee: pt(0.52, 0.24), hip: pt(0.38, 0.36),
                    shoulder: pt(0.48, 0.54), head: pt(0.50, 0.64), elbow: pt(0.58, 0.58), hand: pt(0.64, 0.62)
                )
            } else if phase == 0 {
                ArticulatedPose(
                    ankle: pt(0.44, 0.02), knee: pt(0.54, 0.24), hip: pt(0.32, 0.20),
                    shoulder: pt(0.42, 0.44), head: pt(0.44, 0.54), elbow: pt(0.52, 0.40), hand: pt(0.54, 0.46)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.44, 0.02), knee: pt(0.46, 0.24), hip: pt(0.45, 0.46),
                    shoulder: pt(0.48, 0.66), head: pt(0.48, 0.76), elbow: pt(0.58, 0.72), hand: pt(0.64, 0.76)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.44, 0.02), knee: pt(0.50, 0.24), hip: pt(0.38, 0.34),
                    shoulder: pt(0.44, 0.56), head: pt(0.46, 0.66), elbow: pt(0.54, 0.52), hand: pt(0.58, 0.58)
                )
            }
            let ballPos = phase == 1 && !showingMistake ? pt(0.72, 0.76) : CGPoint(x: pose.hand.x + 8, y: pose.hand.y - 4)
            ctx.fill(Path(ellipseIn: CGRect(x: ballPos.x - 8, y: ballPos.y - 8, width: 16, height: 16)), with: .color(propColor))
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.hip)
            drawCalloutLabel(showingMistake ? "SHALLOW SQUAT DEPTH" : "HIP < KNEE · THROW TALL", at: pt(0.38, 0.86), color: tint, in: &ctx)

        case .boxGobletSquat:
            let box = CGRect(x: pt(0.24, 0.20).x, y: pt(0.20, 0.20).y, width: w * 0.16, height: h * 0.20)
            ctx.fill(Path(roundedRect: box, cornerRadius: 3), with: .color(propColor.opacity(0.30)))
            ctx.stroke(Path(roundedRect: box, cornerRadius: 3), with: .color(propColor), lineWidth: 1.5)

            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.54, 0.02), knee: pt(0.64, 0.22), hip: pt(0.38, 0.22),
                    shoulder: pt(0.56, 0.42), head: pt(0.62, 0.50), elbow: pt(0.60, 0.36), hand: pt(0.64, 0.38)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.54, 0.02), knee: pt(0.56, 0.24), hip: pt(0.34, 0.21),
                    shoulder: pt(0.44, 0.46), head: pt(0.46, 0.56), elbow: pt(0.54, 0.42), hand: pt(0.56, 0.46)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.54, 0.02), knee: pt(0.54, 0.24), hip: pt(0.52, 0.46),
                    shoulder: pt(0.52, 0.68), head: pt(0.52, 0.78), elbow: pt(0.58, 0.58), hand: pt(0.60, 0.62)
                )
            }
            ctx.fill(Path(roundedRect: CGRect(x: pose.hand.x - 5, y: pose.hand.y - 6, width: 10, height: 12), cornerRadius: 2), with: .color(SplitlineTheme.volt))
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.hip)
            drawCalloutLabel(showingMistake ? "COLLAPSING CHEST" : "KISS BOX · KEEP TENSION", at: pt(0.54, 0.84), color: tint, in: &ctx)

        case .wallSitCrawl:
            // Wall left
            var wall = Path()
            wall.move(to: pt(0.24, 0.02))
            wall.addLine(to: pt(0.24, 0.80))
            ctx.stroke(wall, with: .color(propColor.opacity(0.65)), lineWidth: 3)

            let pose: ArticulatedPose = if phase == 0 && !showingMistake {
                ArticulatedPose(
                    ankle: pt(0.46, 0.02), knee: pt(0.46, 0.24), hip: pt(0.26, 0.24),
                    shoulder: pt(0.26, 0.50), head: pt(0.28, 0.60), elbow: pt(0.36, 0.40), hand: pt(0.42, 0.36)
                )
            } else if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.30, 0.03), knee: pt(0.38, 0.24), hip: pt(0.48, 0.42),
                    shoulder: pt(0.64, 0.28), head: pt(0.70, 0.34), elbow: pt(0.64, 0.16), hand: pt(0.64, 0.03)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.28, 0.03), knee: pt(0.40, 0.12), hip: pt(0.44, 0.26),
                    shoulder: pt(0.62, 0.27), head: pt(0.68, 0.34), elbow: pt(0.62, 0.14), hand: pt(0.62, 0.03)
                )
            }
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.hip)
            drawCalloutLabel(showingMistake ? "HIPS PIKING HIGH" : "90° WALL HOLD + LOW CRAWL", at: pt(0.55, 0.80), color: tint, in: &ctx)

        case .plankCoreFlow:
            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.22, 0.04), knee: pt(0.36, 0.09), hip: pt(0.48, 0.08),
                    shoulder: pt(0.66, 0.28), head: pt(0.72, 0.34), elbow: pt(0.66, 0.15), hand: pt(0.66, 0.04)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.22, 0.04), knee: pt(0.36, 0.13), hip: pt(0.50, 0.22),
                    shoulder: pt(0.66, 0.30), head: pt(0.72, 0.37), elbow: pt(0.70, 0.22), hand: pt(0.68, 0.30)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.22, 0.04), knee: pt(0.36, 0.13), hip: pt(0.50, 0.22),
                    shoulder: pt(0.66, 0.30), head: pt(0.72, 0.37), elbow: pt(0.66, 0.16), hand: pt(0.66, 0.04)
                )
            }
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.hip)
            drawCalloutLabel(showingMistake ? "LOWER BACK SAG" : "STRAIGHT HOLLOW BRACE", at: pt(0.48, 0.74), color: tint, in: &ctx)

        case .gluteBridgePull:
            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.70, 0.03), knee: pt(0.64, 0.24), hip: pt(0.46, 0.28),
                    shoulder: pt(0.26, 0.06), head: pt(0.18, 0.07), elbow: pt(0.34, 0.24), hand: pt(0.36, 0.36)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.70, 0.03), knee: pt(0.64, 0.24), hip: pt(0.46, 0.19),
                    shoulder: pt(0.26, 0.06), head: pt(0.18, 0.07), elbow: pt(0.30, 0.12), hand: pt(0.38, 0.22)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.70, 0.03), knee: pt(0.64, 0.24), hip: pt(0.46, 0.06),
                    shoulder: pt(0.26, 0.06), head: pt(0.18, 0.07), elbow: pt(0.34, 0.24), hand: pt(0.34, 0.40)
                )
            }
            let db = CGRect(x: pose.hand.x - 7, y: pose.hand.y - 4, width: 14, height: 8)
            ctx.fill(Path(roundedRect: db, cornerRadius: 2), with: .color(propColor))
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.hip)
            drawCalloutLabel(showingMistake ? "RIB FLARE ARCH" : "GLUTES LOCKED · RIBS DOWN", at: pt(0.48, 0.76), color: tint, in: &ctx)

        case .cardioStepMarch:
            let stepPad = CGRect(x: pt(0.50, 0.12).x, y: pt(0.50, 0.12).y, width: w * 0.18, height: h * 0.12)
            ctx.fill(Path(roundedRect: stepPad, cornerRadius: 3), with: .color(propColor.opacity(0.3)))

            let pose: ArticulatedPose = if showingMistake {
                ArticulatedPose(
                    ankle: pt(0.44, 0.02), knee: pt(0.46, 0.22), hip: pt(0.44, 0.44),
                    shoulder: pt(0.52, 0.64), head: pt(0.58, 0.72), elbow: pt(0.48, 0.50), hand: pt(0.54, 0.46)
                )
            } else if phase == 1 {
                ArticulatedPose(
                    ankle: pt(0.54, 0.12), knee: pt(0.56, 0.34), hip: pt(0.48, 0.48),
                    shoulder: pt(0.49, 0.70), head: pt(0.49, 0.80), elbow: pt(0.40, 0.56), hand: pt(0.54, 0.60),
                    backAnkle: pt(0.40, 0.02), backKnee: pt(0.42, 0.22)
                )
            } else {
                ArticulatedPose(
                    ankle: pt(0.46, 0.02), knee: pt(0.47, 0.24), hip: pt(0.47, 0.46),
                    shoulder: pt(0.47, 0.68), head: pt(0.47, 0.78), elbow: pt(0.40, 0.54), hand: pt(0.52, 0.58)
                )
            }
            drawPose(pose, in: &ctx, bodyColor: bodyColor, highlightJoint: pose.shoulder)
            drawCalloutLabel(showingMistake ? "SLOUCHED POSTURE" : "TALL CADENCE · NASAL PACE", at: pt(0.50, 0.86), color: tint, in: &ctx)
        }
    }
}
