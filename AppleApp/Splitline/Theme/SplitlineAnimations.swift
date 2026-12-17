import SplitlineCore
import SwiftUI

// MARK: - Animated Progress Ring

struct AnimatedProgressRing: View {
    let progress: Double
    let tint: Color
    var size: CGFloat = 68
    var lineWidth: CGFloat = 6.5
    let centerText: String
    var centerSubtext: String? = nil
    var caption: String? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animatedProgress: Double = 0

    private var clampedTarget: Double {
        min(1.0, max(0.04, progress))
    }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: lineWidth)
                    .frame(width: size, height: size)

                Circle()
                    .trim(from: 0, to: animatedProgress)
                    .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: size, height: size)
                    .shadow(color: tint.opacity(0.28), radius: 6)

                VStack(spacing: -1) {
                    Text(centerText)
                        .font(SplitlineTheme.chronoDigits(size >= 68 ? 15 : 13, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(SplitlineTheme.chalk)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    if let centerSubtext, !centerSubtext.isEmpty {
                        Text(centerSubtext)
                            .font(SplitlineTheme.chronoDigits(8.5, weight: .semibold))
                            .foregroundStyle(SplitlineTheme.slate)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                .padding(.horizontal, 6)
            }

            if let caption, !caption.isEmpty {
                Text(caption.uppercased())
                    .font(SplitlineTheme.microHeader(9))
                    .tracking(0.8)
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .onAppear {
            if reduceMotion {
                animatedProgress = clampedTarget
            } else {
                withAnimation(.spring(response: 0.65, dampingFraction: 0.82)) {
                    animatedProgress = clampedTarget
                }
            }
        }
        .onChange(of: progress) { _, _ in
            if reduceMotion {
                animatedProgress = clampedTarget
            } else {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.84)) {
                    animatedProgress = clampedTarget
                }
            }
        }
    }
}

// MARK: - Pulsing Live Beacon

struct PulsingBeacon: View {
    var tint: Color = SplitlineTheme.volt
    var size: CGFloat = 8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(tint.opacity(reduceMotion ? 0.28 : (pulse ? 0.0 : 0.45)))
                .frame(width: size * 2.2, height: size * 2.2)
                .scaleEffect(reduceMotion ? 1.0 : (pulse ? 1.55 : 0.7))

            Circle()
                .fill(tint)
                .frame(width: size, height: size)
        }
        .frame(width: size * 2.4, height: size * 2.4)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) {
                pulse = true
            }
        }
    }
}

// MARK: - Celebration Spark Burst Overlay

struct CelebrationBurstView: View {
    let trigger: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var burstStart: Date?

