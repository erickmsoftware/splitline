import SwiftUI
import SplitlineCore

// MARK: - Choreography Model (Weighted Phases + Biomechanics Telemetry + Kinetic Trail)

struct ExerciseChoreography: Sendable {
    let pattern: MovementVisualArchetype
    let keyframes: [DummyKinematicState]
    let mistakeKeyframes: [DummyKinematicState]
    let phaseWeights: [Double]
    let staticPhaseFrameIndices: [Int]
    let exhaleWindow: ClosedRange<Double>
    let primaryMuscles: Set<DummyMuscleZone>
    let secondaryMuscles: Set<DummyMuscleZone>
    let formGuides: [DummyFormGuide]
    let stageHeightMeters: CGFloat
    let stageWidthMeters: CGFloat
    let stageOffsetX: CGFloat
    let faultLabel: String
    let goodFormLabel: String
    let highlightJoint: @Sendable (DummyPose) -> CGPoint
    let faultJoint: @Sendable (DummyPose) -> CGPoint

    var isLocomotion: Bool {
        switch pattern {
        case .sledDrive, .farmersWalk, .walkingLunge, .cardioStepMarch, .bearCrawl:
            true
        default:
            false
        }
    }

    var cycleDuration: TimeInterval {
        switch pattern {
        case .uprightBikeDrive:
            return 1.6
        case .sledDrive, .farmersWalk, .cardioStepMarch, .bearCrawl:
            return 2.0
        case .burpeeJump, .stepBackBurpee, .inclineBurpeeStep, .wallBallThruster, .dumbbellThruster, .walkingLunge, .reverseLunge, .airSquatReach:
            return 3.0
        case .ergRow, .skiPull:
            return 2.6
        default:
            return 2.5
        }
    }

    func pose(at progress: Double, showingMistake: Bool) -> DummyPose {
        let frames = showingMistake ? mistakeKeyframes : keyframes
        guard frames.count >= 2 else {
            return DummyPose.solved(
                from: frames.first ?? DummyKinematicState(
                    hip: CGPoint(x: 0, y: 0.90),
                    nearAnkle: CGPoint(x: 0, y: 0.08),
                    nearHand: CGPoint(x: 0.10, y: 0.92)
                )
            )
        }

        let clamped = min(max(progress, 0.0), 0.9999)
        if frames.count == 2 {
            let pingPong = 0.5 - 0.5 * cos(clamped * .pi * 2.0)
            let state = DummyKinematicState.interpolated(from: frames[0], to: frames[1], t: pingPong)
            return DummyPose.solved(from: state)
        }

        if !showingMistake, phaseWeights.count == frames.count {
            let totalWeight = phaseWeights.reduce(0, +)
            if totalWeight > 0 {
                var accum = 0.0
                for idxA in 0..<frames.count {
                    let normW = phaseWeights[idxA] / totalWeight
                    let endAccum = accum + normW
                    if clamped <= endAccum || idxA == frames.count - 1 {
                        let localT = max(0, min(1, (clamped - accum) / max(0.0001, normW)))
                        let count = frames.count
                        let p0 = frames[(idxA - 1 + count) % count]
                        let p1 = frames[idxA]
                        let p2 = frames[(idxA + 1) % count]
                        let p3 = frames[(idxA + 2) % count]
                        let state = DummyKinematicState.catmullRom(p0: p0, p1: p1, p2: p2, p3: p3, t: localT)
                        return DummyPose.solved(from: state)
                    }
                    accum = endAccum
                }
            }
        }

        let count = frames.count
        let scaled = clamped * Double(count)
        let idxA = Int(scaled) % count
        let localT = scaled - floor(scaled)
        let p0 = frames[(idxA - 1 + count) % count]
        let p1 = frames[idxA]
        let p2 = frames[(idxA + 1) % count]
        let p3 = frames[(idxA + 2) % count]
        let state = DummyKinematicState.catmullRom(p0: p0, p1: p1, p2: p2, p3: p3, t: localT)
        return DummyPose.solved(from: state)
    }

    func staticPose(phaseIndex: Int, showingMistake: Bool) -> DummyPose {
        let frames = showingMistake ? mistakeKeyframes : keyframes
        guard !frames.isEmpty else { return pose(at: 0, showingMistake: showingMistake) }
        if !showingMistake, staticPhaseFrameIndices.indices.contains(phaseIndex) {
            let mapped = staticPhaseFrameIndices[phaseIndex]
            let clamped = min(max(mapped, 0), frames.count - 1)
            return DummyPose.solved(from: frames[clamped])
        }
        let idx = min(max(phaseIndex, 0), frames.count - 1)
        return DummyPose.solved(from: frames[idx])
    }

    func activePhaseIndex(at progress: Double, phaseCount: Int) -> Int {
        guard phaseCount > 0 else { return 0 }
        let pos = progress < 0 ? progress + 1.0 : min(progress, 0.9999)
        if phaseWeights.count == keyframes.count, keyframes.count >= 3 {
            let total = phaseWeights.reduce(0, +)
            if total > 0 {
                var accum = 0.0
                for (i, w) in phaseWeights.enumerated() {
                    accum += w / total
                    if pos <= accum || i == phaseWeights.count - 1 {
                        // Map frame index to closest phase index via staticPhaseFrameIndices
                        if let best = staticPhaseFrameIndices.enumerated().min(by: { abs($0.element - i) < abs($1.element - i) }) {
                            return min(phaseCount - 1, best.offset)
                        }
                        break
                    }
                }
            }
        }
        return min(phaseCount - 1, Int(floor(pos * Double(phaseCount))))
    }

    /// 0.0...1.0 normalized muscular activation pulsing during concentric drive phase.
    func concentricActivation(at progress: Double) -> Double {
        let wave = 0.5 - 0.5 * cos(progress * .pi * 2.0)
        return min(1.0, max(0.25, 0.35 + 0.65 * wave))
    }

    /// Synchronized rhythmic breathing cue paired to effort/recovery phase.
    func breathingCue(at progress: Double, locale: Locale) -> (text: String, isExhale: Bool) {
        let isExhale = exhaleWindow.contains(progress)
        let key = isExhale ? "EXHALE · DRIVE" : "INHALE · SET"
        return (L10n.t(key, locale: locale), isExhale)
    }

    func kineticTrailSamples(at progress: Double, showingMistake: Bool) -> [CGPoint] {
        guard !isLocomotion else { return [] }
        let steps = 6
        let window = 0.14
        return (0...steps).map { i in
            let offset = window * Double(steps - i) / Double(steps)
            var t = (progress - offset).truncatingRemainder(dividingBy: 1.0)
            if t < 0 { t += 1.0 }
            let p = pose(at: t, showingMistake: showingMistake)
            return showingMistake ? faultJoint(p) : highlightJoint(p)
        }
    }

    func telemetrySummary(for pose: DummyPose, showingMistake: Bool, locale: Locale = .current) -> String {
        if showingMistake {
            if pose.spineDeviationDeg > 10 {
                return "SPINE +\(pose.spineDeviationDeg)° · \(L10n.t("FAULT CHECK", locale: locale))"
            }
            switch pattern {
            case .sledDrive:
                return "TORSO \(Int(abs(pose.trunkAngleDeg).rounded()))° · HIGH HIPS"
            case .wallBallThruster, .dumbbellThruster, .boxGobletSquat, .airSquatReach:
                return "KNEE \(pose.kneeFlexionDeg)° · SHALLOW"
            case .uprightBikeDrive:
                return "LUMBAR +\(pose.spineDeviationDeg)° · HUNCH"
            default:
                return "KNEE \(pose.kneeFlexionDeg)° · DRIFT"
            }
        }

        switch pattern {
        case .sledDrive:
            return "TORSO \(Int(abs(pose.trunkAngleDeg).rounded()))° · KNEE \(pose.kneeFlexionDeg)°"
        case .ergRow, .skiPull, .bentRowHinge, .sledRopePull, .plankCoreFlow, .gluteBridgePull, .bearCrawl:
            return "HIP \(pose.hipAngleDeg)° · SPINE 0°"
        case .wallBallThruster, .dumbbellThruster, .boxGobletSquat, .airSquatReach, .walkingLunge, .reverseLunge, .splitSquatStepUp, .wallSitCrawl, .uprightBikeDrive:
            return "KNEE \(pose.kneeFlexionDeg)° · HIP \(pose.hipAngleDeg)°"
        case .burpeeJump, .stepBackBurpee, .inclineBurpeeStep, .farmersWalk, .cardioStepMarch:
            return "COM \(String(format: "%.2fm", pose.centerOfMass.y)) · OK"
        }
    }
}

// MARK: - 22 Movement Archetype Choreographies (World Meters: 1.78m Stature)

