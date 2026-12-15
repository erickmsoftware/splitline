import SplitlineCore
import SwiftUI

// MARK: - Anatomical Studio Dummy Muscle Zones

public enum DummyMuscleZone: String, CaseIterable, Identifiable, Hashable, Sendable {
    case shoulders
    case chest
    case upperBack
    case core
    case glutes
    case quads
    case hamstrings
    case calves
    case armsGrip

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .shoulders: "Shoulders & Delts"
        case .chest: "Chest & Front Press"
        case .upperBack: "Lats & Upper Back"
        case .core: "Core & Lower Back"
        case .glutes: "Glutes & Hips"
        case .quads: "Quads & Knees"
        case .hamstrings: "Hamstrings"
        case .calves: "Calves & Achilles"
        case .armsGrip: "Forearms & Grip"
        }
    }

    public var isPosteriorPrimary: Bool {
        switch self {
        case .upperBack, .glutes, .hamstrings, .calves: true
        default: false
        }
    }
}

// MARK: - Normalized Articulated Studio Dummy Pose

struct DummyPose: Sendable {
    var pelvis: CGPoint
    var waist: CGPoint
    var chest: CGPoint
    var neck: CGPoint
    var head: CGPoint
    var headLookDegrees: Double

    var frontHip: CGPoint
    var frontKnee: CGPoint
    var frontAnkle: CGPoint
    var frontToe: CGPoint

    var backHip: CGPoint
    var backKnee: CGPoint
    var backAnkle: CGPoint
    var backToe: CGPoint

    var frontShoulder: CGPoint
    var frontElbow: CGPoint
    var frontHand: CGPoint

    var backShoulder: CGPoint
    var backElbow: CGPoint
    var backHand: CGPoint

    static func lerp(_ a: CGFloat, _ b: CGFloat, t: CGFloat) -> CGFloat {
        a + (b - a) * t
    }

    static func lerp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint {
        CGPoint(x: lerp(a.x, b.x, t: t), y: lerp(a.y, b.y, t: t))
    }

    static func smoothstep(_ t: Double) -> CGFloat {
        let clamped = max(0.0, min(1.0, t))
        return CGFloat(clamped * clamped * (3.0 - 2.0 * clamped))
    }

    static func interpolated(from a: DummyPose, to b: DummyPose, t rawT: Double) -> DummyPose {
        let t = smoothstep(rawT)
        return DummyPose(
            pelvis: lerp(a.pelvis, b.pelvis, t: t),
            waist: lerp(a.waist, b.waist, t: t),
            chest: lerp(a.chest, b.chest, t: t),
            neck: lerp(a.neck, b.neck, t: t),
            head: lerp(a.head, b.head, t: t),
            headLookDegrees: a.headLookDegrees + (b.headLookDegrees - a.headLookDegrees) * Double(t),
            frontHip: lerp(a.frontHip, b.frontHip, t: t),
            frontKnee: lerp(a.frontKnee, b.frontKnee, t: t),
            frontAnkle: lerp(a.frontAnkle, b.frontAnkle, t: t),
            frontToe: lerp(a.frontToe, b.frontToe, t: t),
            backHip: lerp(a.backHip, b.backHip, t: t),
            backKnee: lerp(a.backKnee, b.backKnee, t: t),
            backAnkle: lerp(a.backAnkle, b.backAnkle, t: t),
            backToe: lerp(a.backToe, b.backToe, t: t),
            frontShoulder: lerp(a.frontShoulder, b.frontShoulder, t: t),
            frontElbow: lerp(a.frontElbow, b.frontElbow, t: t),
            frontHand: lerp(a.frontHand, b.frontHand, t: t),
            backShoulder: lerp(a.backShoulder, b.backShoulder, t: t),
            backElbow: lerp(a.backElbow, b.backElbow, t: t),
            backHand: lerp(a.backHand, b.backHand, t: t)
        )
    }

