import SwiftUI
import SplitlineCore

// MARK: - Swiss Chrono & Track Asphalt Design Tokens

public enum SplitlineTheme {
    // Surfaces
    public static let obsidian = Color(red: 0.039, green: 0.043, blue: 0.051)       // #0A0B0D
    public static let pureBlack = Color.black                                      // #000000
    public static let surface = Color(red: 0.075, green: 0.082, blue: 0.098)       // #131519
    public static let surfaceElevated = Color(red: 0.106, green: 0.118, blue: 0.141) // #1B1E24
    public static let hairline = Color.white.opacity(0.09)
    public static let hairlineStrong = Color.white.opacity(0.18)

    // Ink
    public static let chalk = Color(red: 0.949, green: 0.957, blue: 0.973)         // #F2F4F8
    public static let slate = Color(red: 0.541, green: 0.576, blue: 0.643)         // #8A93A4
    public static let slateMuted = Color(red: 0.36, green: 0.39, blue: 0.45)

    // Signal Accents (strict semantic meaning)
    public static let volt = Color(red: 0.831, green: 1.0, blue: 0.0)              // #D4FF00 Primary CTA / Active Timing
    public static let ember = Color(red: 1.0, green: 0.341, blue: 0.133)           // #FF5722 Stations / Drift / Behind
    public static let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)          // #38BDF8 Aerobic Run Leg
    public static let mint = Color(red: 0.180, green: 0.898, blue: 0.616)          // #2EE59D Ahead / Optimal
    public static let amber = Color(red: 0.961, green: 0.718, blue: 0.0)           // #F5B700 Roxzone Transition

    public static func accent(for kind: SegmentKind) -> Color {
        switch kind {
        case .run: cyan
        case .roxzone: amber
        case .station: ember
        }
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
