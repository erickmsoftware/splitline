#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Apple Watch App Store Screenshot Renderer (410 x 502, Opaque 24-bit RGB PNG)

struct WatchPalette {
    static let black = NSColor.black
    static let chalk = NSColor(srgbRed: 0.949, green: 0.957, blue: 0.973, alpha: 1.0)
    static let secondary = NSColor(srgbRed: 0.56, green: 0.59, blue: 0.65, alpha: 1.0)
    static let pillBg = NSColor(srgbRed: 0.13, green: 0.14, blue: 0.16, alpha: 1.0)
    static let dimBar = NSColor(srgbRed: 0.15, green: 0.16, blue: 0.18, alpha: 1.0)
    static let volt = NSColor(srgbRed: 0.831, green: 1.0, blue: 0.0, alpha: 1.0)
    static let ember = NSColor(srgbRed: 1.0, green: 0.341, blue: 0.133, alpha: 1.0)
    static let cyan = NSColor(srgbRed: 0.220, green: 0.741, blue: 0.973, alpha: 1.0)
    static let mint = NSColor(srgbRed: 0.180, green: 0.898, blue: 0.616, alpha: 1.0)
    static let amber = NSColor(srgbRed: 0.961, green: 0.718, blue: 0.0, alpha: 1.0)
    static let zoneGray = NSColor(srgbRed: 0.55, green: 0.58, blue: 0.62, alpha: 1.0)
}

let width = 410
let height = 502

func renderOpaqueWatchPNG(to url: URL, draw: (CGContext) -> Void) throws {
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

    let nsCtx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = nsCtx
    let cg = nsCtx.cgContext
    cg.setAllowsAntialiasing(true)
    cg.setShouldAntialias(true)
    cg.setFillColor(WatchPalette.black.cgColor)
    cg.fill(CGRect(x: 0, y: 0, width: width, height: height))
    draw(cg)
    NSGraphicsContext.restoreGraphicsState()

    guard let srcCG = rep.cgImage else {
        throw NSError(domain: "WatchScreenshotGen", code: 1)
    }

    // Re-encode into opaque RGBx buffer then strip alpha channel so `hasAlpha` is strictly `no`.
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bytesPerRow = width * 4
    var rgbaData = [UInt8](repeating: 0, count: height * bytesPerRow)
    guard let rgbxCtx = CGContext(
        data: &rgbaData,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: bytesPerRow,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
    ) else {
        throw NSError(domain: "WatchScreenshotGen", code: 2)
    }
    rgbxCtx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
    rgbxCtx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    rgbxCtx.draw(srcCG, in: CGRect(x: 0, y: 0, width: width, height: height))

    var rgbData = Data(count: width * height * 3)
    rgbData.withUnsafeMutableBytes { outPtr in
        guard let dst = outPtr.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return }
        for i in 0..<(width * height) {
            dst[i * 3 + 0] = rgbaData[i * 4 + 0]
            dst[i * 3 + 1] = rgbaData[i * 4 + 1]
            dst[i * 3 + 2] = rgbaData[i * 4 + 2]
        }
    }

    guard let provider = CGDataProvider(data: rgbData as CFData),
          let opaqueImage = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 24,
            bytesPerRow: width * 3,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
          ) else {
        throw NSError(domain: "WatchScreenshotGen", code: 3)
    }

    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "WatchScreenshotGen", code: 4)
    }
    CGImageDestinationAddImage(dest, opaqueImage, nil)
    if !CGImageDestinationFinalize(dest) {
        throw NSError(domain: "WatchScreenshotGen", code: 5)
    }
}

func fillRoundedRect(_ cg: CGContext, rect: CGRect, radius: CGFloat, color: NSColor) {
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    cg.saveGState()
    cg.setFillColor(color.cgColor)
    cg.addPath(path)
    cg.fillPath()
    cg.restoreGState()
}

func drawWatchText(
    _ text: String,
    x: CGFloat,
    yBaselineCenter: CGFloat,
    font: NSFont,
    color: NSColor,
    tracking: CGFloat = 0,
    align: NSTextAlignment = .left
) {
    var attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color
    ]
    if tracking != 0 {
        attrs[.kern] = tracking
    }
    let attr = NSAttributedString(string: text, attributes: attrs)
    let size = attr.size()
    let drawX: CGFloat = switch align {
    case .center: x - size.width / 2
    case .right: x - size.width
    default: x
    }
    attr.draw(at: NSPoint(x: drawX, y: yBaselineCenter - size.height / 2))
}

func drawWatchTimeChrome(_ cg: CGContext, time: String) {
    drawWatchText(
        time,
        x: CGFloat(width) - 24,
        yBaselineCenter: CGFloat(height) - 26,
        font: NSFont.monospacedDigitSystemFont(ofSize: 22, weight: .semibold),
        color: WatchPalette.secondary,
        align: .right
    )
}