    /// Convenience builder from a clean primary side silhouette with symmetrical or offset back limbs.
    static func make(
        ankleX: CGFloat, ankleY: CGFloat = 0.03,
        toeOffsetX: CGFloat = 0.065, toeOffsetY: CGFloat = -0.015,
        kneeX: CGFloat, kneeY: CGFloat,
        hipX: CGFloat, hipY: CGFloat,
        shoulderX: CGFloat, shoulderY: CGFloat,
        headX: CGFloat, headY: CGFloat,
        headLook: Double = 0,
        elbowX: CGFloat, elbowY: CGFloat,
        handX: CGFloat, handY: CGFloat,
        backAnkle: CGPoint? = nil,
        backKnee: CGPoint? = nil,
        backToeOffset: CGPoint? = nil,
        backElbow: CGPoint? = nil,
        backHand: CGPoint? = nil
    ) -> DummyPose {
        let pelvis = CGPoint(x: hipX, y: hipY)
        let chestPt = CGPoint(x: lerp(hipX, shoulderX, t: 0.88), y: lerp(hipY, shoulderY, t: 0.88))
        let waistPt = CGPoint(x: lerp(hipX, shoulderX, t: 0.42), y: lerp(hipY, shoulderY, t: 0.42))
        let neckPt = CGPoint(x: lerp(shoulderX, headX, t: 0.45), y: lerp(shoulderY, headY, t: 0.45))

        let frontAnklePt = CGPoint(x: ankleX, y: ankleY)
        let frontToePt = CGPoint(x: ankleX + toeOffsetX, y: max(0.015, ankleY + toeOffsetY))

        let bAnkle = backAnkle ?? CGPoint(x: ankleX - 0.035, y: ankleY + 0.006)
        let bKnee = backKnee ?? CGPoint(x: kneeX - 0.025, y: kneeY + 0.01)
        let bToe = backToeOffset.map { CGPoint(x: bAnkle.x + $0.x, y: max(0.015, bAnkle.y + $0.y)) }
            ?? CGPoint(x: bAnkle.x + toeOffsetX * 0.9, y: max(0.015, bAnkle.y + toeOffsetY))

        let fShoulder = CGPoint(x: shoulderX, y: shoulderY)
        let bShoulder = CGPoint(x: shoulderX - 0.014, y: shoulderY + 0.014)
        let bElbow = backElbow ?? CGPoint(x: elbowX - 0.018, y: elbowY + 0.014)
        let bHand = backHand ?? CGPoint(x: handX - 0.016, y: handY + 0.012)

        return DummyPose(
            pelvis: pelvis,
            waist: waistPt,
            chest: chestPt,
            neck: neckPt,
            head: CGPoint(x: headX, y: headY),
            headLookDegrees: headLook,
            frontHip: pelvis,
            frontKnee: CGPoint(x: kneeX, y: kneeY),
            frontAnkle: frontAnklePt,
            frontToe: frontToePt,
            backHip: CGPoint(x: pelvis.x - 0.012, y: pelvis.y + 0.012),
            backKnee: bKnee,
            backAnkle: bAnkle,
            backToe: bToe,
            frontShoulder: fShoulder,
            frontElbow: CGPoint(x: elbowX, y: elbowY),
            frontHand: CGPoint(x: handX, y: handY),
            backShoulder: bShoulder,
            backElbow: bElbow,
            backHand: bHand
        )
    }
}

// MARK: - Side-Profile Anatomical Studio Dummy Renderer

struct SideProfileDummyRenderer {
    let size: CGSize
    let floorY: CGFloat
    let compactMode: Bool
    let showingMistake: Bool
    let showMuscles: Bool
    let accentColor: Color
    let activeMuscles: Set<DummyMuscleZone>

    private var s: CGFloat {
        compactMode ? min(size.width, size.height) / 52.0 : min(size.width, size.height) / 184.0
    }

    private func screen(_ norm: CGPoint) -> CGPoint {
        CGPoint(x: size.width * norm.x, y: floorY - size.height * norm.y)
    }

