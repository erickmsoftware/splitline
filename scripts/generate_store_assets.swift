#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// MARK: - Swiss Chrono & Track Asphalt Store Asset Renderer

struct Palette {
    static let obsidian = NSColor(calibratedRed: 0.039, green: 0.043, blue: 0.051, alpha: 1.0)
    static let pureBlack = NSColor.black
    static let bezel = NSColor(calibratedRed: 0.14, green: 0.155, blue: 0.185, alpha: 1.0)
    static let bezelRim = NSColor(calibratedWhite: 1.0, alpha: 0.16)
    static let surface = NSColor(calibratedRed: 0.075, green: 0.082, blue: 0.098, alpha: 1.0)
    static let chalk = NSColor(calibratedRed: 0.949, green: 0.957, blue: 0.973, alpha: 1.0)
    static let slate = NSColor(calibratedRed: 0.541, green: 0.576, blue: 0.643, alpha: 1.0)
    static let volt = NSColor(calibratedRed: 0.831, green: 1.0, blue: 0.0, alpha: 1.0)
    static let ember = NSColor(calibratedRed: 1.0, green: 0.341, blue: 0.133, alpha: 1.0)
    static let cyan = NSColor(calibratedRed: 0.220, green: 0.741, blue: 0.973, alpha: 1.0)
    static let mint = NSColor(calibratedRed: 0.180, green: 0.898, blue: 0.616, alpha: 1.0)
    static let amber = NSColor(calibratedRed: 0.961, green: 0.718, blue: 0.0, alpha: 1.0)
}

func makeBitmapContext(width: Int, height: Int, draw: (CGContext) -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: width,
        pixelsHigh: height,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: width, height: height)

    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext
    cg.setAllowsAntialiasing(true)
    cg.setShouldAntialias(true)
    draw(cg)
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func savePNG(_ rep: NSBitmapImageRep, to url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "StoreAssetGen", code: 1)
    }
    try data.write(to: url, options: [.atomic])
}

func drawText(
    _ text: String,
    at point: CGPoint,
    font: NSFont,
    color: NSColor,
    tracking: CGFloat = 0,
    align: NSTextAlignment = .left,
    maxWidth: CGFloat? = nil
) {
    let style = NSMutableParagraphStyle()
    style.alignment = align
    style.lineBreakMode = .byWordWrapping
    style.lineSpacing = 4

    var attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: style
    ]
    if tracking != 0 {
        attrs[.kern] = tracking
    }

    let attr = NSAttributedString(string: text, attributes: attrs)
    if let maxWidth {
        let measured = attr.boundingRect(with: NSSize(width: maxWidth, height: 600), options: [.usesLineFragmentOrigin])
        let drawRect = NSRect(x: point.x, y: point.y - measured.height, width: maxWidth, height: measured.height + 6)
        attr.draw(with: drawRect, options: [.usesLineFragmentOrigin])
    } else {
        let size = attr.size()
        let x: CGFloat = switch align {
        case .center: point.x - size.width / 2
        case .right: point.x - size.width
        default: point.x
        }
        attr.draw(at: NSPoint(x: x, y: point.y - size.height / 2))
    }
}

func drawSubtleGrid(_ cg: CGContext, width: CGFloat, height: CGFloat) {
    cg.saveGState()
    cg.setStrokeColor(NSColor.white.withAlphaComponent(0.035).cgColor)
    cg.setLineWidth(1)
    let step: CGFloat = 110
    var x: CGFloat = step
    while x < width {
        cg.move(to: CGPoint(x: x, y: 0))
        cg.addLine(to: CGPoint(x: x, y: height))
        x += step
    }
    var y: CGFloat = step
    while y < height {
        cg.move(to: CGPoint(x: 0, y: y))
        cg.addLine(to: CGPoint(x: width, y: y))
        y += step
    }
    cg.strokePath()
    cg.restoreGState()
}

// MARK: - 1. App Store 6.9" Promotional Slides (1320 x 2868)

struct SlideSpec {
    let filename: String
    let eyebrow: String
    let headline: String
    let subline: String
    let screenshotFile: String
    let accent: NSColor
}

