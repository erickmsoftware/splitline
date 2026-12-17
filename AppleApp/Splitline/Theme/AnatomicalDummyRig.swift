import SwiftUI
import SplitlineCore

// MARK: - Muscle Anatomy Zones (Shared by Body Readiness Card & Exercise Visual Aids)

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
        case .shoulders: "Shoulders"
        case .chest: "Chest & Push"
        case .upperBack: "Upper Back & Lats"
        case .core: "Core & Spine"
        case .glutes: "Glutes & Hips"
        case .quads: "Quads & Knees"
        case .hamstrings: "Hamstrings"
        case .calves: "Calves & Achilles"
        case .armsGrip: "Arms & Grip"
        }
    }

    public var isPosteriorPrimary: Bool {
        switch self {
        case .upperBack, .glutes, .hamstrings, .calves:
            true
        case .shoulders, .chest, .core, .quads, .armsGrip:
            false
        }
    }
}

// MARK: - Highlight Mode for Front / Back Anatomical Dummy

enum DummyHighlightMode: Equatable, Sendable {
    case freshness(scores: [DummyMuscleZone: Int], activeJointFlags: [JointCheckArea])
    case targetMuscles(primary: Set<DummyMuscleZone>, secondary: Set<DummyMuscleZone>, accent: Color)
}

// MARK: - Anthropometric Constants (1.78 m Adult Proportions)

enum DummyAnatomy {
    static let totalHeight: CGFloat = 1.78
    static let footHeight: CGFloat = 0.08
    static let footHeelBack: CGFloat = 0.055
    static let footToeForward: CGFloat = 0.165
    static let shinLength: CGFloat = 0.42
    static let thighLength: CGFloat = 0.43
    static let pelvisHeight: CGFloat = 0.11
    static let lumbarLength: CGFloat = 0.16
    static let thoraxLength: CGFloat = 0.25
    static let neckLength: CGFloat = 0.09
    static let headHeight: CGFloat = 0.22
    static let headRadiusX: CGFloat = 0.088
    static let headRadiusY: CGFloat = 0.106
    static let upperArmLength: CGFloat = 0.30
    static let forearmLength: CGFloat = 0.27
    static let handLength: CGFloat = 0.10
}

// MARK: - Two-Bone Analytical Inverse Kinematics

enum DummyIK {
    /// Solves the intermediate joint position (knee or elbow) in metric (+X forward, +Y up) space.
    /// - Parameters:
    ///   - root: Proximal joint (hip or shoulder).
    ///   - target: Desired distal end-effector (ankle or wrist).
    ///   - length1: Proximal segment length (thigh or upperArm).
    ///   - length2: Distal segment length (shin or forearm).
    ///   - bendSign: `+1` bends anteriorly/counter-clockwise (knees); `-1` bends posteriorly/clockwise (elbows).
    /// - Returns: `(joint, clampedTarget)` preserving rigid segment lengths without stretching.
    static func solveTwoBone(
        root: CGPoint,
        target: CGPoint,
        length1: CGFloat,
        length2: CGFloat,
        bendSign: CGFloat
    ) -> (joint: CGPoint, end: CGPoint) {
        let dx = target.x - root.x
        let dy = target.y - root.y
        let rawDist = hypot(dx, dy)

        let minDist = abs(length1 - length2) + 0.012
        let maxDist = (length1 + length2) * 0.996

        let dirX: CGFloat
        let dirY: CGFloat
        if rawDist > 0.0001 {
            dirX = dx / rawDist
            dirY = dy / rawDist
        } else {
            dirX = 0
            dirY = -1
        }

        let clampedDist = min(max(rawDist, minDist), maxDist)
        let clampedEnd = CGPoint(
            x: root.x + dirX * clampedDist,
            y: root.y + dirY * clampedDist
        )

        let baseAngle = atan2(dirY, dirX)
        let cosAlphaRaw = (length1 * length1 + clampedDist * clampedDist - length2 * length2) / (2 * length1 * clampedDist)
        let cosAlpha = min(max(cosAlphaRaw, -1.0), 1.0)
        let alpha = acos(cosAlpha)

        let seg1Angle = baseAngle + bendSign * alpha
        let joint = CGPoint(
            x: root.x + cos(seg1Angle) * length1,
            y: root.y + sin(seg1Angle) * length1
        )

        return (joint, clampedEnd)
    }

    static func unitFromVertical(_ degreesClockwise: CGFloat) -> CGPoint {
        let rad = degreesClockwise * .pi / 180.0
        return CGPoint(x: sin(rad), y: cos(rad))
    }

    static func internalAngleDeg(a: CGPoint, vertex: CGPoint, b: CGPoint) -> Int {
        let v1x = a.x - vertex.x
        let v1y = a.y - vertex.y
        let v2x = b.x - vertex.x
        let v2y = b.y - vertex.y
        let m1 = hypot(v1x, v1y)
        let m2 = hypot(v2x, v2y)
        guard m1 > 0.0001, m2 > 0.0001 else { return 180 }
        let cosTheta = min(max((v1x * v2x + v1y * v2y) / (m1 * m2), -1.0), 1.0)
        return Int((acos(cosTheta) * 180.0 / .pi).rounded())
    }
}

// MARK: - Kinematic Input State (Interpolated Before Solving IK)
// Foot pitch convention (`heelLiftDeg`):
//   0°   = flat sole planted on ground
//  +deg  = heel lifted upward, pushing off ball of foot / toes (+15°..+68°)
//  -deg  = dorsiflexed heel strike (-8°..-14°)

struct DummyKinematicState: Sendable {
    var hip: CGPoint
    var trunkAngleDeg: CGFloat
    var lumbarFlexionDeg: CGFloat
    var headTiltDeg: CGFloat

    var nearAnkle: CGPoint
    var nearFootAngleDeg: CGFloat
    var farAnkle: CGPoint
    var farFootAngleDeg: CGFloat

    var nearHand: CGPoint
    var farHand: CGPoint

    var nearKneeBend: CGFloat
    var farKneeBend: CGFloat
    var nearElbowBend: CGFloat
    var farElbowBend: CGFloat

    init(
        hip: CGPoint,
        trunkAngleDeg: CGFloat = 0,
        lumbarFlexionDeg: CGFloat = 0,
        headTiltDeg: CGFloat = 0,
        nearAnkle: CGPoint,
        nearFootAngleDeg: CGFloat = 0,
        farAnkle: CGPoint? = nil,
        farFootAngleDeg: CGFloat? = nil,
        nearHand: CGPoint,
        farHand: CGPoint? = nil,
        nearKneeBend: CGFloat = 1,
        farKneeBend: CGFloat = 1,
        nearElbowBend: CGFloat = -1,
        farElbowBend: CGFloat = -1
    ) {
        self.hip = hip
        self.trunkAngleDeg = trunkAngleDeg
        self.lumbarFlexionDeg = lumbarFlexionDeg
        self.headTiltDeg = headTiltDeg
        self.nearAnkle = nearAnkle
        self.nearFootAngleDeg = nearFootAngleDeg
        self.farAnkle = farAnkle ?? CGPoint(x: nearAnkle.x - 0.04, y: nearAnkle.y)
        self.farFootAngleDeg = farFootAngleDeg ?? nearFootAngleDeg
        self.nearHand = nearHand
        self.farHand = farHand ?? CGPoint(x: nearHand.x + 0.03, y: nearHand.y + 0.01)
        self.nearKneeBend = nearKneeBend
        self.farKneeBend = farKneeBend
        self.nearElbowBend = nearElbowBend
        self.farElbowBend = farElbowBend
    }

    static func lerp(_ a: CGFloat, _ b: CGFloat, t: CGFloat) -> CGFloat {
        a + (b - a) * t
    }

    static func lerpPoint(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint {
        CGPoint(x: lerp(a.x, b.x, t: t), y: lerp(a.y, b.y, t: t))
    }

    /// Cubic smoothstep interpolation in kinematic space before IK guarantees constant limb lengths.
    static func interpolated(from a: DummyKinematicState, to b: DummyKinematicState, t rawT: Double) -> DummyKinematicState {
        let clamped = min(max(rawT, 0.0), 1.0)
        let s = CGFloat(clamped * clamped * (3.0 - 2.0 * clamped))
        return DummyKinematicState(
            hip: lerpPoint(a.hip, b.hip, t: s),
            trunkAngleDeg: lerp(a.trunkAngleDeg, b.trunkAngleDeg, t: s),
            lumbarFlexionDeg: lerp(a.lumbarFlexionDeg, b.lumbarFlexionDeg, t: s),
            headTiltDeg: lerp(a.headTiltDeg, b.headTiltDeg, t: s),
            nearAnkle: lerpPoint(a.nearAnkle, b.nearAnkle, t: s),
            nearFootAngleDeg: lerp(a.nearFootAngleDeg, b.nearFootAngleDeg, t: s),
            farAnkle: lerpPoint(a.farAnkle, b.farAnkle, t: s),
            farFootAngleDeg: lerp(a.farFootAngleDeg, b.farFootAngleDeg, t: s),
            nearHand: lerpPoint(a.nearHand, b.nearHand, t: s),
            farHand: lerpPoint(a.farHand, b.farHand, t: s),
            nearKneeBend: b.nearKneeBend,
            farKneeBend: b.farKneeBend,
            nearElbowBend: b.nearElbowBend,
            farElbowBend: b.farElbowBend
        )
    }

    /// Velocity-continuous Catmull-Rom spline interpolation for smooth cyclic 60fps kinematics.
    static func catmullRom(
        p0: DummyKinematicState,
        p1: DummyKinematicState,
        p2: DummyKinematicState,
        p3: DummyKinematicState,
        t rawT: Double
    ) -> DummyKinematicState {
        let t = CGFloat(min(max(rawT, 0.0), 1.0))
        let t2 = t * t
        let t3 = t2 * t

        func cr(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
            let f0 = 2.0 * b
            let f1 = (-a + c) * t
            let f2 = (2.0 * a - 5.0 * b + 4.0 * c - d) * t2
            let f3 = (-a + 3.0 * b - 3.0 * c + d) * t3
            return 0.5 * (f0 + f1 + f2 + f3)
        }

        func crPoint(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint) -> CGPoint {
            CGPoint(x: cr(a.x, b.x, c.x, d.x), y: cr(a.y, b.y, c.y, d.y))
        }

        return DummyKinematicState(
            hip: crPoint(p0.hip, p1.hip, p2.hip, p3.hip),
            trunkAngleDeg: cr(p0.trunkAngleDeg, p1.trunkAngleDeg, p2.trunkAngleDeg, p3.trunkAngleDeg),
            lumbarFlexionDeg: cr(p0.lumbarFlexionDeg, p1.lumbarFlexionDeg, p2.lumbarFlexionDeg, p3.lumbarFlexionDeg),
            headTiltDeg: cr(p0.headTiltDeg, p1.headTiltDeg, p2.headTiltDeg, p3.headTiltDeg),
            nearAnkle: crPoint(p0.nearAnkle, p1.nearAnkle, p2.nearAnkle, p3.nearAnkle),
            nearFootAngleDeg: cr(p0.nearFootAngleDeg, p1.nearFootAngleDeg, p2.nearFootAngleDeg, p3.nearFootAngleDeg),
            farAnkle: crPoint(p0.farAnkle, p1.farAnkle, p2.farAnkle, p3.farAnkle),
            farFootAngleDeg: cr(p0.farFootAngleDeg, p1.farFootAngleDeg, p2.farFootAngleDeg, p3.farFootAngleDeg),
            nearHand: crPoint(p0.nearHand, p1.nearHand, p2.nearHand, p3.nearHand),
            farHand: crPoint(p0.farHand, p1.farHand, p2.farHand, p3.farHand),
            nearKneeBend: p2.nearKneeBend,
            farKneeBend: p2.farKneeBend,
            nearElbowBend: p2.nearElbowBend,
            farElbowBend: p2.farElbowBend
        )
    }
}

// MARK: - Solved Anatomical Pose (World Meters +X Forward, +Y Up)

struct DummyPose: Sendable {
    let hip: CGPoint
    let waist: CGPoint
    let midSpine: CGPoint
    let shoulder: CGPoint
    let neck: CGPoint
    let head: CGPoint