    func draw(
        pose: DummyPose,
        highlightJoint: CGPoint?,
        in ctx: inout GraphicsContext
    ) {
        let pelvis = screen(pose.pelvis)
        let waist = screen(pose.waist)
        let chest = screen(pose.chest)
        let neck = screen(pose.neck)
        let head = screen(pose.head)

        let fHip = screen(pose.frontHip)
        let fKnee = screen(pose.frontKnee)
        let fAnkle = screen(pose.frontAnkle)
        let fToe = screen(pose.frontToe)

        let bHip = screen(pose.backHip)
        let bKnee = screen(pose.backKnee)
        let bAnkle = screen(pose.backAnkle)
        let bToe = screen(pose.backToe)

        let fShoulder = screen(pose.frontShoulder)
        let fElbow = screen(pose.frontElbow)
        let fHand = screen(pose.frontHand)

        let bShoulder = screen(pose.backShoulder)
        let bElbow = screen(pose.backElbow)
        let bHand = screen(pose.backHand)

        let backShell = showingMistake
            ? SplitlineTheme.ember.opacity(0.32)
            : Color(red: 0.30, green: 0.34, blue: 0.42)
        let frontShell = showingMistake
            ? Color(red: 0.92, green: 0.40, blue: 0.32)
            : Color(red: 0.72, green: 0.77, blue: 0.85)
        let frontHighlight = showingMistake
            ? SplitlineTheme.ember
            : Color(red: 0.90, green: 0.93, blue: 0.97)
        let torsoFill = showingMistake
            ? Color(red: 0.56, green: 0.24, blue: 0.22)
            : Color(red: 0.46, green: 0.51, blue: 0.60)
        let muscleTint = showingMistake ? SplitlineTheme.ember : SplitlineTheme.volt

        // 1. Contact floor shadow beneath center of mass
        if !compactMode {
            let shadowX = (pelvis.x * 0.6 + fAnkle.x * 0.4)
            let shadowW = 54 * s
            let shadowRect = CGRect(x: shadowX - shadowW * 0.5, y: floorY - 3 * s, width: shadowW, height: 7 * s)
            ctx.fill(Path(ellipseIn: shadowRect), with: .color(Color.black.opacity(0.55)))
        }

        // 2. Back limbs (recessed matte layer)
        drawLimbSegment(from: bShoulder, to: bElbow, r1: 4.4 * s, r2: 3.3 * s, bulge: 1.05, fill: backShell, edge: nil, in: &ctx)
        drawLimbSegment(from: bElbow, to: bHand, r1: 3.3 * s, r2: 2.3 * s, bulge: 1.0, fill: backShell, edge: nil, in: &ctx)
        drawHand(at: bHand, radius: 3.0 * s, fill: backShell, in: &ctx)

        drawLimbSegment(from: bHip, to: bKnee, r1: 6.4 * s, r2: 4.5 * s, bulge: 1.18, fill: backShell, edge: nil, in: &ctx)
        drawLimbSegment(from: bKnee, to: bAnkle, r1: 4.4 * s, r2: 2.9 * s, bulge: 1.15, fill: backShell, edge: nil, in: &ctx)
        drawFootWedge(ankle: bAnkle, toe: bToe, height: 4.4 * s, fill: backShell, in: &ctx)

        // 3. Sculpted Pelvis & Torso Shell
        drawPelvisBlock(at: pelvis, waist: waist, scale: s, fill: torsoFill, in: &ctx)
        drawSculptedTorso(
            pelvis: pelvis,
            waist: waist,
            chest: chest,
            fill: torsoFill,
            rim: frontHighlight.opacity(0.45),
            in: &ctx
        )

        // Torso & Hip Active Muscle Pads
        if showMuscles && !compactMode {
            if activeMuscles.contains(.glutes) {
                let gluteCenter = CGPoint(x: pelvis.x - 3.5 * s, y: pelvis.y - 1.5 * s)
                drawMuscleGlow(at: gluteCenter, w: 12 * s, h: 10 * s, angle: angle(from: pelvis, to: waist), color: muscleTint, in: &ctx)
            }
            if activeMuscles.contains(.core) {
                let coreCenter = CGPoint(x: (pelvis.x + waist.x) * 0.5 + 2 * s, y: (pelvis.y + waist.y) * 0.5)
                drawMuscleGlow(at: coreCenter, w: 11 * s, h: 14 * s, angle: angle(from: pelvis, to: chest), color: muscleTint, in: &ctx)
            }
            if activeMuscles.contains(.upperBack) {
                let backCenter = CGPoint(x: (waist.x + chest.x) * 0.5 - 3.5 * s, y: (waist.y + chest.y) * 0.5)
                drawMuscleGlow(at: backCenter, w: 11 * s, h: 16 * s, angle: angle(from: waist, to: chest), color: muscleTint, in: &ctx)
            }
            if activeMuscles.contains(.chest) {
                let chestCenter = CGPoint(x: chest.x + 3.5 * s, y: chest.y + 1.5 * s)
                drawMuscleGlow(at: chestCenter, w: 11 * s, h: 11 * s, angle: angle(from: waist, to: chest), color: muscleTint, in: &ctx)
            }
        }

        // 4. Cervical Neck & Sculpted Dummy Head
        drawLimbSegment(from: chest, to: neck, r1: 3.4 * s, r2: 2.9 * s, bulge: 1.0, fill: backShell, edge: nil, in: &ctx)
        drawLimbSegment(from: neck, to: head, r1: 2.9 * s, r2: 2.6 * s, bulge: 1.0, fill: torsoFill, edge: nil, in: &ctx)
        drawDummyHead(at: head, lookDegrees: pose.headLookDegrees, torsoDir: angle(from: pelvis, to: chest), fill: frontShell, highlight: frontHighlight, in: &ctx)

        // 5. Foreground Sculpted Leg
        drawLimbSegment(from: fHip, to: fKnee, r1: 7.2 * s, r2: 4.8 * s, bulge: 1.24, fill: frontShell, edge: frontHighlight.opacity(0.65), in: &ctx)
        drawLimbSegment(from: fKnee, to: fAnkle, r1: 4.7 * s, r2: 3.0 * s, bulge: 1.20, fill: frontShell, edge: frontHighlight.opacity(0.55), in: &ctx)
        drawFootWedge(ankle: fAnkle, toe: fToe, height: 5.0 * s, fill: frontShell, in: &ctx)

        if showMuscles && !compactMode {
            let thighMid = DummyPose.lerp(fHip, fKnee, t: 0.45)
            let thighAngle = angle(from: fHip, to: fKnee)
            if activeMuscles.contains(.quads) {
                let qPt = CGPoint(x: thighMid.x + cos(thighAngle + .pi * 0.5) * 2.5 * s, y: thighMid.y + sin(thighAngle + .pi * 0.5) * 2.5 * s)
                drawMuscleGlow(at: qPt, w: 8 * s, h: 17 * s, angle: thighAngle + .pi * 0.5, color: muscleTint, in: &ctx)
            }
            if activeMuscles.contains(.hamstrings) {
                let hPt = CGPoint(x: thighMid.x - cos(thighAngle + .pi * 0.5) * 2.5 * s, y: thighMid.y - sin(thighAngle + .pi * 0.5) * 2.5 * s)
                drawMuscleGlow(at: hPt, w: 7 * s, h: 16 * s, angle: thighAngle + .pi * 0.5, color: muscleTint, in: &ctx)
            }
            if activeMuscles.contains(.calves) {
                let calfMid = DummyPose.lerp(fKnee, fAnkle, t: 0.36)
                let shinAngle = angle(from: fKnee, to: fAnkle)
                drawMuscleGlow(at: calfMid, w: 7 * s, h: 14 * s, angle: shinAngle + .pi * 0.5, color: muscleTint, in: &ctx)
            }
        }

        // 6. Foreground Sculpted Arm
        drawLimbSegment(from: fShoulder, to: fElbow, r1: 4.9 * s, r2: 3.5 * s, bulge: 1.12, fill: frontShell, edge: frontHighlight.opacity(0.65), in: &ctx)
        drawLimbSegment(from: fElbow, to: fHand, r1: 3.5 * s, r2: 2.4 * s, bulge: 1.08, fill: frontShell, edge: frontHighlight.opacity(0.55), in: &ctx)
        drawHand(at: fHand, radius: 3.3 * s, fill: frontHighlight, in: &ctx)

        if showMuscles && !compactMode {
            if activeMuscles.contains(.shoulders) {
                drawMuscleGlow(at: fShoulder, w: 10 * s, h: 10 * s, angle: 0, color: muscleTint, in: &ctx)
            }
            if activeMuscles.contains(.armsGrip) {
                let foreMid = DummyPose.lerp(fElbow, fHand, t: 0.42)
                drawMuscleGlow(at: foreMid, w: 6 * s, h: 12 * s, angle: angle(from: fElbow, to: fHand) + .pi * 0.5, color: muscleTint, in: &ctx)
            }
        }

        // 7. Machined Mechanical Ball Joints
        let jointPoints = [fHip, fKnee, fAnkle, fShoulder, fElbow]
        for pt in jointPoints {
            drawMechanicalJoint(at: pt, radius: compactMode ? 2.2 * s : 3.2 * s, in: &ctx)
        }

        // Highlight / Fault Telemetry Reticle
        if !compactMode, let normJoint = highlightJoint {
            let jp = screen(normJoint)
            let reticleColor = showingMistake ? SplitlineTheme.ember : accentColor
            let outerR: CGFloat = 9.5 * s
            ctx.stroke(
                Path(ellipseIn: CGRect(x: jp.x - outerR, y: jp.y - outerR, width: outerR * 2, height: outerR * 2)),
                with: .color(reticleColor.opacity(0.9)),
                style: StrokeStyle(lineWidth: 1.6 * s, dash: showingMistake ? [3 * s, 2 * s] : [])
            )
            let innerR: CGFloat = 4.2 * s
            ctx.fill(
                Path(ellipseIn: CGRect(x: jp.x - innerR, y: jp.y - innerR, width: innerR * 2, height: innerR * 2)),
                with: .color(reticleColor)
            )
        }
    }