    var body: some View {
        GeometryReader { _ in
            if !reduceMotion, let burstStart {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let elapsed = timeline.date.timeIntervalSince(burstStart)
                    let progress = min(1.0, max(0.0, elapsed / 0.85))
                    if elapsed < 0.88 {
                        Canvas { ctx, size in
                            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.36)
                            let colors: [Color] = [SplitlineTheme.volt, SplitlineTheme.mint, SplitlineTheme.cyan]

                            let ringRadius = 18.0 + progress * 92.0
                            let ringRect = CGRect(
                                x: center.x - ringRadius,
                                y: center.y - ringRadius,
                                width: ringRadius * 2,
                                height: ringRadius * 2
                            )
                            ctx.stroke(
                                Path(ellipseIn: ringRect),
                                with: .color(SplitlineTheme.volt.opacity((1.0 - progress) * 0.55)),
                                lineWidth: max(0.8, 3.0 * (1.0 - progress))
                            )

                            let particleCount = 16
                            for idx in 0..<particleCount {
                                let baseAngle = (Double(idx) / Double(particleCount)) * (.pi * 2.0)
                                let wobble = Double(idx % 3) * 14.0
                                let radius = (12.0 + wobble) + progress * (95.0 + wobble)
                                let x = center.x + cos(baseAngle) * radius
                                let y = center.y + sin(baseAngle) * radius + (progress * progress * 18.0)
                                let dotSize = max(2.0, 6.5 * (1.0 - progress * 0.7))
                                let color = colors[idx % colors.count].opacity(max(0, 1.0 - progress))
                                let rect = CGRect(x: x - dotSize * 0.5, y: y - dotSize * 0.5, width: dotSize, height: dotSize)
                                ctx.fill(Path(ellipseIn: rect), with: .color(color))
                            }
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, newValue in
            guard !reduceMotion, newValue > 0 else { return }
            burstStart = Date()
        }
    }
}

// MARK: - Staggered Section Reveal

private struct StaggeredAppearModifier: ViewModifier {
    let index: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .opacity(reduceMotion || isVisible ? 1.0 : 0.0)
            .offset(y: reduceMotion || isVisible ? 0 : 12)
            .onAppear {
                guard !isVisible else { return }
                if reduceMotion {
                    isVisible = true
                } else {
                    let delay = Double(min(max(0, index), 6)) * 0.045
                    withAnimation(.spring(response: 0.48, dampingFraction: 0.86).delay(delay)) {
                        isVisible = true
                    }
                }
            }
    }
}

extension View {
    func staggeredAppear(index: Int) -> some View {
        modifier(StaggeredAppearModifier(index: index))
    }
}

// MARK: - Animated Arena Track Loop Diagram

struct AnimatedArenaLoopView: View {
    var useMetric: Bool = true
    var compact: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: compact ? 8 : 10) {
            GeometryReader { geo in
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
                    let phase: Double = reduceMotion
                        ? 0.12
                        : (timeline.date.timeIntervalSinceReferenceDate / 5.2).truncatingRemainder(dividingBy: 1.0)

                    ZStack {
                        Canvas { ctx, size in
                            let insetX: CGFloat = 18
                            let insetY: CGFloat = 14
                            let trackRect = CGRect(
                                x: insetX,
                                y: insetY,
                                width: max(40, size.width - insetX * 2),
                                height: max(28, size.height - insetY * 2)
                            )
                            let corner = trackRect.height * 0.5
                            let trackPath = RoundedRectangle(cornerRadius: corner, style: .continuous).path(in: trackRect)

                            ctx.stroke(
                                trackPath,
                                with: .color(Color.white.opacity(0.10)),
                                style: StrokeStyle(lineWidth: 6, lineCap: .round)
                            )
                            ctx.stroke(
                                trackPath,
                                with: .color(SplitlineTheme.cyan.opacity(0.45)),
                                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 5])
                            )

                            let runnerPt = stadiumPoint(progress: phase, in: trackRect)
                            let glowRect = CGRect(x: runnerPt.x - 9, y: runnerPt.y - 9, width: 18, height: 18)
                            ctx.fill(Path(ellipseIn: glowRect), with: .color(SplitlineTheme.volt.opacity(0.32)))
                            let coreRect = CGRect(x: runnerPt.x - 4.5, y: runnerPt.y - 4.5, width: 9, height: 9)
                            ctx.fill(Path(ellipseIn: coreRect), with: .color(SplitlineTheme.volt))
                        }

                        HStack(spacing: 6) {
                            loopPill(code: "RUN", detail: useMetric ? "1.0 km" : "0.62 mi", tint: SplitlineTheme.cyan)
                            loopArrow
                            loopPill(code: "CHUTE", detail: "IN", tint: SplitlineTheme.amber)
                            loopArrow
                            loopPill(code: "STN", detail: "WORK", tint: SplitlineTheme.ember)
                            loopArrow
                            loopPill(code: "OUT", detail: "TRACK", tint: SplitlineTheme.volt)
                        }
                        .padding(.horizontal, 22)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
            }
            .frame(height: compact ? 74 : 88)
            .background(SplitlineTheme.surfaceInset)
            .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous)
                    .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
            )
        }
    }

    private func loopPill(code: String, detail: String, tint: Color) -> some View {
        VStack(spacing: 1) {
            Text(code)
                .font(SplitlineTheme.chronoDigits(compact ? 9.5 : 10.5, weight: .bold))
                .foregroundStyle(tint)
                .lineLimit(1)
            Text(detail)
                .font(SplitlineTheme.chronoDigits(8, weight: .semibold))
                .foregroundStyle(SplitlineTheme.slate)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 5 : 6)
        .background(SplitlineTheme.obsidian.opacity(0.88))
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(tint.opacity(0.38), lineWidth: 0.75)
        )
    }

    private var loopArrow: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 8.5, weight: .bold))
            .foregroundStyle(SplitlineTheme.slate)
    }

    private func stadiumPoint(progress: Double, in rect: CGRect) -> CGPoint {
        let r = rect.height * 0.5
        let straight = max(1, rect.width - rect.height)
        let arcLen = .pi * r
        let total = 2.0 * straight + 2.0 * arcLen
        let d = progress.truncatingRemainder(dividingBy: 1.0) * total

        if d < straight {
            return CGPoint(x: rect.minX + r + d, y: rect.minY)
        }
        let d1 = d - straight
        if d1 < arcLen {
            let theta = -.pi * 0.5 + (d1 / arcLen) * .pi
            return CGPoint(x: rect.maxX - r + cos(theta) * r, y: rect.midY + sin(theta) * r)
        }
        let d2 = d1 - arcLen
        if d2 < straight {
            return CGPoint(x: rect.maxX - r - d2, y: rect.maxY)
        }
        let d3 = d2 - straight
        let theta = .pi * 0.5 + (d3 / arcLen) * .pi
        return CGPoint(x: rect.minX + r + cos(theta) * r, y: rect.midY + sin(theta) * r)
    }
}

