import SwiftUI
import SplitlineCore

// MARK: - Interactive Station Biomechanics Hero Card

struct StationFormHeroCard: View {
    let tutorial: StationTutorial
    let guide: StationVisualGuide
    @Binding var selectedStepIndex: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isTourPlaying: Bool = false
    @State private var pinPulse: Bool = false

    private var activePin: FormCalloutPin? {
        guide.calloutPins.first(where: { $0.stepIndex == selectedStepIndex }) ?? guide.calloutPins.first
    }

    private var activeCueText: String {
        guard !tutorial.executionSteps.isEmpty else { return tutorial.movementStandard }
        let idx = min(max(0, selectedStepIndex), tutorial.executionSteps.count - 1)
        return tutorial.executionSteps[idx]
    }

    var body: some View {
        ChronoPanel(padding: 0) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
                        .overlay {
                            Image(guide.assetName)
                                .resizable()
                                .scaledToFill()
                        }
                        .clipped()
                        .background(SplitlineTheme.obsidian)
                        .overlay(
                            LinearGradient(
                                colors: [Color.clear, SplitlineTheme.obsidian.opacity(0.65)],
                                startPoint: .center,
                                endPoint: .bottom
                            )
                        )
                        .overlay(reticleCorners)
                        .overlay(
                            GeometryReader { geo in
                                ForEach(guide.calloutPins) { pin in
                                    let isSelected = pin.stepIndex == selectedStepIndex
                                    Button {
                                        isTourPlaying = false
                                        withAnimation(.snappy(duration: 0.2)) {
                                            selectedStepIndex = pin.stepIndex
                                        }
                                    } label: {
                                        ZStack {
                                            if isSelected {
                                                Circle()
                                                    .strokeBorder(SplitlineTheme.volt.opacity(reduceMotion ? 0.35 : (pinPulse ? 0.0 : 0.55)), lineWidth: 2)
                                                    .frame(width: 34, height: 34)
                                                    .scaleEffect(reduceMotion ? 1.0 : (pinPulse ? 1.4 : 0.9))
                                                Circle()
                                                    .fill(SplitlineTheme.volt.opacity(0.28))
                                                    .frame(width: 34, height: 34)
                                            }
                                            Text(String(format: "%02d", pin.stepIndex + 1))
                                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                                .foregroundStyle(isSelected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                                .frame(width: 24, height: 24)
                                                .background(isSelected ? SplitlineTheme.volt : SplitlineTheme.obsidian.opacity(0.92))
                                                .clipShape(Circle())
                                                .overlay(
                                                    Circle().strokeBorder(
                                                        isSelected ? SplitlineTheme.volt : SplitlineTheme.chalk.opacity(0.75),
                                                        lineWidth: isSelected ? 1.5 : 1.0
                                                    )
                                                )
                                                .shadow(color: Color.black.opacity(0.7), radius: 4, y: 2)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .position(
                                        x: geo.size.width * pin.x,
                                        y: geo.size.height * pin.y
                                    )
                                }
                            }
                        )

                    HStack {
                        MicroLabel("FORM BLUEPRINT · TAP PINS", color: SplitlineTheme.volt)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(SplitlineTheme.obsidian.opacity(0.82))
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        Spacer()
                        if guide.calloutPins.count > 1 {
                            Button {
                                isTourPlaying.toggle()
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: isTourPlaying ? "pause.fill" : "play.fill")
                                        .font(.system(size: 8.5, weight: .bold))
                                    Text(isTourPlaying ? "PAUSE TOUR" : "AUTO TOUR")
                                        .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                                }
                                .foregroundStyle(isTourPlaying ? SplitlineTheme.obsidian : SplitlineTheme.volt)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(isTourPlaying ? SplitlineTheme.volt : SplitlineTheme.obsidian.opacity(0.86))
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule()
                                        .strokeBorder(SplitlineTheme.volt.opacity(0.45), lineWidth: 0.75)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(10)
                }

                VStack(alignment: .leading, spacing: 10) {
                    if let pin = activePin {
                        HStack(spacing: 8) {
                            Text(String(format: "%02d · %@", pin.stepIndex + 1, pin.tag))
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.obsidian)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(SplitlineTheme.volt)
                                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))

                            Spacer()

                            HStack(spacing: 4) {
                                ForEach(guide.calloutPins) { p in
                                    Button {
                                        isTourPlaying = false
                                        withAnimation(.snappy(duration: 0.2)) {
                                            selectedStepIndex = p.stepIndex
                                        }
                                    } label: {
                                        Circle()
                                            .fill(p.stepIndex == selectedStepIndex ? SplitlineTheme.volt : SplitlineTheme.hairlineStrong)
                                            .frame(width: 7, height: 7)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Text(activeCueText)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HairlineDivider()

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            MicroLabel("PRIMARY:")
                            ForEach(guide.focusMuscles, id: \.self) { muscle in
                                StatusBadge(text: muscle, tint: SplitlineTheme.cyan)
                            }
                        }
                    }
                }
                .padding(14)
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) {
                pinPulse = true
            }
        }
        .task(id: "\(guide.id)-\(isTourPlaying)-\(reduceMotion)") {
            guard isTourPlaying && !reduceMotion && guide.calloutPins.count > 1 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.2))
                guard !Task.isCancelled else { break }
                let pins = guide.calloutPins.sorted { $0.stepIndex < $1.stepIndex }
                let currentPos = pins.firstIndex(where: { $0.stepIndex == selectedStepIndex }) ?? 0
                let nextPin = pins[(currentPos + 1) % pins.count]
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    selectedStepIndex = nextPin.stepIndex
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selectedStepIndex)
    }

    private var reticleCorners: some View {
        Canvas { ctx, size in
            let len: CGFloat = 10
            let inset: CGFloat = 8
            var path = Path()
            // Top-left
            path.move(to: CGPoint(x: inset, y: inset + len))
            path.addLine(to: CGPoint(x: inset, y: inset))
            path.addLine(to: CGPoint(x: inset + len, y: inset))
            // Top-right
            path.move(to: CGPoint(x: size.width - inset - len, y: inset))
            path.addLine(to: CGPoint(x: size.width - inset, y: inset))
            path.addLine(to: CGPoint(x: size.width - inset, y: inset + len))
            // Bottom-left
            path.move(to: CGPoint(x: inset, y: size.height - inset - len))
            path.addLine(to: CGPoint(x: inset, y: size.height - inset))
            path.addLine(to: CGPoint(x: inset + len, y: size.height - inset))
            // Bottom-right
            path.move(to: CGPoint(x: size.width - inset - len, y: size.height - inset))
            path.addLine(to: CGPoint(x: size.width - inset, y: size.height - inset))
            path.addLine(to: CGPoint(x: size.width - inset, y: size.height - inset - len))
            ctx.stroke(path, with: .color(Color.white.opacity(0.2)), lineWidth: 1)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Interactive Pass vs. No-Rep Standard Schematic

struct FormPassVsNoRepCard: View {
    let guide: StationVisualGuide
    let useMetric: Bool

    @State private var showNoRep: Bool = false

    private var activeTint: Color {
        showNoRep ? SplitlineTheme.ember : SplitlineTheme.mint
    }

    var body: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    MicroLabel("JUDGE STANDARD", color: activeTint)
                    Spacer()
                    Text(guide.standardComparison.ruleBadge)
                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    StatusBadge(
                        text: showNoRep ? "NO-REP" : "CLEAN REP",
                        tint: activeTint,
                        filled: true
                    )
                }

                HStack(spacing: 6) {
                    togglePill(title: "VALID FORM", icon: "checkmark.circle.fill", isActive: !showNoRep, tint: SplitlineTheme.mint) {
                        withAnimation(.snappy(duration: 0.2)) { showNoRep = false }
                    }
                    togglePill(title: "NO-REP TRAP", icon: "xmark.octagon.fill", isActive: showNoRep, tint: SplitlineTheme.ember) {
                        withAnimation(.snappy(duration: 0.2)) { showNoRep = true }
                    }
                }

                Canvas { ctx, size in
                    drawBackgroundGrid(ctx: &ctx, size: size)
                    drawStationSchematic(ctx: &ctx, size: size, station: guide.station, isNoRep: showNoRep)
                }
                .frame(height: 164)
                .background(SplitlineTheme.obsidian)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(activeTint.opacity(0.45), lineWidth: 1)
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(showNoRep ? guide.standardComparison.noRepHeadline : guide.standardComparison.validHeadline)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(activeTint)
                    Text(showNoRep ? guide.standardComparison.noRepCue : guide.standardComparison.validCue)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: showNoRep)
    }

    private func togglePill(title: String, icon: String, isActive: Bool, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption2.weight(.bold))
                Text(title)
                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
            }
            .foregroundStyle(isActive ? SplitlineTheme.obsidian : SplitlineTheme.slate)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(isActive ? tint : SplitlineTheme.obsidian)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isActive ? tint : SplitlineTheme.hairline, lineWidth: 0.75)
            )
        }
        .buttonStyle(ChronoPressStyle())
    }

    private func drawBackgroundGrid(ctx: inout GraphicsContext, size: CGSize) {
        var grid = Path()
        let step: CGFloat = 18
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
        ctx.stroke(grid, with: .color(Color.white.opacity(0.04)), lineWidth: 0.5)
    }

    private func drawStationSchematic(
        ctx: inout GraphicsContext,
        size: CGSize,
        station: HybridStation,
        isNoRep: Bool
    ) {
        let w = size.width
        let h = size.height
        let floorY = h - 22
        let statusColor = isNoRep ? SplitlineTheme.ember : SplitlineTheme.mint
        let chalk = SplitlineTheme.chalk
        let volt = SplitlineTheme.volt

        // Floor baseline
        var floor = Path()
        floor.move(to: CGPoint(x: 14, y: floorY))
        floor.addLine(to: CGPoint(x: w - 14, y: floorY))
        ctx.stroke(floor, with: .color(chalk.opacity(0.35)), lineWidth: 1.5)

        func makeRenderer(
            heightM: CGFloat = 1.95,
            widthM: CGFloat = 2.60,
            offsetX: CGFloat = 0.05,
            muscles: Set<DummyMuscleZone>
        ) -> SideProfileDummyRenderer {
            SideProfileDummyRenderer(
                size: size,
                floorY: floorY,
                stageHeightMeters: heightM,
                stageWidthMeters: widthM,
                stageOffsetX: offsetX,
                facing: 1.0,
                primaryMuscles: muscles,
                secondaryMuscles: [],
                accentTint: statusColor,
                showMuscles: true,
                isFaultFrame: isNoRep,
                compactMode: false
            )
        }

        switch station {
        case .skiErg:
            let renderer = makeRenderer(heightM: 2.15, widthM: 2.75, offsetX: 0.15, muscles: [.upperBack, .core])
            let pose = DummyPose.solved(
                from: isNoRep
                    ? DummyKinematicState(
                        hip: CGPoint(x: -0.58, y: 0.88),
                        trunkAngleDeg: 10,
                        nearAnkle: CGPoint(x: -0.50, y: 0.11),
                        nearFootAngleDeg: 16,
                        farAnkle: CGPoint(x: -0.66, y: 0.08),
                        nearHand: CGPoint(x: -0.25, y: 1.18)
                    )
                    : DummyKinematicState(
                        hip: CGPoint(x: -0.20, y: 0.76),
                        trunkAngleDeg: 34,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.05, y: 0.08),
                        nearHand: CGPoint(x: 0.10, y: 1.05)
                    )
            )
            // Erg Mat Zone (-0.28m .. +0.32m)
            let matLeft = renderer.point(CGPoint(x: -0.28, y: 0.0))
            let matRight = renderer.point(CGPoint(x: 0.34, y: 0.0))
            var matLine = Path()
            matLine.move(to: matLeft)
            matLine.addLine(to: matRight)
            ctx.stroke(matLine, with: .color(volt.opacity(0.8)), lineWidth: 3)

            ExerciseMotionLibrary.drawBackgroundProps(ctx: &ctx, pattern: .skiPull, propStyle: .skiErgTower, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)
            renderer.draw(ctx: &ctx, pose: pose, formGuides: [])
            ExerciseMotionLibrary.drawForegroundProps(ctx: &ctx, pattern: .skiPull, propStyle: .skiErgTower, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)

            let monPt = renderer.point(CGPoint(x: 0.82, y: 1.55))
            let monRect = CGRect(x: monPt.x - 36, y: monPt.y - 18, width: 72, height: 34)
            ctx.fill(Path(roundedRect: monRect, cornerRadius: 5), with: .color(SplitlineTheme.surfaceElevated))
            ctx.stroke(Path(roundedRect: monRect, cornerRadius: 5), with: .color(statusColor), lineWidth: 1.4)
            ctx.draw(
                Text(isNoRep ? "0003 m" : "0000 m").font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: monRect.midX, y: monRect.midY)
            )
            ctx.draw(
                Text(isNoRep ? "EXIT EARLY" : "STAY ON MAT").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: (matLeft.x + matRight.x) * 0.5 - (isNoRep ? 36 : 0), y: floorY + 12)
            )

        case .row:
            let renderer = makeRenderer(heightM: 1.60, widthM: 2.65, offsetX: 0.18, muscles: [.quads, .upperBack])
            let pose = DummyPose.solved(
                from: isNoRep
                    ? DummyKinematicState(
                        hip: CGPoint(x: -0.35, y: 0.72),
                        trunkAngleDeg: 14,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: 0.15, y: 0.08),
                        farAnkle: CGPoint(x: -0.15, y: 0.08),
                        nearHand: CGPoint(x: -0.10, y: 0.90)
                    )
                    : DummyKinematicState(
                        hip: CGPoint(x: -0.32, y: 0.36),
                        trunkAngleDeg: -14,
                        nearAnkle: CGPoint(x: 0.54, y: 0.24),
                        nearFootAngleDeg: -52,
                        nearHand: CGPoint(x: -0.16, y: 0.70)
                    )
            )
            ExerciseMotionLibrary.drawBackgroundProps(ctx: &ctx, pattern: .ergRow, propStyle: .ergRower, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)
            renderer.draw(ctx: &ctx, pose: pose, formGuides: [])
            ExerciseMotionLibrary.drawForegroundProps(ctx: &ctx, pattern: .ergRow, propStyle: .ergRower, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)

            let monPt = renderer.point(CGPoint(x: 0.98, y: 1.08))
            let monRect = CGRect(x: monPt.x - 36, y: monPt.y - 17, width: 72, height: 32)
            ctx.fill(Path(roundedRect: monRect, cornerRadius: 5), with: .color(SplitlineTheme.surfaceElevated))
            ctx.stroke(Path(roundedRect: monRect, cornerRadius: 5), with: .color(statusColor), lineWidth: 1.4)
            ctx.draw(
                Text(isNoRep ? "0003 m" : "0000 m").font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: monRect.midX, y: monRect.midY)
            )
            ctx.draw(
                Text(isNoRep ? "STOOD EARLY" : "FINISH ON SEAT").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: renderer.point(pose.hip).x, y: floorY + 12)
            )

        case .sledPush:
            let renderer = makeRenderer(heightM: 1.80, widthM: 2.85, offsetX: isNoRep ? 0.10 : 0.25, muscles: [.quads, .glutes])
            let sledShift: CGFloat = isNoRep ? -0.35 : 0.12
            let pose = DummyPose.solved(
                from: isNoRep
                    ? DummyKinematicState(
                        hip: CGPoint(x: -0.15 + sledShift, y: 0.85),
                        trunkAngleDeg: 18,
                        lumbarFlexionDeg: 22,
                        nearAnkle: CGPoint(x: -0.30 + sledShift, y: 0.08),
                        farAnkle: CGPoint(x: -0.08 + sledShift, y: 0.08),
                        nearHand: CGPoint(x: 0.42 + sledShift, y: 1.15)
                    )
                    : DummyKinematicState(
                        hip: CGPoint(x: -0.15 + sledShift, y: 0.78),
                        trunkAngleDeg: 45,
                        nearAnkle: CGPoint(x: -0.60 + sledShift, y: 0.14),
                        nearFootAngleDeg: 38,
                        farAnkle: CGPoint(x: -0.18 + sledShift, y: 0.15),
                        nearHand: CGPoint(x: 0.46 + sledShift, y: 0.94)
                    )
            )

            // Judge turn line at x = +0.76m
            let lineTop = renderer.point(CGPoint(x: 0.76, y: 1.60))
            let lineBot = renderer.point(CGPoint(x: 0.76, y: -0.05))
            var turnLine = Path()
            turnLine.move(to: lineTop)
            turnLine.addLine(to: lineBot)
            ctx.stroke(turnLine, with: .color(chalk), style: StrokeStyle(lineWidth: 2.2, dash: [5, 3]))

            // Synchronized sled chassis at sledShift
            let sledBack = renderer.point(CGPoint(x: 0.46 + sledShift, y: 0.02))
            let sledFront = renderer.point(CGPoint(x: 0.92 + sledShift, y: 0.02))
            var sled = Path()
            sled.move(to: sledBack)
            sled.addLine(to: sledFront)
            sled.move(to: renderer.point(CGPoint(x: 0.50 + sledShift, y: 0.02)))
            sled.addLine(to: renderer.point(pose.nearHand))
            sled.addLine(to: renderer.point(CGPoint(x: pose.nearHand.x + 0.04, y: pose.nearHand.y + 0.22)))
            ctx.stroke(sled, with: .color(statusColor), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

            renderer.draw(ctx: &ctx, pose: pose, formGuides: isNoRep ? [] : [.driveAngleArc(targetDeg: 45)])
            ctx.draw(
                Text(useMetric ? "12.5m LINE" : "41ft LINE").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(chalk),
                at: CGPoint(x: lineTop.x, y: 14)
            )
            ctx.draw(
                Text(isNoRep ? "SHORT OF LINE" : "CLEARS LINE").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: (sledBack.x + sledFront.x) * 0.5, y: floorY + 12)
            )

        case .sledPull:
            let renderer = makeRenderer(heightM: 1.85, widthM: 2.65, offsetX: -0.05, muscles: [.upperBack, .armsGrip])
            let pose = DummyPose.solved(
                from: isNoRep
                    ? DummyKinematicState(
                        hip: CGPoint(x: -0.50, y: 0.86),
                        trunkAngleDeg: 10,
                        lumbarFlexionDeg: 22,
                        nearAnkle: CGPoint(x: -0.68, y: 0.08),
                        farAnkle: CGPoint(x: -0.32, y: 0.08),
                        nearHand: CGPoint(x: -0.02, y: 1.12)
                    )
                    : DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.74),
                        trunkAngleDeg: -8,
                        nearAnkle: CGPoint(x: -0.36, y: 0.08),
                        farAnkle: CGPoint(x: 0.08, y: 0.08),
                        nearHand: CGPoint(x: 0.28, y: 1.02)
                    )
            )

            // Judge Athlete Box (-0.48m .. +0.34m)
            let boxL = renderer.point(CGPoint(x: -0.48, y: 0.0)).x
            let boxR = renderer.point(CGPoint(x: 0.34, y: 0.0)).x
            var boxPath = Path()
            boxPath.addRect(CGRect(x: boxL, y: floorY - 3, width: boxR - boxL, height: 6))
            ctx.stroke(boxPath, with: .color(chalk.opacity(0.8)), lineWidth: 1.8)

            ExerciseMotionLibrary.drawBackgroundProps(ctx: &ctx, pattern: .sledRopePull, propStyle: .sledRope, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)
            renderer.draw(ctx: &ctx, pose: pose, formGuides: [])
            ExerciseMotionLibrary.drawForegroundProps(ctx: &ctx, pattern: .sledRopePull, propStyle: .sledRope, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)

            ctx.draw(
                Text(isNoRep ? "HEEL OUTSIDE BOX" : "BOTH FEET INSIDE").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: (boxL + boxR) * 0.5, y: floorY + 12)
            )

        case .burpeeBroadJump:
            let renderer = makeRenderer(heightM: 1.85, widthM: 2.65, offsetX: 0.05, muscles: [.quads, .core])
            let pose = DummyPose.solved(
                from: isNoRep
                    ? DummyKinematicState(
                        hip: CGPoint(x: 0.08, y: 0.58),
                        trunkAngleDeg: 40,
                        lumbarFlexionDeg: 16,
                        nearAnkle: CGPoint(x: 0.22, y: 0.08),
                        farAnkle: CGPoint(x: 0.14, y: 0.08),
                        nearHand: CGPoint(x: 0.36, y: 0.72)
                    )
                    : DummyKinematicState(
                        hip: CGPoint(x: -0.26, y: 0.56),
                        trunkAngleDeg: 44,
                        nearAnkle: CGPoint(x: -0.14, y: 0.08),
                        farAnkle: CGPoint(x: -0.18, y: 0.08),
                        nearHand: CGPoint(x: 0.04, y: 0.80)
                    )
            )
            // Hand takeoff boundary line at x = +0.06m
            let lineX = renderer.point(CGPoint(x: 0.06, y: 0)).x
            var handLine = Path()
            handLine.move(to: CGPoint(x: lineX, y: 22))
            handLine.addLine(to: CGPoint(x: lineX, y: floorY + 6))
            ctx.stroke(handLine, with: .color(chalk), style: StrokeStyle(lineWidth: 2, dash: [4, 3]))

            renderer.draw(
                ctx: &ctx,
                pose: pose,
                formGuides: isNoRep ? [] : [
                    .trajectoryArc(startM: CGPoint(x: -0.12, y: 0.60), controlM: CGPoint(x: 0.32, y: 1.25), endM: CGPoint(x: 0.75, y: 0.45))
                ]
            )
            ctx.draw(
                Text("HAND LINE").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(chalk),
                at: CGPoint(x: lineX, y: 13)
            )
            ctx.draw(
                Text(isNoRep ? "STEPPED PAST HAND LINE" : "FEET BEHIND LINE · 2-FOOT LEAP").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: w * 0.5, y: floorY + 12)
            )

        case .farmersCarry:
            let renderer = makeRenderer(heightM: 1.98, widthM: 2.50, offsetX: 0.10, muscles: [.armsGrip, .core])
            let pose = DummyPose.solved(
                from: isNoRep
                    ? DummyKinematicState(
                        hip: CGPoint(x: -0.08, y: 0.82),
                        trunkAngleDeg: 26,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: 0.06, y: 0.08),
                        farAnkle: CGPoint(x: -0.14, y: 0.08),
                        nearHand: CGPoint(x: 0.36, y: 0.86)
                    )
                    : DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.74),
                        trunkAngleDeg: 8,
                        nearAnkle: CGPoint(x: 0.04, y: 0.08),
                        farAnkle: CGPoint(x: -0.06, y: 0.08),
                        nearHand: CGPoint(x: 0.06, y: 0.40)
                    )
            )
            ExerciseMotionLibrary.drawBackgroundProps(ctx: &ctx, pattern: .farmersWalk, propStyle: .kettlebells, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)
            renderer.draw(ctx: &ctx, pose: pose, formGuides: [])
            ExerciseMotionLibrary.drawForegroundProps(ctx: &ctx, pattern: .farmersWalk, propStyle: .kettlebells, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)

            if isNoRep {
                let bellPt = renderer.point(CGPoint(x: 0.58, y: 0.14))
                let arcStart = renderer.point(pose.nearHand)
                var dropArc = Path()
                dropArc.move(to: arcStart)
                dropArc.addQuadCurve(to: bellPt, control: CGPoint(x: (arcStart.x + bellPt.x) * 0.5, y: arcStart.y - 14))
                ctx.stroke(dropArc, with: .color(statusColor), style: StrokeStyle(lineWidth: 1.6, dash: [3, 3]))
            }
            ctx.draw(
                Text(isNoRep ? "TOSS / DROP PENALTY" : "CONTROLLED TIDY SET-DOWN").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: w * 0.5, y: floorY + 12)
            )

        case .sandbagLunges:
            let renderer = makeRenderer(heightM: 1.85, widthM: 2.55, offsetX: 0.0, muscles: [.quads, .glutes])
            let pose = DummyPose.solved(
                from: isNoRep
                    ? DummyKinematicState(
                        hip: CGPoint(x: 0.02, y: 0.62),
                        trunkAngleDeg: 26,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: 0.24, y: 0.08),
                        farAnkle: CGPoint(x: -0.30, y: 0.16),
                        farFootAngleDeg: 45,
                        nearHand: CGPoint(x: 0.02, y: 1.06)
                    )
                    : DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.46),
                        trunkAngleDeg: 5,
                        nearAnkle: CGPoint(x: 0.30, y: 0.08),
                        farAnkle: CGPoint(x: -0.44, y: 0.13),
                        farFootAngleDeg: 62,
                        nearHand: CGPoint(x: -0.02, y: 0.94)
                    )
            )
            ExerciseMotionLibrary.drawBackgroundProps(ctx: &ctx, pattern: .walkingLunge, propStyle: .sandbag, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)
            renderer.draw(ctx: &ctx, pose: pose, formGuides: [.verticalShinPlumb], faultPointMetric: isNoRep ? pose.farKnee : nil)
            ExerciseMotionLibrary.drawForegroundProps(ctx: &ctx, pattern: .walkingLunge, propStyle: .sandbag, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)

            let backKneeScreen = renderer.point(pose.farKnee)
            let ring = CGRect(x: backKneeScreen.x - 14, y: floorY - 5, width: 28, height: 10)
            ctx.stroke(Path(ellipseIn: ring), with: .color(statusColor), lineWidth: 1.5)
            ctx.draw(
                Text(isNoRep ? (useMetric ? "2cm GAP · NO REP" : "1in GAP · NO REP") : "CLEAN KNEE TOUCH").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: w * 0.5, y: floorY + 12)
            )

        case .wallBalls:
            let renderer = makeRenderer(heightM: 2.55, widthM: 2.50, offsetX: 0.14, muscles: [.quads, .shoulders])
            let pose = DummyPose.solved(
                from: isNoRep
                    ? DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.66),
                        trunkAngleDeg: 32,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: -0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.16, y: 0.94)
                    )
                    : DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.43),
                        trunkAngleDeg: 22,
                        nearAnkle: CGPoint(x: -0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.10, y: 1.00)
                    )
            )
            ExerciseMotionLibrary.drawBackgroundProps(ctx: &ctx, pattern: .wallBallThruster, propStyle: .wallBallRig, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)
            renderer.draw(ctx: &ctx, pose: pose, formGuides: [.squatDepthLaser], faultPointMetric: isNoRep ? pose.hip : nil)
            ExerciseMotionLibrary.drawForegroundProps(ctx: &ctx, pattern: .wallBallThruster, propStyle: .wallBallRig, pose: pose, renderer: renderer, accent: statusColor, cycleProgress: 0.5, compact: false)

            ctx.draw(
                Text(isNoRep ? "SHALLOW HIP · NO REP" : "HIP BELOW KNEE · VALID REP").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: w * 0.42, y: floorY + 12)
            )
        }
    }
}