    // MARK: - Anatomical Segment Geometry Helpers

    private func angle(from a: CGPoint, to b: CGPoint) -> CGFloat {
        atan2(b.y - a.y, b.x - a.x)
    }

    private func drawLimbSegment(
        from a: CGPoint,
        to b: CGPoint,
        r1: CGFloat,
        r2: CGFloat,
        bulge: CGFloat,
        fill: Color,
        edge: Color?,
        in ctx: inout GraphicsContext
    ) {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let len = max(1.0, hypot(dx, dy))
        let ux = dx / len
        let uy = dy / len
        let nx = -uy
        let ny = ux

        let a1 = CGPoint(x: a.x + nx * r1, y: a.y + ny * r1)
        let a2 = CGPoint(x: a.x - nx * r1, y: a.y - ny * r1)
        let b1 = CGPoint(x: b.x + nx * r2, y: b.y + ny * r2)
        let b2 = CGPoint(x: b.x - nx * r2, y: b.y - ny * r2)

        let mid = CGPoint(x: (a.x + b.x) * 0.5, y: (a.y + b.y) * 0.5)
        let midR = ((r1 + r2) * 0.5) * bulge
        let c1 = CGPoint(x: mid.x + nx * midR, y: mid.y + ny * midR)
        let c2 = CGPoint(x: mid.x - nx * midR, y: mid.y - ny * midR)

        var path = Path()
        path.move(to: a1)
        path.addQuadCurve(to: b1, control: c1)
        path.addArc(center: b, radius: r2, startAngle: Angle(radians: atan2(ny, nx)), endAngle: Angle(radians: atan2(-ny, -nx)), clockwise: false)
        path.addQuadCurve(to: a2, control: c2)
        path.addArc(center: a, radius: r1, startAngle: Angle(radians: atan2(-ny, -nx)), endAngle: Angle(radians: atan2(ny, nx)), clockwise: false)
        path.closeSubpath()

        ctx.fill(path, with: .color(fill))

        if let edge, !compactMode {
            var seam = Path()
            seam.move(to: a1)
            seam.addQuadCurve(to: b1, control: c1)
            ctx.stroke(seam, with: .color(edge), lineWidth: 1.0 * s)
        }
    }

    private func drawPelvisBlock(at pelvis: CGPoint, waist: CGPoint, scale: CGFloat, fill: Color, in ctx: inout GraphicsContext) {
        let dir = angle(from: pelvis, to: waist)
        let w: CGFloat = 15 * scale
        let h: CGFloat = 12 * scale
        var transform = CGAffineTransform(translationX: pelvis.x, y: pelvis.y)
        transform = transform.rotated(by: dir + .pi * 0.5)
        let rect = CGRect(x: -w * 0.5, y: -h * 0.45, width: w, height: h)
        let path = Path(roundedRect: rect, cornerRadius: 5 * scale).applying(transform)
        ctx.fill(path, with: .color(fill))
    }