    let nearKnee: CGPoint
    let nearAnkle: CGPoint
    let nearFootAngleDeg: CGFloat

    let farKnee: CGPoint
    let farAnkle: CGPoint
    let farFootAngleDeg: CGFloat

    let nearElbow: CGPoint
    let nearHand: CGPoint

    let farElbow: CGPoint
    let farHand: CGPoint

    let trunkAngleDeg: CGFloat
    let lumbarFlexionDeg: CGFloat
    let headAngleDeg: CGFloat

    /// Ideal straight neutral shoulder projection (what the shoulder position would be at zero lumbar rounding).
    var neutralShoulderTarget: CGPoint {
        let dir = DummyIK.unitFromVertical(trunkAngleDeg)
        let totalTrunk = DummyAnatomy.pelvisHeight + DummyAnatomy.lumbarLength + DummyAnatomy.thoraxLength
        return CGPoint(x: hip.x + dir.x * totalTrunk, y: hip.y + dir.y * totalTrunk)
    }

    var nearToe: CGPoint {
        footEndpoint(from: nearAnkle, heelLiftDeg: nearFootAngleDeg, offset: DummyAnatomy.footToeForward)
    }

    var nearHeel: CGPoint {
        footEndpoint(from: nearAnkle, heelLiftDeg: nearFootAngleDeg, offset: -DummyAnatomy.footHeelBack)
    }

    // MARK: Real-Time Biomechanical Metrics

    var kneeFlexionDeg: Int {
        DummyIK.internalAngleDeg(a: hip, vertex: nearKnee, b: nearAnkle)
    }

    var hipAngleDeg: Int {
        DummyIK.internalAngleDeg(a: shoulder, vertex: hip, b: nearKnee)
    }

    var driveLeanDeg: Int {
        let dx = shoulder.x - nearAnkle.x
        let dy = max(0.05, shoulder.y - nearAnkle.y)
        return Int((atan2(dx, dy) * 180.0 / .pi).rounded())
    }

    var spineDeviationDeg: Int {
        Int(abs(lumbarFlexionDeg).rounded())
    }

    /// Weighted whole-body Center of Mass in world meters (Winter anthropometric distribution).
    var centerOfMass: CGPoint {
        let nearThigh = DummyPose.lerp(hip, nearKnee, t: 0.43)
        let farThigh = DummyPose.lerp(hip, farKnee, t: 0.43)
        let nearShin = DummyPose.lerp(nearKnee, nearAnkle, t: 0.43)
        let farShin = DummyPose.lerp(farKnee, farAnkle, t: 0.43)
        let nearArm = DummyPose.lerp(shoulder, nearHand, t: 0.45)
        let farArm = DummyPose.lerp(shoulder, farHand, t: 0.45)

        let terms: [(CGPoint, CGFloat)] = [
            (head, 0.08),
            (midSpine, 0.36),
            (hip, 0.14),
            (nearThigh, 0.10),
            (farThigh, 0.10),
            (nearShin, 0.05),
            (farShin, 0.05),
            (nearArm, 0.06),
            (farArm, 0.06)
        ]
        var sx: CGFloat = 0
        var sy: CGFloat = 0
        for (pt, w) in terms {
            sx += pt.x * w
            sy += pt.y * w
        }
        return CGPoint(x: sx, y: sy)
    }

    private func footEndpoint(from ankle: CGPoint, heelLiftDeg: CGFloat, offset: CGFloat) -> CGPoint {
        let rad = heelLiftDeg * .pi / 180.0
        let soleCenter = CGPoint(x: ankle.x, y: ankle.y - DummyAnatomy.footHeight * 0.72)
        return CGPoint(
            x: soleCenter.x + cos(rad) * offset,
            y: soleCenter.y - sin(rad) * offset
        )
    }

    static func solved(from state: DummyKinematicState) -> DummyPose {
        // 3-segment curvable spine: pelvis -> lumbar -> thorax -> neck -> head
        let pelvisAngle = state.trunkAngleDeg - state.lumbarFlexionDeg * 0.35
        let lumbarAngle = state.trunkAngleDeg + state.lumbarFlexionDeg * 0.45
        let thoraxAngle = state.trunkAngleDeg + state.lumbarFlexionDeg * 0.95
        let headAngle = thoraxAngle + state.headTiltDeg

        let pDir = DummyIK.unitFromVertical(pelvisAngle)
        let waist = CGPoint(
            x: state.hip.x + pDir.x * DummyAnatomy.pelvisHeight,
            y: state.hip.y + pDir.y * DummyAnatomy.pelvisHeight
        )

        let lDir = DummyIK.unitFromVertical(lumbarAngle)
        let midSpine = CGPoint(
            x: waist.x + lDir.x * DummyAnatomy.lumbarLength,
            y: waist.y + lDir.y * DummyAnatomy.lumbarLength
        )

        let tDir = DummyIK.unitFromVertical(thoraxAngle)
        let shoulder = CGPoint(
            x: midSpine.x + tDir.x * DummyAnatomy.thoraxLength,
            y: midSpine.y + tDir.y * DummyAnatomy.thoraxLength
        )

        let nDir = DummyIK.unitFromVertical(thoraxAngle + state.headTiltDeg * 0.45)
        let neck = CGPoint(
            x: shoulder.x + nDir.x * DummyAnatomy.neckLength,
            y: shoulder.y + nDir.y * DummyAnatomy.neckLength
        )

        let hDir = DummyIK.unitFromVertical(headAngle)
        let head = CGPoint(
            x: neck.x + hDir.x * (DummyAnatomy.headHeight * 0.54),
            y: neck.y + hDir.y * (DummyAnatomy.headHeight * 0.54)
        )

        let nearLeg = DummyIK.solveTwoBone(
            root: state.hip,
            target: state.nearAnkle,
            length1: DummyAnatomy.thighLength,
            length2: DummyAnatomy.shinLength,
            bendSign: state.nearKneeBend
        )
        let farLeg = DummyIK.solveTwoBone(
            root: state.hip,
            target: state.farAnkle,
            length1: DummyAnatomy.thighLength,
            length2: DummyAnatomy.shinLength,
            bendSign: state.farKneeBend
        )

        let nearArm = DummyIK.solveTwoBone(
            root: shoulder,
            target: state.nearHand,
            length1: DummyAnatomy.upperArmLength,
            length2: DummyAnatomy.forearmLength,
            bendSign: state.nearElbowBend
        )
        let farArm = DummyIK.solveTwoBone(
            root: shoulder,
            target: state.farHand,
            length1: DummyAnatomy.upperArmLength,
            length2: DummyAnatomy.forearmLength,
            bendSign: state.farElbowBend
        )

        return DummyPose(
            hip: state.hip,
            waist: waist,
            midSpine: midSpine,
            shoulder: shoulder,
            neck: neck,
            head: head,
            nearKnee: nearLeg.joint,
            nearAnkle: nearLeg.end,
            nearFootAngleDeg: state.nearFootAngleDeg,
            farKnee: farLeg.joint,
            farAnkle: farLeg.end,
            farFootAngleDeg: state.farFootAngleDeg,
            nearElbow: nearArm.joint,
            nearHand: nearArm.end,
            farElbow: farArm.joint,
            farHand: farArm.end,
            trunkAngleDeg: state.trunkAngleDeg,
            lumbarFlexionDeg: state.lumbarFlexionDeg,
            headAngleDeg: headAngle
        )
    }

    static func lerp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
}

// MARK: - Live Biomechanical Laser & Goniometer Overlays

enum DummyFormGuide: Sendable {
    case squatDepthLaser
    case spineNeutralLaser
    case verticalShinPlumb
    case driveAngleArc(targetDeg: Int)
    case trajectoryArc(startM: CGPoint, controlM: CGPoint, endM: CGPoint)
    case kneeAlignmentCheck
    case comPlumbLine
    case forceVector(originM: CGPoint, angleDegFromUp: CGFloat, lengthM: CGFloat)
}

// MARK: - Sculpted 3D-Lit Industrial Studio Dummy Renderer (Isotropic Metric Projection)

struct SideProfileDummyRenderer {
    let stageOrigin: CGPoint       // Screen point corresponding to metric (stageOffsetX, 0)
    let ppm: CGFloat               // Isotropic pixels-per-meter
    let stageOffsetX: CGFloat      // Horizontal metric camera shift
    let facing: CGFloat            // +1 facing right, -1 facing left
    let primaryMuscles: Set<DummyMuscleZone>
    let secondaryMuscles: Set<DummyMuscleZone>
    let accentTint: Color
    let showMuscles: Bool
    let isFaultFrame: Bool
    let compactMode: Bool
    let activationPulse: Double

    init(
        size: CGSize,
        floorY: CGFloat,
        stageHeightMeters: CGFloat = 2.35,
        stageWidthMeters: CGFloat = 2.50,
        stageOffsetX: CGFloat = 0,
        facing: CGFloat = 1.0,
        primaryMuscles: Set<DummyMuscleZone> = [],
        secondaryMuscles: Set<DummyMuscleZone> = [],
        accentTint: Color = SplitlineTheme.volt,
        showMuscles: Bool = true,
        isFaultFrame: Bool = false,
        compactMode: Bool = false,
        activationPulse: Double = 0.75
    ) {
        let usableH = max(40, floorY - (compactMode ? 6 : 34))
        let usableW = max(60, size.width - (compactMode ? 12 : 36))
        let scaleY = usableH / max(1.2, stageHeightMeters)
        let scaleX = usableW / max(1.2, stageWidthMeters)
        self.ppm = min(scaleY, scaleX)
        self.stageOrigin = CGPoint(x: size.width * 0.5, y: floorY)
        self.stageOffsetX = stageOffsetX
        self.facing = facing
        self.primaryMuscles = primaryMuscles
        self.secondaryMuscles = secondaryMuscles
        self.accentTint = accentTint
        self.showMuscles = showMuscles
        self.isFaultFrame = isFaultFrame
        self.compactMode = compactMode
        self.activationPulse = min(1.0, max(0.0, activationPulse))
    }

    func point(_ metric: CGPoint) -> CGPoint {
        CGPoint(
            x: stageOrigin.x + (metric.x - stageOffsetX) * facing * ppm,
            y: stageOrigin.y - metric.y * ppm
        )
    }

    func px(_ meters: CGFloat) -> CGFloat {
        meters * ppm
    }

    private func muscleIntensity(_ zone: DummyMuscleZone) -> CGFloat {
        guard showMuscles && !compactMode else { return 0 }
        if primaryMuscles.contains(zone) {
            return CGFloat(0.42 + 0.38 * activationPulse)
        }
        if secondaryMuscles.contains(zone) {
            return CGFloat(0.24 + 0.16 * activationPulse)
        }
        return 0
    }

