import SwiftUI
import SplitlineCore

// MARK: - Swiss Chrono Reusable Instrument Components

struct ChronoPanel<Content: View>: View {
    var elevated: Bool = false
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = SplitlineTheme.Radius.lg
    var accentBorder: Color? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(elevated ? SplitlineTheme.surfaceElevated : SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                accentBorder?.opacity(0.45) ?? Color.white.opacity(elevated ? 0.22 : 0.13),
                                accentBorder?.opacity(0.12) ?? Color.white.opacity(0.03)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.75
                    )
            )
            .shadow(color: .black.opacity(elevated ? 0.34 : 0.16), radius: elevated ? 12 : 6, y: elevated ? 4 : 2)
    }
}

struct StatusBadge: View {
    @Environment(\.locale) private var locale
    let text: String
    var tint: Color = SplitlineTheme.volt
    var filled: Bool = false

    var body: some View {
        Text(L10n.t(text, locale: locale).uppercased())
            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
            .tracking(0.6)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .foregroundStyle(filled ? SplitlineTheme.obsidian : tint)
            .padding(.horizontal, 7)
            .padding(.vertical, 3.5)
            .background(filled ? tint : tint.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(filled ? Color.clear : tint.opacity(0.32), lineWidth: 0.5)
            )
    }
}

struct MetricWell: View {
    @Environment(\.locale) private var locale
    let label: String
    let value: String
    var detail: String? = nil
    var accent: Color = SplitlineTheme.chalk

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            MicroLabel(label)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(L10n.t(value, locale: locale))
                .font(SplitlineTheme.chronoDigits(17, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(accent)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if let detail, !detail.isEmpty {
                Text(L10n.t(detail, locale: locale))
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(SplitlineTheme.surfaceInset)
        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous)
                .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.6)
        )
    }
}

struct ChronoPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.snappy(duration: 0.14), value: configuration.isPressed)
    }
}

struct HairlineDivider: View {
    var body: some View {
        Rectangle()
            .fill(SplitlineTheme.hairline)
            .frame(height: 0.75)
    }
}

struct MicroLabel: View {
    @Environment(\.locale) private var locale
    let text: String
    var color: Color = SplitlineTheme.slate

    init(_ text: String, color: Color = SplitlineTheme.slate) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(L10n.t(text, locale: locale).uppercased())
            .font(SplitlineTheme.microHeader(10.5))
            .tracking(1.4)
            .foregroundStyle(color)
    }
}

struct DeltaPill: View {
    let seconds: TimeInterval

    private var color: Color {
        let rounded = Int(seconds.rounded())
        if rounded < 0 { return SplitlineTheme.mint }
        if rounded > 0 { return SplitlineTheme.ember }
        return SplitlineTheme.slate
    }

    var body: some View {
        Text(SplitlineFormatters.formatDelta(seconds))
            .font(SplitlineTheme.chronoDigits(12, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(color.opacity(0.35), lineWidth: 0.5)
            )
    }
}

struct SegmentCodeBadge: View {
    let kind: SegmentKind

    private var tint: Color {
        SplitlineTheme.accent(for: kind)
    }

    var body: some View {
        Text(kind.code)
            .font(SplitlineTheme.chronoDigits(11, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(tint)
            .frame(width: 38, height: 24)
            .background(tint.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(tint.opacity(0.32), lineWidth: 0.5)
            )
    }
}

struct PrecisionLoadBar: View {
    let label: String
    let value: Int
    let tint: Color
    var detail: String = ""

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                MicroLabel(label, color: SplitlineTheme.chalk.opacity(0.85))
                Spacer()
                if !detail.isEmpty {
                    Text(detail)
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                }
                Text("\(value)")
                    .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                    .contentTransition(.numericText())
            }

            GeometryReader { geo in
                let targetFraction = min(1.0, max(0.04, Double(value) / 100.0))
                let fraction = (reduceMotion || appeared) ? targetFraction : 0.04
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                        .fill(SplitlineTheme.surfaceInset)
                    RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                        .fill(tint)
                        .frame(width: max(4, geo.size.width * fraction))
                        .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.85), value: fraction)
                    // 75% race-optimal threshold notch
                    Rectangle()
                        .fill(SplitlineTheme.chalk.opacity(0.45))
                        .frame(width: 1.5, height: 10)
                        .offset(x: geo.size.width * 0.75)
                }
            }
            .frame(height: 8)
            .onAppear {
                if !appeared {
                    appeared = true
                }
            }
        }
    }
}