    private func drawSculptedTorso(
        pelvis: CGPoint,
        waist: CGPoint,
        chest: CGPoint,
        fill: Color,
        rim: Color,
        in ctx: inout GraphicsContext
    ) {
        let axisAngle = angle(from: pelvis, to: chest)
        let nx = -sin(axisAngle)
        let ny = cos(axisAngle)

        let pelvisHalfW: CGFloat = 6.6 * s
        let waistHalfW: CGFloat = 5.6 * s
        let chestHalfW: CGFloat = 9.2 * s

        let pL = CGPoint(x: pelvis.x + nx * pelvisHalfW, y: pelvis.y + ny * pelvisHalfW)
        let pR = CGPoint(x: pelvis.x - nx * pelvisHalfW, y: pelvis.y - ny * pelvisHalfW)
        let wL = CGPoint(x: waist.x + nx * waistHalfW, y: waist.y + ny * waistHalfW)
        let wR = CGPoint(x: waist.x - nx * waistHalfW, y: waist.y - ny * waistHalfW)
        let cL = CGPoint(x: chest.x + nx * chestHalfW, y: chest.y + ny * chestHalfW)
        let cR = CGPoint(x: chest.x - nx * chestHalfW, y: chest.y - ny * chestHalfW)

        var torso = Path()
        torso.move(to: pL)
        torso.addCurve(to: cL, control1: wL, control2: wL)
        torso.addQuadCurve(to: cR, control: CGPoint(x: chest.x + cos(axisAngle) * 5.0 * s, y: chest.y + sin(axisAngle) * 5.0 * s))
        torso.addCurve(to: pR, control1: wR, control2: wR)
        torso.closeSubpath()

        ctx.fill(torso, with: .color(fill))

        if !compactMode {
            // Subtle torso front seam & studio rim
            var seam = Path()
            seam.move(to: pelvis)
            seam.addLine(to: chest)
            ctx.stroke(seam, with: .color(Color.black.opacity(0.26)), lineWidth: 1.2 * s)

            ctx.stroke(torso, with: .color(rim), lineWidth: 0.9 * s)
        }
    }

    private func drawDummyHead(
        at head: CGPoint,
        lookDegrees: Double,
        torsoDir: CGFloat,
        fill: Color,
        highlight: Color,
        in ctx: inout GraphicsContext
    ) {
        let rX: CGFloat = compactMode ? 4.4 * s : 7.6 * s
        let rY: CGFloat = compactMode ? 5.1 * s : 8.8 * s
        let rot = (lookDegrees * .pi / 180.0) + (torsoDir + .pi * 0.5) * 0.25

        var t = CGAffineTransform(translationX: head.x, y: head.y)
        t = t.rotated(by: rot)

        let craniumRect = CGRect(x: -rX, y: -rY, width: rX * 2, height: rY * 2)
        let cranium = Path(roundedRect: craniumRect, cornerRadius: rX * 0.9).applying(t)
        ctx.fill(cranium, with: .color(fill))

        if !compactMode {
            ctx.stroke(cranium, with: .color(highlight), lineWidth: 0.9 * s)

            // Studio dummy visor stripe
            let visorRect = CGRect(x: rX * 0.05, y: -rY * 0.34, width: rX * 0.92, height: rY * 0.42)
            let visor = Path(roundedRect: visorRect, cornerRadius: 2.0 * s).applying(t)
            ctx.fill(visor, with: .color(SplitlineTheme.obsidian.opacity(0.88)))

            // Precision dummy temple crosshair mark
            let markCenter = CGPoint(x: -rX * 0.12, y: -rY * 0.14).applying(t)
            let mr: CGFloat = 2.6 * s
            ctx.stroke(
                Path(ellipseIn: CGRect(x: markCenter.x - mr, y: markCenter.y - mr, width: mr * 2, height: mr * 2)),
                with: .color(SplitlineTheme.obsidian.opacity(0.65)),
                lineWidth: 0.9 * s
            )
            var cross = Path()
            cross.move(to: CGPoint(x: markCenter.x - mr, y: markCenter.y))
            cross.addLine(to: CGPoint(x: markCenter.x + mr, y: markCenter.y))
            cross.move(to: CGPoint(x: markCenter.x, y: markCenter.y - mr))
            cross.addLine(to: CGPoint(x: markCenter.x, y: markCenter.y + mr))
            ctx.stroke(cross, with: .color(SplitlineTheme.obsidian.opacity(0.65)), lineWidth: 0.8 * s)
        }
    }

    private func drawFootWedge(ankle: CGPoint, toe: CGPoint, height: CGFloat, fill: Color, in ctx: inout GraphicsContext) {
        let heel = CGPoint(x: ankle.x - 4.0 * s, y: max(ankle.y, toe.y) + height * 0.5)
        let soleToe = CGPoint(x: toe.x + 2.0 * s, y: toe.y + height * 0.3)
        let vamp = CGPoint(x: ankle.x + 2.5 * s, y: ankle.y - height * 0.55)

        var shoe = Path()
        shoe.move(to: heel)
        shoe.addLine(to: soleToe)
        shoe.addQuadCurve(to: vamp, control: CGPoint(x: soleToe.x, y: vamp.y + 1.5 * s))
        shoe.addLine(to: CGPoint(x: heel.x, y: ankle.y - height * 0.3))
        shoe.closeSubpath()
        ctx.fill(shoe, with: .color(fill))
    }

    private func drawHand(at hand: CGPoint, radius: CGFloat, fill: Color, in ctx: inout GraphicsContext) {
        let rect = CGRect(x: hand.x - radius, y: hand.y - radius, width: radius * 2, height: radius * 2)
        ctx.fill(Path(ellipseIn: rect), with: .color(fill))
    }