func renderAppStoreSlide(spec: SlideSpec, root: URL) throws {
    let w = 1320
    let h = 2868
    let shotURL = root.appendingPathComponent("store-assets/screenshots/\(spec.screenshotFile)")
    guard let shotImage = NSImage(contentsOf: shotURL) else {
        fatalError("Missing screenshot at \(shotURL.path)")
    }

    let rep = makeBitmapContext(width: w, height: h) { cg in
        let W = CGFloat(w)
        let H = CGFloat(h)

        Palette.obsidian.setFill()
        cg.fill(CGRect(x: 0, y: 0, width: W, height: H))

        drawSubtleGrid(cg, width: W, height: H)

        // Subtle architectural top accent bar
        spec.accent.setFill()
        cg.fill(CGRect(x: 96, y: H - 156, width: 8, height: 42))

        // Top eyebrow
        drawText(
            spec.eyebrow,
            at: CGPoint(x: 122, y: H - 134),
            font: .monospacedSystemFont(ofSize: 28, weight: .bold),
            color: spec.accent,
            tracking: 3.5,
            align: .left
        )

        // Headline (top area) + dynamic subline spacing
        let headlineFont = NSFont.systemFont(ofSize: 78, weight: .heavy)
        let headlineTop = H - 190
        let headlineStyle = NSMutableParagraphStyle()
        headlineStyle.lineSpacing = 4
        let measuredHeadline = NSAttributedString(
            string: spec.headline,
            attributes: [.font: headlineFont, .kern: -1.2, .paragraphStyle: headlineStyle]
        ).boundingRect(with: NSSize(width: W - 192, height: 600), options: [.usesLineFragmentOrigin])

        drawText(
            spec.headline,
            at: CGPoint(x: 96, y: headlineTop),
            font: headlineFont,
            color: Palette.chalk,
            tracking: -1.2,
            align: .left,
            maxWidth: W - 192
        )

        // Subline cleanly 28pt below headline regardless of 1 or 2 lines
        drawText(
            spec.subline,
            at: CGPoint(x: 96, y: headlineTop - measuredHeadline.height - 28),
            font: .systemFont(ofSize: 34, weight: .medium),
            color: Palette.slate,
            align: .left,
            maxWidth: W - 192
        )

        // Framed iPhone Device Bezel
        let phoneW: CGFloat = 1040
        let phoneH: CGFloat = phoneW * (2622.0 / 1206.0)
        let phoneX = (W - phoneW) / 2.0
        let phoneY: CGFloat = 86

        // Shadow under device
        cg.saveGState()
        cg.setShadow(offset: CGSize(width: 0, height: -24), blur: 60, color: NSColor.black.withAlphaComponent(0.75).cgColor)
        let outerRect = CGRect(x: phoneX - 20, y: phoneY - 20, width: phoneW + 40, height: phoneH + 40)
        let outerPath = NSBezierPath(roundedRect: outerRect, xRadius: 112, yRadius: 112)
        Palette.bezel.setFill()
        outerPath.fill()
        cg.restoreGState()

        // Titanium rim stroke
        let rimPath = NSBezierPath(roundedRect: outerRect, xRadius: 112, yRadius: 112)
        rimPath.lineWidth = 3
        Palette.bezelRim.setStroke()
        rimPath.stroke()

        // Inner screen clip + screenshot draw
        let screenRect = CGRect(x: phoneX, y: phoneY, width: phoneW, height: phoneH)
        let screenPath = NSBezierPath(roundedRect: screenRect, xRadius: 94, yRadius: 94)
        cg.saveGState()
        screenPath.addClip()
        shotImage.draw(in: screenRect)
        cg.restoreGState()

        // Inner screen border
        screenPath.lineWidth = 2
        NSColor.black.withAlphaComponent(0.55).setStroke()
        screenPath.stroke()
    }

    let outURL = root.appendingPathComponent("store-assets/app-store/\(spec.filename)")
    try savePNG(rep, to: outURL)
}

// MARK: - 2. Garmin Connect IQ Circular AMOLED Watch Previews (454 x 454)

func drawCircularWatchFrame(
    _ cg: CGContext,
    size: CGFloat,
    accent: NSColor,
    progressFraction: CGFloat,
    activeDot: Int = 0
) {
    Palette.pureBlack.setFill()
    cg.fill(CGRect(x: 0, y: 0, width: size, height: size))

    let center = CGPoint(x: size / 2, y: size / 2)
    let radius = (size / 2) - 10

    // Base bezel track
    cg.setLineWidth(7)
    cg.setStrokeColor(NSColor(calibratedRed: 0.11, green: 0.12, blue: 0.145, alpha: 1.0).cgColor)
    cg.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    cg.strokePath()

    // Progress arc starting from 12 o'clock clockwise
    let start = CGFloat.pi / 2
    let end = start - (.pi * 2 * progressFraction)
    cg.setStrokeColor(accent.cgColor)
    cg.setLineCap(.round)
    cg.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: true)
    cg.strokePath()

    // Bottom 3-dot page indicator
    for p in 0..<3 {
        let px = center.x + CGFloat(p - 1) * 16
        let py: CGFloat = 22
        cg.setFillColor((p == activeDot ? Palette.volt : NSColor(calibratedRed: 0.23, green: 0.25, blue: 0.30, alpha: 1.0)).cgColor)
        let r: CGFloat = 3.5
        cg.fillEllipse(in: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2))
    }
}

