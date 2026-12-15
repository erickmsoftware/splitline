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
                    Image(guide.assetName)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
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
                .frame(height: 132)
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
        floor.move(to: CGPoint(x: 16, y: floorY))
        floor.addLine(to: CGPoint(x: w - 16, y: floorY))
        ctx.stroke(floor, with: .color(chalk.opacity(0.35)), lineWidth: 1.5)

        switch station {
        case .skiErg, .row:
            // Erg monitor + athlete mat boundary
            let monRect = CGRect(x: w * 0.56, y: 24, width: 92, height: 48)
            ctx.fill(Path(roundedRect: monRect, cornerRadius: 6), with: .color(SplitlineTheme.surfaceElevated))
            ctx.stroke(Path(roundedRect: monRect, cornerRadius: 6), with: .color(statusColor), lineWidth: 1.5)

            let screenText = Text(isNoRep ? "0003 m" : "0000 m")
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(statusColor)
            ctx.draw(screenText, at: CGPoint(x: monRect.midX, y: monRect.midY))

            // Mat box & foot position
            let mat = CGRect(x: w * 0.16, y: floorY - 6, width: w * 0.34, height: 6)
            ctx.stroke(Path(mat), with: .color(volt.opacity(0.7)), lineWidth: 1.5)
            let footX: CGFloat = isNoRep ? w * 0.10 : w * 0.31
            let foot = CGRect(x: footX, y: floorY - 14, width: 18, height: 8)
            ctx.fill(Path(roundedRect: foot, cornerRadius: 3), with: .color(statusColor))
            let footLabel = Text(isNoRep ? "EXIT EARLY" : "STAY ON MAT")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundColor(statusColor)
            ctx.draw(footLabel, at: CGPoint(x: foot.midX + (isNoRep ? 10 : 0), y: floorY - 26))

        case .sledPush:
            let turnX = w * 0.72
            var turnLine = Path()
            turnLine.move(to: CGPoint(x: turnX, y: 26))
            turnLine.addLine(to: CGPoint(x: turnX, y: floorY + 8))
            ctx.stroke(turnLine, with: .color(chalk), style: StrokeStyle(lineWidth: 2.5, dash: [5, 3]))
            ctx.draw(
                Text(useMetric ? "12.5m LINE" : "41ft LINE").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundColor(chalk),
                at: CGPoint(x: turnX, y: 18)
            )

            // Sled runners + poles
            let sledLeft: CGFloat = isNoRep ? turnX - 72 : turnX - 42
            let sledRight = sledLeft + 62
            var sled = Path()
            sled.move(to: CGPoint(x: sledLeft, y: floorY - 4))
            sled.addLine(to: CGPoint(x: sledRight, y: floorY - 4))
            sled.move(to: CGPoint(x: sledLeft + 10, y: floorY - 4))
            sled.addLine(to: CGPoint(x: sledLeft + 10, y: floorY - 52))
            ctx.stroke(sled, with: .color(statusColor), lineWidth: 3)

            // Front plate indicator
            let marker = CGRect(x: sledRight - 4, y: floorY - 14, width: 8, height: 10)
            ctx.fill(Path(marker), with: .color(statusColor))
            ctx.draw(
                Text(isNoRep ? "SHORT OF LINE" : "CLEARS LINE").font(.system(size: 9.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: w * 0.30, y: 50)
            )

        case .sledPull:
            // Athlete box rectangle on floor
            let boxLeft = w * 0.44
            let boxRight = w * 0.84
            let boxLine = CGRect(x: boxLeft, y: floorY - 8, width: boxRight - boxLeft, height: 10)
            ctx.stroke(Path(boxLine), with: .color(chalk), lineWidth: 2)
            ctx.draw(
                Text("BOX").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundColor(chalk.opacity(0.7)),
                at: CGPoint(x: boxLine.midX, y: floorY + 10)
            )

            // Rope line
            var rope = Path()
            rope.move(to: CGPoint(x: 28, y: floorY - 28))
            rope.addLine(to: CGPoint(x: boxLeft + 46, y: floorY - 42))
            ctx.stroke(rope, with: .color(volt), lineWidth: 2)

            // Athlete feet: inside vs stepping over white line
            let frontFootX = isNoRep ? boxRight - 2 : boxRight - 28
            let shoe = CGRect(x: frontFootX, y: floorY - 14, width: 20, height: 9)
            ctx.fill(Path(roundedRect: shoe, cornerRadius: 3), with: .color(statusColor))
            ctx.draw(
                Text(isNoRep ? "HEEL OUT!" : "FEET INSIDE").font(.system(size: 9.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: boxLeft + 52, y: 38)
            )

        case .burpeeBroadJump:
            let handLineX = w * 0.42
            var handMark = Path()
            handMark.move(to: CGPoint(x: handLineX, y: 32))
            handMark.addLine(to: CGPoint(x: handLineX, y: floorY + 6))
            ctx.stroke(handMark, with: .color(chalk), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
            ctx.draw(
                Text("HAND LINE").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundColor(chalk),
                at: CGPoint(x: handLineX, y: 20)
            )

            let shoeX = isNoRep ? handLineX + 12 : handLineX - 24
            let shoe = CGRect(x: shoeX, y: floorY - 10, width: 20, height: 8)
            ctx.fill(Path(roundedRect: shoe, cornerRadius: 3), with: .color(statusColor))

            var jumpArc = Path()
            jumpArc.move(to: CGPoint(x: shoeX + 10, y: floorY - 12))
            jumpArc.addQuadCurve(to: CGPoint(x: w * 0.80, y: floorY - 6), control: CGPoint(x: w * 0.62, y: 26))
            ctx.stroke(jumpArc, with: .color(isNoRep ? statusColor : volt), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            ctx.draw(
                Text(isNoRep ? "FOOT PAST HANDS" : "2-FOOT TAKEOFF").font(.system(size: 9.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: w * 0.22, y: 54)
            )

        case .farmersCarry:
            // Controlled upright vs forward dropped kettlebells
            let midX = w * 0.46
            var plumb = Path()
            plumb.move(to: CGPoint(x: midX, y: 22))
            plumb.addLine(to: CGPoint(x: midX, y: floorY))
            ctx.stroke(plumb, with: .color(volt.opacity(0.65)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))

            let bellCenter = CGPoint(x: isNoRep ? midX + 52 : midX, y: isNoRep ? floorY - 24 : floorY - 12)
            let bell = CGRect(x: bellCenter.x - 10, y: bellCenter.y - 10, width: 20, height: 20)
            ctx.fill(Path(ellipseIn: bell), with: .color(statusColor))
            if isNoRep {
                var tossArc = Path()
                tossArc.move(to: CGPoint(x: midX, y: floorY - 38))
                tossArc.addQuadCurve(to: bellCenter, control: CGPoint(x: midX + 34, y: floorY - 54))
                ctx.stroke(tossArc, with: .color(statusColor), style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
            }
            ctx.draw(
                Text(isNoRep ? "TOSS / DROP" : "TIDY SET-DOWN").font(.system(size: 9.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: w * 0.24, y: 44)
            )

        case .sandbagLunges:
            let kneeX = w * 0.46
            let kneeY = isNoRep ? floorY - 16 : floorY - 4
            // Vertical torso line
            var torso = Path()
            torso.move(to: CGPoint(x: kneeX, y: 24))
            torso.addLine(to: CGPoint(x: kneeX, y: kneeY))
            ctx.stroke(torso, with: .color(chalk), lineWidth: 2.5)

            // Knee circle & target
            let kneeDot = CGRect(x: kneeX - 7, y: kneeY - 7, width: 14, height: 14)
            ctx.fill(Path(ellipseIn: kneeDot), with: .color(statusColor))

            if isNoRep {
                let gapLabel = Text(useMetric ? "2cm GAP!" : "1in GAP!")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(statusColor)
                ctx.draw(gapLabel, at: CGPoint(x: kneeX + 58, y: floorY - 14))
            } else {
                let ring = CGRect(x: kneeX - 14, y: floorY - 5, width: 28, height: 10)
                ctx.stroke(Path(ellipseIn: ring), with: .color(volt), lineWidth: 1.5)
                ctx.draw(
                    Text("CLEAN TOUCH").font(.system(size: 9.5, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                    at: CGPoint(x: kneeX + 66, y: floorY - 18)
                )
            }

        case .wallBalls:
            let parallelY = floorY - 38
            // Knee top & hip crease depth line
            var depthLine = Path()
            depthLine.move(to: CGPoint(x: 24, y: parallelY))
            depthLine.addLine(to: CGPoint(x: w * 0.60, y: parallelY))
            ctx.stroke(depthLine, with: .color(volt.opacity(0.8)), style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
            ctx.draw(
                Text("KNEE TOP").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(volt),
                at: CGPoint(x: 62, y: parallelY - 9)
            )

            let hipY = isNoRep ? parallelY - 16 : parallelY + 12
            let hipDot = CGRect(x: w * 0.34 - 8, y: hipY - 8, width: 16, height: 16)
            ctx.fill(Path(ellipseIn: hipDot), with: .color(statusColor))
            ctx.draw(
                Text(isNoRep ? "SHALLOW HIP" : "HIP < KNEE").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundColor(statusColor),
                at: CGPoint(x: w * 0.34, y: hipY + (isNoRep ? -16 : 16))
            )

            // Target circle on rig right
            let rigX = w * 0.80
            var rig = Path()
            rig.move(to: CGPoint(x: rigX, y: 14))
            rig.addLine(to: CGPoint(x: rigX, y: floorY))
            ctx.stroke(rig, with: .color(chalk.opacity(0.6)), lineWidth: 3)

            let targetCenter = CGPoint(x: rigX - 10, y: 40)
            ctx.stroke(Path(ellipseIn: CGRect(x: targetCenter.x - 14, y: targetCenter.y - 14, width: 28, height: 28)), with: .color(chalk), lineWidth: 1.5)
            let hitY = isNoRep ? targetCenter.y + 22 : targetCenter.y
            ctx.fill(Path(ellipseIn: CGRect(x: targetCenter.x - 7, y: hitY - 7, width: 14, height: 14)), with: .color(statusColor))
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

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(HybridStation.allCases) { station in
                        let guide = StationVisualGuideEngine.guide(for: station, division: division, useMetric: useMetric)
                        Button {
                            onSelectStation(station)
                        } label: {
                            ZStack(alignment: .bottomLeading) {
                                Image(guide.assetName)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(height: 76)
                                    .frame(maxWidth: .infinity)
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
                                        .minimumScaleFactor(0.8)

                                    Spacer(minLength: 0)
                                }
                                .padding(8)
                            }
                            .frame(height: 76)
                            .frame(maxWidth: .infinity)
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
            Image(guide.assetName)
                .resizable()
                .scaledToFill()
                .frame(width: 78, height: 50)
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