    private func drawMechanicalJoint(at pt: CGPoint, radius: CGFloat, in ctx: inout GraphicsContext) {
        let socketR = radius * 1.25
        ctx.fill(
            Path(ellipseIn: CGRect(x: pt.x - socketR, y: pt.y - socketR, width: socketR * 2, height: socketR * 2)),
            with: .color(SplitlineTheme.obsidian.opacity(0.92))
        )
        let ballR = radius * 0.72
        ctx.fill(
            Path(ellipseIn: CGRect(x: pt.x - ballR, y: pt.y - ballR, width: ballR * 2, height: ballR * 2)),
            with: .color(showingMistake ? SplitlineTheme.ember : accentColor)
        )
    }

    private func drawMuscleGlow(
        at center: CGPoint,
        w: CGFloat,
        h: CGFloat,
        angle: CGFloat,
        color: Color,
        in ctx: inout GraphicsContext
    ) {
        var transform = CGAffineTransform(translationX: center.x, y: center.y)
        transform = transform.rotated(by: angle)
        let rect = CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h)
        let path = Path(ellipseIn: rect).applying(transform)
        ctx.fill(path, with: .color(color.opacity(0.32)))
        ctx.stroke(path, with: .color(color.opacity(0.75)), lineWidth: 1.0 * s)
    }

    func drawJointAngleArc(
        vertexNorm: CGPoint,
        aNorm: CGPoint,
        bNorm: CGPoint,
        label: String,
        color: Color,
        in ctx: inout GraphicsContext
    ) {
        guard !compactMode else { return }
        let v = screen(vertexNorm)
        let a = screen(aNorm)
        let b = screen(bNorm)
        let a1 = atan2(a.y - v.y, a.x - v.x)
        let a2 = atan2(b.y - v.y, b.x - v.x)

        var diff = a2 - a1
        while diff > .pi { diff -= .pi * 2 }
        while diff < -.pi { diff += .pi * 2 }

        var arc = Path()
        arc.addArc(center: v, radius: 16 * s, startAngle: Angle(radians: a1), endAngle: Angle(radians: a1 + diff), clockwise: diff < 0)
        ctx.stroke(arc, with: .color(color.opacity(0.85)), style: StrokeStyle(lineWidth: 1.6, dash: [3, 2]))

        let midAngle = a1 + diff * 0.5
        let labelPt = CGPoint(x: v.x + cos(midAngle) * 26 * s, y: v.y + sin(midAngle) * 26 * s)
        ctx.draw(
            Text(label)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundColor(color),
            at: labelPt
        )
    }
}

// MARK: - Interactive Front / Back Standing Body Map Dummy

struct FrontBodyMapDummyView: View {
    let muscleScores: [DummyMuscleZone: Int]
    let activeJointFlags: [JointCheckArea]
    @Binding var selectedZone: DummyMuscleZone
    @Binding var isPosterior: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulseJoints = false