    func draw(
        ctx: inout GraphicsContext,
        pose: DummyPose,
        formGuides: [DummyFormGuide] = [],
        faultPointMetric: CGPoint? = nil,
        kineticTrail: [CGPoint] = []
    ) {
        // 1. Soft studio contact shadow directly under center of mass
        drawGroundShadow(ctx: &ctx, pose: pose)

        // 2. Kinetic motion trail ribbon behind active effector (subtle motion-capture aesthetic)
        if !compactMode && kineticTrail.count >= 2 {
            drawKineticTrail(ctx: &ctx, trailMetric: kineticTrail)
        }

        // 3. Far limbs (recessed graphite-carbon depth plane)
        drawArm(
            ctx: &ctx,
            shoulder: pose.shoulder,
            elbow: pose.farElbow,
            hand: pose.farHand,
            isForeground: false
        )
        drawLeg(
            ctx: &ctx,
            hip: pose.hip,
            knee: pose.farKnee,
            ankle: pose.farAnkle,
            heelLiftDeg: pose.farFootAngleDeg,
            isForeground: false
        )

        // 4. 3-Piece Sculpted Ceramic-Titanium Torso + Carbon Flex-Waist
        drawSculptedTorso(ctx: &ctx, pose: pose)

        // 5. Neck Collar & Helmeted Telemetry Dummy Head
        drawNeckAndHead(ctx: &ctx, pose: pose)

        // 6. Foreground Leg + Patella Armor Cap + Multi-Layer Athletic Shoe + Muscle Engagement
        drawLeg(
            ctx: &ctx,
            hip: pose.hip,
            knee: pose.nearKnee,
            ankle: pose.nearAnkle,
            heelLiftDeg: pose.nearFootAngleDeg,
            isForeground: true
        )

        // 7. Foreground Arm + Sculpted Deltoid + Tactical Glove
        drawArm(
            ctx: &ctx,
            shoulder: pose.shoulder,
            elbow: pose.nearElbow,
            hand: pose.nearHand,
            isForeground: true
        )

        // 8. Dual-Concentric CNC Joint Bearings
        if !compactMode {
            for joint in [pose.shoulder, pose.hip, pose.nearKnee, pose.nearAnkle, pose.nearElbow] {
                drawCNCBearing(ctx: &ctx, at: point(joint), radius: px(0.020))
            }
        }

        // 9. Live Biomechanical Lasers & Goniometer Telemetry Readouts
        if !compactMode {
            for guide in formGuides {
                drawFormGuide(ctx: &ctx, pose: pose, guide: guide)
            }
        }

        // 10. Precision Fault Reticle Target
        if isFaultFrame, let faultM = faultPointMetric, !compactMode {
            let fPt = point(faultM)
            let r = px(0.115)
            let halo = Path(ellipseIn: CGRect(x: fPt.x - r, y: fPt.y - r, width: r * 2, height: r * 2))
            ctx.fill(halo, with: .color(SplitlineTheme.ember.opacity(0.18)))
            ctx.stroke(
                halo,
                with: .color(SplitlineTheme.ember.opacity(0.92)),
                style: StrokeStyle(lineWidth: 1.5, dash: [3, 3])
            )
            // Reticle crosshair ticks
            var ticks = Path()
            let tIn = r * 0.65
            let tOut = r * 1.25
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] as [(CGFloat, CGFloat)] {
                ticks.move(to: CGPoint(x: fPt.x + dx * tIn, y: fPt.y + dy * tIn))
                ticks.addLine(to: CGPoint(x: fPt.x + dx * tOut, y: fPt.y + dy * tOut))
            }
            ctx.stroke(ticks, with: .color(SplitlineTheme.ember), lineWidth: 1.2)
        }
    }

    // MARK: - Studio Environment Helpers