// MARK: - Reusable Station Hero Visual Card

struct StationHeroBannerCard: View {
    let tutorial: StationTutorial
    let guide: StationVisualGuide
    let swap: StationEquipmentSwap?
    let isMastered: Bool
    var compactCarousel: Bool = false

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .frame(
                    width: compactCarousel ? 204 : nil,
                    height: compactCarousel ? 136 : 152
                )
                .frame(maxWidth: compactCarousel ? 204 : .infinity)
                .overlay {
                    Image(guide.assetName)
                        .resizable()
                        .scaledToFill()
                }
                .clipped()

            LinearGradient(
                colors: [
                    SplitlineTheme.obsidian.opacity(0.14),
                    SplitlineTheme.obsidian.opacity(0.54),
                    SplitlineTheme.obsidian.opacity(0.96)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text(String(format: "%02d", tutorial.orderNumber))
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.obsidian)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(SplitlineTheme.volt)
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))

                    Spacer(minLength: 4)

                    HStack(spacing: 4) {
                        if let swap {
                            VariationMiniDiagramBadge(
                                pattern: swap.movementPattern,
                                propStyle: swap.propStyle,
                                isJointModified: swap.isJointModified
                            )
                            .scaleEffect(0.64, anchor: .topTrailing)
                            .frame(width: 30, height: 30)
                        }

                        if isMastered {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(SplitlineTheme.mint)
                                .padding(4)
                                .background(SplitlineTheme.obsidian.opacity(0.78))
                                .clipShape(Circle())
                        }
                    }
                }

                Spacer(minLength: 4)

                VStack(alignment: .leading, spacing: 3) {
                    Text(tutorial.station.shortName)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Text(swap?.substituteTitle ?? tutorial.officialSpec)
                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                        .foregroundStyle(swap != nil ? SplitlineTheme.mint : SplitlineTheme.amber)
                        .lineLimit(1)
                        .minimumScaleFactor(0.74)
                }
            }
            .padding(11)
        }
        .frame(
            width: compactCarousel ? 204 : nil,
            height: compactCarousel ? 136 : 152
        )
        .frame(minWidth: 0, maxWidth: compactCarousel ? 204 : .infinity)
        .background(SplitlineTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.lg, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.lg, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            isMastered ? SplitlineTheme.mint.opacity(0.65) : Color.white.opacity(0.22),
                            isMastered ? SplitlineTheme.mint.opacity(0.20) : Color.white.opacity(0.05)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: isMastered ? 1.1 : 0.85
                )
        )
    }
}