// MARK: - Interactive HYROX Course Flow Schematic (1 km -> Roxzone -> Station)

struct HyroxCourseMapCard: View {
    let division: RaceDivision
    let useMetric: Bool
    let onSelectStation: (HybridStation) -> Void

    var body: some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("HYROX ARENA LOOP FLOW", color: SplitlineTheme.cyan)
                    Spacer()
                    Text("REPEAT × 8")
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                }

                AnimatedArenaLoopView(useMetric: useMetric)

                Text(useMetric
                    ? "Each lap pairs 1 km on the outer track with 1 functional station in the center."
                    : "Each lap pairs 0.62 mi on the outer track with 1 functional station in the center.")
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)

                HairlineDivider()

                MicroLabel("TAP ANY STATION TO PREVIEW")

                LazyVGrid(columns: [GridItem(.flexible(minimum: 0), spacing: 8), GridItem(.flexible(minimum: 0), spacing: 8)], spacing: 8) {
                    ForEach(HybridStation.allCases) { station in
                        let guide = StationVisualGuideEngine.guide(for: station, division: division, useMetric: useMetric)
                        Button {
                            onSelectStation(station)
                        } label: {
                            ZStack(alignment: .bottomLeading) {
                                Color.clear
                                    .frame(height: 76)
                                    .frame(maxWidth: .infinity)
                                    .overlay {
                                        Image(guide.assetName)
                                            .resizable()
                                            .scaledToFill()
                                    }
                                    .clipped()

                                LinearGradient(
                                    colors: [
                                        SplitlineTheme.obsidian.opacity(0.15),
                                        SplitlineTheme.obsidian.opacity(0.92)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )

                                HStack(alignment: .bottom, spacing: 6) {
                                    Text(String(format: "%02d", station.rawValue))
                                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.obsidian)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(SplitlineTheme.volt)
                                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))

                                    Text(station.shortName)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.76)

                                    Spacer(minLength: 0)
                                }
                                .padding(8)
                            }
                            .frame(height: 76)
                            .frame(minWidth: 0, maxWidth: .infinity)
                            .background(SplitlineTheme.obsidian)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(SplitlineTheme.hairlineStrong, lineWidth: 0.75)
                            )
                        }
                        .buttonStyle(ChronoPressStyle())
                    }
                }
            }
        }
    }
}

// MARK: - Compact Station Card Thumbnail

struct StationThumbnailBadge: View {
    let guide: StationVisualGuide
    let orderNumber: Int

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .frame(width: 78, height: 50)
                .overlay {
                    Image(guide.assetName)
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
                .background(SplitlineTheme.obsidian)
                .overlay(
                    LinearGradient(
                        colors: [Color.clear, SplitlineTheme.obsidian.opacity(0.75)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            Text(String(format: "%02d", orderNumber))
                .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                .foregroundStyle(SplitlineTheme.obsidian)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(SplitlineTheme.volt)
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                .padding(4)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(SplitlineTheme.hairlineStrong, lineWidth: 0.75)
        )
    }
}