func renderGarminChronoDial(size: CGFloat = 454, pageDot: Int = 0) -> NSBitmapImageRep {
    makeBitmapContext(width: Int(size), height: Int(size)) { cg in
        drawCircularWatchFrame(cg, size: size, accent: Palette.cyan, progressFraction: 0.32)

        let cx = size / 2
        drawText("R3 · 7/24", at: CGPoint(x: cx, y: size * 0.86), font: .monospacedSystemFont(ofSize: 18, weight: .bold), color: Palette.cyan, align: .center)
        drawText("RUN 3", at: CGPoint(x: cx, y: size * 0.76), font: .systemFont(ofSize: 28, weight: .heavy), color: Palette.chalk, tracking: 1.2, align: .center)
        drawText("1,000 m · POST-SLED", at: CGPoint(x: cx, y: size * 0.67), font: .monospacedSystemFont(ofSize: 16, weight: .semibold), color: Palette.slate, align: .center)

        drawText("03:48", at: CGPoint(x: cx, y: size * 0.50), font: .monospacedSystemFont(ofSize: 76, weight: .bold), color: .white, align: .center)

        drawText("TOT 21:14", at: CGPoint(x: size * 0.22, y: size * 0.33), font: .monospacedSystemFont(ofSize: 18, weight: .semibold), color: Palette.slate, align: .left)
        drawText("-0:09", at: CGPoint(x: size * 0.78, y: size * 0.33), font: .monospacedSystemFont(ofSize: 19, weight: .bold), color: Palette.mint, align: .right)

        drawText("172 BPM", at: CGPoint(x: cx, y: size * 0.23), font: .monospacedSystemFont(ofSize: 19, weight: .bold), color: Palette.ember, align: .center)
        drawText("NEXT: SLED PULL (03:54)", at: CGPoint(x: cx, y: size * 0.14), font: .monospacedSystemFont(ofSize: 16, weight: .bold), color: Palette.volt, align: .center)
        _ = pageDot
    }
}

func renderGarminPaceDial(size: CGFloat = 454) -> NSBitmapImageRep {
    makeBitmapContext(width: Int(size), height: Int(size)) { cg in
        drawCircularWatchFrame(cg, size: size, accent: Palette.ember, progressFraction: 0.65, activeDot: 1)
        let cx = size / 2

        drawText("COMPROMISED PACE", at: CGPoint(x: cx, y: size * 0.84), font: .monospacedSystemFont(ofSize: 17, weight: .bold), color: Palette.volt, tracking: 1.0, align: .center)
        drawText("4:22 /km", at: CGPoint(x: cx, y: size * 0.69), font: .monospacedSystemFont(ofSize: 50, weight: .bold), color: Palette.chalk, align: .center)
        drawText("TGT 4:14 /km · DIST 740m", at: CGPoint(x: cx, y: size * 0.56), font: .monospacedSystemFont(ofSize: 17, weight: .semibold), color: Palette.cyan, align: .center)
        drawText("RUN1 DRIFT: +14s/km", at: CGPoint(x: cx, y: size * 0.45), font: .monospacedSystemFont(ofSize: 20, weight: .bold), color: Palette.ember, align: .center)

        // 5-zone HR bar
        let barW = size * 0.68
        let segW = (barW - 20) / 5
        let startX = cx - barW / 2
        let barY = size * 0.30
        let zoneColors: [NSColor] = [Palette.slate, Palette.cyan, Palette.mint, Palette.amber, Palette.ember]
        for z in 0..<5 {
            let x = startX + CGFloat(z) * (segW + 5)
            let fill = z < 4 ? zoneColors[z] : NSColor(calibratedRed: 0.15, green: 0.17, blue: 0.20, alpha: 1.0)
            fill.setFill()
            NSBezierPath(roundedRect: CGRect(x: x, y: barY, width: segW, height: 18), xRadius: 4, yRadius: 4).fill()
        }
        drawText("Z4 · 174 BPM", at: CGPoint(x: cx, y: size * 0.21), font: .monospacedSystemFont(ofSize: 22, weight: .bold), color: Palette.amber, align: .center)
    }
}