func drawPageDots(_ cg: CGContext, activeIndex: Int) {
    let dotSize: CGFloat = 10
    let gap: CGFloat = 10
    let totalW = dotSize * 3 + gap * 2
    let startX = (CGFloat(width) - totalW) / 2
    let y: CGFloat = 18
    for i in 0..<3 {
        let color = i == activeIndex
            ? WatchPalette.chalk
            : NSColor(srgbRed: 0.35, green: 0.37, blue: 0.42, alpha: 1.0)
        fillRoundedRect(
            cg,
            rect: CGRect(x: startX + CGFloat(i) * (dotSize + gap), y: y, width: dotSize, height: dotSize),
            radius: dotSize / 2,
            color: color
        )
    }
}

let outDir = URL(fileURLWithPath: "/Users/erickmurillo/.gemini/antigravity/scratch/splitline/store-assets/apple-watch")

// 1. Launcher View (matches WatchLauncherView.swift)
try renderOpaqueWatchPNG(to: outDir.appendingPathComponent("watch_01_launcher.png")) { cg in
    let pad: CGFloat = 24
    let contentW = CGFloat(width) - pad * 2
    drawWatchTimeChrome(cg, time: "18:42")

    // Brand bar: 3pt*2=6px Volt bar + SPLITLINE + OPEN M
    fillRoundedRect(cg, rect: CGRect(x: pad, y: 416, width: 6, height: 24), radius: 2, color: WatchPalette.volt)
    drawWatchText(
        "SPLITLINE",
        x: pad + 16,
        yBaselineCenter: 428,
        font: NSFont.systemFont(ofSize: 23, weight: .heavy),
        color: WatchPalette.chalk,
        tracking: 2.8
    )
    drawWatchText(
        "OPEN M",
        x: CGFloat(width) - pad,
        yBaselineCenter: 428,
        font: NSFont.monospacedSystemFont(ofSize: 20, weight: .bold),
        color: WatchPalette.volt,
        align: .right
    )

    // Goal finish block
    drawWatchText(
        "GOAL FINISH",
        x: pad,
        yBaselineCenter: 372,
        font: NSFont.systemFont(ofSize: 19, weight: .semibold),
        color: WatchPalette.secondary,
        tracking: 0.8
    )
    drawWatchText(
        "1:12:00",
        x: pad,
        yBaselineCenter: 318,
        font: NSFont.monospacedDigitSystemFont(ofSize: 60, weight: .bold),
        color: WatchPalette.chalk
    )

    // Format selector pills: FULL | HALF | INT
    let pills = [("FULL", true), ("HALF", false), ("INT", false)]
    let pillGap: CGFloat = 8
    let pillW = (contentW - pillGap * 2) / 3
    let pillY: CGFloat = 216
    let pillH: CGFloat = 52
    for (idx, item) in pills.enumerated() {
        let px = pad + CGFloat(idx) * (pillW + pillGap)
        fillRoundedRect(
            cg,
            rect: CGRect(x: px, y: pillY, width: pillW, height: pillH),
            radius: 12,
            color: item.1 ? WatchPalette.volt : WatchPalette.pillBg
        )
        drawWatchText(
            item.0,
            x: px + pillW / 2,
            yBaselineCenter: pillY + pillH / 2,
            font: NSFont.monospacedSystemFont(ofSize: 20, weight: .bold),
            color: item.1 ? WatchPalette.black : WatchPalette.chalk,
            align: .center
        )
    }

    // START RACE CTA
    let ctaY: CGFloat = 96
    let ctaH: CGFloat = 88
    fillRoundedRect(cg, rect: CGRect(x: pad, y: ctaY, width: contentW, height: ctaH), radius: 22, color: WatchPalette.volt)
    drawWatchText(
        "START RACE",
        x: CGFloat(width) / 2,
        yBaselineCenter: ctaY + ctaH / 2,
        font: NSFont.systemFont(ofSize: 26, weight: .heavy),
        color: WatchPalette.black,
        tracking: 2.0,
        align: .center
    )

    // Sync footer
    drawWatchText(
        "Synced from iPhone",
        x: pad,
        yBaselineCenter: 54,
        font: NSFont.systemFont(ofSize: 20, weight: .regular),
        color: WatchPalette.secondary
    )
}