struct HardwareVoltButton: View {
    @Environment(\.locale) private var locale
    let title: String
    var systemImage: String? = nil
    let action: () -> Void
    @State private var tapCount = 0

    var body: some View {
        Button {
            tapCount += 1
            action()
        } label: {
            HStack(spacing: 7) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .bold))
                }
                Text(L10n.t(title, locale: locale).uppercased())
                    .font(.system(size: 13, weight: .bold))
                    .tracking(1.0)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(SplitlineTheme.obsidian)
            .frame(maxWidth: .infinity, minHeight: 18)
            .padding(.horizontal, 10)
            .padding(.vertical, 13)
            .background(
                LinearGradient(
                    colors: [SplitlineTheme.volt, Color(red: 0.76, green: 0.94, blue: 0.11)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.32), lineWidth: 0.6)
            )
            .shadow(color: SplitlineTheme.volt.opacity(0.22), radius: 8, y: 3)
        }
        .buttonStyle(ChronoPressStyle())
        .sensoryFeedback(.impact(weight: .light), trigger: tapCount)
    }
}

struct HardwareGhostButton: View {
    @Environment(\.locale) private var locale
    let title: String
    var systemImage: String? = nil
    var tint: Color = SplitlineTheme.chalk
    let action: () -> Void
    @State private var tapCount = 0

    var body: some View {
        Button {
            tapCount += 1
            action()
        } label: {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 12, weight: .semibold))
                }
                Text(L10n.t(title, locale: locale).uppercased())
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, minHeight: 18)
            .padding(.horizontal, 10)
            .padding(.vertical, 13)
            .background(SplitlineTheme.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous)
                    .strokeBorder(SplitlineTheme.hairlineStrong, lineWidth: 0.75)
            )
        }
        .buttonStyle(ChronoPressStyle())
        .sensoryFeedback(.impact(weight: .light), trigger: tapCount)
    }
}

struct ChronoReadinessDial: View {
    let score: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var tint: Color {
        SplitlineTheme.readinessColor(for: score)
    }

    private var progress: Double {
        min(1.0, max(0.05, Double(score) / 100.0))
    }

    var body: some View {
        ZStack {
            ForEach(0..<24, id: \.self) { idx in
                Rectangle()
                    .fill(Color.white.opacity(idx % 6 == 0 ? 0.28 : 0.11))
                    .frame(width: 1.2, height: idx % 6 == 0 ? 5 : 3)
                    .offset(y: -33)
                    .rotationEffect(.degrees(Double(idx) * 15))
            }

            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 4.5)
                .frame(width: 56, height: 56)

            Circle()
                .trim(from: 0, to: (reduceMotion || appeared) ? progress : 0.04)
                .stroke(tint, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 56, height: 56)
                .shadow(color: tint.opacity(score >= 75 ? 0.35 : 0.0), radius: 7)
                .animation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.82), value: appeared)
                .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.84), value: score)

            VStack(spacing: -1) {
                Text("\(score)")
                    .font(SplitlineTheme.chronoDigits(20, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                    .contentTransition(.numericText())
                Text("RDY")
                    .font(.system(size: 7.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(SplitlineTheme.slate)
            }
        }
        .frame(width: 72, height: 72)
        .onAppear {
            if !appeared {
                appeared = true
            }
        }
    }
}

struct RaceAnatomyRibbon: View {
    let plan: RacePlan

    var body: some View {
        let total = max(1.0, plan.goalSeconds)
        GeometryReader { geo in
            let spacing: CGFloat = 1.5
            let usableWidth = max(40, geo.size.width - spacing * CGFloat(max(0, plan.segments.count - 1)))
            HStack(spacing: spacing) {
                ForEach(plan.segments) { seg in
                    let w = max(1.5, usableWidth * (seg.targetDuration / total))
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(seg.isCustomOverride ? SplitlineTheme.volt : SplitlineTheme.accent(for: seg.kind))
                        .frame(width: w, height: seg.kind.isRoxzone ? 6 : 10)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .animation(.snappy(duration: 0.25), value: plan.goalSeconds)
            .animation(.snappy(duration: 0.25), value: plan.segments.map(\.targetDuration))
        }
        .frame(height: 10)
        .clipped()
    }
}