    static func drawStudioStage(
        ctx: inout GraphicsContext,
        size: CGSize,
        floorY: CGFloat,
        accentTint: Color,
        ppm: CGFloat,
        originX: CGFloat,
        showMeterTicks: Bool = true
    ) {
        // Subtle radial studio overhead spotlight behind the athlete
        let lightCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.28)
        let spotlight = GraphicsContext.Shading.radialGradient(
            Gradient(colors: [
                accentTint.opacity(0.08),
                SplitlineTheme.cyan.opacity(0.03),
                .clear
            ]),
            center: lightCenter,
            startRadius: 8,
            endRadius: max(size.width, size.height) * 0.62
        )
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: spotlight)

        // Subtle calibrated grid
        var grid = Path()
        let step: CGFloat = 22
        var x: CGFloat = step
        while x < size.width {
            grid.move(to: CGPoint(x: x, y: 0))
            grid.addLine(to: CGPoint(x: x, y: floorY))
            x += step
        }
        var y: CGFloat = step
        while y < floorY {
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
            y += step
        }
        ctx.stroke(grid, with: .color(Color.white.opacity(0.03)), lineWidth: 0.5)

        // Studio asphalt floor + subtle rim highlight
        var floorLine = Path()
        floorLine.move(to: CGPoint(x: 12, y: floorY))
        floorLine.addLine(to: CGPoint(x: size.width - 12, y: floorY))
        ctx.stroke(floorLine, with: .color(SplitlineTheme.chalk.opacity(0.32)), lineWidth: 1.5)

        if showMeterTicks && ppm > 20 {
            var ticks = Path()
            let halfM = 0.5 * ppm
            var tx = originX - halfM * 2
            while tx <= size.width - 18 {
                if tx >= 18 {
                    ticks.move(to: CGPoint(x: tx, y: floorY))
                    ticks.addLine(to: CGPoint(x: tx, y: floorY + 4))
                }
                tx += halfM
            }
            ctx.stroke(ticks, with: .color(SplitlineTheme.slate.opacity(0.35)), lineWidth: 0.8)
        }
    }

    private func drawGroundShadow(ctx: inout GraphicsContext, pose: DummyPose) {
        let com = pose.centerOfMass
        let elevation = max(0, min(pose.nearAnkle.y, pose.farAnkle.y) - DummyAnatomy.footHeight)
        let scaleFactor = max(0.50, 1.0 - elevation * 0.45)
        let center = point(CGPoint(x: com.x, y: 0))

        // Wide ambient penumbra
        let outerRX = px(0.36 * scaleFactor)
        let outerRY = max(2.5, px(0.032))
        let outerRect = CGRect(x: center.x - outerRX, y: center.y - outerRY * 0.4, width: outerRX * 2, height: outerRY)
        ctx.fill(Path(ellipseIn: outerRect), with: .color(.black.opacity(0.32)))

        // Dense contact umbra directly beneath COM
        let innerRX = px(0.20 * scaleFactor)
        let innerRY = max(1.6, px(0.018))
        let innerRect = CGRect(x: center.x - innerRX, y: center.y - innerRY * 0.4, width: innerRX * 2, height: innerRY)
        ctx.fill(Path(ellipseIn: innerRect), with: .color(.black.opacity(0.55)))
    }

    private func drawKineticTrail(ctx: inout GraphicsContext, trailMetric: [CGPoint]) {
        guard trailMetric.count >= 2 else { return }
        let total = trailMetric.count - 1
        for i in 0..<total {
            let p0 = point(trailMetric[i])
            let p1 = point(trailMetric[i + 1])
            let progress = Double(i + 1) / Double(total)
            var seg = Path()
            seg.move(to: p0)
            seg.addLine(to: p1)
            ctx.stroke(
                seg,
                with: .color(accentTint.opacity(0.06 + progress * 0.40)),
                style: StrokeStyle(lineWidth: CGFloat(1.0 + progress * 2.2), lineCap: .round)
            )
        }
    }

    // MARK: - Sculpted 3-Piece Torso (Continuous Ventral Normal)

    private func drawSculptedTorso(ctx: inout GraphicsContext, pose: DummyPose) {
        let sHip = point(pose.hip)
        let sWaist = point(pose.waist)
        let sMid = point(pose.midSpine)
        let sShoulder = point(pose.shoulder)

        // Screen spine unit vector (hip -> shoulder)
        let torsoVec = CGVector(dx: sShoulder.x - sHip.x, dy: sShoulder.y - sHip.y)
        let len = max(1, hypot(torsoVec.dx, torsoVec.dy))
        let ux = torsoVec.dx / len
        let uy = torsoVec.dy / len
        // Continuous mathematically consistent ventral (+belly/chest) perpendicular across ALL 360° poses!
        let vent = CGVector(dx: -uy * facing, dy: ux * facing)

        func offsetPt(_ base: CGPoint, ventral: CGFloat, axial: CGFloat = 0) -> CGPoint {
            CGPoint(
                x: base.x + vent.dx * ventral + ux * axial,
                y: base.y + vent.dy * ventral + uy * axial
            )
        }

        // 1. Matte Ballistic Carbon Ribbed Flex-Waist (Core bridge)
        var waistPath = Path()
        waistPath.move(to: offsetPt(sHip, ventral: px(0.068)))
        waistPath.addQuadCurve(
            to: offsetPt(sMid, ventral: px(0.072)),
            control: offsetPt(sWaist, ventral: px(0.058))
        )
        waistPath.addLine(to: offsetPt(sMid, ventral: -px(0.066)))
        waistPath.addQuadCurve(
            to: offsetPt(sHip, ventral: -px(0.064)),
            control: offsetPt(sWaist, ventral: -px(0.054))
        )
        waistPath.closeSubpath()

        let waistShade = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [
                Color(red: 0.14, green: 0.155, blue: 0.195),
                Color(red: 0.08, green: 0.09, blue: 0.115),
                Color(red: 0.045, green: 0.05, blue: 0.065)
            ]),
            startPoint: offsetPt(sWaist, ventral: px(0.07)),
            endPoint: offsetPt(sWaist, ventral: -px(0.07))
        )
        ctx.fill(waistPath, with: waistShade)
        ctx.stroke(waistPath, with: .color(Color.white.opacity(0.16)), lineWidth: compactMode ? 0.6 : 1.0)

        // 4 Contoured Carbon Flex-Ribs on Abdomen
        if !compactMode {
            for t in [0.22, 0.42, 0.62, 0.80] as [CGFloat] {
                let ribC = DummyPose.lerp(sHip, sMid, t: t)
                var rib = Path()
                rib.move(to: offsetPt(ribC, ventral: px(0.058)))
                rib.addQuadCurve(
                    to: offsetPt(ribC, ventral: -px(0.054)),
                    control: offsetPt(ribC, ventral: 0, axial: -px(0.008))
                )
                ctx.stroke(rib, with: .color(Color.white.opacity(0.11)), lineWidth: 1.0)
            }
        }

        // Core muscle highlight inside waist
        let coreGlow = muscleIntensity(.core)
        if coreGlow > 0 {
            let corePt = offsetPt(sWaist, ventral: px(0.022))
            let r = px(0.085)
            ctx.fill(
                Path(ellipseIn: CGRect(x: corePt.x - r * 0.65, y: corePt.y - r, width: r * 1.3, height: r * 2)),
                with: .color(accentTint.opacity(coreGlow * 0.55))
            )
        }

        // 3-Stop Ceramic-Titanium Chassis Gradient
        let chassisGradient = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [
                Color(red: 0.285, green: 0.315, blue: 0.395),
                Color(red: 0.145, green: 0.162, blue: 0.205),
                Color(red: 0.075, green: 0.084, blue: 0.110)
            ]),
            startPoint: offsetPt(sMid, ventral: px(0.10)),
            endPoint: offsetPt(sMid, ventral: -px(0.10))
        )

        // 2. Sculpted Pelvis Chassis Armor
        var pelvisPath = Path()
        pelvisPath.move(to: offsetPt(sHip, ventral: px(0.078)))
        pelvisPath.addLine(to: offsetPt(sWaist, ventral: px(0.065)))
        pelvisPath.addLine(to: offsetPt(sWaist, ventral: -px(0.062)))
        pelvisPath.addQuadCurve(
            to: offsetPt(sHip, ventral: -px(0.098)),
            control: offsetPt(DummyPose.lerp(sHip, sWaist, t: 0.45), ventral: -px(0.106))
        )
        pelvisPath.addQuadCurve(
            to: offsetPt(sHip, ventral: px(0.078)),
            control: offsetPt(sHip, ventral: 0, axial: -px(0.048))
        )
        pelvisPath.closeSubpath()

        ctx.fill(pelvisPath, with: chassisGradient)
        ctx.stroke(pelvisPath, with: .color(Color.white.opacity(0.28)), lineWidth: compactMode ? 0.7 : 1.15)

        // Glute muscle overlay
        let gluteGlow = muscleIntensity(.glutes)
        if gluteGlow > 0 {
            let gCenter = offsetPt(DummyPose.lerp(sHip, sWaist, t: 0.28), ventral: -px(0.056))
            let rx = px(0.056)
            let ry = px(0.078)
            ctx.fill(
                Path(ellipseIn: CGRect(x: gCenter.x - rx, y: gCenter.y - ry, width: rx * 2, height: ry * 2)),
                with: .color(accentTint.opacity(gluteGlow * 0.72))
            )
        }

        // 3. Sculpted Thoracic Ribcage / Pectoral Shell Armor
        var chestPath = Path()
        chestPath.move(to: offsetPt(sMid, ventral: px(0.076)))
        chestPath.addQuadCurve(
            to: offsetPt(sShoulder, ventral: px(0.088)),
            control: offsetPt(DummyPose.lerp(sMid, sShoulder, t: 0.65), ventral: px(0.118))
        )
        chestPath.addQuadCurve(
            to: offsetPt(sShoulder, ventral: -px(0.068)),
            control: offsetPt(sShoulder, ventral: 0, axial: px(0.052))
        )
        chestPath.addQuadCurve(
            to: offsetPt(sMid, ventral: -px(0.068)),
            control: offsetPt(DummyPose.lerp(sMid, sShoulder, t: 0.45), ventral: -px(0.088))
        )
        chestPath.closeSubpath()

        ctx.fill(chestPath, with: chassisGradient)
        ctx.stroke(chestPath, with: .color(Color.white.opacity(0.30)), lineWidth: compactMode ? 0.8 : 1.2)

        // Crisp machined sternum rim light & dorsal bevel seam
        if !compactMode {
            var pecRim = Path()
            pecRim.move(to: offsetPt(sMid, ventral: px(0.070), axial: px(0.01)))
            pecRim.addQuadCurve(
                to: offsetPt(sShoulder, ventral: px(0.080), axial: -px(0.01)),
                control: offsetPt(DummyPose.lerp(sMid, sShoulder, t: 0.64), ventral: px(0.108))
            )
            ctx.stroke(pecRim, with: .color(Color.white.opacity(0.24)), lineWidth: 1.0)
        }

        // Chest & Upper-Back muscle engagement pads
        let chestGlow = muscleIntensity(.chest)
        if chestGlow > 0 {
            let cPt = offsetPt(DummyPose.lerp(sMid, sShoulder, t: 0.62), ventral: px(0.056))
            let r = px(0.066)
            ctx.fill(
                Path(ellipseIn: CGRect(x: cPt.x - r * 0.8, y: cPt.y - r, width: r * 1.6, height: r * 2)),
                with: .color(accentTint.opacity(chestGlow * 0.70))
            )
        }
        let backGlow = muscleIntensity(.upperBack)
        if backGlow > 0 {
            let bPt = offsetPt(DummyPose.lerp(sMid, sShoulder, t: 0.55), ventral: -px(0.048))
            let r = px(0.066)
            ctx.fill(
                Path(ellipseIn: CGRect(x: bPt.x - r * 0.75, y: bPt.y - r * 1.15, width: r * 1.5, height: r * 2.3)),
                with: .color(accentTint.opacity(backGlow * 0.70))
            )
        }
    }

    // MARK: - Carbon Neck Collar & Telemetry Visor Head

    private func drawNeckAndHead(ctx: inout GraphicsContext, pose: DummyPose) {
        let sNeckBase = point(pose.shoulder)
        let sNeckTop = point(pose.neck)
        let sHead = point(pose.head)

        // Articulated Carbon Neck Cylinder + Trim Rings
        var neckPath = Path()
        neckPath.move(to: sNeckBase)
        neckPath.addLine(to: sNeckTop)
        ctx.stroke(
            neckPath,
            with: .color(Color(red: 0.11, green: 0.125, blue: 0.16)),
            style: StrokeStyle(lineWidth: px(0.086), lineCap: .round)
        )
        ctx.stroke(
            neckPath,
            with: .color(Color.white.opacity(0.20)),
            style: StrokeStyle(lineWidth: px(0.086), lineCap: .round)
        )
        if !compactMode {
            let midNeck = DummyPose.lerp(sNeckBase, sNeckTop, t: 0.52)
            let collarR = px(0.048)
            var ring = Path()
            ring.move(to: CGPoint(x: midNeck.x - collarR, y: midNeck.y))
            ring.addLine(to: CGPoint(x: midNeck.x + collarR, y: midNeck.y))
            ctx.stroke(ring, with: .color(Color.white.opacity(0.18)), lineWidth: 1.0)
        }

        // Transform into rotated head-local canvas around sHead
        let rx = px(DummyAnatomy.headRadiusX)
        let ry = px(DummyAnatomy.headRadiusY)
        let angleRad = pose.headAngleDeg * facing * .pi / 180.0

        ctx.drawLayer { layer in
            layer.translateBy(x: sHead.x, y: sHead.y)
            layer.rotate(by: Angle(radians: Double(angleRad)))

            // Sleek cranium + sculpted jaw silhouette facing `facing`
            var skull = Path()
            skull.move(to: CGPoint(x: 0, y: -ry))
            skull.addCurve(
                to: CGPoint(x: facing * rx * 0.98, y: 0),
                control1: CGPoint(x: facing * rx * 0.92, y: -ry),
                control2: CGPoint(x: facing * rx * 1.06, y: -ry * 0.34)
            )
            skull.addCurve(
                to: CGPoint(x: facing * rx * 0.62, y: ry * 0.92),
                control1: CGPoint(x: facing * rx * 1.00, y: ry * 0.42),
                control2: CGPoint(x: facing * rx * 0.84, y: ry * 0.85)
            )
            skull.addCurve(
                to: CGPoint(x: -facing * rx * 0.82, y: ry * 0.36),
                control1: CGPoint(x: facing * rx * 0.12, y: ry * 1.04),
                control2: CGPoint(x: -facing * rx * 0.56, y: ry * 0.82)
            )
            skull.addCurve(
                to: CGPoint(x: 0, y: -ry),
                control1: CGPoint(x: -facing * rx * 1.04, y: -ry * 0.35),
                control2: CGPoint(x: -facing * rx * 0.75, y: -ry)
            )
            skull.closeSubpath()

            let headGradient = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [
                    Color(red: 0.30, green: 0.33, blue: 0.41),
                    Color(red: 0.15, green: 0.165, blue: 0.21),
                    Color(red: 0.08, green: 0.09, blue: 0.115)
                ]),
                startPoint: CGPoint(x: facing * rx, y: -ry),
                endPoint: CGPoint(x: -facing * rx, y: ry)
            )
            layer.fill(skull, with: headGradient)
            layer.stroke(skull, with: .color(Color.white.opacity(0.36)), lineWidth: compactMode ? 0.8 : 1.2)

            // Glossy Polarized Dark Visor with Specular Reflection Glint
            let visorRect = CGRect(
                x: facing > 0 ? rx * 0.14 : -rx * 0.96,
                y: -ry * 0.38,
                width: rx * 0.82,
                height: ry * 0.39
            )
            let visorPath = Path(roundedRect: visorRect, cornerRadius: ry * 0.16)
            layer.fill(visorPath, with: .color(Color(red: 0.025, green: 0.032, blue: 0.048)))
            layer.stroke(visorPath, with: .color(SplitlineTheme.cyan.opacity(0.55)), lineWidth: compactMode ? 0.5 : 0.95)

            if !compactMode {
                var glint = Path()
                glint.move(to: CGPoint(x: visorRect.minX + visorRect.width * 0.22, y: visorRect.maxY - 2))
                glint.addLine(to: CGPoint(x: visorRect.minX + visorRect.width * 0.56, y: visorRect.minY + 2))
                layer.stroke(glint, with: .color(Color.white.opacity(0.28)), lineWidth: 1.4)
            }

            // Crash-Test Quadrant Calibration Target on Temple
            if !compactMode {
                let markR = rx * 0.29
                let markCenter = CGPoint(x: -facing * rx * 0.18, y: -ry * 0.06)
                let markRect = CGRect(
                    x: markCenter.x - markR,
                    y: markCenter.y - markR,
                    width: markR * 2,
                    height: markR * 2
                )
                layer.fill(Path(ellipseIn: markRect), with: .color(Color.black.opacity(0.65)))

                var q1 = Path()
                q1.move(to: markCenter)
                q1.addArc(center: markCenter, radius: markR, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
                q1.closeSubpath()
                layer.fill(q1, with: .color(SplitlineTheme.volt.opacity(0.88)))

                var q3 = Path()
                q3.move(to: markCenter)
                q3.addArc(center: markCenter, radius: markR, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
                q3.closeSubpath()
                layer.fill(q3, with: .color(SplitlineTheme.volt.opacity(0.88)))

                layer.stroke(Path(ellipseIn: markRect), with: .color(Color.white.opacity(0.38)), lineWidth: 0.8)
            }
        }
    }

    // MARK: - Sculpted Multi-Part Leg + Patella Armor + Athletic Shoe

    private func drawLeg(
        ctx: inout GraphicsContext,
        hip: CGPoint,
        knee: CGPoint,
        ankle: CGPoint,
        heelLiftDeg: CGFloat,
        isForeground: Bool
    ) {
        let sHip = point(hip)
        let sKnee = point(knee)
        let sAnkle = point(ankle)

        let limbOpacity: Double = isForeground ? 1.0 : 0.40
        let baseLight = isForeground
            ? Color(red: 0.28, green: 0.31, blue: 0.385)
            : Color(red: 0.14, green: 0.155, blue: 0.195)
        let baseDark = isForeground
            ? Color(red: 0.085, green: 0.095, blue: 0.13)
            : Color(red: 0.055, green: 0.062, blue: 0.085)

        // Sculpted Quad / Hamstring Thigh Contour
        drawSculptedThighSegment(
            ctx: &ctx,
            from: sHip,
            to: sKnee,
            hipRadius: px(0.072),
            kneeRadius: px(0.046),
            lightColor: baseLight.opacity(limbOpacity),
            darkColor: baseDark.opacity(limbOpacity),
            rimOpacity: isForeground ? 0.28 : 0.08
        )

        // Patella Armor Shell Cap
        if isForeground && !compactMode {
            let capR = px(0.044)
            let capRect = CGRect(x: sKnee.x - capR, y: sKnee.y - capR, width: capR * 2, height: capR * 2)
            ctx.fill(Path(ellipseIn: capRect), with: .color(Color(red: 0.10, green: 0.115, blue: 0.15)))
            ctx.stroke(Path(ellipseIn: capRect), with: .color(Color.white.opacity(0.24)), lineWidth: 1.0)
        }

        // Tapered Calf (anatomical gastrocnemius belly below knee -> slim Achilles/ankle)
        drawTaperedCalfSegment(
            ctx: &ctx,
            from: sKnee,
            to: sAnkle,
            kneeRadius: px(0.045),
            bellyRadius: px(0.054),
            ankleRadius: px(0.024),
            lightColor: baseLight.opacity(limbOpacity),
            darkColor: baseDark.opacity(limbOpacity),
            rimOpacity: isForeground ? 0.26 : 0.08
        )

        // Sculpted Athletic Shoe (positive heelLiftDeg lifts heel UP, plants toe DOWN)
        drawShoe(
            ctx: &ctx,
            ankleScreen: sAnkle,
            heelLiftDeg: heelLiftDeg,
            isForeground: isForeground
        )

        // Foreground Muscular Engagement Overlays
        if isForeground {
            let quadGlow = muscleIntensity(.quads)
            if quadGlow > 0 {
                let thighVec = CGVector(dx: sKnee.x - sHip.x, dy: sKnee.y - sHip.y)
                let len = max(1, hypot(thighVec.dx, thighVec.dy))
                let perp = CGVector(dx: -thighVec.dy / len, dy: thighVec.dx / len)
                let ant = (perp.dx * facing >= 0) ? perp : CGVector(dx: -perp.dx, dy: -perp.dy)
                let qMid = DummyPose.lerp(sHip, sKnee, t: 0.45)
                let qCenter = CGPoint(x: qMid.x + ant.dx * px(0.028), y: qMid.y + ant.dy * px(0.028))
                let angle = atan2(thighVec.dy, thighVec.dx)
                ctx.drawLayer { layer in
                    layer.translateBy(x: qCenter.x, y: qCenter.y)
                    layer.rotate(by: Angle(radians: Double(angle)))
                    let rect = CGRect(x: -px(0.145), y: -px(0.032), width: px(0.29), height: px(0.064))
                    layer.fill(Path(ellipseIn: rect), with: .color(accentTint.opacity(quadGlow * 0.72)))
                }
            }

            let hamGlow = muscleIntensity(.hamstrings)
            if hamGlow > 0 {
                let thighVec = CGVector(dx: sKnee.x - sHip.x, dy: sKnee.y - sHip.y)
                let len = max(1, hypot(thighVec.dx, thighVec.dy))
                let perp = CGVector(dx: -thighVec.dy / len, dy: thighVec.dx / len)
                let post = (perp.dx * facing < 0) ? perp : CGVector(dx: -perp.dx, dy: -perp.dy)
                let hMid = DummyPose.lerp(sHip, sKnee, t: 0.48)
                let hCenter = CGPoint(x: hMid.x + post.dx * px(0.026), y: hMid.y + post.dy * px(0.026))
                let angle = atan2(thighVec.dy, thighVec.dx)
                ctx.drawLayer { layer in
                    layer.translateBy(x: hCenter.x, y: hCenter.y)
                    layer.rotate(by: Angle(radians: Double(angle)))
                    let rect = CGRect(x: -px(0.13), y: -px(0.028), width: px(0.26), height: px(0.056))
                    layer.fill(Path(ellipseIn: rect), with: .color(accentTint.opacity(hamGlow * 0.72)))
                }
            }

            let calfGlow = muscleIntensity(.calves)
            if calfGlow > 0 {
                let shinVec = CGVector(dx: sAnkle.x - sKnee.x, dy: sAnkle.y - sKnee.y)
                let cCenter = DummyPose.lerp(sKnee, sAnkle, t: 0.34)
                let angle = atan2(shinVec.dy, shinVec.dx)
                ctx.drawLayer { layer in
                    layer.translateBy(x: cCenter.x, y: cCenter.y)
                    layer.rotate(by: Angle(radians: Double(angle)))
                    let rect = CGRect(x: -px(0.095), y: -px(0.032), width: px(0.19), height: px(0.064))
                    layer.fill(Path(ellipseIn: rect), with: .color(accentTint.opacity(calfGlow * 0.72)))
                }
            }
        }
    }

    private func drawShoe(
        ctx: inout GraphicsContext,
        ankleScreen: CGPoint,
        heelLiftDeg: CGFloat,
        isForeground: Bool
    ) {
        let footH = px(DummyAnatomy.footHeight)
        let heelBack = px(DummyAnatomy.footHeelBack)
        let toeFwd = px(DummyAnatomy.footToeForward)

        ctx.drawLayer { layer in
            layer.translateBy(x: ankleScreen.x, y: ankleScreen.y)
            // Positive heelLiftDeg * facing rotates toe down (+Y screen) and heel up (-Y screen)!
            layer.rotate(by: Angle(degrees: Double(heelLiftDeg * facing)))

            var shoe = Path()
            shoe.move(to: CGPoint(x: -facing * heelBack * 0.72, y: 0))
            shoe.addLine(to: CGPoint(x: facing * px(0.036), y: 0))
            shoe.addQuadCurve(
                to: CGPoint(x: facing * toeFwd, y: footH * 0.62),
                control: CGPoint(x: facing * toeFwd * 0.66, y: footH * 0.16)
            )
            shoe.addQuadCurve(
                to: CGPoint(x: facing * toeFwd * 0.85, y: footH * 0.94),
                control: CGPoint(x: facing * toeFwd * 1.04, y: footH * 0.90)
            )
            shoe.addLine(to: CGPoint(x: -facing * heelBack, y: footH * 0.94))
            shoe.addQuadCurve(
                to: CGPoint(x: -facing * heelBack * 0.72, y: 0),
                control: CGPoint(x: -facing * heelBack * 1.06, y: footH * 0.45)
            )
            shoe.closeSubpath()

            let shoeGrad = GraphicsContext.Shading.linearGradient(
                Gradient(colors: isForeground
                    ? [Color(red: 0.22, green: 0.245, blue: 0.305), Color(red: 0.11, green: 0.125, blue: 0.16)]
                    : [Color(red: 0.12, green: 0.13, blue: 0.165), Color(red: 0.075, green: 0.082, blue: 0.105)]
                ),
                startPoint: CGPoint(x: 0, y: 0),
                endPoint: CGPoint(x: 0, y: footH)
            )
            layer.fill(shoe, with: shoeGrad)
            layer.stroke(
                shoe,
                with: .color(Color.white.opacity(isForeground ? 0.32 : 0.10)),
                lineWidth: compactMode ? 0.6 : 1.0
            )

            // Contoured EVA midsole wedge & accent heel stabilizer clip
            if isForeground && !compactMode {
                var sole = Path()
                sole.move(to: CGPoint(x: -facing * heelBack * 0.96, y: footH * 0.84))
                sole.addLine(to: CGPoint(x: facing * toeFwd * 0.88, y: footH * 0.84))
                layer.stroke(
                    sole,
                    with: .color(accentTint.opacity(0.75)),
                    style: StrokeStyle(lineWidth: 2.1, lineCap: .round)
                )

                // Heel stabilizer counter clip
                var heelClip = Path()
                heelClip.move(to: CGPoint(x: -facing * heelBack * 0.85, y: footH * 0.34))
                heelClip.addLine(to: CGPoint(x: -facing * heelBack * 0.96, y: footH * 0.78))
                layer.stroke(heelClip, with: .color(SplitlineTheme.cyan.opacity(0.65)), lineWidth: 1.4)
            }
        }
    }

    // MARK: - Anatomically Tapered Arm + Deltoid Shell + Glove

    private func drawArm(
        ctx: inout GraphicsContext,
        shoulder: CGPoint,
        elbow: CGPoint,
        hand: CGPoint,
        isForeground: Bool
    ) {
        let sShoulder = point(shoulder)
        let sElbow = point(elbow)
        let sHand = point(hand)

        let limbOpacity: Double = isForeground ? 1.0 : 0.38
        let baseLight = isForeground
            ? Color(red: 0.28, green: 0.31, blue: 0.385)
            : Color(red: 0.135, green: 0.15, blue: 0.185)
        let baseDark = isForeground
            ? Color(red: 0.095, green: 0.105, blue: 0.14)
            : Color(red: 0.06, green: 0.068, blue: 0.09)

        // Sculpted Deltoid Cap
        let deltoidR = px(0.054)
        let deltoidRect = CGRect(
            x: sShoulder.x - deltoidR,
            y: sShoulder.y - deltoidR,
            width: deltoidR * 2,
            height: deltoidR * 2
        )
        ctx.fill(Path(ellipseIn: deltoidRect), with: .color(baseLight.opacity(limbOpacity)))
        if isForeground && !compactMode {
            ctx.stroke(Path(ellipseIn: deltoidRect), with: .color(Color.white.opacity(0.24)), lineWidth: 0.9)
        }

        // Upper Arm (biceps/triceps taper)
        drawTaperedSegment(
            ctx: &ctx,
            from: sShoulder,
            to: sElbow,
            radiusStart: px(0.049),
            radiusEnd: px(0.034),
            lightColor: baseLight.opacity(limbOpacity),
            darkColor: baseDark.opacity(limbOpacity),
            rimOpacity: isForeground ? 0.26 : 0.08
        )

        // Forearm (proximal brachioradialis fullness -> slim wrist)
        drawTaperedSegment(
            ctx: &ctx,
            from: sElbow,
            to: sHand,
            radiusStart: px(0.037),
            radiusEnd: px(0.022),
            lightColor: baseLight.opacity(limbOpacity),
            darkColor: baseDark.opacity(limbOpacity),
            rimOpacity: isForeground ? 0.26 : 0.08
        )

        // Carbon-Grip Articulated Glove
        let foreVec = CGVector(dx: sHand.x - sElbow.x, dy: sHand.y - sElbow.y)
        let foreAngle = atan2(foreVec.dy, foreVec.dx)
        let handLen = px(0.058)
        let handThick = px(0.028)
        ctx.drawLayer { layer in
            layer.translateBy(x: sHand.x, y: sHand.y)
            layer.rotate(by: Angle(radians: Double(foreAngle)))
            let gloveRect = CGRect(x: -handThick * 0.2, y: -handThick, width: handLen, height: handThick * 2)
            let glovePath = Path(roundedRect: gloveRect, cornerRadius: handThick * 0.8)
            layer.fill(glovePath, with: .color(baseLight.opacity(limbOpacity)))
            layer.stroke(
                glovePath,
                with: .color(Color.white.opacity(isForeground ? 0.28 : 0.08)),
                lineWidth: compactMode ? 0.5 : 0.95
            )
            if isForeground && !compactMode {
                let strap = CGRect(x: 0, y: -handThick * 0.72, width: handLen * 0.26, height: handThick * 1.44)
                layer.fill(Path(roundedRect: strap, cornerRadius: 1.5), with: .color(accentTint.opacity(0.65)))
            }
        }

        // Shoulder & Arms/Grip Overlays
        if isForeground {
            let shGlow = muscleIntensity(.shoulders)
            if shGlow > 0 {
                ctx.fill(Path(ellipseIn: deltoidRect), with: .color(accentTint.opacity(shGlow * 0.72)))
            }
            let gripGlow = muscleIntensity(.armsGrip)
            if gripGlow > 0 {
                let armMid = DummyPose.lerp(sElbow, sHand, t: 0.42)
                ctx.drawLayer { layer in
                    layer.translateBy(x: armMid.x, y: armMid.y)
                    layer.rotate(by: Angle(radians: Double(foreAngle)))
                    let r = CGRect(x: -px(0.08), y: -px(0.025), width: px(0.16), height: px(0.05))
                    layer.fill(Path(ellipseIn: r), with: .color(accentTint.opacity(gripGlow * 0.72)))
                }
            }
        }
    }

    // MARK: - Sculpted Geometry Primitives

    private func drawSculptedThighSegment(
        ctx: inout GraphicsContext,
        from hip: CGPoint,
        to knee: CGPoint,
        hipRadius r1: CGFloat,
        kneeRadius r2: CGFloat,
        lightColor: Color,
        darkColor: Color,
        rimOpacity: Double
    ) {
        let dx = knee.x - hip.x
        let dy = knee.y - hip.y
        let len = max(1, hypot(dx, dy))
        let ux = dx / len
        let uy = dy / len
        let ant = CGVector(dx: -uy * facing, dy: ux * facing)

        let hAnt = CGPoint(x: hip.x + ant.dx * r1, y: hip.y + ant.dy * r1)
        let hPost = CGPoint(x: hip.x - ant.dx * r1, y: hip.y - ant.dy * r1)
        let kAnt = CGPoint(x: knee.x + ant.dx * r2, y: knee.y + ant.dy * r2)
        let kPost = CGPoint(x: knee.x - ant.dx * r2, y: knee.y - ant.dy * r2)

        let mid = DummyPose.lerp(hip, knee, t: 0.44)
        let quadBelly = CGPoint(x: mid.x + ant.dx * (r1 * 0.96), y: mid.y + ant.dy * (r1 * 0.96))
        let hamBelly = CGPoint(x: mid.x - ant.dx * (r1 * 0.88), y: mid.y - ant.dy * (r1 * 0.88))

        var seg = Path()
        seg.move(to: hAnt)
        seg.addQuadCurve(to: kAnt, control: quadBelly)
        seg.addQuadCurve(
            to: kPost,
            control: CGPoint(x: knee.x + ux * r2 * 0.85, y: knee.y + uy * r2 * 0.85)
        )
        seg.addQuadCurve(to: hPost, control: hamBelly)
        seg.addQuadCurve(
            to: hAnt,
            control: CGPoint(x: hip.x - ux * r1 * 0.85, y: hip.y - uy * r1 * 0.85)
        )
        seg.closeSubpath()

        let shade = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [lightColor, darkColor]),
            startPoint: quadBelly,
            endPoint: hamBelly
        )
        ctx.fill(seg, with: shade)
        ctx.stroke(seg, with: .color(Color.white.opacity(rimOpacity)), lineWidth: compactMode ? 0.6 : 1.0)
    }

    private func drawTaperedSegment(
        ctx: inout GraphicsContext,
        from a: CGPoint,
        to b: CGPoint,
        radiusStart r1: CGFloat,
        radiusEnd r2: CGFloat,
        lightColor: Color,
        darkColor: Color,
        rimOpacity: Double
    ) {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let len = max(1, hypot(dx, dy))
        let ux = dx / len
        let uy = dy / len
        let nx = -uy
        let ny = ux

        let a1 = CGPoint(x: a.x + nx * r1, y: a.y + ny * r1)
        let a2 = CGPoint(x: a.x - nx * r1, y: a.y - ny * r1)
        let b1 = CGPoint(x: b.x + nx * r2, y: b.y + ny * r2)
        let b2 = CGPoint(x: b.x - nx * r2, y: b.y - ny * r2)

        var seg = Path()
        seg.move(to: a1)
        seg.addLine(to: b1)
        seg.addQuadCurve(
            to: b2,
            control: CGPoint(x: b.x + ux * r2 * 0.85, y: b.y + uy * r2 * 0.85)
        )
        seg.addLine(to: a2)
        seg.addQuadCurve(
            to: a1,
            control: CGPoint(x: a.x - ux * r1 * 0.85, y: a.y - uy * r1 * 0.85)
        )
        seg.closeSubpath()

        let shade = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [lightColor, darkColor]),
            startPoint: CGPoint(x: (a.x + b.x) * 0.5 + nx * r1, y: (a.y + b.y) * 0.5 + ny * r1),
            endPoint: CGPoint(x: (a.x + b.x) * 0.5 - nx * r1, y: (a.y + b.y) * 0.5 - ny * r1)
        )
        ctx.fill(seg, with: shade)
        ctx.stroke(seg, with: .color(Color.white.opacity(rimOpacity)), lineWidth: compactMode ? 0.6 : 1.0)
    }

    private func drawTaperedCalfSegment(
        ctx: inout GraphicsContext,
        from knee: CGPoint,
        to ankle: CGPoint,
        kneeRadius: CGFloat,
        bellyRadius: CGFloat,
        ankleRadius: CGFloat,
        lightColor: Color,
        darkColor: Color,
        rimOpacity: Double
    ) {
        let dx = ankle.x - knee.x
        let dy = ankle.y - knee.y
        let len = max(1, hypot(dx, dy))
        let ux = dx / len
        let uy = dy / len
        // Anterior (+shin) continuous with facing
        let ant = CGVector(dx: -uy * facing, dy: ux * facing)

        let kAnt = CGPoint(x: knee.x + ant.dx * kneeRadius, y: knee.y + ant.dy * kneeRadius)
        let kPost = CGPoint(x: knee.x - ant.dx * kneeRadius, y: knee.y - ant.dy * kneeRadius)
        let bellyMid = DummyPose.lerp(knee, ankle, t: 0.30)
        let bellyPost = CGPoint(x: bellyMid.x - ant.dx * (bellyRadius * 1.22), y: bellyMid.y - ant.dy * (bellyRadius * 1.22))
        let aAnt = CGPoint(x: ankle.x + ant.dx * ankleRadius, y: ankle.y + ant.dy * ankleRadius)
        let aPost = CGPoint(x: ankle.x - ant.dx * ankleRadius, y: ankle.y - ant.dy * ankleRadius)

        var calf = Path()
        calf.move(to: kAnt)
        calf.addLine(to: aAnt)
        calf.addQuadCurve(
            to: aPost,
            control: CGPoint(x: ankle.x + ux * ankleRadius * 0.7, y: ankle.y + uy * ankleRadius * 0.7)
        )
        calf.addQuadCurve(to: kPost, control: bellyPost)
        calf.addQuadCurve(
            to: kAnt,
            control: CGPoint(x: knee.x - ux * kneeRadius * 0.8, y: knee.y - uy * kneeRadius * 0.8)
        )
        calf.closeSubpath()

        let shade = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [lightColor, darkColor]),
            startPoint: kAnt,
            endPoint: bellyPost
        )
        ctx.fill(calf, with: shade)
        ctx.stroke(calf, with: .color(Color.white.opacity(rimOpacity)), lineWidth: compactMode ? 0.6 : 1.0)
    }

    private func drawCNCBearing(ctx: inout GraphicsContext, at pt: CGPoint, radius r: CGFloat) {
        let outer = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
        let midR = r * 0.68
        let mid = CGRect(x: pt.x - midR, y: pt.y - midR, width: midR * 2, height: midR * 2)
        let innerR = r * 0.32
        let inner = CGRect(x: pt.x - innerR, y: pt.y - innerR, width: innerR * 2, height: innerR * 2)

        ctx.fill(Path(ellipseIn: outer), with: .color(Color(red: 0.05, green: 0.06, blue: 0.08)))
        ctx.stroke(Path(ellipseIn: outer), with: .color(accentTint.opacity(0.68)), lineWidth: 1.0)
        ctx.stroke(Path(ellipseIn: mid), with: .color(Color.white.opacity(0.28)), lineWidth: 0.7)
        ctx.fill(Path(ellipseIn: inner), with: .color(SplitlineTheme.chalk.opacity(0.92)))
    }

    // MARK: - Live Biomechanical Lasers & Goniometer Telemetry

    private func drawFormGuide(ctx: inout GraphicsContext, pose: DummyPose, guide: DummyFormGuide) {
        switch guide {
        case .squatDepthLaser:
            let hipS = point(pose.hip)
            let kneeS = point(pose.nearKnee)
            let isParallelOrDeeper = pose.hip.y <= pose.nearKnee.y + 0.03
            let laserColor = isFaultFrame
                ? SplitlineTheme.ember
                : (isParallelOrDeeper ? SplitlineTheme.mint : SplitlineTheme.cyan)

            var kneeLine = Path()
            kneeLine.move(to: CGPoint(x: min(hipS.x, kneeS.x) - px(0.18), y: kneeS.y))
            kneeLine.addLine(to: CGPoint(x: max(hipS.x, kneeS.x) + px(0.20), y: kneeS.y))
            ctx.stroke(
                kneeLine,
                with: .color(laserColor.opacity(0.78)),
                style: StrokeStyle(lineWidth: 1.3, dash: [4, 3])
            )

            var hipTrack = Path()
            hipTrack.move(to: CGPoint(x: hipS.x - px(0.08), y: hipS.y))
            hipTrack.addLine(to: CGPoint(x: kneeS.x + px(0.08), y: hipS.y))
            ctx.stroke(hipTrack, with: .color(laserColor.opacity(0.42)), lineWidth: 1.0)

            let badge = Text("KNEE \(pose.kneeFlexionDeg)°")
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundColor(laserColor)
            ctx.draw(badge, at: CGPoint(x: max(hipS.x, kneeS.x) + px(0.25), y: kneeS.y - 6))

        case .spineNeutralLaser:
            let hipS = point(pose.hip)
            let idealShoulderS = point(pose.neutralShoulderTarget)
            let actualShoulderS = point(pose.shoulder)
            let isRounded = pose.spineDeviationDeg > 10 || isFaultFrame
            let laserColor = isRounded ? SplitlineTheme.ember : SplitlineTheme.mint

            var idealLine = Path()
            idealLine.move(to: hipS)
            idealLine.addLine(to: idealShoulderS)
            ctx.stroke(
                idealLine,
                with: .color(SplitlineTheme.mint.opacity(0.68)),
                style: StrokeStyle(lineWidth: 1.2, dash: [4, 3])
            )

            if isRounded {
                let waistS = point(pose.waist)
                let midS = point(pose.midSpine)
                var roundedArc = Path()
                roundedArc.move(to: hipS)
                roundedArc.addQuadCurve(to: actualShoulderS, control: DummyPose.lerp(waistS, midS, t: 0.6))
                ctx.stroke(roundedArc, with: .color(laserColor.opacity(0.92)), lineWidth: 2.1)

                let midPt = DummyPose.lerp(hipS, actualShoulderS, t: 0.55)
                ctx.draw(
                    Text("SPINE +\(pose.spineDeviationDeg)°").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(SplitlineTheme.ember),
                    at: CGPoint(x: midPt.x - facing * 26, y: midPt.y - 12)
                )
            }

        case .verticalShinPlumb, .kneeAlignmentCheck:
            let ankleS = point(pose.nearAnkle)
            let kneeS = point(pose.nearKnee)
            let toeS = point(pose.nearToe)
            let shearPastToe = (pose.nearKnee.x - pose.nearToe.x) * facing > 0.04
            let plumbColor = (isFaultFrame || shearPastToe) ? SplitlineTheme.ember : SplitlineTheme.mint

            var plumb = Path()
            plumb.move(to: CGPoint(x: ankleS.x, y: ankleS.y + px(0.06)))
            plumb.addLine(to: CGPoint(x: ankleS.x, y: min(kneeS.y - px(0.14), ankleS.y - px(0.55))))
            ctx.stroke(
                plumb,
                with: .color(plumbColor.opacity(0.65)),
                style: StrokeStyle(lineWidth: 1.1, dash: [3, 3])
            )

            if isFaultFrame || shearPastToe {
                var shearLine = Path()
                shearLine.move(to: CGPoint(x: toeS.x, y: ankleS.y))
                shearLine.addLine(to: CGPoint(x: kneeS.x, y: kneeS.y))
                ctx.stroke(shearLine, with: .color(SplitlineTheme.ember.opacity(0.75)), lineWidth: 1.3)
            }

        case .driveAngleArc(let targetDeg):
            let ankleS = point(pose.nearAnkle)
            let arcColor = isFaultFrame ? SplitlineTheme.ember : SplitlineTheme.volt
            let r = px(0.24)
            var arc = Path()
            if facing >= 0 {
                arc.addArc(
                    center: ankleS,
                    radius: r,
                    startAngle: .degrees(0),
                    endAngle: .degrees(-Double(targetDeg)),
                    clockwise: true
                )
            } else {
                arc.addArc(
                    center: ankleS,
                    radius: r,
                    startAngle: .degrees(180),
                    endAngle: .degrees(180 + Double(targetDeg)),
                    clockwise: false
                )
            }
            ctx.stroke(
                arc,
                with: .color(arcColor.opacity(0.78)),
                style: StrokeStyle(lineWidth: 1.4, dash: [3, 2])
            )

            let bodyDir = DummyIK.unitFromVertical(pose.trunkAngleDeg)
            let endPt = point(CGPoint(
                x: pose.nearAnkle.x + bodyDir.x * 0.35,
                y: pose.nearAnkle.y + bodyDir.y * 0.35
            ))
            var ray = Path()
            ray.move(to: ankleS)
            ray.addLine(to: endPt)
            ctx.stroke(ray, with: .color(arcColor.opacity(0.45)), lineWidth: 1.0)

            ctx.draw(
                Text("LEAN \(pose.driveLeanDeg)°").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(arcColor),
                at: CGPoint(x: ankleS.x + facing * r * 0.95, y: ankleS.y - r * 0.62)
            )

        case .trajectoryArc(let startM, let controlM, let endM):
            var traj = Path()
            traj.move(to: point(startM))
            traj.addQuadCurve(to: point(endM), control: point(controlM))
            ctx.stroke(
                traj,
                with: .color(accentTint.opacity(isFaultFrame ? 0.38 : 0.65)),
                style: StrokeStyle(lineWidth: 1.35, dash: [4, 4])
            )

        case .comPlumbLine:
            let comS = point(pose.centerOfMass)
            let floorS = point(CGPoint(x: pose.centerOfMass.x, y: 0))
            var comDrop = Path()
            comDrop.move(to: comS)
            comDrop.addLine(to: floorS)
            ctx.stroke(
                comDrop,
                with: .color(SplitlineTheme.cyan.opacity(0.32)),
                style: StrokeStyle(lineWidth: 0.9, dash: [2, 3])
            )
            let cr = px(0.028)
            ctx.fill(
                Path(ellipseIn: CGRect(x: comS.x - cr, y: comS.y - cr, width: cr * 2, height: cr * 2)),
                with: .color(SplitlineTheme.cyan.opacity(0.75))
            )

        case .forceVector(let originM, let angleDegFromUp, let lengthM):
            let dir = DummyIK.unitFromVertical(angleDegFromUp)
            let endM = CGPoint(x: originM.x + dir.x * lengthM, y: originM.y + dir.y * lengthM)
            let p0 = point(originM)
            let p1 = point(endM)
            let vecColor = isFaultFrame ? SplitlineTheme.ember.opacity(0.45) : SplitlineTheme.volt.opacity(0.78)

            var shaft = Path()
            shaft.move(to: p0)
            shaft.addLine(to: p1)
            ctx.stroke(shaft, with: .color(vecColor), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))

            // Directional arrowhead chevron
            let dx = p1.x - p0.x
            let dy = p1.y - p0.y
            let tipAngle = atan2(dy, dx)
            let headLen: CGFloat = 6.5
            var arrow = Path()
            arrow.move(to: CGPoint(x: p1.x - cos(tipAngle - 0.5) * headLen, y: p1.y - sin(tipAngle - 0.5) * headLen))
            arrow.addLine(to: p1)
            arrow.addLine(to: CGPoint(x: p1.x - cos(tipAngle + 0.5) * headLen, y: p1.y - sin(tipAngle + 0.5) * headLen))
            ctx.stroke(arrow, with: .color(vecColor), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
        }
    }
}