func renderGarminLedgerDial(size: CGFloat = 454) -> NSBitmapImageRep {
    makeBitmapContext(width: Int(size), height: Int(size)) { cg in
        drawCircularWatchFrame(cg, size: size, accent: Palette.amber, progressFraction: 0.85, activeDot: 2)
        let cx = size / 2

        drawText("SPLIT LEDGER", at: CGPoint(x: cx, y: size * 0.85), font: .monospacedSystemFont(ofSize: 18, weight: .bold), color: Palette.volt, tracking: 1.2, align: .center)
        drawText("ROXZONE TOTAL 02:14", at: CGPoint(x: cx, y: size * 0.76), font: .monospacedSystemFont(ofSize: 17, weight: .bold), color: Palette.amber, align: .center)

        let rows: [(String, String, String, NSColor, NSColor)] = [
            ("R6", "04:08", "-0:04", Palette.cyan, Palette.mint),
            ("RW", "04:12", "-0:06", Palette.ember, Palette.mint),
            ("R5", "04:19", "+0:05", Palette.cyan, Palette.ember),
            ("BJ", "04:41", "+0:11", Palette.ember, Palette.ember)
        ]
        var y = size * 0.62
        for (code, actual, delta, codeCol, deltaCol) in rows {
            drawText(code, at: CGPoint(x: size * 0.18, y: y), font: .monospacedSystemFont(ofSize: 20, weight: .bold), color: codeCol, align: .left)
            drawText(actual, at: CGPoint(x: size * 0.36, y: y), font: .monospacedSystemFont(ofSize: 20, weight: .bold), color: Palette.chalk, align: .left)
            drawText(delta, at: CGPoint(x: size * 0.82, y: y), font: .monospacedSystemFont(ofSize: 20, weight: .bold), color: deltaCol, align: .right)
            y -= size * 0.12
        }
    }
}

func renderGarminBanner(root: URL, chrono: NSBitmapImageRep, pace: NSBitmapImageRep, ledger: NSBitmapImageRep) throws {
    let w = 1440
    let h = 720
    let rep = makeBitmapContext(width: w, height: h) { cg in
        let W = CGFloat(w)
        let H = CGFloat(h)
        Palette.obsidian.setFill()
        cg.fill(CGRect(x: 0, y: 0, width: W, height: H))
        drawSubtleGrid(cg, width: W, height: H)

        Palette.volt.setFill()
        cg.fill(CGRect(x: 72, y: H - 150, width: 6, height: 34))

        drawText("SPLITLINE · CONNECT IQ", at: CGPoint(x: 92, y: H - 133), font: .monospacedSystemFont(ofSize: 22, weight: .bold), color: Palette.volt, tracking: 2.8, align: .left)
        drawText("24-Stage Hybrid\nRace Computer.", at: CGPoint(x: 72, y: H - 188), font: .systemFont(ofSize: 64, weight: .heavy), color: Palette.chalk, tracking: -1.0, align: .left, maxWidth: 580)
        drawText("Physical LAP-button splits, Roxzone alerts, and real-time Compromised Run Drift.", at: CGPoint(x: 72, y: H - 388), font: .systemFont(ofSize: 25, weight: .medium), color: Palette.slate, align: .left, maxWidth: 520)

        let tags = ["FULL RACE", "HALF SIM", "FIT CONTRIBUTOR", "64 GARMIN WATCHES"]
        var tx: CGFloat = 72
        for tag in tags {
            let tagW = CGFloat(tag.count) * 10.5 + 24
            let rect = CGRect(x: tx, y: 120, width: tagW, height: 34)
            Palette.surface.setFill()
            NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).fill()
            NSColor.white.withAlphaComponent(0.14).setStroke()
            NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).stroke()
            drawText(tag, at: CGPoint(x: tx + tagW / 2, y: 137), font: .monospacedSystemFont(ofSize: 13, weight: .bold), color: Palette.chalk, align: .center)
            tx += tagW + 10
        }

        // Composite 3 circular watch dials on the right
        let dials: [(NSBitmapImageRep, CGPoint, CGFloat)] = [
            (pace, CGPoint(x: 850, y: 505), 270),
            (ledger, CGPoint(x: 1210, y: 505), 270),
            (chrono, CGPoint(x: 1030, y: 245), 332)
        ]

        for (imgRep, center, diameter) in dials {
            let r = diameter / 2
            let rect = CGRect(x: center.x - r, y: center.y - r, width: diameter, height: diameter)

            cg.saveGState()
            cg.setShadow(offset: CGSize(width: 0, height: -10), blur: 32, color: NSColor.black.withAlphaComponent(0.85).cgColor)
            Palette.bezel.setFill()
            cg.fillEllipse(in: rect.insetBy(dx: -10, dy: -10))
            cg.restoreGState()

            cg.saveGState()
            cg.addEllipse(in: rect)
            cg.clip()
            if let cgImg = imgRep.cgImage {
                cg.draw(cgImg, in: rect)
            }
            cg.restoreGState()

            cg.setStrokeColor(Palette.bezelRim.cgColor)
            cg.setLineWidth(2)
            cg.strokeEllipse(in: rect.insetBy(dx: -10, dy: -10))
        }
    }
    try savePNG(rep, to: root.appendingPathComponent("store-assets/connect-iq/feature_banner_1440x720.png"))
}