// 2. Active Split HUD (matches WatchActiveRaceView.swift primarySplitHUD)
try renderOpaqueWatchPNG(to: outDir.appendingPathComponent("watch_02_active_hud.png")) { cg in
    let pad: CGFloat = 24
    let contentW = CGFloat(width) - pad * 2
    drawWatchTimeChrome(cg, time: "21:14")

    // Top row: RUN · 7/24 (Cyan) | -0:09 (Mint)
    drawWatchText(
        "RUN · 7/24",
        x: pad,
        yBaselineCenter: 428,
        font: NSFont.monospacedSystemFont(ofSize: 22, weight: .bold),
        color: WatchPalette.cyan
    )
    drawWatchText(
        "-0:09",
        x: CGFloat(width) - pad,
        yBaselineCenter: 428,
        font: NSFont.monospacedSystemFont(ofSize: 22, weight: .bold),
        color: WatchPalette.mint,
        align: .right
    )

    // Stage Title
    drawWatchText(
        "RUN 3",
        x: CGFloat(width) / 2,
        yBaselineCenter: 374,
        font: NSFont.systemFont(ofSize: 28, weight: .heavy),
        color: WatchPalette.chalk,
        tracking: 1.2,
        align: .center
    )

    // Big Split Clock
    drawWatchText(
        "03:48",
        x: CGFloat(width) / 2,
        yBaselineCenter: 298,
        font: NSFont.monospacedDigitSystemFont(ofSize: 78, weight: .bold),
        color: WatchPalette.chalk,
        align: .center
    )

    // Total clock + Live HR
    drawWatchText(
        "TOT 21:14",
        x: pad,
        yBaselineCenter: 214,
        font: NSFont.monospacedSystemFont(ofSize: 22, weight: .medium),
        color: WatchPalette.secondary
    )
    drawWatchText(
        "172 BPM",
        x: CGFloat(width) - pad,
        yBaselineCenter: 214,
        font: NSFont.monospacedSystemFont(ofSize: 22, weight: .bold),
        color: WatchPalette.ember,
        align: .right
    )

    // NEXT -> CTA
    let ctaY: CGFloat = 76
    let ctaH: CGFloat = 86
    fillRoundedRect(cg, rect: CGRect(x: pad, y: ctaY, width: contentW, height: ctaH), radius: 22, color: WatchPalette.volt)
    drawWatchText(
        "NEXT →",
        x: CGFloat(width) / 2,
        yBaselineCenter: ctaY + ctaH / 2,
        font: NSFont.systemFont(ofSize: 28, weight: .heavy),
        color: WatchPalette.black,
        tracking: 1.8,
        align: .center
    )

    drawPageDots(cg, activeIndex: 0)
}

// 3. Compromised Telemetry & 5-Zone HR (matches WatchActiveRaceView.swift paceAndZoneHUD)
try renderOpaqueWatchPNG(to: outDir.appendingPathComponent("watch_03_telemetry.png")) { cg in
    let pad: CGFloat = 24
    let contentW = CGFloat(width) - pad * 2
    drawWatchTimeChrome(cg, time: "21:14")

    drawWatchText(
        "COMPROMISED TELEMETRY",
        x: pad,
        yBaselineCenter: 428,
        font: NSFont.systemFont(ofSize: 20, weight: .bold),
        color: WatchPalette.volt,
        tracking: 0.6
    )

    drawWatchText(
        "STAGE TARGET",
        x: pad,
        yBaselineCenter: 372,
        font: NSFont.systemFont(ofSize: 19, weight: .semibold),
        color: WatchPalette.secondary,
        tracking: 0.6
    )

    drawWatchText(
        "04:18",
        x: pad,
        yBaselineCenter: 326,
        font: NSFont.monospacedDigitSystemFont(ofSize: 48, weight: .bold),
        color: WatchPalette.chalk
    )

    drawWatchText(
        "EXPECTED DRIFT: +14s/km",
        x: pad,
        yBaselineCenter: 264,
        font: NSFont.monospacedSystemFont(ofSize: 22, weight: .semibold),
        color: WatchPalette.ember
    )

    // 5-Zone HR Bar
    let zoneColors: [NSColor] = [
        WatchPalette.zoneGray,
        WatchPalette.cyan,
        WatchPalette.mint,
        WatchPalette.amber,
        WatchPalette.dimBar
    ]
    let barGap: CGFloat = 6
    let segW = (contentW - barGap * 4) / 5
    let barY: CGFloat = 198
    let barH: CGFloat = 18
    for (idx, col) in zoneColors.enumerated() {
        let sx = pad + CGFloat(idx) * (segW + barGap)
        fillRoundedRect(cg, rect: CGRect(x: sx, y: barY, width: segW, height: barH), radius: 5, color: col)
    }

    drawWatchText(
        "ZONE 4 · 172 BPM",
        x: pad,
        yBaselineCenter: 158,
        font: NSFont.monospacedSystemFont(ofSize: 23, weight: .bold),
        color: WatchPalette.amber
    )

    drawWatchText(
        "NEXT: Sled Pull (03:54)",
        x: pad,
        yBaselineCenter: 102,
        font: NSFont.systemFont(ofSize: 21, weight: .regular),
        color: WatchPalette.secondary
    )

    drawPageDots(cg, activeIndex: 1)
}

print("Generated 3 opaque RGB Apple Watch screenshots (410x502) in \(outDir.path)")