// MARK: - Interactive Front / Back Anatomical Body Map Dummy

struct FrontBodyMapDummyView: View {
    @Environment(\.locale) private var locale
    let highlightMode: DummyHighlightMode
    @Binding var selectedZone: DummyMuscleZone
    @Binding var isPosterior: Bool
    var showLabels: Bool = true
    var compact: Bool = false

    init(
        muscleScores: [DummyMuscleZone: Int],
        activeJointFlags: [JointCheckArea],
        selectedZone: Binding<DummyMuscleZone>,
        isPosterior: Binding<Bool>,
        showLabels: Bool = true,
        compact: Bool = false
    ) {
        self.highlightMode = .freshness(scores: muscleScores, activeJointFlags: activeJointFlags)
        self._selectedZone = selectedZone
        self._isPosterior = isPosterior
        self.showLabels = showLabels
        self.compact = compact
    }

    init(
        highlightMode: DummyHighlightMode,
        selectedZone: Binding<DummyMuscleZone>,
        isPosterior: Binding<Bool>,
        showLabels: Bool = true,
        compact: Bool = false
    ) {
        self.highlightMode = highlightMode
        self._selectedZone = selectedZone
        self._isPosterior = isPosterior
        self.showLabels = showLabels
        self.compact = compact
    }

    private var activeJointFlags: [JointCheckArea] {
        if case .freshness(_, let flags) = highlightMode {
            return flags
        }
        return []
    }