// MARK: - Main Entry

let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
let rootURL = scriptURL.deletingLastPathComponent().deletingLastPathComponent()

let slides: [SlideSpec] = [
    SlideSpec(
        filename: "01_command_deck.png",
        eyebrow: "HYBRID RACE OS · V2.2",
        headline: "Train smarter. Race sharper.",
        subline: "Anatomical readiness, aerobic-vs-strength load, and adaptive workouts across Apple Watch & Garmin.",
        screenshotFile: "02_today.png",
        accent: Palette.volt
    ),
    SlideSpec(
        filename: "02_pacing_architect.png",
        eyebrow: "22 ANIMATED VARIATIONS",
        headline: "Train anywhere. Protect every joint.",
        subline: "Equipment-accurate dummy demos, setup checklists & spoken form cues for any gym, home, or park.",
        screenshotFile: "05_variation_demo.png",
        accent: Palette.mint
    ),
    SlideSpec(
        filename: "03_live_hud.png",
        eyebrow: "NATURAL VOICE COACH",
        headline: "Hands-free 300m shock-reset pacing.",
        subline: "On-device neural coaching voices that duck music, guide compromised runs & sync Dynamic Island.",
        screenshotFile: "04_live_hud.png",
        accent: Palette.volt
    ),
    SlideSpec(
        filename: "04_drift_analytics.png",
        eyebrow: "24-STAGE PACING",
        headline: "Model real compromised run drift.",
        subline: "Division-accurate station specs with automatic split rebalancing across all 24 stages.",
        screenshotFile: "03_race_plan.png",
        accent: Palette.cyan
    ),
    SlideSpec(
        filename: "05_head_to_head.png",
        eyebrow: "FIRST-PRINCIPLES LONGEVITY",
        headline: "Track Cardio Age & decades-out reserve.",
        subline: "FRIEND-normed VO2 Max trajectories, grip strength resilience, and post-race drift diagnostics.",
        screenshotFile: "06_longevity.png",
        accent: Palette.ember
    ),
    SlideSpec(
        filename: "06_dual_watch.png",
        eyebrow: "APPLE WATCH + 64 GARMIN WATCHES",
        headline: "Unified dual-watch sync in 5 languages.",
        subline: "Push structured workouts to Apple Watch & Garmin Connect IQ, import .FIT splits, and train in EN/ES/DE/FR/PT.",
        screenshotFile: "08_watches_settings.png",
        accent: Palette.amber
    )
]

for slide in slides {
    print("Rendering App Store slide \(slide.filename)...")
    try renderAppStoreSlide(spec: slide, root: rootURL)
}

print("Rendering Garmin Connect IQ store previews...")
let chronoDial = renderGarminChronoDial()
let paceDial = renderGarminPaceDial()
let ledgerDial = renderGarminLedgerDial()

try savePNG(chronoDial, to: rootURL.appendingPathComponent("store-assets/connect-iq/screenshot_01_chrono.png"))
try savePNG(paceDial, to: rootURL.appendingPathComponent("store-assets/connect-iq/screenshot_02_pace_hr.png"))
try savePNG(ledgerDial, to: rootURL.appendingPathComponent("store-assets/connect-iq/screenshot_03_ledger.png"))
try renderGarminBanner(root: rootURL, chrono: chronoDial, pace: paceDial, ledger: ledgerDial)

// 500x500 Connect IQ hero icon scaled cleanly from 1024x1024 AppIcon
let iconURL = rootURL.appendingPathComponent("AppleApp/Splitline/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")
if let iconImg = NSImage(contentsOf: iconURL) {
    let heroRep = makeBitmapContext(width: 500, height: 500) { cg in
        iconImg.draw(in: CGRect(x: 0, y: 0, width: 500, height: 500))
        _ = cg
    }
    try savePNG(heroRep, to: rootURL.appendingPathComponent("store-assets/connect-iq/hero_500x500.png"))
}

print("All store promotional assets generated.")
