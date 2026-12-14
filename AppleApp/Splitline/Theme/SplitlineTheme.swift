import SwiftUI
import SplitlineCore

// MARK: - Swiss Chrono & Track Asphalt Design Tokens

public enum SplitlineTheme {
    public enum Radius {
        public static let sm: CGFloat = 8
        public static let md: CGFloat = 12
        public static let lg: CGFloat = 16
        public static let pill: CGFloat = 999
    }

    // Surfaces (layered Chrono Obsidian elevation)
    public static let obsidian = Color(red: 0.031, green: 0.035, blue: 0.047)       // #08090C
    public static let pureBlack = Color.black                                      // #000000 AMOLED Watch
    public static let surfaceInset = Color(red: 0.051, green: 0.059, blue: 0.078)  // #0D0F14
    public static let surface = Color(red: 0.071, green: 0.078, blue: 0.102)       // #12141A
    public static let surfaceElevated = Color(red: 0.102, green: 0.114, blue: 0.145) // #1A1D25
    public static let hairline = Color.white.opacity(0.08)
    public static let hairlineStrong = Color.white.opacity(0.16)

    // Ink (WCAG AA compliant on #08090C & #12141A)
    public static let chalk = Color(red: 0.945, green: 0.953, blue: 0.969)         // #F1F3F7
    public static let slate = Color(red: 0.580, green: 0.620, blue: 0.690)         // #949EB0
    public static let slateMuted = Color(red: 0.459, green: 0.498, blue: 0.573)    // #757F92

    // Signal Accents (strict semantic meaning)
    public static let volt = Color(red: 0.839, green: 1.000, blue: 0.165)          // #D6FF2A Primary CTA / Active Timing
    public static let ember = Color(red: 1.000, green: 0.420, blue: 0.290)         // #FF6B4A Stations / Drift / High Strain
    public static let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)          // #38BDF8 Aerobic Run Leg
    public static let mint = Color(red: 0.204, green: 0.827, blue: 0.600)          // #34D399 Ahead / Optimal / Health Win
    public static let amber = Color(red: 0.961, green: 0.718, blue: 0.192)         // #F5B731 Roxzone Transition / Caution
    public static let indigo = Color(red: 0.506, green: 0.549, blue: 0.973)        // #818CF8 Active Recovery / Walk Reset

    public static func accent(for kind: SegmentKind) -> Color {
        switch kind {
        case .run: cyan
        case .roxzone: amber
        case .station: ember
        case .recovery: indigo
        }
    }

    public static func zoneColor(for zone: Int) -> Color {
        switch zone {
        case 1: slate
        case 2: mint
        case 3: cyan
        case 4: amber
        default: ember
        }
    }

    public static func readinessColor(for score: Int) -> Color {
        if score >= 75 { return mint }
        if score >= 55 { return amber }
        return ember
    }

    // Typography
    public static func heroDigits(_ size: CGFloat = 52) -> Font {
        .system(size: size, weight: .bold, design: .monospaced)
    }

    public static func chronoDigits(_ size: CGFloat = 20, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    public static func microHeader(_ size: CGFloat = 11) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }
}