    var body: some View {
        ZStack {
            Canvas { ctx, size in
                drawStandingDummy(ctx: &ctx, size: size)
            }

            GeometryReader { geo in
                ForEach(tappableAnchors) { anchor in
                    let pos = CGPoint(x: geo.size.width * anchor.x, y: geo.size.height * anchor.y)
                    Button {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                            selectedZone = anchor.zone
                        }
                    } label: {
                        Color.clear
                            .frame(width: anchor.hitWidth, height: anchor.hitHeight)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .position(pos)
                    .accessibilityLabel(anchor.zone.displayName)
                }
            }
        }
        .aspectRatio(0.62, contentMode: .fit)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                pulseJoints = true
            }
        }
        .sensoryFeedback(.selection, trigger: selectedZone)
    }

    private struct TapAnchor: Identifiable {
        let zone: DummyMuscleZone
        let x: CGFloat
        let y: CGFloat
        let hitWidth: CGFloat
        let hitHeight: CGFloat

        var id: String { "\(zone.rawValue)-\(Int(x * 100))-\(Int(y * 100))" }
    }

    private var tappableAnchors: [TapAnchor] {
        if isPosterior {
            return [
                TapAnchor(zone: .shoulders, x: 0.50, y: 0.22, hitWidth: 94, hitHeight: 28),
                TapAnchor(zone: .upperBack, x: 0.50, y: 0.30, hitWidth: 64, hitHeight: 34),
                TapAnchor(zone: .armsGrip, x: 0.22, y: 0.36, hitWidth: 36, hitHeight: 62),
                TapAnchor(zone: .armsGrip, x: 0.78, y: 0.36, hitWidth: 36, hitHeight: 62),
                TapAnchor(zone: .core, x: 0.50, y: 0.40, hitWidth: 52, hitHeight: 28),
                TapAnchor(zone: .glutes, x: 0.50, y: 0.49, hitWidth: 66, hitHeight: 30),
                TapAnchor(zone: .hamstrings, x: 0.50, y: 0.63, hitWidth: 74, hitHeight: 46),
                TapAnchor(zone: .calves, x: 0.50, y: 0.80, hitWidth: 74, hitHeight: 44)
            ]
        } else {
            return [
                TapAnchor(zone: .shoulders, x: 0.50, y: 0.22, hitWidth: 94, hitHeight: 28),
                TapAnchor(zone: .chest, x: 0.50, y: 0.29, hitWidth: 62, hitHeight: 30),
                TapAnchor(zone: .armsGrip, x: 0.22, y: 0.36, hitWidth: 36, hitHeight: 62),
                TapAnchor(zone: .armsGrip, x: 0.78, y: 0.36, hitWidth: 36, hitHeight: 62),
                TapAnchor(zone: .core, x: 0.50, y: 0.40, hitWidth: 52, hitHeight: 34),
                TapAnchor(zone: .glutes, x: 0.50, y: 0.50, hitWidth: 66, hitHeight: 24),
                TapAnchor(zone: .quads, x: 0.50, y: 0.62, hitWidth: 74, hitHeight: 48),
                TapAnchor(zone: .calves, x: 0.50, y: 0.80, hitWidth: 74, hitHeight: 44)
            ]
        }
    }

    private func freshnessColor(for zone: DummyMuscleZone) -> Color {
        let score = muscleScores[zone] ?? 80
        if score >= 75 { return SplitlineTheme.mint }
        if score >= 52 { return SplitlineTheme.amber }
        return SplitlineTheme.ember
    }

    private func drawStandingDummy(ctx: inout GraphicsContext, size: CGSize) {
        let w = size.width
        let h = size.height
        let cx = w * 0.5
        let baseShell = Color(red: 0.30, green: 0.34, blue: 0.42)
        let shellStroke = Color.white.opacity(0.18)

        func p(_ nx: CGFloat, _ ny: CGFloat) -> CGPoint {
            CGPoint(x: w * nx, y: h * ny)
        }

        // Floor shadow
        ctx.fill(
            Path(ellipseIn: CGRect(x: cx - w * 0.26, y: h * 0.935, width: w * 0.52, height: h * 0.045)),
            with: .color(Color.black.opacity(0.45))
        )

        // Head & Neck (Sculpted Dummy Cranium)
        let neckRect = CGRect(x: cx - w * 0.055, y: h * 0.145, width: w * 0.11, height: h * 0.055)
        ctx.fill(Path(roundedRect: neckRect, cornerRadius: 4), with: .color(baseShell))

        let headRect = CGRect(x: cx - w * 0.085, y: h * 0.04, width: w * 0.17, height: h * 0.125)
        let headPath = Path(roundedRect: headRect, cornerRadius: w * 0.08)
        ctx.fill(headPath, with: .color(Color(red: 0.52, green: 0.57, blue: 0.66)))
        ctx.stroke(headPath, with: .color(shellStroke), lineWidth: 1)

        if !isPosterior {
            let visor = Path(roundedRect: CGRect(x: cx - w * 0.062, y: h * 0.082, width: w * 0.124, height: h * 0.026), cornerRadius: 3)
            ctx.fill(visor, with: .color(SplitlineTheme.obsidian.opacity(0.88)))
        } else {
            var seam = Path()
            seam.move(to: CGPoint(x: cx, y: h * 0.045))
            seam.addLine(to: CGPoint(x: cx, y: h * 0.155))
            ctx.stroke(seam, with: .color(SplitlineTheme.obsidian.opacity(0.55)), lineWidth: 1.4)
        }

        // Torso Silhouette Base
        var torso = Path()
        torso.move(to: p(0.32, 0.20))
        torso.addLine(to: p(0.68, 0.20))
        torso.addQuadCurve(to: p(0.61, 0.38), control: p(0.67, 0.30))
        torso.addLine(to: p(0.63, 0.50))
        torso.addQuadCurve(to: p(0.37, 0.50), control: p(0.50, 0.54))
        torso.addLine(to: p(0.39, 0.38))
        torso.addQuadCurve(to: p(0.32, 0.20), control: p(0.33, 0.30))
        torso.closeSubpath()
        ctx.fill(torso, with: .color(baseShell))
        ctx.stroke(torso, with: .color(shellStroke), lineWidth: 1)

        // Arms & Legs Base Capsules
        let limbPairs: [(CGPoint, CGPoint, CGFloat)] = [
            (p(0.31, 0.22), p(0.24, 0.36), w * 0.048),
            (p(0.24, 0.36), p(0.19, 0.50), w * 0.038),
            (p(0.69, 0.22), p(0.76, 0.36), w * 0.048),
            (p(0.76, 0.36), p(0.81, 0.50), w * 0.038),
            (p(0.41, 0.51), p(0.39, 0.71), w * 0.068),
            (p(0.39, 0.71), p(0.38, 0.90), w * 0.048),
            (p(0.59, 0.51), p(0.61, 0.71), w * 0.068),
            (p(0.61, 0.71), p(0.62, 0.90), w * 0.048)
        ]
        for (a, b, rad) in limbPairs {
            var line = Path()
            line.move(to: a)
            line.addLine(to: b)
            ctx.stroke(line, with: .color(baseShell), style: StrokeStyle(lineWidth: rad * 2, lineCap: .round))
        }

        // Sculpted Muscle Zone Overlays
        func drawZonePad(_ rect: CGRect, zone: DummyMuscleZone, radius: CGFloat = 8) {
            let tint = freshnessColor(for: zone)
            let isSelected = selectedZone == zone
            let path = Path(roundedRect: rect, cornerRadius: radius)
            ctx.fill(path, with: .color(tint.opacity(isSelected ? 0.56 : 0.28)))
            ctx.stroke(
                path,
                with: .color(isSelected ? SplitlineTheme.volt : tint.opacity(0.78)),
                lineWidth: isSelected ? 2.0 : 1.0
            )
        }

        // Shoulders (both views)
        drawZonePad(CGRect(x: w * 0.23, y: h * 0.185, width: w * 0.13, height: h * 0.07), zone: .shoulders, radius: 10)
        drawZonePad(CGRect(x: w * 0.64, y: h * 0.185, width: w * 0.13, height: h * 0.07), zone: .shoulders, radius: 10)

        // Arms & Forearms (both views)
        drawZonePad(CGRect(x: w * 0.155, y: h * 0.34, width: w * 0.095, height: h * 0.145), zone: .armsGrip, radius: 8)
        drawZonePad(CGRect(x: w * 0.75, y: h * 0.34, width: w * 0.095, height: h * 0.145), zone: .armsGrip, radius: 8)

        if isPosterior {
            drawZonePad(CGRect(x: w * 0.365, y: h * 0.215, width: w * 0.27, height: h * 0.125), zone: .upperBack, radius: 9)
            drawZonePad(CGRect(x: w * 0.40, y: h * 0.35, width: w * 0.20, height: h * 0.09), zone: .core, radius: 7)
            drawZonePad(CGRect(x: w * 0.355, y: h * 0.45, width: w * 0.135, height: h * 0.085), zone: .glutes, radius: 10)
            drawZonePad(CGRect(x: w * 0.51, y: h * 0.45, width: w * 0.135, height: h * 0.085), zone: .glutes, radius: 10)
            drawZonePad(CGRect(x: w * 0.345, y: h * 0.55, width: w * 0.12, height: h * 0.145), zone: .hamstrings, radius: 10)
            drawZonePad(CGRect(x: w * 0.535, y: h * 0.55, width: w * 0.12, height: h * 0.145), zone: .hamstrings, radius: 10)
            drawZonePad(CGRect(x: w * 0.345, y: h * 0.74, width: w * 0.105, height: h * 0.14), zone: .calves, radius: 9)
            drawZonePad(CGRect(x: w * 0.55, y: h * 0.74, width: w * 0.105, height: h * 0.14), zone: .calves, radius: 9)
        } else {
            drawZonePad(CGRect(x: w * 0.365, y: h * 0.22, width: w * 0.27, height: h * 0.10), zone: .chest, radius: 8)
            drawZonePad(CGRect(x: w * 0.405, y: h * 0.335, width: w * 0.19, height: h * 0.13), zone: .core, radius: 7)
            drawZonePad(CGRect(x: w * 0.33, y: h * 0.47, width: w * 0.09, height: h * 0.065), zone: .glutes, radius: 7)
            drawZonePad(CGRect(x: w * 0.58, y: h * 0.47, width: w * 0.09, height: h * 0.065), zone: .glutes, radius: 7)
            drawZonePad(CGRect(x: w * 0.34, y: h * 0.545, width: w * 0.125, height: h * 0.15), zone: .quads, radius: 10)
            drawZonePad(CGRect(x: w * 0.535, y: h * 0.545, width: w * 0.125, height: h * 0.15), zone: .quads, radius: 10)
            drawZonePad(CGRect(x: w * 0.345, y: h * 0.74, width: w * 0.105, height: h * 0.14), zone: .calves, radius: 9)
            drawZonePad(CGRect(x: w * 0.55, y: h * 0.74, width: w * 0.105, height: h * 0.14), zone: .calves, radius: 9)
        }

        // Mechanical Joint Caps
        let mechanicalJoints = [
            p(0.30, 0.22), p(0.70, 0.22),
            p(0.24, 0.36), p(0.76, 0.36),
            p(0.41, 0.51), p(0.59, 0.51),
            p(0.39, 0.71), p(0.61, 0.71),
            p(0.38, 0.90), p(0.62, 0.90)
        ]
        for jp in mechanicalJoints {
            ctx.fill(Path(ellipseIn: CGRect(x: jp.x - 4, y: jp.y - 4, width: 8, height: 8)), with: .color(SplitlineTheme.obsidian))
            ctx.fill(Path(ellipseIn: CGRect(x: jp.x - 2.2, y: jp.y - 2.2, width: 4.4, height: 4.4)), with: .color(SplitlineTheme.chalk.opacity(0.65)))
        }

        // Active Joint-Shield Halos
        let shieldFlags = activeJointFlags.filter { $0 != .allGood }
        for flag in shieldFlags {
            let targets: [CGPoint] = switch flag {
            case .allGood: []
            case .knees: [p(0.39, 0.71), p(0.61, 0.71)]
            case .lowerBack: [p(0.50, 0.42)]
            case .shoulders: [p(0.30, 0.22), p(0.70, 0.22)]
            case .calvesAchilles: [p(0.38, 0.88), p(0.62, 0.88)]
            }
            let r: CGFloat = (!reduceMotion && pulseJoints) ? 13.5 : 10.0
            for t in targets {
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: t.x - r, y: t.y - r, width: r * 2, height: r * 2)),
                    with: .color(SplitlineTheme.amber.opacity(0.88)),
                    style: StrokeStyle(lineWidth: 2, dash: [3, 2])
                )
            }
        }
    }
}
