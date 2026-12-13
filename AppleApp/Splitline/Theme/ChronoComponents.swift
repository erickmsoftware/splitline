import SwiftUI
import SplitlineCore

// MARK: - Swiss Chrono Reusable Instrument Components

struct ChronoPanel<Content: View>: View {
    var elevated: Bool = false
    var padding: CGFloat = 16
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(elevated ? SplitlineTheme.surfaceElevated : SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
            )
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
    let text: String
    var color: Color = SplitlineTheme.slate

    init(_ text: String, color: Color = SplitlineTheme.slate) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text.uppercased())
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
            }

            GeometryReader { geo in
                let fraction = min(1.0, max(0.05, Double(value) / 100.0))
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color.white.opacity(0.07))
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(tint)
                        .frame(width: geo.size.width * fraction)
                    // 75% race-optimal threshold notch
                    Rectangle()
                        .fill(SplitlineTheme.chalk.opacity(0.45))
                        .frame(width: 1.5, height: 10)
                        .offset(x: geo.size.width * 0.75)
                }
            }
            .frame(height: 8)
        }
    }
}

struct HardwareVoltButton: View {
    let title: String
    var systemImage: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .bold))
                }
                Text(title.uppercased())
                    .font(.system(size: 13, weight: .bold))
                    .tracking(1.1)
            }
            .foregroundStyle(SplitlineTheme.obsidian)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(SplitlineTheme.volt)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct HardwareGhostButton: View {
    let title: String
    var systemImage: String? = nil
    var tint: Color = SplitlineTheme.chalk
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 12, weight: .semibold))
                }
                Text(title.uppercased())
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(0.9)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, minHeight: 18)
            .padding(.horizontal, 8)
            .padding(.vertical, 13)
            .background(SplitlineTheme.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(SplitlineTheme.hairlineStrong, lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
    }
}