enum ExerciseMotionLibrary {
    static func choreography(for pattern: MovementVisualArchetype) -> ExerciseChoreography {
        switch pattern {
        // 1. SKI ERG / CABLE PULLDOWN / HIGH BAND PULLOVER
        case .skiPull:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.05, y: 0.93),
                        trunkAngleDeg: 5,
                        headTiltDeg: 4,
                        nearAnkle: CGPoint(x: 0.00, y: 0.10),
                        nearFootAngleDeg: 14,
                        farAnkle: CGPoint(x: -0.05, y: 0.10),
                        farFootAngleDeg: 14,
                        nearHand: CGPoint(x: 0.26, y: 1.88),
                        farHand: CGPoint(x: 0.29, y: 1.89)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.78),
                        trunkAngleDeg: 30,
                        headTiltDeg: -8,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearFootAngleDeg: 0,
                        farAnkle: CGPoint(x: -0.05, y: 0.08),
                        farFootAngleDeg: 0,
                        nearHand: CGPoint(x: 0.24, y: 1.24),
                        farHand: CGPoint(x: 0.27, y: 1.25)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.72),
                        trunkAngleDeg: 42,
                        headTiltDeg: -12,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.05, y: 0.08),
                        nearHand: CGPoint(x: -0.12, y: 0.74),
                        farHand: CGPoint(x: -0.09, y: 0.75)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.12, y: 0.86),
                        trunkAngleDeg: 16,
                        headTiltDeg: -2,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.05, y: 0.08),
                        nearHand: CGPoint(x: 0.26, y: 1.56),
                        farHand: CGPoint(x: 0.29, y: 1.57)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.05, y: 0.90),
                        trunkAngleDeg: -4,
                        lumbarFlexionDeg: 6,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearHand: CGPoint(x: 0.24, y: 1.80),
                        farHand: CGPoint(x: 0.27, y: 1.81)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.25, y: 0.56),
                        trunkAngleDeg: 28,
                        lumbarFlexionDeg: 24,
                        headTiltDeg: -12,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.05, y: 0.08),
                        nearHand: CGPoint(x: 0.16, y: 0.85),
                        farHand: CGPoint(x: 0.19, y: 0.86)
                    )
                ],
                phaseWeights: [0.22, 0.18, 0.22, 0.38],
                staticPhaseFrameIndices: [0, 1, 3],
                exhaleWindow: 0.18...0.64,
                primaryMuscles: [.upperBack, .core, .armsGrip],
                secondaryMuscles: [.glutes, .shoulders],
                formGuides: [.spineNeutralLaser, .comPlumbLine, .forceVector(originM: CGPoint(x: 0.24, y: 1.38), angleDegFromUp: 165, lengthM: 0.34)],
                stageHeightMeters: 2.15,
                stageWidthMeters: 2.25,
                stageOffsetX: 0.05,
                faultLabel: "Squatting & rounding back",
                goodFormLabel: "Hinge hip · snap handles past pockets",
                highlightJoint: { $0.nearHand },
                faultJoint: { $0.midSpine }
            )

        // 2. SLED PUSH / DEADMILL DRIVE (4-Phase Alternating Sprint Drive)
        case .sledDrive:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.15, y: 0.78),
                        trunkAngleDeg: 45,
                        headTiltDeg: -15,
                        nearAnkle: CGPoint(x: -0.58, y: 0.14),
                        nearFootAngleDeg: 40,
                        farAnkle: CGPoint(x: -0.18, y: 0.23),
                        farFootAngleDeg: 14,
                        nearHand: CGPoint(x: 0.52, y: 0.94),
                        farHand: CGPoint(x: 0.55, y: 0.96)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.79),
                        trunkAngleDeg: 45,
                        headTiltDeg: -15,
                        nearAnkle: CGPoint(x: -0.26, y: 0.22),
                        nearFootAngleDeg: 16,
                        farAnkle: CGPoint(x: -0.34, y: 0.10),
                        farFootAngleDeg: 18,
                        nearHand: CGPoint(x: 0.52, y: 0.94),
                        farHand: CGPoint(x: 0.55, y: 0.96)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.15, y: 0.78),
                        trunkAngleDeg: 45,
                        headTiltDeg: -15,
                        nearAnkle: CGPoint(x: -0.18, y: 0.23),
                        nearFootAngleDeg: 14,
                        farAnkle: CGPoint(x: -0.58, y: 0.14),
                        farFootAngleDeg: 40,
                        nearHand: CGPoint(x: 0.52, y: 0.94),
                        farHand: CGPoint(x: 0.55, y: 0.96)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.79),
                        trunkAngleDeg: 45,
                        headTiltDeg: -15,
                        nearAnkle: CGPoint(x: -0.34, y: 0.10),
                        nearFootAngleDeg: 18,
                        farAnkle: CGPoint(x: -0.26, y: 0.22),
                        farFootAngleDeg: 16,
                        nearHand: CGPoint(x: 0.52, y: 0.94),
                        farHand: CGPoint(x: 0.55, y: 0.96)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.05, y: 0.85),
                        trunkAngleDeg: 18,
                        lumbarFlexionDeg: 25,
                        headTiltDeg: -22,
                        nearAnkle: CGPoint(x: -0.26, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.50, y: 1.18),
                        farHand: CGPoint(x: 0.52, y: 1.19)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.04, y: 0.86),
                        trunkAngleDeg: 16,
                        lumbarFlexionDeg: 28,
                        headTiltDeg: -24,
                        nearAnkle: CGPoint(x: -0.05, y: 0.08),
                        farAnkle: CGPoint(x: -0.28, y: 0.08),
                        nearHand: CGPoint(x: 0.50, y: 1.18),
                        farHand: CGPoint(x: 0.52, y: 1.19)
                    )
                ],
                phaseWeights: [0.25, 0.25, 0.25, 0.25],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.15...0.65,
                primaryMuscles: [.quads, .glutes, .calves],
                secondaryMuscles: [.core, .shoulders],
                formGuides: [.driveAngleArc(targetDeg: 45), .spineNeutralLaser, .forceVector(originM: CGPoint(x: -0.25, y: 0.56), angleDegFromUp: 52, lengthM: 0.42)],
                stageHeightMeters: 1.85,
                stageWidthMeters: 2.30,
                stageOffsetX: 0.05,
                faultLabel: "Hips too high · spine collapsing",
                goodFormLabel: "45° body lean · locked braced arms",
                highlightJoint: { $0.nearKnee },
                faultJoint: { $0.midSpine }
            )

        // 3. SLED ROPE PULL / SEATED CABLE PULL
        case .sledRopePull:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.72),
                        trunkAngleDeg: 18,
                        headTiltDeg: -5,
                        nearAnkle: CGPoint(x: 0.16, y: 0.08),
                        farAnkle: CGPoint(x: -0.24, y: 0.08),
                        nearHand: CGPoint(x: 0.44, y: 1.00),
                        farHand: CGPoint(x: 0.12, y: 0.96)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.74),
                        trunkAngleDeg: -10,
                        headTiltDeg: 4,
                        nearAnkle: CGPoint(x: 0.16, y: 0.08),
                        farAnkle: CGPoint(x: -0.24, y: 0.08),
                        nearHand: CGPoint(x: -0.04, y: 1.04),
                        farHand: CGPoint(x: 0.36, y: 1.02)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.20, y: 0.73),
                        trunkAngleDeg: -6,
                        headTiltDeg: 2,
                        nearAnkle: CGPoint(x: 0.16, y: 0.08),
                        farAnkle: CGPoint(x: -0.24, y: 0.08),
                        nearHand: CGPoint(x: 0.36, y: 1.01),
                        farHand: CGPoint(x: -0.04, y: 1.04)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.04, y: 0.89),
                        trunkAngleDeg: 12,
                        lumbarFlexionDeg: 28,
                        headTiltDeg: -12,
                        nearAnkle: CGPoint(x: 0.06, y: 0.08),
                        farAnkle: CGPoint(x: -0.06, y: 0.08),
                        nearHand: CGPoint(x: 0.40, y: 1.18),
                        farHand: CGPoint(x: 0.28, y: 1.16)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.08, y: 0.88),
                        trunkAngleDeg: 6,
                        lumbarFlexionDeg: 32,
                        headTiltDeg: -10,
                        nearAnkle: CGPoint(x: 0.06, y: 0.08),
                        farAnkle: CGPoint(x: -0.06, y: 0.08),
                        nearHand: CGPoint(x: 0.16, y: 1.15),
                        farHand: CGPoint(x: 0.34, y: 1.16)
                    )
                ],
                phaseWeights: [0.34, 0.33, 0.33],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.25...0.72,
                primaryMuscles: [.upperBack, .armsGrip, .hamstrings],
                secondaryMuscles: [.glutes, .core],
                formGuides: [.spineNeutralLaser, .forceVector(originM: CGPoint(x: 0.34, y: 0.92), angleDegFromUp: -88, lengthM: 0.36)],
                stageHeightMeters: 1.85,
                stageWidthMeters: 2.35,
                stageOffsetX: 0.08,
                faultLabel: "Tall stance · rounding spine",
                goodFormLabel: "Low athletic base · pull via lats & hips",
                highlightJoint: { $0.nearHand },
                faultJoint: { $0.midSpine }
            )

        // 4. BURPEE BROAD JUMP
        case .burpeeJump:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.72),
                        trunkAngleDeg: 34,
                        headTiltDeg: -10,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.05, y: 0.08),
                        nearHand: CGPoint(x: 0.25, y: 0.60),
                        farHand: CGPoint(x: 0.28, y: 0.60)
                    ),
                    // Rigid plank-to-floor deck (ankle y=0.165 keeps rotated toes above y=0)
                    DummyKinematicState(
                        hip: CGPoint(x: -0.12, y: 0.24),
                        trunkAngleDeg: 84,
                        headTiltDeg: -18,
                        nearAnkle: CGPoint(x: -0.92, y: 0.165),
                        nearFootAngleDeg: 62,
                        farAnkle: CGPoint(x: -0.94, y: 0.165),
                        farFootAngleDeg: 62,
                        nearHand: CGPoint(x: 0.40, y: 0.05),
                        farHand: CGPoint(x: 0.42, y: 0.06)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.20, y: 0.52),
                        trunkAngleDeg: 48,
                        headTiltDeg: -14,
                        nearAnkle: CGPoint(x: 0.06, y: 0.08),
                        farAnkle: CGPoint(x: 0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.22, y: 0.72),
                        farHand: CGPoint(x: 0.25, y: 0.73)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.22, y: 1.00),
                        trunkAngleDeg: 20,
                        headTiltDeg: -4,
                        nearAnkle: CGPoint(x: 0.10, y: 0.26),
                        nearFootAngleDeg: 24,
                        farAnkle: CGPoint(x: 0.04, y: 0.28),
                        farFootAngleDeg: 24,
                        nearHand: CGPoint(x: 0.60, y: 1.44),
                        farHand: CGPoint(x: 0.63, y: 1.45)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.10, y: 0.11),
                        trunkAngleDeg: 68,
                        lumbarFlexionDeg: -22,
                        headTiltDeg: 10,
                        nearAnkle: CGPoint(x: -0.90, y: 0.165),
                        nearFootAngleDeg: 62,
                        nearHand: CGPoint(x: 0.42, y: 0.05),
                        farHand: CGPoint(x: 0.44, y: 0.06)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.02, y: 0.56),
                        trunkAngleDeg: 24,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: 0.02, y: 0.12),
                        nearFootAngleDeg: 24,
                        farAnkle: CGPoint(x: 0.00, y: 0.12),
                        nearHand: CGPoint(x: 0.18, y: 0.65)
                    )
                ],
                phaseWeights: [0.20, 0.28, 0.22, 0.30],
                staticPhaseFrameIndices: [1, 2, 3],
                exhaleWindow: 0.52...0.95,
                primaryMuscles: [.chest, .quads, .glutes, .core],
                secondaryMuscles: [.shoulders, .calves],
                formGuides: [
                    .spineNeutralLaser,
                    .trajectoryArc(
                        startM: CGPoint(x: -0.10, y: 0.62),
                        controlM: CGPoint(x: 0.15, y: 1.25),
                        endM: CGPoint(x: 0.40, y: 0.72)
                    )
                ],
                stageHeightMeters: 1.85,
                stageWidthMeters: 2.30,
                stageOffsetX: -0.15,
                faultLabel: "Low-back sag & narrow stiff landing",
                goodFormLabel: "Brace plank · snap wide · absorb soft",
                highlightJoint: { $0.hip },
                faultJoint: { $0.waist }
            )

        // 5. STEP-BACK BURPEE (NO-IMPACT JOINT-FRIENDLY VARIATION)
        case .stepBackBurpee:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.12, y: 0.70),
                        trunkAngleDeg: 26,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.05, y: 0.08),
                        nearHand: CGPoint(x: 0.24, y: 0.46),
                        farHand: CGPoint(x: 0.26, y: 0.46)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.42),
                        trunkAngleDeg: 72,
                        headTiltDeg: -15,
                        nearAnkle: CGPoint(x: -0.88, y: 0.165),
                        nearFootAngleDeg: 62,
                        farAnkle: CGPoint(x: -0.60, y: 0.16),
                        farFootAngleDeg: 52,
                        nearHand: CGPoint(x: 0.34, y: 0.05),
                        farHand: CGPoint(x: 0.37, y: 0.06)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.64),
                        trunkAngleDeg: 28,
                        nearAnkle: CGPoint(x: 0.02, y: 0.08),
                        farAnkle: CGPoint(x: -0.14, y: 0.08),
                        nearHand: CGPoint(x: 0.24, y: 1.00),
                        farHand: CGPoint(x: 0.26, y: 1.02)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.92),
                        trunkAngleDeg: 0,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearFootAngleDeg: 0,
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        farFootAngleDeg: 0,
                        nearHand: CGPoint(x: 0.08, y: 1.66),
                        farHand: CGPoint(x: 0.10, y: 1.66)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.22),
                        trunkAngleDeg: 58,
                        lumbarFlexionDeg: -20,
                        headTiltDeg: 14,
                        nearAnkle: CGPoint(x: -0.86, y: 0.165),
                        nearFootAngleDeg: 62,
                        nearHand: CGPoint(x: 0.36, y: 0.05),
                        farHand: CGPoint(x: 0.38, y: 0.06)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.65),
                        trunkAngleDeg: 35,
                        lumbarFlexionDeg: 24,
                        nearAnkle: CGPoint(x: 0.02, y: 0.12),
                        nearFootAngleDeg: 22,
                        nearHand: CGPoint(x: 0.18, y: 0.68)
                    )
                ],
                phaseWeights: [0.22, 0.28, 0.24, 0.26],
                staticPhaseFrameIndices: [0, 1, 3],
                exhaleWindow: 0.50...0.95,
                primaryMuscles: [.core, .shoulders, .quads],
                secondaryMuscles: [.chest, .glutes],
                formGuides: [.spineNeutralLaser, .forceVector(originM: CGPoint(x: -0.10, y: 0.58), angleDegFromUp: 16, lengthM: 0.30)],
                stageHeightMeters: 2.00,
                stageWidthMeters: 2.25,
                stageOffsetX: -0.15,
                faultLabel: "Sagging hips in plank step-back",
                goodFormLabel: "Level pelvis · step flat · stand tall",
                highlightJoint: { $0.waist },
                faultJoint: { $0.hip }
            )

        // 6. CONCEPT2 ROW ERG (True 4-Phase: Catch -> Leg Drive -> Finish -> Recovery)
        case .ergRow:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: 0.12, y: 0.38),
                        trunkAngleDeg: 20,
                        headTiltDeg: -6,
                        nearAnkle: CGPoint(x: 0.56, y: 0.25),
                        nearFootAngleDeg: -38,
                        farAnkle: CGPoint(x: 0.54, y: 0.25),
                        farFootAngleDeg: -38,
                        nearHand: CGPoint(x: 0.72, y: 0.68),
                        farHand: CGPoint(x: 0.74, y: 0.69)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.38),
                        trunkAngleDeg: 6,
                        headTiltDeg: -2,
                        nearAnkle: CGPoint(x: 0.56, y: 0.25),
                        nearFootAngleDeg: -50,
                        farAnkle: CGPoint(x: 0.54, y: 0.25),
                        farFootAngleDeg: -50,
                        nearHand: CGPoint(x: 0.36, y: 0.70),
                        farHand: CGPoint(x: 0.38, y: 0.71)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.34, y: 0.38),
                        trunkAngleDeg: -16,
                        headTiltDeg: 8,
                        nearAnkle: CGPoint(x: 0.56, y: 0.25),
                        nearFootAngleDeg: -54,
                        farAnkle: CGPoint(x: 0.54, y: 0.25),
                        farFootAngleDeg: -54,
                        nearHand: CGPoint(x: -0.18, y: 0.72),
                        farHand: CGPoint(x: -0.16, y: 0.73)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.24, y: 0.38),
                        trunkAngleDeg: 14,
                        headTiltDeg: -4,
                        nearAnkle: CGPoint(x: 0.56, y: 0.25),
                        nearFootAngleDeg: -46,
                        farAnkle: CGPoint(x: 0.54, y: 0.25),
                        farFootAngleDeg: -46,
                        nearHand: CGPoint(x: 0.42, y: 0.68),
                        farHand: CGPoint(x: 0.44, y: 0.69)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: 0.10, y: 0.38),
                        trunkAngleDeg: 26,
                        lumbarFlexionDeg: 28,
                        headTiltDeg: -10,
                        nearAnkle: CGPoint(x: 0.56, y: 0.25),
                        nearFootAngleDeg: -38,
                        nearHand: CGPoint(x: 0.72, y: 0.58)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.28, y: 0.38),
                        trunkAngleDeg: -26,
                        lumbarFlexionDeg: 18,
                        headTiltDeg: 16,
                        nearAnkle: CGPoint(x: 0.56, y: 0.25),
                        nearFootAngleDeg: -52,
                        nearHand: CGPoint(x: 0.04, y: 0.88)
                    )
                ],
                phaseWeights: [0.22, 0.16, 0.22, 0.40],
                staticPhaseFrameIndices: [0, 1, 3],
                exhaleWindow: 0.16...0.60,
                primaryMuscles: [.quads, .upperBack, .armsGrip],
                secondaryMuscles: [.core, .hamstrings],
                formGuides: [.spineNeutralLaser, .forceVector(originM: CGPoint(x: 0.34, y: 0.68), angleDegFromUp: -88, lengthM: 0.34)],
                stageHeightMeters: 1.48,
                stageWidthMeters: 2.25,
                stageOffsetX: 0.12,
                faultLabel: "Rounding C-spine & pulling arms early",
                goodFormLabel: "Legs → 11-to-1 Hinge → Sternum pull · Recover",
                highlightJoint: { $0.nearHand },
                faultJoint: { $0.midSpine }
            )

        // 7. BENT-OVER ROW / CHEST-SUPPORTED INCLINE ROW (3 Keyframes)
        case .bentRowHinge:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Brace long hang
                    DummyKinematicState(
                        hip: CGPoint(x: -0.20, y: 0.84),
                        trunkAngleDeg: 46,
                        headTiltDeg: -14,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.22, y: 0.64),
                        farHand: CGPoint(x: 0.25, y: 0.65)
                    ),
                    // 02 Top squeeze elbows to hip pockets
                    DummyKinematicState(
                        hip: CGPoint(x: -0.20, y: 0.84),
                        trunkAngleDeg: 46,
                        headTiltDeg: -14,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: -0.04, y: 0.90),
                        farHand: CGPoint(x: -0.01, y: 0.91)
                    ),
                    // 03 2-sec controlled lowering midpoint
                    DummyKinematicState(
                        hip: CGPoint(x: -0.20, y: 0.84),
                        trunkAngleDeg: 46,
                        headTiltDeg: -14,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.14, y: 0.72),
                        farHand: CGPoint(x: 0.17, y: 0.73)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.86),
                        trunkAngleDeg: 38,
                        lumbarFlexionDeg: 30,
                        headTiltDeg: -26,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearHand: CGPoint(x: 0.20, y: 0.58)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.86),
                        trunkAngleDeg: 34,
                        lumbarFlexionDeg: 32,
                        headTiltDeg: -28,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearHand: CGPoint(x: 0.10, y: 0.96)
                    )
                ],
                phaseWeights: [0.30, 0.34, 0.36],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.20...0.58,
                primaryMuscles: [.upperBack, .hamstrings, .glutes],
                secondaryMuscles: [.core, .armsGrip],
                formGuides: [.spineNeutralLaser, .comPlumbLine, .forceVector(originM: CGPoint(x: 0.14, y: 0.72), angleDegFromUp: -28, lengthM: 0.30)],
                stageHeightMeters: 1.90,
                stageWidthMeters: 2.10,
                stageOffsetX: 0.02,
                faultLabel: "Rounded lower back & shrug pull",
                goodFormLabel: "Lock hip hinge · sweep bells to hip pocket",
                highlightJoint: { $0.nearHand },
                faultJoint: { $0.waist }
            )

        // 8. FARMERS CARRY (4-Phase Brisk Braced Gait)
        case .farmersWalk:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.88),
                        trunkAngleDeg: 2,
                        nearAnkle: CGPoint(x: 0.22, y: 0.09),
                        nearFootAngleDeg: -8,
                        farAnkle: CGPoint(x: -0.22, y: 0.11),
                        farFootAngleDeg: 18,
                        nearHand: CGPoint(x: 0.05, y: 0.76),
                        farHand: CGPoint(x: -0.02, y: 0.76)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 2,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: 0.04, y: 0.17),
                        farFootAngleDeg: 10,
                        nearHand: CGPoint(x: 0.03, y: 0.78),
                        farHand: CGPoint(x: -0.01, y: 0.78)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.88),
                        trunkAngleDeg: 2,
                        nearAnkle: CGPoint(x: -0.22, y: 0.11),
                        nearFootAngleDeg: 18,
                        farAnkle: CGPoint(x: 0.22, y: 0.09),
                        farFootAngleDeg: -8,
                        nearHand: CGPoint(x: 0.05, y: 0.76),
                        farHand: CGPoint(x: -0.02, y: 0.76)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 2,
                        nearAnkle: CGPoint(x: 0.04, y: 0.17),
                        nearFootAngleDeg: 10,
                        farAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearHand: CGPoint(x: 0.03, y: 0.78),
                        farHand: CGPoint(x: -0.01, y: 0.78)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.04, y: 0.86),
                        trunkAngleDeg: 14,
                        lumbarFlexionDeg: 18,
                        headTiltDeg: 8,
                        nearAnkle: CGPoint(x: 0.08, y: 0.08),
                        farAnkle: CGPoint(x: -0.10, y: 0.08),
                        nearHand: CGPoint(x: 0.26, y: 0.84),
                        farHand: CGPoint(x: -0.16, y: 0.82)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.04, y: 0.86),
                        trunkAngleDeg: 16,
                        lumbarFlexionDeg: 20,
                        headTiltDeg: 8,
                        nearAnkle: CGPoint(x: -0.08, y: 0.08),
                        farAnkle: CGPoint(x: 0.10, y: 0.08),
                        nearHand: CGPoint(x: -0.14, y: 0.82),
                        farHand: CGPoint(x: 0.24, y: 0.84)
                    )
                ],
                phaseWeights: [0.25, 0.25, 0.25, 0.25],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.25...0.75,
                primaryMuscles: [.armsGrip, .core, .upperBack],
                secondaryMuscles: [.glutes, .calves],
                formGuides: [.spineNeutralLaser, .comPlumbLine, .forceVector(originM: CGPoint(x: -0.22, y: 0.90), angleDegFromUp: 0, lengthM: 0.34)],
                stageHeightMeters: 1.98,
                stageWidthMeters: 2.15,
                stageOffsetX: 0.0,
                faultLabel: "Swinging weights & rounded upper back",
                goodFormLabel: "Lats pinned · ribcage stacked · crisp steps",
                highlightJoint: { $0.shoulder },
                faultJoint: { $0.nearHand }
            )

        // 9. SANDBAG / DB WALKING LUNGE
        case .walkingLunge:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 3,
                        nearAnkle: CGPoint(x: 0.12, y: 0.09),
                        farAnkle: CGPoint(x: -0.10, y: 0.10),
                        farFootAngleDeg: 14,
                        nearHand: CGPoint(x: -0.02, y: 0.78),
                        farHand: CGPoint(x: 0.04, y: 0.78)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.04, y: 0.48),
                        trunkAngleDeg: 6,
                        headTiltDeg: -2,
                        nearAnkle: CGPoint(x: 0.28, y: 0.08),
                        farAnkle: CGPoint(x: -0.36, y: 0.13),
                        farFootAngleDeg: 60,
                        nearHand: CGPoint(x: 0.02, y: 0.44),
                        farHand: CGPoint(x: 0.06, y: 0.44)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.08, y: 0.90),
                        trunkAngleDeg: 3,
                        nearAnkle: CGPoint(x: 0.12, y: 0.08),
                        farAnkle: CGPoint(x: 0.06, y: 0.18),
                        farFootAngleDeg: 12,
                        nearHand: CGPoint(x: 0.04, y: 0.78),
                        farHand: CGPoint(x: 0.09, y: 0.78)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 6,
                        nearAnkle: CGPoint(x: 0.02, y: 0.08),
                        nearHand: CGPoint(x: -0.02, y: 0.80)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.06, y: 0.56),
                        trunkAngleDeg: 32,
                        lumbarFlexionDeg: 20,
                        nearAnkle: CGPoint(x: 0.10, y: 0.11),
                        nearFootAngleDeg: 18,
                        farAnkle: CGPoint(x: -0.26, y: 0.13),
                        farFootAngleDeg: 50,
                        nearHand: CGPoint(x: 0.26, y: 0.52),
                        farHand: CGPoint(x: 0.30, y: 0.53)
                    )
                ],
                phaseWeights: [0.28, 0.38, 0.34],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.55...0.95,
                primaryMuscles: [.quads, .glutes, .hamstrings],
                secondaryMuscles: [.core, .upperBack],
                formGuides: [.verticalShinPlumb, .spineNeutralLaser],
                stageHeightMeters: 1.98,
                stageWidthMeters: 2.25,
                stageOffsetX: 0.02,
                faultLabel: "Short stride · knee shear & forward fold",
                goodFormLabel: "90/90 angles · vertical front shin · proud chest",
                highlightJoint: { $0.nearKnee },
                faultJoint: { $0.nearKnee }
            )

        // 10. SPLIT SQUAT / LOW BOX STEP-UP (3 Keyframes, Box top y=0.26, Sole on y=0.262!)
        case .splitSquatStepUp:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Plant lead foot flat on top of 26cm box
                    DummyKinematicState(
                        hip: CGPoint(x: -0.04, y: 0.82),
                        trunkAngleDeg: 8,
                        nearAnkle: CGPoint(x: 0.24, y: 0.34),
                        farAnkle: CGPoint(x: -0.14, y: 0.08),
                        nearHand: CGPoint(x: 0.02, y: 0.84),
                        farHand: CGPoint(x: -0.04, y: 0.84)
                    ),
                    // 02 Drive cleanly upward on elevated leg
                    DummyKinematicState(
                        hip: CGPoint(x: 0.16, y: 1.06),
                        trunkAngleDeg: 5,
                        nearAnkle: CGPoint(x: 0.24, y: 0.34),
                        farAnkle: CGPoint(x: -0.02, y: 0.32),
                        farFootAngleDeg: 14,
                        nearHand: CGPoint(x: 0.18, y: 1.06),
                        farHand: CGPoint(x: 0.12, y: 1.06)
                    ),
                    // 03 Lock tall at top of box then step down calmly
                    DummyKinematicState(
                        hip: CGPoint(x: 0.22, y: 1.15),
                        trunkAngleDeg: 3,
                        nearAnkle: CGPoint(x: 0.24, y: 0.34),
                        farAnkle: CGPoint(x: 0.17, y: 0.35),
                        nearHand: CGPoint(x: 0.24, y: 1.14),
                        farHand: CGPoint(x: 0.18, y: 1.14)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.06, y: 0.78),
                        trunkAngleDeg: 28,
                        lumbarFlexionDeg: 16,
                        nearAnkle: CGPoint(x: 0.24, y: 0.34),
                        farAnkle: CGPoint(x: -0.22, y: 0.14),
                        farFootAngleDeg: 30,
                        nearHand: CGPoint(x: 0.16, y: 0.80)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.18, y: 1.12),
                        trunkAngleDeg: 22,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: 0.24, y: 0.34),
                        farAnkle: CGPoint(x: 0.04, y: 0.24),
                        nearHand: CGPoint(x: 0.30, y: 1.12)
                    )
                ],
                phaseWeights: [0.32, 0.36, 0.32],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.22...0.65,
                primaryMuscles: [.glutes, .quads],
                secondaryMuscles: [.calves, .core],
                formGuides: [.verticalShinPlumb],
                stageHeightMeters: 2.15,
                stageWidthMeters: 2.15,
                stageOffsetX: 0.05,
                faultLabel: "Pushing off trailing toe & diving chest",
                goodFormLabel: "Drive cleanly through elevated heel",
                highlightJoint: { $0.nearKnee },
                faultJoint: { $0.nearKnee }
            )

        // 11. WALL BALLS (4-Phase Squat -> Drive -> Target Launch -> Chest Catch)
        case .wallBallThruster:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.44),
                        trunkAngleDeg: 24,
                        headTiltDeg: -10,
                        nearAnkle: CGPoint(x: -0.02, y: 0.08),
                        farAnkle: CGPoint(x: -0.06, y: 0.08),
                        nearHand: CGPoint(x: 0.10, y: 1.00),
                        farHand: CGPoint(x: 0.14, y: 1.00)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.04, y: 0.90),
                        trunkAngleDeg: 4,
                        headTiltDeg: -8,
                        nearAnkle: CGPoint(x: -0.02, y: 0.10),
                        nearFootAngleDeg: 10,
                        farAnkle: CGPoint(x: -0.06, y: 0.10),
                        farFootAngleDeg: 10,
                        nearHand: CGPoint(x: 0.14, y: 1.56),
                        farHand: CGPoint(x: 0.17, y: 1.56)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.94),
                        trunkAngleDeg: 0,
                        headTiltDeg: -16,
                        nearAnkle: CGPoint(x: -0.02, y: 0.12),
                        nearFootAngleDeg: 18,
                        farAnkle: CGPoint(x: -0.06, y: 0.12),
                        farFootAngleDeg: 18,
                        nearHand: CGPoint(x: 0.14, y: 1.94),
                        farHand: CGPoint(x: 0.17, y: 1.94)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.06, y: 0.86),
                        trunkAngleDeg: 10,
                        headTiltDeg: -8,
                        nearAnkle: CGPoint(x: -0.02, y: 0.08),
                        farAnkle: CGPoint(x: -0.06, y: 0.08),
                        nearHand: CGPoint(x: 0.16, y: 1.44),
                        farHand: CGPoint(x: 0.19, y: 1.44)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.64),
                        trunkAngleDeg: 38,
                        lumbarFlexionDeg: 22,
                        headTiltDeg: -10,
                        nearAnkle: CGPoint(x: -0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.18, y: 0.88),
                        farHand: CGPoint(x: 0.21, y: 0.88)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 6,
                        lumbarFlexionDeg: 8,
                        nearAnkle: CGPoint(x: -0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.20, y: 1.58),
                        farHand: CGPoint(x: 0.23, y: 1.58)
                    )
                ],
                phaseWeights: [0.24, 0.20, 0.30, 0.26],
                staticPhaseFrameIndices: [3, 0, 2],
                exhaleWindow: 0.20...0.68,
                primaryMuscles: [.quads, .glutes, .shoulders],
                secondaryMuscles: [.core, .calves],
                formGuides: [
                    .squatDepthLaser,
                    .trajectoryArc(
                        startM: CGPoint(x: 0.22, y: 1.88),
                        controlM: CGPoint(x: 0.36, y: 2.42),
                        endM: CGPoint(x: 0.56, y: 2.28)
                    ),
                    .forceVector(originM: CGPoint(x: -0.04, y: 0.62), angleDegFromUp: 12, lengthM: 0.42)
                ],
                stageHeightMeters: 2.55,
                stageWidthMeters: 2.20,
                stageOffsetX: 0.12,
                faultLabel: "Shallow depth & dropping ball low",
                goodFormLabel: "Hips below parallel · drive up into target",
                highlightJoint: { $0.hip },
                faultJoint: { $0.hip }
            )

        // 12. CONTROLLED BOX / GOBLET SQUAT (3 Keyframes)
        case .boxGobletSquat:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Tall set & brace
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: 0.02, y: 0.08),
                        farAnkle: CGPoint(x: -0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.18, y: 1.24),
                        farHand: CGPoint(x: 0.21, y: 1.24)
                    ),
                    // 02 Light box tap at parallel
                    DummyKinematicState(
                        hip: CGPoint(x: -0.24, y: 0.48),
                        trunkAngleDeg: 22,
                        headTiltDeg: -6,
                        nearAnkle: CGPoint(x: 0.02, y: 0.08),
                        farAnkle: CGPoint(x: -0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.10, y: 0.96),
                        farHand: CGPoint(x: 0.13, y: 0.96)
                    ),
                    // 03 Upright drive midpoint standing tall
                    DummyKinematicState(
                        hip: CGPoint(x: -0.08, y: 0.78),
                        trunkAngleDeg: 10,
                        headTiltDeg: -2,
                        nearAnkle: CGPoint(x: 0.02, y: 0.08),
                        farAnkle: CGPoint(x: -0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.16, y: 1.18),
                        farHand: CGPoint(x: 0.19, y: 1.18)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 6,
                        nearAnkle: CGPoint(x: 0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.18, y: 1.22)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.56),
                        trunkAngleDeg: 42,
                        lumbarFlexionDeg: 24,
                        nearAnkle: CGPoint(x: 0.02, y: 0.12),
                        nearFootAngleDeg: 18,
                        nearHand: CGPoint(x: 0.26, y: 0.88)
                    )
                ],
                phaseWeights: [0.30, 0.36, 0.34],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.48...0.95,
                primaryMuscles: [.glutes, .quads],
                secondaryMuscles: [.core],
                formGuides: [.squatDepthLaser, .spineNeutralLaser],
                stageHeightMeters: 2.00,
                stageWidthMeters: 2.15,
                stageOffsetX: -0.06,
                faultLabel: "Falling onto box & lifting heels",
                goodFormLabel: "Tap box softly · heels planted · stand vertical",
                highlightJoint: { $0.hip },
                faultJoint: { $0.nearAnkle }
            )

        // 13. SUPPORTED WALL SIT (3 Keyframes, Back pressed flush at x=-0.42!)
        case .wallSitCrawl:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.34, y: 0.52),
                        trunkAngleDeg: 0,
                        nearAnkle: CGPoint(x: 0.08, y: 0.08),
                        farAnkle: CGPoint(x: 0.04, y: 0.08),
                        nearHand: CGPoint(x: -0.24, y: 0.58),
                        farHand: CGPoint(x: -0.24, y: 0.59)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.34, y: 0.50),
                        trunkAngleDeg: 0,
                        nearAnkle: CGPoint(x: 0.08, y: 0.08),
                        farAnkle: CGPoint(x: 0.04, y: 0.08),
                        nearHand: CGPoint(x: -0.22, y: 0.64),
                        farHand: CGPoint(x: -0.22, y: 0.64)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.80),
                        trunkAngleDeg: 8,
                        nearAnkle: CGPoint(x: 0.06, y: 0.08),
                        farAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearHand: CGPoint(x: -0.08, y: 0.78),
                        farHand: CGPoint(x: -0.10, y: 0.78)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.26, y: 0.62),
                        trunkAngleDeg: 18,
                        lumbarFlexionDeg: 16,
                        nearAnkle: CGPoint(x: -0.12, y: 0.08),
                        farAnkle: CGPoint(x: -0.14, y: 0.08),
                        nearHand: CGPoint(x: 0.06, y: 0.72)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.26, y: 0.60),
                        trunkAngleDeg: 22,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: -0.12, y: 0.11),
                        nearFootAngleDeg: 16,
                        nearHand: CGPoint(x: 0.06, y: 0.72)
                    )
                ],
                phaseWeights: [0.35, 0.35, 0.30],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.30...0.78,
                primaryMuscles: [.quads, .core],
                secondaryMuscles: [.glutes],
                formGuides: [.verticalShinPlumb, .squatDepthLaser],
                stageHeightMeters: 1.75,
                stageWidthMeters: 2.00,
                stageOffsetX: -0.10,
                faultLabel: "Feet tucked in · knees drifting forward",
                goodFormLabel: "Vertical shins · 90° hips · lumbar braced to wall",
                highlightJoint: { $0.nearKnee },
                faultJoint: { $0.nearKnee }
            )

        // 14. PLANK SHOULDER TAP / INCHWORM CORE FLOW (3 Keyframes)
        case .plankCoreFlow:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Rigid Plank Alignment
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.44),
                        trunkAngleDeg: 85,
                        headTiltDeg: -16,
                        nearAnkle: CGPoint(x: -0.96, y: 0.165),
                        nearFootAngleDeg: 62,
                        farAnkle: CGPoint(x: -0.98, y: 0.165),
                        farFootAngleDeg: 62,
                        nearHand: CGPoint(x: 0.34, y: 0.05),
                        farHand: CGPoint(x: 0.36, y: 0.06)
                    ),
                    // 02 Anti-rotation Shoulder Tap
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.44),
                        trunkAngleDeg: 85,
                        headTiltDeg: -16,
                        nearAnkle: CGPoint(x: -0.96, y: 0.165),
                        nearFootAngleDeg: 62,
                        farAnkle: CGPoint(x: -0.98, y: 0.165),
                        farFootAngleDeg: 62,
                        nearHand: CGPoint(x: 0.28, y: 0.48),
                        farHand: CGPoint(x: 0.36, y: 0.05)
                    ),
                    // 03 Opposite Tap / Walk-Up Crisp Switch
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.44),
                        trunkAngleDeg: 85,
                        headTiltDeg: -16,
                        nearAnkle: CGPoint(x: -0.96, y: 0.165),
                        nearFootAngleDeg: 62,
                        farAnkle: CGPoint(x: -0.98, y: 0.165),
                        farFootAngleDeg: 62,
                        nearHand: CGPoint(x: 0.34, y: 0.05),
                        farHand: CGPoint(x: 0.29, y: 0.48)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.64),
                        trunkAngleDeg: 102,
                        lumbarFlexionDeg: 22,
                        nearAnkle: CGPoint(x: -0.94, y: 0.165),
                        nearFootAngleDeg: 62,
                        nearHand: CGPoint(x: 0.34, y: 0.05),
                        farHand: CGPoint(x: 0.36, y: 0.06)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.24),
                        trunkAngleDeg: 66,
                        lumbarFlexionDeg: -24,
                        nearAnkle: CGPoint(x: -0.94, y: 0.165),
                        nearFootAngleDeg: 62,
                        nearHand: CGPoint(x: 0.34, y: 0.05),
                        farHand: CGPoint(x: 0.36, y: 0.06)
                    )
                ],
                phaseWeights: [0.34, 0.33, 0.33],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.20...0.75,
                primaryMuscles: [.core, .shoulders],
                secondaryMuscles: [.chest, .glutes],
                formGuides: [.spineNeutralLaser, .forceVector(originM: CGPoint(x: -0.18, y: 0.44), angleDegFromUp: 0, lengthM: 0.24)],
                stageHeightMeters: 1.38,
                stageWidthMeters: 2.20,
                stageOffsetX: -0.25,
                faultLabel: "Hips piking or sagging asymmetrically",
                goodFormLabel: "Straight plank ear-to-ankle · soft tap",
                highlightJoint: { $0.nearHand },
                faultJoint: { $0.waist }
            )

        // 15. SPINE-SAFE GLUTE BRIDGE (FIXED IK: kneeBend = +1 knees UP, shoulders on mat!)
        case .gluteBridgePull:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Supine Set: back resting cleanly on mat, knees bent UP (+1)!
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.12),
                        trunkAngleDeg: -89,
                        headTiltDeg: 0,
                        nearAnkle: CGPoint(x: 0.46, y: 0.08),
                        farAnkle: CGPoint(x: 0.44, y: 0.08),
                        nearHand: CGPoint(x: -0.18, y: 0.09),
                        farHand: CGPoint(x: -0.16, y: 0.09),
                        nearKneeBend: 1,
                        farKneeBend: 1,
                        nearElbowBend: -1,
                        farElbowBend: -1
                    ),
                    // 02 Full Glute Bridge Lockout: knee-hip-shoulder aligned, shoulders anchored cleanly on mat!
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.36),
                        trunkAngleDeg: -120,
                        headTiltDeg: 22,
                        nearAnkle: CGPoint(x: 0.46, y: 0.08),
                        farAnkle: CGPoint(x: 0.44, y: 0.08),
                        nearHand: CGPoint(x: -0.12, y: 0.09),
                        farHand: CGPoint(x: -0.10, y: 0.09),
                        nearKneeBend: 1,
                        farKneeBend: 1,
                        nearElbowBend: -1,
                        farElbowBend: -1
                    ),
                    // 03 Controlled Descent Midpoint
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.22),
                        trunkAngleDeg: -102,
                        headTiltDeg: 10,
                        nearAnkle: CGPoint(x: 0.46, y: 0.08),
                        farAnkle: CGPoint(x: 0.44, y: 0.08),
                        nearHand: CGPoint(x: -0.15, y: 0.09),
                        farHand: CGPoint(x: -0.13, y: 0.09),
                        nearKneeBend: 1,
                        farKneeBend: 1,
                        nearElbowBend: -1,
                        farElbowBend: -1
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.12),
                        trunkAngleDeg: -89,
                        nearAnkle: CGPoint(x: 0.46, y: 0.08),
                        farAnkle: CGPoint(x: 0.44, y: 0.08),
                        nearHand: CGPoint(x: -0.18, y: 0.09),
                        farHand: CGPoint(x: -0.16, y: 0.09),
                        nearKneeBend: 1,
                        farKneeBend: 1,
                        nearElbowBend: -1,
                        farElbowBend: -1
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.46),
                        trunkAngleDeg: -124,
                        lumbarFlexionDeg: 26,
                        nearAnkle: CGPoint(x: 0.54, y: 0.12),
                        nearFootAngleDeg: 22,
                        farAnkle: CGPoint(x: 0.52, y: 0.12),
                        farFootAngleDeg: 22,
                        nearHand: CGPoint(x: -0.12, y: 0.09),
                        farHand: CGPoint(x: -0.10, y: 0.09),
                        nearKneeBend: 1,
                        farKneeBend: 1,
                        nearElbowBend: -1,
                        farElbowBend: -1
                    )
                ],
                phaseWeights: [0.30, 0.36, 0.34],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.22...0.64,
                primaryMuscles: [.glutes, .hamstrings],
                secondaryMuscles: [.core],
                formGuides: [.spineNeutralLaser, .forceVector(originM: CGPoint(x: -0.14, y: 0.20), angleDegFromUp: 0, lengthM: 0.26)],
                stageHeightMeters: 1.38,
                stageWidthMeters: 2.20,
                stageOffsetX: -0.15,
                faultLabel: "Flaring ribs & overarching lumbar spine",
                goodFormLabel: "Tuck pelvis slightly · drive heels down",
                highlightJoint: { $0.hip },
                faultJoint: { $0.waist }
            )

        // 16. RHYTHMIC STEP MARCH / UPRIGHT CARDIO CADENCE
        case .cardioStepMarch:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: 0.24, y: 0.38),
                        nearFootAngleDeg: 8,
                        farAnkle: CGPoint(x: -0.02, y: 0.08),
                        nearHand: CGPoint(x: -0.12, y: 1.08),
                        farHand: CGPoint(x: 0.24, y: 1.24)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.91),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: 0.02, y: 0.08),
                        farAnkle: CGPoint(x: 0.04, y: 0.16),
                        farFootAngleDeg: 6,
                        nearHand: CGPoint(x: 0.06, y: 1.12),
                        farHand: CGPoint(x: 0.08, y: 1.12)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: -0.02, y: 0.08),
                        farAnkle: CGPoint(x: 0.24, y: 0.38),
                        farFootAngleDeg: 8,
                        nearHand: CGPoint(x: 0.24, y: 1.24),
                        farHand: CGPoint(x: -0.12, y: 1.08)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.91),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: 0.04, y: 0.16),
                        nearFootAngleDeg: 6,
                        farAnkle: CGPoint(x: 0.02, y: 0.08),
                        nearHand: CGPoint(x: 0.08, y: 1.12),
                        farHand: CGPoint(x: 0.06, y: 1.12)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.04, y: 0.88),
                        trunkAngleDeg: 18,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: 0.10, y: 0.12),
                        farAnkle: CGPoint(x: -0.06, y: 0.08),
                        nearHand: CGPoint(x: 0.10, y: 0.92),
                        farHand: CGPoint(x: 0.08, y: 0.92)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.04, y: 0.88),
                        trunkAngleDeg: 18,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: -0.06, y: 0.08),
                        farAnkle: CGPoint(x: 0.10, y: 0.12),
                        nearHand: CGPoint(x: 0.08, y: 0.92),
                        farHand: CGPoint(x: 0.10, y: 0.92)
                    )
                ],
                phaseWeights: [0.25, 0.25, 0.25, 0.25],
                staticPhaseFrameIndices: [0, 2, 1],
                exhaleWindow: 0.25...0.75,
                primaryMuscles: [.calves, .core],
                secondaryMuscles: [.quads, .shoulders],
                formGuides: [.spineNeutralLaser, .comPlumbLine, .forceVector(originM: CGPoint(x: -0.22, y: 0.92), angleDegFromUp: 0, lengthM: 0.34)],
                stageHeightMeters: 2.00,
                stageWidthMeters: 2.05,
                stageOffsetX: 0.02,
                faultLabel: "Slouching shoulders & cutting cadence",
                goodFormLabel: "Tall posture · steady arm swing",
                highlightJoint: { $0.nearKnee },
                faultJoint: { $0.shoulder }
            )

        // 17. REVERSE LUNGE (NEW — Knee-Friendly Dumbbell / Bodyweight Step-Back)
        case .reverseLunge:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Tall stance & step-back reach
                    DummyKinematicState(
                        hip: CGPoint(x: 0.06, y: 0.88),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: 0.14, y: 0.08),
                        farAnkle: CGPoint(x: -0.14, y: 0.12),
                        farFootAngleDeg: 22,
                        nearHand: CGPoint(x: 0.10, y: 0.78),
                        farHand: CGPoint(x: 0.06, y: 0.78)
                    ),
                    // 02 Balanced 90/90 split drop (vertical front shin!)
                    DummyKinematicState(
                        hip: CGPoint(x: 0.02, y: 0.50),
                        trunkAngleDeg: 6,
                        headTiltDeg: -2,
                        nearAnkle: CGPoint(x: 0.16, y: 0.08),
                        farAnkle: CGPoint(x: -0.44, y: 0.13),
                        farFootAngleDeg: 58,
                        nearHand: CGPoint(x: 0.08, y: 0.44),
                        farHand: CGPoint(x: 0.02, y: 0.44)
                    ),
                    // 03 Drive through front heel to stand tall
                    DummyKinematicState(
                        hip: CGPoint(x: 0.10, y: 0.90),
                        trunkAngleDeg: 2,
                        nearAnkle: CGPoint(x: 0.16, y: 0.08),
                        farAnkle: CGPoint(x: 0.10, y: 0.09),
                        nearHand: CGPoint(x: 0.12, y: 0.78),
                        farHand: CGPoint(x: 0.08, y: 0.78)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: 0.06, y: 0.88),
                        trunkAngleDeg: 8,
                        nearAnkle: CGPoint(x: 0.14, y: 0.08),
                        nearHand: CGPoint(x: 0.12, y: 0.80)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.08, y: 0.58),
                        trunkAngleDeg: 32,
                        lumbarFlexionDeg: 20,
                        nearAnkle: CGPoint(x: 0.06, y: 0.11),
                        nearFootAngleDeg: 18,
                        farAnkle: CGPoint(x: -0.28, y: 0.13),
                        farFootAngleDeg: 46,
                        nearHand: CGPoint(x: 0.28, y: 0.56),
                        farHand: CGPoint(x: 0.32, y: 0.57)
                    )
                ],
                phaseWeights: [0.28, 0.38, 0.34],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.50...0.95,
                primaryMuscles: [.glutes, .quads, .core],
                secondaryMuscles: [.hamstrings, .calves],
                formGuides: [.verticalShinPlumb, .spineNeutralLaser],
                stageHeightMeters: 1.98,
                stageWidthMeters: 2.15,
                stageOffsetX: 0.0,
                faultLabel: "Chest folding & knee drifting forward",
                goodFormLabel: "Step straight back · vertical front shin",
                highlightJoint: { $0.nearKnee },
                faultJoint: { $0.nearKnee }
            )

        // 18. DUMBBELL THRUSTER (NEW — Commercial Gym / Home Wall-Ball Replacement)
        case .dumbbellThruster:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Front-Rack Ready
                    DummyKinematicState(
                        hip: CGPoint(x: -0.02, y: 0.90),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.08, y: 1.46),
                        farHand: CGPoint(x: 0.11, y: 1.46)
                    ),
                    // 02 Full Below-Parallel Squat
                    DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.44),
                        trunkAngleDeg: 22,
                        headTiltDeg: -6,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.10, y: 1.02),
                        farHand: CGPoint(x: 0.13, y: 1.02)
                    ),
                    // 03 Hip Drive Acceleration
                    DummyKinematicState(
                        hip: CGPoint(x: -0.04, y: 0.90),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.08, y: 1.56),
                        farHand: CGPoint(x: 0.11, y: 1.56)
                    ),
                    // 04 Overhead Stacked Lockout
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.92),
                        trunkAngleDeg: 0,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.02, y: 1.96),
                        farHand: CGPoint(x: 0.05, y: 1.96)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.14, y: 0.64),
                        trunkAngleDeg: 38,
                        lumbarFlexionDeg: 20,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearHand: CGPoint(x: 0.22, y: 0.96),
                        farHand: CGPoint(x: 0.25, y: 0.96)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: 0.02, y: 0.92),
                        trunkAngleDeg: -10,
                        lumbarFlexionDeg: -22,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearHand: CGPoint(x: 0.24, y: 1.90),
                        farHand: CGPoint(x: 0.27, y: 1.90)
                    )
                ],
                phaseWeights: [0.22, 0.28, 0.20, 0.30],
                staticPhaseFrameIndices: [0, 1, 3],
                exhaleWindow: 0.45...0.95,
                primaryMuscles: [.quads, .shoulders, .glutes],
                secondaryMuscles: [.core, .armsGrip],
                formGuides: [.squatDepthLaser, .spineNeutralLaser, .forceVector(originM: CGPoint(x: 0.02, y: 1.40), angleDegFromUp: 0, lengthM: 0.38)],
                stageHeightMeters: 2.35,
                stageWidthMeters: 2.05,
                stageOffsetX: 0.0,
                faultLabel: "Shallow depth & arched overhead press",
                goodFormLabel: "Hips below parallel · punch bells stacked overhead",
                highlightJoint: { $0.nearHand },
                faultJoint: { $0.waist }
            )

        // 19. AIR SQUAT + OVERHEAD REACH (NEW — Bodyweight Wall Ball Replacement)
        case .airSquatReach:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Stance Set
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 3,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.08, y: 0.92),
                        farHand: CGPoint(x: 0.05, y: 0.92)
                    ),
                    // 02 Full Depth Squat + Counterbalance Arms Forward
                    DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.44),
                        trunkAngleDeg: 22,
                        headTiltDeg: -6,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.34, y: 0.94),
                        farHand: CGPoint(x: 0.37, y: 0.94)
                    ),
                    // 03 Full Stand + Tall Overhead Reach
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.92),
                        trunkAngleDeg: 0,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        farAnkle: CGPoint(x: -0.04, y: 0.08),
                        nearHand: CGPoint(x: 0.04, y: 1.94),
                        farHand: CGPoint(x: 0.07, y: 1.94)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: 0.00, y: 0.90),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: 0.00, y: 0.08),
                        nearHand: CGPoint(x: 0.12, y: 0.96)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.62),
                        trunkAngleDeg: 40,
                        lumbarFlexionDeg: 22,
                        nearAnkle: CGPoint(x: 0.00, y: 0.12),
                        nearFootAngleDeg: 20,
                        nearHand: CGPoint(x: 0.28, y: 0.86)
                    )
                ],
                phaseWeights: [0.28, 0.36, 0.36],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.48...0.95,
                primaryMuscles: [.quads, .glutes],
                secondaryMuscles: [.shoulders, .core],
                formGuides: [.squatDepthLaser, .spineNeutralLaser],
                stageHeightMeters: 2.30,
                stageWidthMeters: 2.05,
                stageOffsetX: 0.02,
                faultLabel: "Lifting heels & cutting squat depth short",
                goodFormLabel: "Heels flat · hips below knee · tall reach",
                highlightJoint: { $0.hip },
                faultJoint: { $0.nearAnkle }
            )

        // 20. INCLINE STEP-BACK BURPEE (NEW — Shoulder-Safe Elevated Bench Burpee)
        case .inclineBurpeeStep:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Hands Planted on Bench Top (y=0.50m)
                    DummyKinematicState(
                        hip: CGPoint(x: -0.22, y: 0.78),
                        trunkAngleDeg: 38,
                        headTiltDeg: -10,
                        nearAnkle: CGPoint(x: -0.26, y: 0.08),
                        farAnkle: CGPoint(x: -0.30, y: 0.08),
                        nearHand: CGPoint(x: 0.22, y: 0.50),
                        farHand: CGPoint(x: 0.25, y: 0.51)
                    ),
                    // 02 Crisp Incline Plank
                    DummyKinematicState(
                        hip: CGPoint(x: -0.30, y: 0.68),
                        trunkAngleDeg: 58,
                        headTiltDeg: -12,
                        nearAnkle: CGPoint(x: -0.84, y: 0.14),
                        nearFootAngleDeg: 40,
                        farAnkle: CGPoint(x: -0.86, y: 0.14),
                        farFootAngleDeg: 40,
                        nearHand: CGPoint(x: 0.22, y: 0.50),
                        farHand: CGPoint(x: 0.25, y: 0.51)
                    ),
                    // 03 Flat-Foot Step-In
                    DummyKinematicState(
                        hip: CGPoint(x: -0.26, y: 0.74),
                        trunkAngleDeg: 36,
                        nearAnkle: CGPoint(x: -0.18, y: 0.08),
                        farAnkle: CGPoint(x: -0.44, y: 0.08),
                        nearHand: CGPoint(x: 0.20, y: 0.52),
                        farHand: CGPoint(x: 0.23, y: 0.52)
                    ),
                    // 04 Upright Brisk Stand
                    DummyKinematicState(
                        hip: CGPoint(x: -0.20, y: 0.90),
                        trunkAngleDeg: 4,
                        nearAnkle: CGPoint(x: -0.18, y: 0.08),
                        farAnkle: CGPoint(x: -0.22, y: 0.08),
                        nearHand: CGPoint(x: -0.04, y: 1.04),
                        farHand: CGPoint(x: -0.08, y: 1.04)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.26, y: 0.44),
                        trunkAngleDeg: 44,
                        lumbarFlexionDeg: -22,
                        nearAnkle: CGPoint(x: -0.82, y: 0.14),
                        nearFootAngleDeg: 40,
                        nearHand: CGPoint(x: 0.22, y: 0.50),
                        farHand: CGPoint(x: 0.25, y: 0.51)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.24, y: 0.72),
                        trunkAngleDeg: 42,
                        lumbarFlexionDeg: 18,
                        nearAnkle: CGPoint(x: -0.24, y: 0.11),
                        nearHand: CGPoint(x: 0.22, y: 0.50)
                    )
                ],
                phaseWeights: [0.24, 0.28, 0.24, 0.24],
                staticPhaseFrameIndices: [0, 1, 3],
                exhaleWindow: 0.45...0.92,
                primaryMuscles: [.core, .glutes, .quads],
                secondaryMuscles: [.chest, .calves],
                formGuides: [.spineNeutralLaser],
                stageHeightMeters: 2.00,
                stageWidthMeters: 2.30,
                stageOffsetX: -0.15,
                faultLabel: "Dropping hips & pinching lower back",
                goodFormLabel: "Elevated plank · braced ribs · step flat",
                highlightJoint: { $0.waist },
                faultJoint: { $0.hip }
            )

        // 21. UPRIGHT BIKE DRIVE (NEW — Knee/Back/Shoulder-Safe Erg & Sled Swap)
        case .uprightBikeDrive:
            // Crank center at (0.14, 0.36), crank radius = 0.17m
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Right Top Stroke, Left Bottom Stroke
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.90),
                        trunkAngleDeg: 14,
                        headTiltDeg: -6,
                        nearAnkle: CGPoint(x: 0.14, y: 0.53),
                        nearFootAngleDeg: 4,
                        farAnkle: CGPoint(x: 0.14, y: 0.19),
                        farFootAngleDeg: 14,
                        nearHand: CGPoint(x: 0.34, y: 1.16),
                        farHand: CGPoint(x: 0.36, y: 1.16)
                    ),
                    // 02 Right Front Power Stroke, Left Back Pull
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.90),
                        trunkAngleDeg: 14,
                        headTiltDeg: -6,
                        nearAnkle: CGPoint(x: 0.31, y: 0.36),
                        nearFootAngleDeg: 8,
                        farAnkle: CGPoint(x: -0.03, y: 0.36),
                        farFootAngleDeg: 10,
                        nearHand: CGPoint(x: 0.34, y: 1.16),
                        farHand: CGPoint(x: 0.36, y: 1.16)
                    ),
                    // 03 Right Bottom Sweep, Left Top
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.90),
                        trunkAngleDeg: 14,
                        headTiltDeg: -6,
                        nearAnkle: CGPoint(x: 0.14, y: 0.19),
                        nearFootAngleDeg: 14,
                        farAnkle: CGPoint(x: 0.14, y: 0.53),
                        farFootAngleDeg: 4,
                        nearHand: CGPoint(x: 0.34, y: 1.16),
                        farHand: CGPoint(x: 0.36, y: 1.16)
                    ),
                    // 04 Right Back Recovery, Left Front Power Stroke
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.90),
                        trunkAngleDeg: 14,
                        headTiltDeg: -6,
                        nearAnkle: CGPoint(x: -0.03, y: 0.36),
                        nearFootAngleDeg: 10,
                        farAnkle: CGPoint(x: 0.31, y: 0.36),
                        farFootAngleDeg: 8,
                        nearHand: CGPoint(x: 0.34, y: 1.16),
                        farHand: CGPoint(x: 0.36, y: 1.16)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.88),
                        trunkAngleDeg: 32,
                        lumbarFlexionDeg: 26,
                        headTiltDeg: -16,
                        nearAnkle: CGPoint(x: 0.24, y: 0.24),
                        nearFootAngleDeg: 34,
                        farAnkle: CGPoint(x: 0.04, y: 0.48),
                        nearHand: CGPoint(x: 0.34, y: 1.06),
                        farHand: CGPoint(x: 0.36, y: 1.06)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.88),
                        trunkAngleDeg: 34,
                        lumbarFlexionDeg: 28,
                        headTiltDeg: -18,
                        nearAnkle: CGPoint(x: 0.04, y: 0.48),
                        nearFootAngleDeg: 28,
                        farAnkle: CGPoint(x: 0.24, y: 0.24),
                        nearHand: CGPoint(x: 0.34, y: 1.06),
                        farHand: CGPoint(x: 0.36, y: 1.06)
                    )
                ],
                phaseWeights: [0.25, 0.25, 0.25, 0.25],
                staticPhaseFrameIndices: [0, 1, 2],
                exhaleWindow: 0.20...0.65,
                primaryMuscles: [.quads, .glutes],
                secondaryMuscles: [.calves, .core],
                formGuides: [.spineNeutralLaser],
                stageHeightMeters: 1.95,
                stageWidthMeters: 2.15,
                stageOffsetX: 0.05,
                faultLabel: "Hunching C-spine & pointing toes down",
                goodFormLabel: "Upright back · light hands · smooth 360° circles",
                highlightJoint: { $0.nearKnee },
                faultJoint: { $0.midSpine }
            )

        // 22. QUADRUPED BEAR CRAWL (NEW — Bodyweight Sled Push Crawl Replacement)
        case .bearCrawl:
            return ExerciseChoreography(
                pattern: pattern,
                keyframes: [
                    // 01 Right hand forward + Left knee forward
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.48),
                        trunkAngleDeg: 86,
                        headTiltDeg: -18,
                        nearAnkle: CGPoint(x: -0.78, y: 0.165),
                        nearFootAngleDeg: 62,
                        farAnkle: CGPoint(x: -0.60, y: 0.165),
                        farFootAngleDeg: 58,
                        nearHand: CGPoint(x: 0.42, y: 0.05),
                        farHand: CGPoint(x: 0.24, y: 0.05)
                    ),
                    // 02 Mid switch
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.49),
                        trunkAngleDeg: 86,
                        headTiltDeg: -18,
                        nearAnkle: CGPoint(x: -0.68, y: 0.19),
                        nearFootAngleDeg: 56,
                        farAnkle: CGPoint(x: -0.70, y: 0.165),
                        farFootAngleDeg: 60,
                        nearHand: CGPoint(x: 0.30, y: 0.05),
                        farHand: CGPoint(x: 0.34, y: 0.10)
                    ),
                    // 03 Left hand forward + Right knee forward
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.48),
                        trunkAngleDeg: 86,
                        headTiltDeg: -18,
                        nearAnkle: CGPoint(x: -0.60, y: 0.165),
                        nearFootAngleDeg: 58,
                        farAnkle: CGPoint(x: -0.78, y: 0.165),
                        farFootAngleDeg: 62,
                        nearHand: CGPoint(x: 0.24, y: 0.05),
                        farHand: CGPoint(x: 0.42, y: 0.05)
                    ),
                    // 04 Opposite transition
                    DummyKinematicState(
                        hip: CGPoint(x: -0.18, y: 0.49),
                        trunkAngleDeg: 86,
                        headTiltDeg: -18,
                        nearAnkle: CGPoint(x: -0.70, y: 0.165),
                        nearFootAngleDeg: 60,
                        farAnkle: CGPoint(x: -0.68, y: 0.19),
                        farFootAngleDeg: 56,
                        nearHand: CGPoint(x: 0.34, y: 0.10),
                        farHand: CGPoint(x: 0.30, y: 0.05)
                    )
                ],
                mistakeKeyframes: [
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.72),
                        trunkAngleDeg: 108,
                        lumbarFlexionDeg: 22,
                        nearAnkle: CGPoint(x: -0.74, y: 0.08),
                        farAnkle: CGPoint(x: -0.62, y: 0.08),
                        nearHand: CGPoint(x: 0.36, y: 0.05),
                        farHand: CGPoint(x: 0.28, y: 0.05)
                    ),
                    DummyKinematicState(
                        hip: CGPoint(x: -0.16, y: 0.74),
                        trunkAngleDeg: 112,
                        lumbarFlexionDeg: 24,
                        nearAnkle: CGPoint(x: -0.62, y: 0.08),
                        farAnkle: CGPoint(x: -0.74, y: 0.08),
                        nearHand: CGPoint(x: 0.28, y: 0.05),
                        farHand: CGPoint(x: 0.36, y: 0.05)
                    )
                ],
                phaseWeights: [0.25, 0.25, 0.25, 0.25],
                staticPhaseFrameIndices: [0, 2, 1],
                exhaleWindow: 0.25...0.75,
                primaryMuscles: [.quads, .shoulders, .core],
                secondaryMuscles: [.armsGrip, .calves],
                formGuides: [.spineNeutralLaser],
                stageHeightMeters: 1.38,
                stageWidthMeters: 2.25,
                stageOffsetX: -0.15,
                faultLabel: "Hips piked high & knees locked straight",
                goodFormLabel: "Shins hover 5cm · flat tabletop back · steady pace",
                highlightJoint: { $0.nearKnee },
                faultJoint: { $0.hip }
            )
        }
    }

    // MARK: - Background Equipment Props (Drawn Behind Dummy)

    static func drawBackgroundProps(
        ctx: inout GraphicsContext,
        pattern: MovementVisualArchetype,
        propStyle: VariationPropStyle,
        pose: DummyPose,
        renderer: SideProfileDummyRenderer,
        accent: Color,
        cycleProgress: Double = 0.0,
        compact: Bool
    ) {
        let chalk = SplitlineTheme.chalk
        let slate = SplitlineTheme.slate
        let strokeW: CGFloat = compact ? 1.1 : 1.8

        // Scrolling turf track chevrons on locomotion drills
        if !compact, [.sledDrive, .farmersWalk, .walkingLunge, .cardioStepMarch, .bearCrawl].contains(pattern) {
            let phaseShift = CGFloat(cycleProgress * 0.45)
            for idx in -3...3 {
                let tickX = CGFloat(idx) * 0.45 - phaseShift
                let ptTop = renderer.point(CGPoint(x: tickX, y: 0.0))
                let ptBot = CGPoint(x: ptTop.x - 4, y: ptTop.y + 4)
                var tick = Path()
                tick.move(to: ptTop)
                tick.addLine(to: ptBot)
                ctx.stroke(tick, with: .color(accent.opacity(0.32)), lineWidth: 1.0)
            }
        }

        // Plyo Box whenever box squat or step-up uses it
        if propStyle == .plyoBox || pattern == .splitSquatStepUp {
            let boxTopY: CGFloat = pattern == .boxGobletSquat ? 0.42 : 0.26
            let boxOriginX: CGFloat = pattern == .boxGobletSquat ? -0.46 : 0.06
            let boxOrigin = renderer.point(CGPoint(x: boxOriginX, y: boxTopY))
            let boxRect = CGRect(
                x: boxOrigin.x,
                y: boxOrigin.y,
                width: renderer.px(0.38),
                height: renderer.px(boxTopY)
            )
            ctx.fill(Path(roundedRect: boxRect, cornerRadius: 3), with: .color(SplitlineTheme.surfaceElevated))
            ctx.stroke(Path(roundedRect: boxRect, cornerRadius: 3), with: .color(slate.opacity(0.65)), lineWidth: strokeW)
        }

        switch propStyle {
        case .skiErgTower:
            let towerBase = renderer.point(CGPoint(x: 0.62, y: 0.0))
            let towerTop = renderer.point(CGPoint(x: 0.62, y: 2.02))
            let handPt = renderer.point(pose.nearHand)

            let basePlate = CGRect(x: towerBase.x - renderer.px(0.18), y: towerBase.y - 4, width: renderer.px(0.30), height: 4)
            ctx.fill(Path(roundedRect: basePlate, cornerRadius: 2), with: .color(slate.opacity(0.65)))

            var mast = Path()
            mast.move(to: towerBase)
            mast.addLine(to: towerTop)
            ctx.stroke(mast, with: .color(slate.opacity(0.68)), lineWidth: compact ? 1.8 : 3.4)

            let r = renderer.px(0.115)
            ctx.stroke(
                Path(ellipseIn: CGRect(x: towerTop.x - r, y: towerTop.y - r, width: r * 2, height: r * 2)),
                with: .color(slate.opacity(0.65)),
                lineWidth: compact ? 1.0 : 1.7
            )
            if !compact {
                let spin = cycleProgress * .pi * 6.0
                for vane in 0..<3 {
                    let a = spin + Double(vane) * (.pi * 2.0 / 3.0)
                    var spoke = Path()
                    spoke.move(to: towerTop)
                    spoke.addLine(to: CGPoint(x: towerTop.x + CGFloat(cos(a)) * r * 0.85, y: towerTop.y + CGFloat(sin(a)) * r * 0.85))
                    ctx.stroke(spoke, with: .color(accent.opacity(0.55)), lineWidth: 1.1)
                }
            }

            var cord = Path()
            cord.move(to: CGPoint(x: towerTop.x - r * 0.4, y: towerTop.y))
            cord.addLine(to: handPt)
            ctx.stroke(cord, with: .color(accent.opacity(0.88)), lineWidth: compact ? 0.9 : 1.6)

        case .cablePulldown:
            let colBase = renderer.point(CGPoint(x: 0.72, y: 0.0))
            let colTop = renderer.point(CGPoint(x: 0.72, y: 2.04))
            var tower = Path()
            tower.move(to: colBase)
            tower.addLine(to: colTop)
            ctx.stroke(tower, with: .color(slate.opacity(0.65)), lineWidth: compact ? 1.8 : 3.4)

            // Weight stack plates
            let stackRect = CGRect(
                x: colBase.x - renderer.px(0.08),
                y: renderer.point(CGPoint(x: 0.72, y: 0.88)).y,
                width: renderer.px(0.16),
                height: renderer.px(0.76)
            )
            ctx.fill(Path(roundedRect: stackRect, cornerRadius: 2.5), with: .color(SplitlineTheme.surfaceElevated))
            ctx.stroke(Path(roundedRect: stackRect, cornerRadius: 2.5), with: .color(slate.opacity(0.55)), lineWidth: 1)

            let pulleyM = pattern == .sledRopePull ? CGPoint(x: 0.66, y: 1.02) : CGPoint(x: 0.64, y: 1.98)
            let pulleyPt = renderer.point(pulleyM)
            let pR = renderer.px(0.055)
            ctx.stroke(Path(ellipseIn: CGRect(x: pulleyPt.x - pR, y: pulleyPt.y - pR, width: pR * 2, height: pR * 2)), with: .color(accent), lineWidth: 1.4)

            var cable = Path()
            cable.move(to: pulleyPt)
            cable.addLine(to: renderer.point(pose.nearHand))
            ctx.stroke(cable, with: .color(accent.opacity(0.9)), lineWidth: compact ? 0.9 : 1.5)

        case .resistanceBand:
            let anchorPt = renderer.point(CGPoint(x: 0.72, y: 2.00))
            let anchorRect = CGRect(x: anchorPt.x - 4, y: anchorPt.y - 4, width: 8, height: 8)
            ctx.fill(Path(roundedRect: anchorRect, cornerRadius: 2), with: .color(slate.opacity(0.8)))

            var band = Path()
            band.move(to: anchorPt)
            band.addLine(to: renderer.point(pose.nearHand))
            ctx.stroke(band, with: .color(accent), style: StrokeStyle(lineWidth: compact ? 1.3 : 2.3, dash: [4, 2]))

        case .prowlerSled:
            let sledLeft = renderer.point(CGPoint(x: 0.50, y: 0.02))
            let sledRight = renderer.point(CGPoint(x: 1.06, y: 0.02))
            let handPt = renderer.point(pose.nearHand)

            var ski = Path()
            ski.move(to: sledLeft)
            ski.addLine(to: sledRight)
            ctx.stroke(ski, with: .color(slate), style: StrokeStyle(lineWidth: compact ? 2 : 4.2, lineCap: .round))

            for stackIdx in 0..<2 {
                let pY = 0.22 + CGFloat(stackIdx) * 0.11
                let pt = renderer.point(CGPoint(x: 0.72, y: pY))
                let plateRect = CGRect(x: pt.x, y: pt.y, width: renderer.px(0.26), height: renderer.px(0.095))
                ctx.fill(Path(roundedRect: plateRect, cornerRadius: 2.5), with: .color(accent.opacity(stackIdx == 0 ? 0.40 : 0.28)))
                ctx.stroke(Path(roundedRect: plateRect, cornerRadius: 2.5), with: .color(accent.opacity(0.82)), lineWidth: 1)
            }

            // Straight inclined upright pole + grip crossbar cleanly into hand
            let poleBottom = renderer.point(CGPoint(x: 0.58, y: 0.02))
            let poleTop = renderer.point(CGPoint(x: 0.58, y: 1.24))
            var pole = Path()
            pole.move(to: poleBottom)
            pole.addLine(to: poleTop)
            pole.move(to: CGPoint(x: poleBottom.x, y: handPt.y))
            pole.addLine(to: handPt)
            ctx.stroke(pole, with: .color(chalk.opacity(0.88)), lineWidth: strokeW)

        case .deadmillTreadmill:
            let deckBack = renderer.point(CGPoint(x: -0.68, y: 0.06))
            let deckFront = renderer.point(CGPoint(x: 0.64, y: 0.18))
            var deck = Path()
            deck.move(to: deckBack)
            deck.addLine(to: deckFront)
            ctx.stroke(deck, with: .color(slate.opacity(0.85)), style: StrokeStyle(lineWidth: compact ? 2.5 : 5.5, lineCap: .round))

            // Console upright + handrail
            let consoleBase = renderer.point(CGPoint(x: 0.58, y: 0.18))
            let consoleTop = renderer.point(CGPoint(x: 0.56, y: 1.26))
            var frame = Path()
            frame.move(to: consoleBase)
            frame.addLine(to: consoleTop)
            frame.addLine(to: renderer.point(CGPoint(x: 0.46, y: 1.32)))
            frame.move(to: renderer.point(CGPoint(x: 0.57, y: 0.96)))
            frame.addLine(to: renderer.point(pose.nearHand))
            ctx.stroke(frame, with: .color(chalk.opacity(0.82)), lineWidth: strokeW)

            if !compact {
                let badgePt = renderer.point(CGPoint(x: 0.52, y: 1.40))
                ctx.draw(Text("OFF").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundColor(SplitlineTheme.ember), at: badgePt)
            }

        case .ergRower:
            let railBack = renderer.point(CGPoint(x: -0.78, y: 0.26))
            let railFront = renderer.point(CGPoint(x: 0.85, y: 0.26))
            let seatPt = renderer.point(CGPoint(x: pose.hip.x, y: 0.30))
            let flywheel = renderer.point(CGPoint(x: 0.90, y: 0.58))
            let handlePt = renderer.point(pose.nearHand)

            var monorail = Path()
            monorail.move(to: railBack)
            monorail.addLine(to: railFront)
            ctx.stroke(monorail, with: .color(slate.opacity(0.65)), lineWidth: compact ? 1.5 : 3.2)

            var stretcher = Path()
            stretcher.move(to: renderer.point(CGPoint(x: 0.44, y: 0.18)))
            stretcher.addLine(to: renderer.point(CGPoint(x: 0.64, y: 0.36)))
            ctx.stroke(stretcher, with: .color(chalk.opacity(0.45)), lineWidth: compact ? 1.2 : 2.2)

            let seatRect = CGRect(
                x: seatPt.x - renderer.px(0.11),
                y: seatPt.y - renderer.px(0.03),
                width: renderer.px(0.22),
                height: renderer.px(0.05)
            )
            ctx.fill(Path(roundedRect: seatRect, cornerRadius: 2), with: .color(chalk.opacity(0.68)))

            let fwR = renderer.px(0.185)
            ctx.stroke(
                Path(ellipseIn: CGRect(x: flywheel.x - fwR, y: flywheel.y - fwR, width: fwR * 2, height: fwR * 2)),
                with: .color(slate.opacity(0.60)),
                lineWidth: strokeW
            )
            if !compact {
                let spin = cycleProgress * .pi * 8.0
                for vane in 0..<4 {
                    let a = spin + Double(vane) * (.pi * 0.5)
                    var blade = Path()
                    blade.move(to: flywheel)
                    blade.addLine(to: CGPoint(x: flywheel.x + CGFloat(cos(a)) * fwR * 0.85, y: flywheel.y + CGFloat(sin(a)) * fwR * 0.85))
                    ctx.stroke(blade, with: .color(accent.opacity(0.45)), lineWidth: 1.0)
                }
            }

            var chain = Path()
            chain.move(to: CGPoint(x: flywheel.x - fwR * 0.5, y: flywheel.y))
            chain.addLine(to: handlePt)
            ctx.stroke(chain, with: .color(accent.opacity(0.92)), lineWidth: compact ? 0.9 : 1.7)

        case .inclineBench:
            if pattern == .inclineBurpeeStep {
                let topPt = renderer.point(CGPoint(x: 0.14, y: 0.48))
                let benchRect = CGRect(x: topPt.x, y: topPt.y, width: renderer.px(0.46), height: renderer.px(0.48))
                ctx.fill(Path(roundedRect: benchRect, cornerRadius: 4), with: .color(SplitlineTheme.surfaceElevated))
                ctx.stroke(Path(roundedRect: benchRect, cornerRadius: 4), with: .color(slate.opacity(0.68)), lineWidth: strokeW)
            } else {
                // 45-degree chest-supported incline bench
                let pBottom = renderer.point(CGPoint(x: -0.20, y: 0.34))
                let pTop = renderer.point(CGPoint(x: 0.24, y: 1.06))
                var pad = Path()
                pad.move(to: pBottom)
                pad.addLine(to: pTop)
                ctx.stroke(pad, with: .color(slate.opacity(0.75)), style: StrokeStyle(lineWidth: compact ? 3 : 6, lineCap: .round))
                var leg = Path()
                leg.move(to: pBottom)
                leg.addLine(to: renderer.point(CGPoint(x: -0.20, y: 0.0)))
                leg.move(to: renderer.point(CGPoint(x: 0.08, y: 0.80)))
                leg.addLine(to: renderer.point(CGPoint(x: 0.16, y: 0.0)))
                ctx.stroke(leg, with: .color(slate.opacity(0.55)), lineWidth: strokeW)
            }

        case .stationaryBike:
            let crankPt = renderer.point(CGPoint(x: 0.14, y: 0.36))
            let seatPostTop = renderer.point(CGPoint(x: -0.16, y: 0.86))
            let stemTop = renderer.point(CGPoint(x: 0.34, y: 1.14))
            var frame = Path()
            frame.move(to: renderer.point(CGPoint(x: -0.44, y: 0.02)))
            frame.addLine(to: renderer.point(CGPoint(x: 0.56, y: 0.02)))
            frame.move(to: crankPt)
            frame.addLine(to: seatPostTop)
            frame.move(to: crankPt)
            frame.addLine(to: stemTop)
            frame.addLine(to: renderer.point(CGPoint(x: 0.26, y: 1.16)))
            ctx.stroke(frame, with: .color(slate.opacity(0.65)), lineWidth: strokeW)

            let fwPt = renderer.point(CGPoint(x: 0.44, y: 0.44))
            let fwR = renderer.px(0.20)
            ctx.stroke(Path(ellipseIn: CGRect(x: fwPt.x - fwR, y: fwPt.y - fwR, width: fwR * 2, height: fwR * 2)), with: .color(accent.opacity(0.55)), lineWidth: strokeW)

        case .wallSurface:
            let wallX: CGFloat = -0.43
            var wall = Path()
            wall.move(to: renderer.point(CGPoint(x: wallX, y: 0.0)))
            wall.addLine(to: renderer.point(CGPoint(x: wallX, y: 1.65)))
            ctx.stroke(wall, with: .color(slate.opacity(0.65)), lineWidth: compact ? 1.6 : 3.2)

        case .wallBallRig:
            let wallBottom = renderer.point(CGPoint(x: 0.62, y: 0.0))
            let wallTop = renderer.point(CGPoint(x: 0.62, y: 2.48))
            var wall = Path()
            wall.move(to: wallBottom)
            wall.addLine(to: wallTop)
            ctx.stroke(wall, with: .color(slate.opacity(0.58)), lineWidth: compact ? 1.5 : 3.0)

            let targetPt = renderer.point(CGPoint(x: 0.60, y: 2.28))
            let targetR = renderer.px(0.14)
            let targetRect = CGRect(x: targetPt.x - targetR, y: targetPt.y - targetR, width: targetR * 2, height: targetR * 2)
            ctx.stroke(Path(ellipseIn: targetRect), with: .color(accent.opacity(0.80)), lineWidth: compact ? 1.0 : 1.9)

        case .floorMat:
            let matOrigin = renderer.point(CGPoint(x: -1.05, y: 0.035))
            let matRect = CGRect(x: matOrigin.x, y: matOrigin.y, width: renderer.px(1.75), height: renderer.px(0.035))
            ctx.fill(Path(roundedRect: matRect, cornerRadius: 2), with: .color(slate.opacity(0.45)))

        case .sledRope, .kettlebells, .dumbbells, .sandbag, .plyoBox, .bodyweightNone:
            break
        }
    }

    // MARK: - Foreground Equipment Props (Drawn In Front of Dummy Hands & Shoulders)

    static func drawForegroundProps(
        ctx: inout GraphicsContext,
        pattern: MovementVisualArchetype,
        propStyle: VariationPropStyle,
        pose: DummyPose,
        renderer: SideProfileDummyRenderer,
        accent: Color,
        cycleProgress: Double = 0.0,
        compact: Bool
    ) {
        let chalk = SplitlineTheme.chalk
        let strokeW: CGFloat = compact ? 1.0 : 1.7

        switch propStyle {
        case .sledRope:
            let nearPt = renderer.point(pose.nearHand)
            let farPt = renderer.point(pose.farHand)
            let leadPt = pose.nearHand.x >= pose.farHand.x ? nearPt : farPt
            let trailPt = pose.nearHand.x >= pose.farHand.x ? farPt : nearPt
            let anchor = renderer.point(CGPoint(x: 1.08, y: 0.16))

            var rope = Path()
            rope.move(to: renderer.point(CGPoint(x: pose.hip.x - 0.18, y: 0.05)))
            rope.addQuadCurve(to: trailPt, control: CGPoint(x: trailPt.x - renderer.px(0.10), y: renderer.point(CGPoint(x: 0, y: 0.30)).y))
            rope.addLine(to: leadPt)
            rope.addLine(to: anchor)
            ctx.stroke(rope, with: .color(accent.opacity(0.92)), lineWidth: compact ? 1.2 : 2.3)

        case .kettlebells:
            for (ptM, op) in [(pose.farHand, 0.55), (pose.nearHand, 1.0)] {
                let h = renderer.point(ptM)
                let handleRect = CGRect(x: h.x - renderer.px(0.055), y: h.y - 2, width: renderer.px(0.11), height: renderer.px(0.05))
                ctx.stroke(Path(roundedRect: handleRect, cornerRadius: 3), with: .color(chalk.opacity(0.8 * op)), lineWidth: strokeW)
                let rect = CGRect(x: h.x - renderer.px(0.08), y: h.y + renderer.px(0.04), width: renderer.px(0.16), height: renderer.px(0.13))
                ctx.fill(Path(roundedRect: rect, cornerRadius: 5), with: .color(accent.opacity(0.48 * op)))
                ctx.stroke(Path(roundedRect: rect, cornerRadius: 5), with: .color(accent.opacity(0.92 * op)), lineWidth: strokeW)
            }

        case .dumbbells:
            for (ptM, op) in [(pose.farHand, 0.55), (pose.nearHand, 1.0)] {
                let h = renderer.point(ptM)
                let bellR = renderer.px(0.048)
                let span = renderer.px(0.085)
                let bar = CGRect(x: h.x - span, y: h.y - renderer.px(0.014), width: span * 2, height: renderer.px(0.028))
                ctx.fill(Path(roundedRect: bar, cornerRadius: 1.5), with: .color(chalk.opacity(0.8 * op)))
                for dx in [-span + bellR * 0.4, span - bellR * 0.4] {
                    let head = CGRect(x: h.x + dx - bellR, y: h.y - bellR, width: bellR * 2, height: bellR * 2)
                    ctx.fill(Path(roundedRect: head, cornerRadius: 2.5), with: .color(accent.opacity(0.55 * op)))
                    ctx.stroke(Path(roundedRect: head, cornerRadius: 2.5), with: .color(accent.opacity(0.95 * op)), lineWidth: strokeW * 0.9)
                }
            }

        case .sandbag:
            let shPt = renderer.point(pose.shoulder)
            let bagRect = CGRect(
                x: shPt.x - renderer.px(0.14),
                y: shPt.y - renderer.px(0.095),
                width: renderer.px(0.26),
                height: renderer.px(0.115)
            )
            ctx.fill(Path(roundedRect: bagRect, cornerRadius: 7), with: .color(accent.opacity(0.55)))
            ctx.stroke(Path(roundedRect: bagRect, cornerRadius: 7), with: .color(accent.opacity(0.95)), lineWidth: strokeW)

        case .wallBallRig:
            let handPt = renderer.point(pose.nearHand)
            let liftRatio = max(0, min(1, (pose.nearHand.y - 1.56) / 0.38))
            let ballM = DummyKinematicState.lerpPoint(
                CGPoint(x: pose.nearHand.x + 0.09, y: pose.nearHand.y + 0.06),
                CGPoint(x: 0.56, y: 2.28),
                t: liftRatio
            )
            let ballScreen = liftRatio > 0.15 ? renderer.point(ballM) : CGPoint(x: handPt.x + renderer.px(0.08), y: handPt.y - renderer.px(0.04))
            let ballR = renderer.px(0.13)
            let ballRect = CGRect(x: ballScreen.x - ballR, y: ballScreen.y - ballR, width: ballR * 2, height: ballR * 2)
            ctx.fill(Path(ellipseIn: ballRect), with: .color(accent.opacity(0.52)))
            ctx.stroke(Path(ellipseIn: ballRect), with: .color(accent), lineWidth: strokeW)

            if liftRatio > 0.85 && !compact {
                let targetPt = renderer.point(CGPoint(x: 0.60, y: 2.28))
                let targetR = renderer.px(0.14)
                let pulseR = targetR * 1.45
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: targetPt.x - pulseR, y: targetPt.y - pulseR, width: pulseR * 2, height: pulseR * 2)),
                    with: .color(accent.opacity(0.45)),
                    lineWidth: 1.2
                )
            }

        case .stationaryBike:
            let crankPt = renderer.point(CGPoint(x: 0.14, y: 0.36))
            let pedalPt = renderer.point(pose.nearAnkle)
            var crank = Path()
            crank.move(to: crankPt)
            crank.addLine(to: pedalPt)
            ctx.stroke(crank, with: .color(accent), lineWidth: compact ? 1.4 : 2.5)

        default:
            break
        }
    }

    static func drawProps(
        ctx: inout GraphicsContext,
        pattern: MovementVisualArchetype,
        propStyle: VariationPropStyle? = nil,
        pose: DummyPose,
        renderer: SideProfileDummyRenderer,
        accent: Color,
        cycleProgress: Double = 0.0,
        compact: Bool
    ) {
        let resolvedProp = propStyle ?? EquipmentSwapEngine.defaultPropStyle(for: pattern, equipment: .officialHyrox)
        drawBackgroundProps(
            ctx: &ctx,
            pattern: pattern,
            propStyle: resolvedProp,
            pose: pose,
            renderer: renderer,
            accent: accent,
            cycleProgress: cycleProgress,
            compact: compact
        )
        drawForegroundProps(
            ctx: &ctx,
            pattern: pattern,
            propStyle: resolvedProp,
            pose: pose,
            renderer: renderer,
            accent: accent,
            cycleProgress: cycleProgress,
            compact: compact
        )
    }
}