    var body: some View {
        VStack(spacing: compact ? 2 : 8) {
            GeometryReader { geo in
                ZStack {
                    Canvas { ctx, size in
                        drawSculptedBodyMap(ctx: &ctx, size: size)
                    }

                    if !compact {
                        hitTargetOverlays(in: geo.size)
                    }
                }
            }
            .aspectRatio(0.62, contentMode: .fit)

            if showLabels && !compact {
                HStack(spacing: 4) {
                    viewToggleChip(title: L10n.t("FRONT", locale: locale), active: !isPosterior) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isPosterior = false
                            if selectedZone.isPosteriorPrimary {
                                selectedZone = .quads
                            }
                        }
                    }
                    viewToggleChip(title: L10n.t("BACK", locale: locale), active: isPosterior) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isPosterior = true
                            if !selectedZone.isPosteriorPrimary {
                                selectedZone = .hamstrings
                            }
                        }
                    }
                }
            }
        }
    }

    private func viewToggleChip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(active ? SplitlineTheme.chalk : SplitlineTheme.surfaceInset)
                )
                .overlay(
                    Capsule()
                        .stroke(SplitlineTheme.hairline, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Interactive Tap Zones

    @ViewBuilder
    private func hitTargetOverlays(in size: CGSize) -> some View {
        let w = size.width
        let h = size.height

        if !isPosterior {
            ZStack {
                zoneTapTarget(.shoulders, frame: CGRect(x: w * 0.17, y: h * 0.165, width: w * 0.66, height: h * 0.085))
                zoneTapTarget(.chest, frame: CGRect(x: w * 0.30, y: h * 0.225, width: w * 0.40, height: h * 0.10))
                zoneTapTarget(.core, frame: CGRect(x: w * 0.33, y: h * 0.33, width: w * 0.34, height: h * 0.15))
                zoneTapTarget(.armsGrip, frame: CGRect(x: w * 0.07, y: h * 0.26, width: w * 0.20, height: h * 0.26))
                zoneTapTarget(.armsGrip, frame: CGRect(x: w * 0.73, y: h * 0.26, width: w * 0.20, height: h * 0.26))
                zoneTapTarget(.quads, frame: CGRect(x: w * 0.27, y: h * 0.50, width: w * 0.46, height: h * 0.24))
                zoneTapTarget(.calves, frame: CGRect(x: w * 0.29, y: h * 0.74, width: w * 0.42, height: h * 0.20))
            }
        } else {
            ZStack {
                zoneTapTarget(.shoulders, frame: CGRect(x: w * 0.17, y: h * 0.165, width: w * 0.66, height: h * 0.085))
                zoneTapTarget(.upperBack, frame: CGRect(x: w * 0.27, y: h * 0.23, width: w * 0.46, height: h * 0.16))
                zoneTapTarget(.core, frame: CGRect(x: w * 0.35, y: h * 0.39, width: w * 0.30, height: h * 0.085))
                zoneTapTarget(.armsGrip, frame: CGRect(x: w * 0.07, y: h * 0.26, width: w * 0.20, height: h * 0.26))
                zoneTapTarget(.armsGrip, frame: CGRect(x: w * 0.73, y: h * 0.26, width: w * 0.20, height: h * 0.26))
                zoneTapTarget(.glutes, frame: CGRect(x: w * 0.28, y: h * 0.475, width: w * 0.44, height: h * 0.115))
                zoneTapTarget(.hamstrings, frame: CGRect(x: w * 0.27, y: h * 0.59, width: w * 0.46, height: h * 0.16))
                zoneTapTarget(.calves, frame: CGRect(x: w * 0.29, y: h * 0.75, width: w * 0.42, height: h * 0.19))
            }
        }
    }

    private func zoneTapTarget(_ zone: DummyMuscleZone, frame: CGRect) -> some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                selectedZone = zone
            }
        } label: {
            Color.clear
                .frame(width: max(22, frame.width), height: max(22, frame.height))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .position(x: frame.midX, y: frame.midY)
        .accessibilityLabel(zone.localizedName(locale: locale))
    }

    // MARK: - Color Mapping Across Both Modes

    private func zoneStyle(for zone: DummyMuscleZone) -> (fill: Color, stroke: Color, active: Bool) {
        switch highlightMode {
        case .freshness(let scores, _):
            let score = scores[zone] ?? 82
            let tint = SplitlineTheme.readinessColor(for: score)
            let isSelected = selectedZone == zone
            return (
                fill: tint.opacity(isSelected ? 0.82 : 0.44),
                stroke: isSelected ? SplitlineTheme.volt : tint.opacity(0.90),
                active: isSelected
            )

        case .targetMuscles(let primary, let secondary, let accent):
            if primary.contains(zone) {
                return (
                    fill: accent.opacity(0.84),
                    stroke: SplitlineTheme.chalk.opacity(0.95),
                    active: true
                )
            }
            if secondary.contains(zone) {
                return (
                    fill: SplitlineTheme.cyan.opacity(0.36),
                    stroke: SplitlineTheme.cyan.opacity(0.75),
                    active: false
                )
            }
            return (
                fill: Color(red: 0.10, green: 0.115, blue: 0.15).opacity(0.75),
                stroke: Color.white.opacity(0.10),
                active: false
            )
        }
    }

    // MARK: - Anatomically Sculpted Front / Back Body Map Drawing

    private func drawSculptedBodyMap(ctx: inout GraphicsContext, size: CGSize) {
        let w = size.width
        let h = size.height
        let cx = w * 0.5

        if !compact {
            var centerAxis = Path()
            centerAxis.move(to: CGPoint(x: cx, y: h * 0.03))
            centerAxis.addLine(to: CGPoint(x: cx, y: h * 0.96))
            ctx.stroke(
                centerAxis,
                with: .color(Color.white.opacity(0.06)),
                style: StrokeStyle(lineWidth: 1, dash: [3, 4])
            )
        }

        // Ceramic-Titanium Studio Chassis Gradient
        let shellFill = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [
                Color(red: 0.27, green: 0.30, blue: 0.375),
                Color(red: 0.135, green: 0.15, blue: 0.19),
                Color(red: 0.075, green: 0.085, blue: 0.11)
            ]),
            startPoint: CGPoint(x: cx - w * 0.28, y: h * 0.10),
            endPoint: CGPoint(x: cx + w * 0.28, y: h * 0.85)
        )
        let shellStroke = Color.white.opacity(compact ? 0.22 : 0.28)
        let shellLineW: CGFloat = compact ? 0.8 : 1.15

        // 1. Sculpted Head + Polarized Visor / Rear Telemetry Seam
        let headW = w * 0.175
        let headH = h * 0.112
        let headCY = h * 0.092
        var headPath = Path()
        headPath.move(to: CGPoint(x: cx, y: headCY - headH * 0.50))
        headPath.addCurve(
            to: CGPoint(x: cx + headW * 0.50, y: headCY + headH * 0.05),
            control1: CGPoint(x: cx + headW * 0.52, y: headCY - headH * 0.48),
            control2: CGPoint(x: cx + headW * 0.56, y: headCY - headH * 0.10)
        )
        headPath.addCurve(
            to: CGPoint(x: cx, y: headCY + headH * 0.52),
            control1: CGPoint(x: cx + headW * 0.44, y: headCY + headH * 0.36),
            control2: CGPoint(x: cx + headW * 0.22, y: headCY + headH * 0.52)
        )
        headPath.addCurve(
            to: CGPoint(x: cx - headW * 0.50, y: headCY + headH * 0.05),
            control1: CGPoint(x: cx - headW * 0.22, y: headCY + headH * 0.52),
            control2: CGPoint(x: cx - headW * 0.44, y: headCY + headH * 0.36)
        )
        headPath.addCurve(
            to: CGPoint(x: cx, y: headCY - headH * 0.50),
            control1: CGPoint(x: cx - headW * 0.56, y: headCY - headH * 0.10),
            control2: CGPoint(x: cx - headW * 0.52, y: headCY - headH * 0.48)
        )
        headPath.closeSubpath()
        ctx.fill(headPath, with: shellFill)
        ctx.stroke(headPath, with: .color(shellStroke), lineWidth: shellLineW)

        if !isPosterior {
            let visorRect = CGRect(x: cx - headW * 0.38, y: headCY - headH * 0.14, width: headW * 0.76, height: headH * 0.23)
            let visor = Path(roundedRect: visorRect, cornerRadius: 3)
            ctx.fill(visor, with: .color(SplitlineTheme.obsidian))
            ctx.stroke(visor, with: .color(SplitlineTheme.cyan.opacity(0.55)), lineWidth: compact ? 0.5 : 0.85)
        } else if !compact {
            let seam = Path(roundedRect: CGRect(x: cx - 1, y: headCY - headH * 0.24, width: 2, height: headH * 0.42), cornerRadius: 1)
            ctx.fill(seam, with: .color(Color.white.opacity(0.18)))
        }

        // 2. Neck & Trapezius Bridge
        var neckTrap = Path()
        neckTrap.move(to: CGPoint(x: cx - w * 0.055, y: h * 0.142))
        neckTrap.addLine(to: CGPoint(x: cx + w * 0.055, y: h * 0.142))
        neckTrap.addQuadCurve(
            to: CGPoint(x: cx + w * 0.25, y: h * 0.195),
            control: CGPoint(x: cx + w * 0.11, y: h * 0.175)
        )
        neckTrap.addLine(to: CGPoint(x: cx - w * 0.25, y: h * 0.195))
        neckTrap.addQuadCurve(
            to: CGPoint(x: cx - w * 0.055, y: h * 0.142),
            control: CGPoint(x: cx - w * 0.11, y: h * 0.175)
        )
        neckTrap.closeSubpath()
        ctx.fill(neckTrap, with: shellFill)

        // 3. Sculpted V-Tapered Torso Chassis
        var torsoChassis = Path()
        torsoChassis.move(to: CGPoint(x: cx - w * 0.235, y: h * 0.195))
        torsoChassis.addCurve(
            to: CGPoint(x: cx - w * 0.152, y: h * 0.445),
            control1: CGPoint(x: cx - w * 0.23, y: h * 0.31),
            control2: CGPoint(x: cx - w * 0.152, y: h * 0.37)
        )
        torsoChassis.addQuadCurve(
            to: CGPoint(x: cx - w * 0.205, y: h * 0.545),
            control: CGPoint(x: cx - w * 0.205, y: h * 0.495)
        )
        torsoChassis.addLine(to: CGPoint(x: cx + w * 0.205, y: h * 0.545))
        torsoChassis.addQuadCurve(
            to: CGPoint(x: cx + w * 0.152, y: h * 0.445),
            control: CGPoint(x: cx + w * 0.205, y: h * 0.495)
        )
        torsoChassis.addCurve(
            to: CGPoint(x: cx + w * 0.235, y: h * 0.195),
            control1: CGPoint(x: cx + w * 0.152, y: h * 0.37),
            control2: CGPoint(x: cx + w * 0.23, y: h * 0.31)
        )
        torsoChassis.closeSubpath()
        ctx.fill(torsoChassis, with: shellFill)
        ctx.stroke(torsoChassis, with: .color(shellStroke), lineWidth: shellLineW)

        func drawMusclePad(_ path: Path, zone: DummyMuscleZone) {
            let st = zoneStyle(for: zone)
            ctx.fill(path, with: .color(st.fill))
            ctx.stroke(
                path,
                with: .color(st.stroke),
                lineWidth: st.active ? (compact ? 1.2 : 1.9) : (compact ? 0.5 : 0.9)
            )
        }

        // 4. Bilateral Arms (Contoured Deltoid Cap -> Bicep/Tricep -> Tapered Forearm -> Glove)
        for dir: CGFloat in [-1, 1] {
            let shX = cx + dir * w * 0.275
            let elbX = cx + dir * w * 0.33
            let wristX = cx + dir * w * 0.355
            let handX = cx + dir * w * 0.375

            let upperArmRect = CGRect(x: min(shX, elbX) - w * 0.042, y: h * 0.235, width: w * 0.095, height: h * 0.145)
            let upperArm = Path(roundedRect: upperArmRect, cornerRadius: w * 0.045)
            ctx.fill(upperArm, with: shellFill)
            ctx.stroke(upperArm, with: .color(shellStroke), lineWidth: shellLineW)

            // Tapered Forearm
            var forearm = Path()
            forearm.move(to: CGPoint(x: wristX - w * 0.042, y: h * 0.372))
            forearm.addLine(to: CGPoint(x: wristX + w * 0.042, y: h * 0.372))
            forearm.addQuadCurve(
                to: CGPoint(x: wristX + w * 0.026, y: h * 0.505),
                control: CGPoint(x: wristX + w * 0.044, y: h * 0.425)
            )
            forearm.addLine(to: CGPoint(x: wristX - w * 0.026, y: h * 0.505))
            forearm.addQuadCurve(
                to: CGPoint(x: wristX - w * 0.042, y: h * 0.372),
                control: CGPoint(x: wristX - w * 0.044, y: h * 0.425)
            )
            forearm.closeSubpath()
            drawMusclePad(forearm, zone: .armsGrip)

            let handRect = CGRect(x: handX - w * 0.032, y: h * 0.505, width: w * 0.064, height: h * 0.055)
            ctx.fill(Path(roundedRect: handRect, cornerRadius: w * 0.025), with: shellFill)
            ctx.stroke(Path(roundedRect: handRect, cornerRadius: w * 0.025), with: .color(shellStroke), lineWidth: compact ? 0.6 : 0.9)

            // Anatomical Tear-Drop Deltoid Cap
            var delt = Path()
            delt.move(to: CGPoint(x: shX - dir * w * 0.05, y: h * 0.185))
            delt.addQuadCurve(
                to: CGPoint(x: shX + dir * w * 0.065, y: h * 0.222),
                control: CGPoint(x: shX + dir * w * 0.05, y: h * 0.175)
            )
            delt.addQuadCurve(
                to: CGPoint(x: shX + dir * w * 0.01, y: h * 0.268),
                control: CGPoint(x: shX + dir * w * 0.065, y: h * 0.258)
            )
            delt.addQuadCurve(
                to: CGPoint(x: shX - dir * w * 0.05, y: h * 0.185),
                control: CGPoint(x: shX - dir * w * 0.045, y: h * 0.235)
            )
            delt.closeSubpath()
            drawMusclePad(delt, zone: .shoulders)
        }

        // 5. Fan Pectorals & Segmented Abs / Posterior V-Lats & Glutes
        if !isPosterior {
            for dir: CGFloat in [-1, 1] {
                var pec = Path()
                pec.move(to: CGPoint(x: cx + dir * w * 0.012, y: h * 0.215))
                pec.addLine(to: CGPoint(x: cx + dir * w * 0.188, y: h * 0.220))
                pec.addQuadCurve(
                    to: CGPoint(x: cx + dir * w * 0.165, y: h * 0.305),
                    control: CGPoint(x: cx + dir * w * 0.195, y: h * 0.275)
                )
                pec.addQuadCurve(
                    to: CGPoint(x: cx + dir * w * 0.012, y: h * 0.295),
                    control: CGPoint(x: cx + dir * w * 0.085, y: h * 0.312)
                )
                pec.closeSubpath()
                drawMusclePad(pec, zone: .chest)
            }

            // Tapered Core / Rectus Abdominis
            var corePath = Path()
            corePath.move(to: CGPoint(x: cx - w * 0.118, y: h * 0.318))
            corePath.addLine(to: CGPoint(x: cx + w * 0.118, y: h * 0.318))
            corePath.addQuadCurve(
                to: CGPoint(x: cx + w * 0.088, y: h * 0.478),
                control: CGPoint(x: cx + w * 0.112, y: h * 0.415)
            )
            corePath.addQuadCurve(
                to: CGPoint(x: cx - w * 0.088, y: h * 0.478),
                control: CGPoint(x: cx, y: h * 0.495)
            )
            corePath.addQuadCurve(
                to: CGPoint(x: cx - w * 0.118, y: h * 0.318),
                control: CGPoint(x: cx - w * 0.112, y: h * 0.415)
            )
            corePath.closeSubpath()
            drawMusclePad(corePath, zone: .core)
        } else {
            for dir: CGFloat in [-1, 1] {
                var lat = Path()
                lat.move(to: CGPoint(x: cx + dir * w * 0.015, y: h * 0.205))
                lat.addLine(to: CGPoint(x: cx + dir * w * 0.212, y: h * 0.220))
                lat.addQuadCurve(
                    to: CGPoint(x: cx + dir * w * 0.115, y: h * 0.375),
                    control: CGPoint(x: cx + dir * w * 0.198, y: h * 0.310)
                )
                lat.addLine(to: CGPoint(x: cx + dir * w * 0.015, y: h * 0.365))
                lat.closeSubpath()
                drawMusclePad(lat, zone: .upperBack)
            }

            let lumbarRect = CGRect(x: cx - w * 0.105, y: h * 0.382, width: w * 0.21, height: h * 0.088)
            drawMusclePad(Path(roundedRect: lumbarRect, cornerRadius: w * 0.045), zone: .core)

            for dir: CGFloat in [-1, 1] {
                let gluteX = dir < 0 ? cx - w * 0.196 : cx + w * 0.012
                let gRect = CGRect(x: gluteX, y: h * 0.478, width: w * 0.184, height: h * 0.105)
                drawMusclePad(Path(roundedRect: gRect, cornerRadius: w * 0.070), zone: .glutes)
            }
        }

        // 6. Bilateral Sculpted Legs (Sweeping Quads / Hamstrings -> CNC Knee Cap -> Twin-Headed Calves)
        for dir: CGFloat in [-1, 1] {
            let legMidX = cx + dir * w * 0.118

            var thigh = Path()
            thigh.move(to: CGPoint(x: legMidX - w * 0.084, y: h * 0.545))
            thigh.addLine(to: CGPoint(x: legMidX + w * 0.084, y: h * 0.545))
            thigh.addQuadCurve(
                to: CGPoint(x: legMidX + w * 0.056, y: h * 0.725),
                control: CGPoint(x: legMidX + w * 0.090, y: h * 0.635)
            )
            thigh.addLine(to: CGPoint(x: legMidX - w * 0.056, y: h * 0.725))
            thigh.addQuadCurve(
                to: CGPoint(x: legMidX - w * 0.084, y: h * 0.545),
                control: CGPoint(x: legMidX - w * 0.090, y: h * 0.635)
            )
            thigh.closeSubpath()

            if !isPosterior {
                drawMusclePad(thigh, zone: .quads)
            } else {
                let hamRect = CGRect(x: legMidX - w * 0.072, y: h * 0.585, width: w * 0.144, height: h * 0.145)
                ctx.fill(thigh, with: shellFill)
                ctx.stroke(thigh, with: .color(shellStroke), lineWidth: shellLineW)
                drawMusclePad(Path(roundedRect: hamRect, cornerRadius: w * 0.055), zone: .hamstrings)
            }

            if !compact {
                let kneeRing = CGRect(x: legMidX - w * 0.040, y: h * 0.708, width: w * 0.080, height: w * 0.065)
                ctx.fill(Path(ellipseIn: kneeRing), with: .color(SplitlineTheme.obsidian))
                ctx.stroke(Path(ellipseIn: kneeRing), with: .color(Color.white.opacity(0.26)), lineWidth: 0.9)
            }

            var calf = Path()
            calf.move(to: CGPoint(x: legMidX - w * 0.054, y: h * 0.742))
            calf.addLine(to: CGPoint(x: legMidX + w * 0.054, y: h * 0.742))
            calf.addQuadCurve(
                to: CGPoint(x: legMidX + w * 0.032, y: h * 0.915),
                control: CGPoint(x: legMidX + w * 0.070, y: h * 0.805)
            )
            calf.addLine(to: CGPoint(x: legMidX - w * 0.032, y: h * 0.915))
            calf.addQuadCurve(
                to: CGPoint(x: legMidX - w * 0.054, y: h * 0.742),
                control: CGPoint(x: legMidX - w * 0.070, y: h * 0.805)
            )
            calf.closeSubpath()
            drawMusclePad(calf, zone: .calves)

            let footRect = CGRect(x: legMidX - w * 0.044, y: h * 0.916, width: w * 0.088, height: h * 0.044)
            let footPath = Path(roundedRect: footRect, cornerRadius: w * 0.025)
            ctx.fill(footPath, with: shellFill)
            ctx.stroke(footPath, with: .color(shellStroke), lineWidth: compact ? 0.6 : 0.9)
        }

        // 7. Joint Shield Focus Rings (Readiness Mode Only)
        if !compact && !activeJointFlags.isEmpty {
            func drawJointAlert(at center: CGPoint, r: CGFloat) {
                let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                ctx.fill(Path(ellipseIn: rect), with: .color(SplitlineTheme.amber.opacity(0.24)))
                ctx.stroke(
                    Path(ellipseIn: rect),
                    with: .color(SplitlineTheme.amber),
                    style: StrokeStyle(lineWidth: 1.5, dash: [3, 2])
                )
            }

            for flag in activeJointFlags {
                switch flag {
                case .knees:
                    drawJointAlert(at: CGPoint(x: cx - w * 0.118, y: h * 0.728), r: w * 0.062)
                    drawJointAlert(at: CGPoint(x: cx + w * 0.118, y: h * 0.728), r: w * 0.062)
                case .calvesAchilles:
                    drawJointAlert(at: CGPoint(x: cx - w * 0.118, y: h * 0.880), r: w * 0.054)
                    drawJointAlert(at: CGPoint(x: cx + w * 0.118, y: h * 0.880), r: w * 0.054)
                case .lowerBack:
                    drawJointAlert(at: CGPoint(x: cx, y: h * 0.422), r: w * 0.088)
                case .shoulders:
                    drawJointAlert(at: CGPoint(x: cx - w * 0.275, y: h * 0.215), r: w * 0.062)
                    drawJointAlert(at: CGPoint(x: cx + w * 0.275, y: h * 0.215), r: w * 0.062)
                case .allGood:
                    break
                }
            }
        }
    }
}
