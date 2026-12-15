import SplitlineCore
import SwiftUI

// MARK: - 60fps Biomechanics Choreography & Props Library

struct ExerciseChoreography: Sendable {
    let cycleDuration: Double
    let keyframes: [DummyPose]
    let mistakeKeyframes: [DummyPose]
    let primaryMuscles: Set<DummyMuscleZone>
    let secondaryMuscles: Set<DummyMuscleZone>
    let goodCallout: String
    let mistakeCallout: String
    let highlightJoint: @Sendable (DummyPose) -> CGPoint
    let faultJoint: @Sendable (DummyPose) -> CGPoint

    /// Continuous smooth interpolated pose for cyclic playback (`progress` in 0...1).
    func pose(at progress: Double, showingMistake: Bool) -> DummyPose {
        let frames = showingMistake ? mistakeKeyframes : keyframes
        guard frames.count >= 2 else { return frames.first ?? DummyPose.make(ankleX: 0.5, kneeX: 0.5, kneeY: 0.25, hipX: 0.5, hipY: 0.48, shoulderX: 0.5, shoulderY: 0.72, headX: 0.5, headY: 0.84, elbowX: 0.5, elbowY: 0.56, handX: 0.5, handY: 0.42) }

        let wrapped = progress.truncatingRemainder(dividingBy: 1.0)
        let positive = wrapped < 0 ? wrapped + 1.0 : wrapped

        if showingMistake {
            // Smooth ping-pong between good-setup and fault expression
            let pingPong = positive < 0.5 ? positive * 2.0 : (1.0 - positive) * 2.0
            return DummyPose.interpolated(from: frames[0], to: frames[1], t: pingPong)
        } else {
            let scaled = positive * Double(frames.count)
            let idxA = Int(floor(scaled)) % frames.count
            let idxB = (idxA + 1) % frames.count
            let localT = scaled - floor(scaled)
            return DummyPose.interpolated(from: frames[idxA], to: frames[idxB], t: localT)
        }
    }

    /// Exact static keyframe pose for step scrubbing (`phaseIndex` 0, 1, 2).
    func staticPose(phaseIndex: Int, showingMistake: Bool) -> DummyPose {
        let frames = showingMistake ? mistakeKeyframes : keyframes
        if showingMistake {
            return frames.last ?? frames[0]
        }
        let clamped = max(0, min(frames.count - 1, phaseIndex))
        return frames[clamped]
    }
}

enum ExerciseMotionLibrary {
    static func choreography(for pattern: MovementVisualArchetype) -> ExerciseChoreography {
        switch pattern {
        case .skiPull:
            return ExerciseChoreography(
                cycleDuration: 2.3,
                keyframes: [
                    // 01: High catch on toes
                    DummyPose.make(
                        ankleX: 0.58, ankleY: 0.04, kneeX: 0.55, kneeY: 0.25, hipX: 0.59, hipY: 0.47,
                        shoulderX: 0.55, shoulderY: 0.71, headX: 0.53, headY: 0.82, headLook: -8,
                        elbowX: 0.46, elbowY: 0.80, handX: 0.37, handY: 0.78
                    ),
                    // 02: Explosive hip hinge & lats pull past hips
                    DummyPose.make(
                        ankleX: 0.58, ankleY: 0.03, kneeX: 0.52, kneeY: 0.24, hipX: 0.65, hipY: 0.41,
                        shoulderX: 0.49, shoulderY: 0.58, headX: 0.44, headY: 0.67, headLook: 22,
                        elbowX: 0.47, elbowY: 0.42, handX: 0.50, handY: 0.30
                    ),
                    // 03: Tall reset & reach up
                    DummyPose.make(
                        ankleX: 0.58, ankleY: 0.03, kneeX: 0.56, kneeY: 0.25, hipX: 0.58, hipY: 0.47,
                        shoulderX: 0.56, shoulderY: 0.71, headX: 0.55, headY: 0.82, headLook: 0,
                        elbowX: 0.47, elbowY: 0.65, handX: 0.38, handY: 0.66
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.58, ankleY: 0.03, kneeX: 0.55, kneeY: 0.25, hipX: 0.59, hipY: 0.47,
                        shoulderX: 0.55, shoulderY: 0.70, headX: 0.53, headY: 0.81,
                        elbowX: 0.46, elbowY: 0.78, handX: 0.37, handY: 0.76
                    ),
                    // Fault: Deep exhausting squat instead of crisp hip hinge
                    DummyPose.make(
                        ankleX: 0.58, ankleY: 0.03, kneeX: 0.43, kneeY: 0.22, hipX: 0.66, hipY: 0.26,
                        shoulderX: 0.53, shoulderY: 0.48, headX: 0.48, headY: 0.58, headLook: 18,
                        elbowX: 0.44, elbowY: 0.38, handX: 0.38, handY: 0.34
                    )
                ],
                primaryMuscles: [.upperBack, .core, .armsGrip],
                secondaryMuscles: [.glutes, .hamstrings],
                goodCallout: "HIP HINGE · LATS PULL",
                mistakeCallout: "NO DEEP SQUAT",
                highlightJoint: { $0.pelvis },
                faultJoint: { $0.frontKnee }
            )

        case .sledDrive:
            return ExerciseChoreography(
                cycleDuration: 1.9,
                keyframes: [
                    // 01: Right leg forward drive, back leg extended
                    DummyPose.make(
                        ankleX: 0.24, ankleY: 0.03, kneeX: 0.35, kneeY: 0.22, hipX: 0.38, hipY: 0.36,
                        shoulderX: 0.51, shoulderY: 0.49, headX: 0.54, headY: 0.58, headLook: 20,
                        elbowX: 0.56, elbowY: 0.47, handX: 0.62, handY: 0.46,
                        backAnkle: CGPoint(x: 0.34, y: 0.03), backKnee: CGPoint(x: 0.42, y: 0.20)
                    ),
                    // 02: Mid-stride piston exchange
                    DummyPose.make(
                        ankleX: 0.33, ankleY: 0.04, kneeX: 0.42, kneeY: 0.21, hipX: 0.39, hipY: 0.35,
                        shoulderX: 0.51, shoulderY: 0.48, headX: 0.54, headY: 0.57, headLook: 20,
                        elbowX: 0.56, elbowY: 0.46, handX: 0.62, handY: 0.45,
                        backAnkle: CGPoint(x: 0.23, y: 0.03), backKnee: CGPoint(x: 0.33, y: 0.21)
                    ),
                    // 03: Opposite leg planted driving hard
                    DummyPose.make(
                        ankleX: 0.26, ankleY: 0.05, kneeX: 0.37, kneeY: 0.23, hipX: 0.39, hipY: 0.36,
                        shoulderX: 0.51, shoulderY: 0.49, headX: 0.54, headY: 0.58, headLook: 20,
                        elbowX: 0.56, elbowY: 0.47, handX: 0.62, handY: 0.46,
                        backAnkle: CGPoint(x: 0.35, y: 0.03), backKnee: CGPoint(x: 0.43, y: 0.21)
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.28, ankleY: 0.03, kneeX: 0.35, kneeY: 0.22, hipX: 0.38, hipY: 0.37,
                        shoulderX: 0.51, shoulderY: 0.49, headX: 0.54, headY: 0.58,
                        elbowX: 0.56, elbowY: 0.47, handX: 0.62, handY: 0.46
                    ),
                    // Fault: Upright torso, high hips, bent pushing elbows
                    DummyPose.make(
                        ankleX: 0.35, ankleY: 0.03, kneeX: 0.37, kneeY: 0.25, hipX: 0.39, hipY: 0.47,
                        shoulderX: 0.44, shoulderY: 0.68, headX: 0.45, headY: 0.78, headLook: 12,
                        elbowX: 0.52, elbowY: 0.55, handX: 0.62, handY: 0.48
                    )
                ],
                primaryMuscles: [.quads, .glutes, .calves],
                secondaryMuscles: [.core, .shoulders],
                goodCallout: "45° LOCKED DRIVE",
                mistakeCallout: "HIPS TOO HIGH",
                highlightJoint: { $0.pelvis },
                faultJoint: { $0.frontShoulder }
            )

        case .sledRopePull:
            return ExerciseChoreography(
                cycleDuration: 2.0,
                keyframes: [
                    // 01: Front reach + staggered athletic sit
                    DummyPose.make(
                        ankleX: 0.61, ankleY: 0.03, kneeX: 0.56, kneeY: 0.23, hipX: 0.71, hipY: 0.36,
                        shoulderX: 0.73, shoulderY: 0.60, headX: 0.72, headY: 0.71, headLook: 180,
                        elbowX: 0.61, elbowY: 0.50, handX: 0.51, handY: 0.46,
                        backAnkle: CGPoint(x: 0.75, y: 0.03), backKnee: CGPoint(x: 0.72, y: 0.22),
                        backElbow: CGPoint(x: 0.77, y: 0.50), backHand: CGPoint(x: 0.67, y: 0.49)
                    ),
                    // 02: Hand-over-hand lat pull back
                    DummyPose.make(
                        ankleX: 0.61, ankleY: 0.03, kneeX: 0.57, kneeY: 0.23, hipX: 0.73, hipY: 0.37,
                        shoulderX: 0.78, shoulderY: 0.59, headX: 0.78, headY: 0.70, headLook: 180,
                        elbowX: 0.80, elbowY: 0.50, handX: 0.69, handY: 0.48,
                        backAnkle: CGPoint(x: 0.75, y: 0.03), backKnee: CGPoint(x: 0.73, y: 0.22),
                        backElbow: CGPoint(x: 0.62, y: 0.50), backHand: CGPoint(x: 0.51, y: 0.46)
                    ),
                    // 03: Opposite reach reset
                    DummyPose.make(
                        ankleX: 0.61, ankleY: 0.03, kneeX: 0.56, kneeY: 0.23, hipX: 0.72, hipY: 0.36,
                        shoulderX: 0.75, shoulderY: 0.60, headX: 0.75, headY: 0.71, headLook: 180,
                        elbowX: 0.63, elbowY: 0.49, handX: 0.54, handY: 0.46,
                        backAnkle: CGPoint(x: 0.75, y: 0.03), backKnee: CGPoint(x: 0.72, y: 0.22),
                        backElbow: CGPoint(x: 0.76, y: 0.51), backHand: CGPoint(x: 0.66, y: 0.49)
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.62, ankleY: 0.03, kneeX: 0.57, kneeY: 0.23, hipX: 0.71, hipY: 0.36,
                        shoulderX: 0.73, shoulderY: 0.60, headX: 0.72, headY: 0.71, headLook: 180,
                        elbowX: 0.61, elbowY: 0.50, handX: 0.51, handY: 0.46
                    ),
                    // Fault: Straight legs + rounded lower back pulling with bicep/lumbar
                    DummyPose.make(
                        ankleX: 0.71, ankleY: 0.03, kneeX: 0.69, kneeY: 0.25, hipX: 0.73, hipY: 0.46,
                        shoulderX: 0.57, shoulderY: 0.57, headX: 0.50, headY: 0.63, headLook: 180,
                        elbowX: 0.50, elbowY: 0.42, handX: 0.44, handY: 0.31
                    )
                ],
                primaryMuscles: [.upperBack, .armsGrip, .glutes],
                secondaryMuscles: [.hamstrings, .core],
                goodCallout: "GLUTES + LATS ROW",
                mistakeCallout: "ROUNDED LUMBAR",
                highlightJoint: { $0.frontShoulder },
                faultJoint: { $0.waist }
            )

        case .burpeeJump:
            return ExerciseChoreography(
                cycleDuration: 2.8,
                keyframes: [
                    // 01: Flat chest-to-floor deck
                    DummyPose.make(
                        ankleX: 0.18, ankleY: 0.05, toeOffsetX: 0.02, kneeX: 0.34, kneeY: 0.06, hipX: 0.49, hipY: 0.08,
                        shoulderX: 0.67, shoulderY: 0.11, headX: 0.76, headY: 0.13, headLook: 15,
                        elbowX: 0.64, elbowY: 0.18, handX: 0.69, handY: 0.04
                    ),
                    // 02: Wide-foot snap behind hands
                    DummyPose.make(
                        ankleX: 0.48, ankleY: 0.03, kneeX: 0.56, kneeY: 0.20, hipX: 0.44, hipY: 0.26,
                        shoulderX: 0.58, shoulderY: 0.38, headX: 0.62, headY: 0.48, headLook: 18,
                        elbowX: 0.57, elbowY: 0.21, handX: 0.62, handY: 0.04,
                        backAnkle: CGPoint(x: 0.44, y: 0.04), backKnee: CGPoint(x: 0.52, y: 0.20)
                    ),
                    // 03: Two-foot forward broad jump flight
                    DummyPose.make(
                        ankleX: 0.46, ankleY: 0.22, kneeX: 0.56, kneeY: 0.36, hipX: 0.58, hipY: 0.51,
                        shoulderX: 0.69, shoulderY: 0.68, headX: 0.73, headY: 0.78, headLook: 10,
                        elbowX: 0.78, elbowY: 0.75, handX: 0.86, handY: 0.79
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.48, ankleY: 0.03, kneeX: 0.56, kneeY: 0.20, hipX: 0.44, hipY: 0.26,
                        shoulderX: 0.58, shoulderY: 0.38, headX: 0.62, headY: 0.48,
                        elbowX: 0.57, elbowY: 0.21, handX: 0.62, handY: 0.04
                    ),
                    // Fault: Foot stepping past hand line / staggered single-leg hop
                    DummyPose.make(
                        ankleX: 0.31, ankleY: 0.04, kneeX: 0.44, kneeY: 0.14, hipX: 0.50, hipY: 0.28,
                        shoulderX: 0.59, shoulderY: 0.41, headX: 0.64, headY: 0.50,
                        elbowX: 0.58, elbowY: 0.24, handX: 0.56, handY: 0.04,
                        backAnkle: CGPoint(x: 0.61, y: 0.03), backKnee: CGPoint(x: 0.66, y: 0.21)
                    )
                ],
                primaryMuscles: [.quads, .glutes, .chest],
                secondaryMuscles: [.core, .calves, .shoulders],
                goodCallout: "WIDE FEET · 2-FT HOP",
                mistakeCallout: "NO SINGLE-LEG STEP",
                highlightJoint: { $0.pelvis },
                faultJoint: { $0.frontAnkle }
            )

        case .stepBackBurpee:
            return ExerciseChoreography(
                cycleDuration: 2.8,
                keyframes: [
                    // 01: High incline plank on bench
                    DummyPose.make(
                        ankleX: 0.22, ankleY: 0.03, kneeX: 0.36, kneeY: 0.12, hipX: 0.49, hipY: 0.20,
                        shoulderX: 0.62, shoulderY: 0.30, headX: 0.68, headY: 0.38, headLook: 20,
                        elbowX: 0.63, elbowY: 0.26, handX: 0.64, handY: 0.22
                    ),
                    // 02: Controlled single-foot step in
                    DummyPose.make(
                        ankleX: 0.52, ankleY: 0.03, kneeX: 0.56, kneeY: 0.22, hipX: 0.45, hipY: 0.29,
                        shoulderX: 0.58, shoulderY: 0.41, headX: 0.63, headY: 0.50, headLook: 15,
                        elbowX: 0.61, elbowY: 0.31, handX: 0.64, handY: 0.22,
                        backAnkle: CGPoint(x: 0.28, y: 0.03), backKnee: CGPoint(x: 0.38, y: 0.17)
                    ),
                    // 03: Tall reach overhead (zero impact)
                    DummyPose.make(
                        ankleX: 0.52, ankleY: 0.03, kneeX: 0.53, kneeY: 0.25, hipX: 0.51, hipY: 0.47,
                        shoulderX: 0.52, shoulderY: 0.69, headX: 0.52, headY: 0.80,
                        elbowX: 0.52, elbowY: 0.80, handX: 0.52, handY: 0.89
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.22, ankleY: 0.03, kneeX: 0.36, kneeY: 0.12, hipX: 0.49, hipY: 0.20,
                        shoulderX: 0.62, shoulderY: 0.30, headX: 0.68, headY: 0.38,
                        elbowX: 0.63, elbowY: 0.26, handX: 0.64, handY: 0.22
                    ),
                    // Fault: Lower back sag in incline plank
                    DummyPose.make(
                        ankleX: 0.22, ankleY: 0.03, kneeX: 0.35, kneeY: 0.07, hipX: 0.48, hipY: 0.08,
                        shoulderX: 0.62, shoulderY: 0.27, headX: 0.68, headY: 0.36,
                        elbowX: 0.63, elbowY: 0.24, handX: 0.64, handY: 0.22
                    )
                ],
                primaryMuscles: [.core, .chest, .quads],
                secondaryMuscles: [.shoulders, .glutes],
                goodCallout: "QUIET STEP · ZERO IMPACT",
                mistakeCallout: "HIPS SAGGING",
                highlightJoint: { $0.pelvis },
                faultJoint: { $0.waist }
            )

        case .ergRow:
            return ExerciseChoreography(
                cycleDuration: 2.5,
                keyframes: [
                    // 01: Catch position (shins vertical, arms long, slight forward hinge)
                    DummyPose.make(
                        ankleX: 0.29, ankleY: 0.15, kneeX: 0.31, kneeY: 0.34, hipX: 0.40, hipY: 0.20,
                        shoulderX: 0.36, shoulderY: 0.44, headX: 0.35, headY: 0.55, headLook: 180,
                        elbowX: 0.29, elbowY: 0.41, handX: 0.25, handY: 0.39
                    ),
                    // 02: Leg drive (arms stay straight until knees flatten)
                    DummyPose.make(
                        ankleX: 0.29, ankleY: 0.15, kneeX: 0.45, kneeY: 0.23, hipX: 0.58, hipY: 0.20,
                        shoulderX: 0.58, shoulderY: 0.44, headX: 0.58, headY: 0.55, headLook: 180,
                        elbowX: 0.46, elbowY: 0.41, handX: 0.36, handY: 0.39
                    ),
                    // 03: Finish pull (11 o'clock lean, handle to lower ribs)
                    DummyPose.make(
                        ankleX: 0.29, ankleY: 0.15, kneeX: 0.49, kneeY: 0.19, hipX: 0.64, hipY: 0.20,
                        shoulderX: 0.72, shoulderY: 0.42, headX: 0.75, headY: 0.53, headLook: 180,
                        elbowX: 0.78, elbowY: 0.34, handX: 0.64, handY: 0.34
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.29, ankleY: 0.15, kneeX: 0.31, kneeY: 0.34, hipX: 0.40, hipY: 0.20,
                        shoulderX: 0.36, shoulderY: 0.44, headX: 0.35, headY: 0.55, headLook: 180,
                        elbowX: 0.29, elbowY: 0.41, handX: 0.25, handY: 0.39
                    ),
                    // Fault: Pulling early with arms over bent knees
                    DummyPose.make(
                        ankleX: 0.29, ankleY: 0.15, kneeX: 0.36, kneeY: 0.33, hipX: 0.50, hipY: 0.20,
                        shoulderX: 0.48, shoulderY: 0.41, headX: 0.47, headY: 0.52, headLook: 180,
                        elbowX: 0.56, elbowY: 0.38, handX: 0.44, handY: 0.38
                    )
                ],
                primaryMuscles: [.quads, .upperBack, .glutes],
                secondaryMuscles: [.core, .armsGrip, .hamstrings],
                goodCallout: "LEGS · HIPS · ARMS",
                mistakeCallout: "ARMS PULL EARLY",
                highlightJoint: { $0.frontKnee },
                faultJoint: { $0.frontElbow }
            )

        case .bentRowHinge:
            return ExerciseChoreography(
                cycleDuration: 2.2,
                keyframes: [
                    // 01: Flat-back hinge hang
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.46, kneeY: 0.23, hipX: 0.40, hipY: 0.46,
                        shoulderX: 0.58, shoulderY: 0.55, headX: 0.65, headY: 0.61, headLook: 25,
                        elbowX: 0.58, elbowY: 0.37, handX: 0.58, handY: 0.21
                    ),
                    // 02: Row elbow tightly toward hip pocket
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.46, kneeY: 0.23, hipX: 0.40, hipY: 0.46,
                        shoulderX: 0.58, shoulderY: 0.55, headX: 0.65, headY: 0.61, headLook: 25,
                        elbowX: 0.45, elbowY: 0.57, handX: 0.48, handY: 0.42
                    ),
                    // 03: Controlled lower
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.46, kneeY: 0.23, hipX: 0.40, hipY: 0.46,
                        shoulderX: 0.58, shoulderY: 0.55, headX: 0.65, headY: 0.61, headLook: 25,
                        elbowX: 0.55, elbowY: 0.42, handX: 0.56, handY: 0.26
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.46, kneeY: 0.23, hipX: 0.40, hipY: 0.46,
                        shoulderX: 0.58, shoulderY: 0.55, headX: 0.65, headY: 0.61,
                        elbowX: 0.58, elbowY: 0.37, handX: 0.58, handY: 0.21
                    ),
                    // Fault: Rounded spine dropping chest toward floor
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.46, kneeY: 0.23, hipX: 0.42, hipY: 0.46,
                        shoulderX: 0.58, shoulderY: 0.47, headX: 0.66, headY: 0.44, headLook: 35,
                        elbowX: 0.60, elbowY: 0.31, handX: 0.60, handY: 0.17
                    )
                ],
                primaryMuscles: [.upperBack, .armsGrip, .hamstrings],
                secondaryMuscles: [.core, .glutes],
                goodCallout: "FLAT BACK · ELBOW IN",
                mistakeCallout: "SPINE ROUNDING",
                highlightJoint: { $0.frontElbow },
                faultJoint: { $0.waist }
            )

        case .farmersWalk:
            return ExerciseChoreography(
                cycleDuration: 1.5,
                keyframes: [
                    // 01: Stride right forward
                    DummyPose.make(
                        ankleX: 0.55, ankleY: 0.03, kneeX: 0.54, kneeY: 0.25, hipX: 0.49, hipY: 0.47,
                        shoulderX: 0.50, shoulderY: 0.71, headX: 0.50, headY: 0.82,
                        elbowX: 0.49, elbowY: 0.54, handX: 0.49, handY: 0.36,
                        backAnkle: CGPoint(x: 0.42, y: 0.03), backKnee: CGPoint(x: 0.45, y: 0.24)
                    ),
                    // 02: Mid-stance stacked ribs
                    DummyPose.make(
                        ankleX: 0.49, ankleY: 0.03, kneeX: 0.49, kneeY: 0.25, hipX: 0.49, hipY: 0.48,
                        shoulderX: 0.49, shoulderY: 0.72, headX: 0.49, headY: 0.83,
                        elbowX: 0.49, elbowY: 0.55, handX: 0.49, handY: 0.37,
                        backAnkle: CGPoint(x: 0.52, y: 0.06), backKnee: CGPoint(x: 0.53, y: 0.26)
                    ),
                    // 03: Stride left forward
                    DummyPose.make(
                        ankleX: 0.42, ankleY: 0.03, kneeX: 0.45, kneeY: 0.24, hipX: 0.49, hipY: 0.47,
                        shoulderX: 0.50, shoulderY: 0.71, headX: 0.50, headY: 0.82,
                        elbowX: 0.50, elbowY: 0.54, handX: 0.50, handY: 0.36,
                        backAnkle: CGPoint(x: 0.56, y: 0.03), backKnee: CGPoint(x: 0.54, y: 0.25)
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.48, ankleY: 0.03, kneeX: 0.49, kneeY: 0.25, hipX: 0.49, hipY: 0.48,
                        shoulderX: 0.49, shoulderY: 0.72, headX: 0.49, headY: 0.83,
                        elbowX: 0.49, elbowY: 0.55, handX: 0.49, handY: 0.37
                    ),
                    // Fault: Hunched forward lean pulling bell ahead of hips
                    DummyPose.make(
                        ankleX: 0.47, ankleY: 0.03, kneeX: 0.48, kneeY: 0.25, hipX: 0.48, hipY: 0.47,
                        shoulderX: 0.58, shoulderY: 0.68, headX: 0.62, headY: 0.76, headLook: 15,
                        elbowX: 0.59, elbowY: 0.52, handX: 0.61, handY: 0.35
                    )
                ],
                primaryMuscles: [.armsGrip, .shoulders, .core],
                secondaryMuscles: [.upperBack, .calves, .glutes],
                goodCallout: "RIBS STACKED · PACKED LATS",
                mistakeCallout: "HUNCHED LEAN",
                highlightJoint: { $0.frontShoulder },
                faultJoint: { $0.frontShoulder }
            )

        case .walkingLunge:
            return ExerciseChoreography(
                cycleDuration: 2.6,
                keyframes: [
                    // 01: Long split step out
                    DummyPose.make(
                        ankleX: 0.57, ankleY: 0.03, kneeX: 0.56, kneeY: 0.26, hipX: 0.44, hipY: 0.42,
                        shoulderX: 0.44, shoulderY: 0.66, headX: 0.44, headY: 0.77,
                        elbowX: 0.43, elbowY: 0.69, handX: 0.47, handY: 0.73,
                        backAnkle: CGPoint(x: 0.27, y: 0.03), backKnee: CGPoint(x: 0.36, y: 0.20)
                    ),
                    // 02: 90°/90° bottom floor kiss
                    DummyPose.make(
                        ankleX: 0.58, ankleY: 0.03, kneeX: 0.58, kneeY: 0.23, hipX: 0.39, hipY: 0.26,
                        shoulderX: 0.39, shoulderY: 0.52, headX: 0.39, headY: 0.63,
                        elbowX: 0.38, elbowY: 0.54, handX: 0.42, handY: 0.58,
                        backAnkle: CGPoint(x: 0.21, y: 0.03), backKnee: CGPoint(x: 0.37, y: 0.04)
                    ),
                    // 03: Stand tall & meet feet
                    DummyPose.make(
                        ankleX: 0.52, ankleY: 0.03, kneeX: 0.52, kneeY: 0.26, hipX: 0.51, hipY: 0.48,
                        shoulderX: 0.51, shoulderY: 0.71, headX: 0.51, headY: 0.82,
                        elbowX: 0.50, elbowY: 0.73, handX: 0.54, handY: 0.77
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.57, ankleY: 0.03, kneeX: 0.56, kneeY: 0.26, hipX: 0.44, hipY: 0.42,
                        shoulderX: 0.44, shoulderY: 0.66, headX: 0.44, headY: 0.77,
                        elbowX: 0.43, elbowY: 0.69, handX: 0.47, handY: 0.73,
                        backAnkle: CGPoint(x: 0.27, y: 0.03), backKnee: CGPoint(x: 0.36, y: 0.20)
                    ),
                    // Fault: Short choppy step, front knee shooting past toe, back knee floating
                    DummyPose.make(
                        ankleX: 0.54, ankleY: 0.03, kneeX: 0.68, kneeY: 0.24, hipX: 0.44, hipY: 0.36,
                        shoulderX: 0.54, shoulderY: 0.56, headX: 0.58, headY: 0.65, headLook: 15,
                        elbowX: 0.52, elbowY: 0.62, handX: 0.56, handY: 0.65,
                        backAnkle: CGPoint(x: 0.26, y: 0.03), backKnee: CGPoint(x: 0.36, y: 0.16)
                    )
                ],
                primaryMuscles: [.quads, .glutes],
                secondaryMuscles: [.core, .hamstrings, .calves],
                goodCallout: "90°/90° · CLEAN FLOOR KISS",
                mistakeCallout: "SHORT STEP / KNEE SHEAR",
                highlightJoint: { $0.backKnee },
                faultJoint: { $0.frontKnee }
            )

        case .splitSquatStepUp:
            return ExerciseChoreography(
                cycleDuration: 2.4,
                keyframes: [
                    // 01: Front foot grounded on step box, bottom split position
                    DummyPose.make(
                        ankleX: 0.59, ankleY: 0.16, kneeX: 0.59, kneeY: 0.35, hipX: 0.42, hipY: 0.39,
                        shoulderX: 0.44, shoulderY: 0.61, headX: 0.44, headY: 0.72,
                        elbowX: 0.43, elbowY: 0.45, handX: 0.44, handY: 0.33,
                        backAnkle: CGPoint(x: 0.29, y: 0.03), backKnee: CGPoint(x: 0.35, y: 0.17)
                    ),
                    // 02: Drive through heel onto box
                    DummyPose.make(
                        ankleX: 0.59, ankleY: 0.16, kneeX: 0.59, kneeY: 0.38, hipX: 0.55, hipY: 0.57,
                        shoulderX: 0.56, shoulderY: 0.76, headX: 0.56, headY: 0.86,
                        elbowX: 0.54, elbowY: 0.60, handX: 0.55, handY: 0.48
                    ),
                    // 03: Controlled lower back down
                    DummyPose.make(
                        ankleX: 0.59, ankleY: 0.16, kneeX: 0.59, kneeY: 0.36, hipX: 0.45, hipY: 0.44,
                        shoulderX: 0.46, shoulderY: 0.65, headX: 0.46, headY: 0.75,
                        elbowX: 0.45, elbowY: 0.49, handX: 0.46, handY: 0.37,
                        backAnkle: CGPoint(x: 0.30, y: 0.04), backKnee: CGPoint(x: 0.36, y: 0.20)
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.59, ankleY: 0.16, kneeX: 0.59, kneeY: 0.35, hipX: 0.42, hipY: 0.39,
                        shoulderX: 0.44, shoulderY: 0.61, headX: 0.44, headY: 0.72,
                        elbowX: 0.43, elbowY: 0.45, handX: 0.44, handY: 0.33
                    ),
                    // Fault: Shin collapsing forward over toes
                    DummyPose.make(
                        ankleX: 0.54, ankleY: 0.16, kneeX: 0.70, kneeY: 0.30, hipX: 0.42, hipY: 0.35,
                        shoulderX: 0.53, shoulderY: 0.55, headX: 0.57, headY: 0.64,
                        elbowX: 0.50, elbowY: 0.41, handX: 0.54, handY: 0.31,
                        backAnkle: CGPoint(x: 0.29, y: 0.03), backKnee: CGPoint(x: 0.35, y: 0.18)
                    )
                ],
                primaryMuscles: [.glutes, .quads],
                secondaryMuscles: [.core, .calves],
                goodCallout: "VERTICAL SHIN · HEEL DRIVE",
                mistakeCallout: "KNEE SHEAR OVER TOE",
                highlightJoint: { $0.frontKnee },
                faultJoint: { $0.frontKnee }
            )

        case .wallBallThruster:
            return ExerciseChoreography(
                cycleDuration: 2.2,
                keyframes: [
                    // 01: Full-depth squat catch (hip crease below knee)
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.55, kneeY: 0.24, hipX: 0.32, hipY: 0.19,
                        shoulderX: 0.42, shoulderY: 0.44, headX: 0.44, headY: 0.55, headLook: -12,
                        elbowX: 0.52, elbowY: 0.40, handX: 0.54, handY: 0.46
                    ),
                    // 02: Explosive triple extension + ball throw toward target
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.05, kneeX: 0.46, kneeY: 0.27, hipX: 0.45, hipY: 0.49,
                        shoulderX: 0.48, shoulderY: 0.70, headX: 0.49, headY: 0.81, headLook: -24,
                        elbowX: 0.57, elbowY: 0.78, handX: 0.63, handY: 0.84
                    ),
                    // 03: Absorb ball back at chest rack into descent
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.50, kneeY: 0.25, hipX: 0.38, hipY: 0.34,
                        shoulderX: 0.44, shoulderY: 0.57, headX: 0.46, headY: 0.68, headLook: -14,
                        elbowX: 0.53, elbowY: 0.51, handX: 0.56, handY: 0.57
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.47, kneeY: 0.25, hipX: 0.44, hipY: 0.46,
                        shoulderX: 0.46, shoulderY: 0.68, headX: 0.47, headY: 0.78,
                        elbowX: 0.55, elbowY: 0.64, handX: 0.58, handY: 0.70
                    ),
                    // Fault: Shallow quarter squat above parallel (NO-REP)
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.53, kneeY: 0.24, hipX: 0.39, hipY: 0.36,
                        shoulderX: 0.48, shoulderY: 0.56, headX: 0.50, headY: 0.66, headLook: -15,
                        elbowX: 0.56, elbowY: 0.56, handX: 0.61, handY: 0.60
                    )
                ],
                primaryMuscles: [.quads, .glutes, .shoulders],
                secondaryMuscles: [.core, .calves],
                goodCallout: "HIP < KNEE · THROW TALL",
                mistakeCallout: "SHALLOW SQUAT DEPTH",
                highlightJoint: { $0.pelvis },
                faultJoint: { $0.pelvis }
            )

        case .boxGobletSquat:
            return ExerciseChoreography(
                cycleDuration: 2.4,
                keyframes: [
                    // 01: Tall goblet brace
                    DummyPose.make(
                        ankleX: 0.54, ankleY: 0.03, kneeX: 0.54, kneeY: 0.25, hipX: 0.52, hipY: 0.48,
                        shoulderX: 0.52, shoulderY: 0.70, headX: 0.52, headY: 0.81,
                        elbowX: 0.58, elbowY: 0.58, handX: 0.61, handY: 0.63
                    ),
                    // 02: Controlled box kiss at 90° depth
                    DummyPose.make(
                        ankleX: 0.54, ankleY: 0.03, kneeX: 0.56, kneeY: 0.24, hipX: 0.34, hipY: 0.22,
                        shoulderX: 0.44, shoulderY: 0.47, headX: 0.46, headY: 0.58,
                        elbowX: 0.53, elbowY: 0.42, handX: 0.56, handY: 0.47
                    ),
                    // 03: Drive up smoothly
                    DummyPose.make(
                        ankleX: 0.54, ankleY: 0.03, kneeX: 0.55, kneeY: 0.25, hipX: 0.44, hipY: 0.36,
                        shoulderX: 0.48, shoulderY: 0.60, headX: 0.49, headY: 0.71,
                        elbowX: 0.55, elbowY: 0.51, handX: 0.58, handY: 0.56
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.54, ankleY: 0.03, kneeX: 0.54, kneeY: 0.25, hipX: 0.52, hipY: 0.48,
                        shoulderX: 0.52, shoulderY: 0.70, headX: 0.52, headY: 0.81,
                        elbowX: 0.58, elbowY: 0.58, handX: 0.61, handY: 0.63
                    ),
                    // Fault: Collapsing chest forward at bottom
                    DummyPose.make(
                        ankleX: 0.54, ankleY: 0.03, kneeX: 0.64, kneeY: 0.22, hipX: 0.37, hipY: 0.22,
                        shoulderX: 0.57, shoulderY: 0.41, headX: 0.63, headY: 0.49, headLook: 24,
                        elbowX: 0.61, elbowY: 0.35, handX: 0.64, handY: 0.37
                    )
                ],
                primaryMuscles: [.quads, .glutes, .core],
                secondaryMuscles: [.upperBack, .shoulders],
                goodCallout: "KISS BOX · KEEP TENSION",
                mistakeCallout: "COLLAPSING CHEST",
                highlightJoint: { $0.pelvis },
                faultJoint: { $0.chest }
            )

        case .wallSitCrawl:
            return ExerciseChoreography(
                cycleDuration: 2.8,
                keyframes: [
                    // 01: Crisp 90° Wall Sit
                    DummyPose.make(
                        ankleX: 0.47, ankleY: 0.03, kneeX: 0.47, kneeY: 0.25, hipX: 0.27, hipY: 0.25,
                        shoulderX: 0.27, shoulderY: 0.51, headX: 0.28, headY: 0.62,
                        elbowX: 0.36, elbowY: 0.40, handX: 0.42, handY: 0.37
                    ),
                    // 02: Transition into low quadruped hover
                    DummyPose.make(
                        ankleX: 0.30, ankleY: 0.04, kneeX: 0.41, kneeY: 0.13, hipX: 0.44, hipY: 0.27,
                        shoulderX: 0.62, shoulderY: 0.28, headX: 0.68, headY: 0.35, headLook: 18,
                        elbowX: 0.62, elbowY: 0.15, handX: 0.62, handY: 0.04,
                        backAnkle: CGPoint(x: 0.25, y: 0.04), backKnee: CGPoint(x: 0.36, y: 0.12)
                    ),
                    // 03: Opposite bear-crawl stride
                    DummyPose.make(
                        ankleX: 0.26, ankleY: 0.04, kneeX: 0.37, kneeY: 0.12, hipX: 0.45, hipY: 0.27,
                        shoulderX: 0.63, shoulderY: 0.28, headX: 0.69, headY: 0.35, headLook: 18,
                        elbowX: 0.64, elbowY: 0.16, handX: 0.66, handY: 0.04,
                        backAnkle: CGPoint(x: 0.31, y: 0.04), backKnee: CGPoint(x: 0.42, y: 0.13)
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.30, ankleY: 0.04, kneeX: 0.41, kneeY: 0.13, hipX: 0.44, hipY: 0.27,
                        shoulderX: 0.62, shoulderY: 0.28, headX: 0.68, headY: 0.35,
                        elbowX: 0.62, elbowY: 0.15, handX: 0.62, handY: 0.04
                    ),
                    // Fault: Piking hips high during crawl
                    DummyPose.make(
                        ankleX: 0.30, ankleY: 0.04, kneeX: 0.38, kneeY: 0.24, hipX: 0.48, hipY: 0.44,
                        shoulderX: 0.64, shoulderY: 0.29, headX: 0.70, headY: 0.35,
                        elbowX: 0.64, elbowY: 0.16, handX: 0.64, handY: 0.04
                    )
                ],
                primaryMuscles: [.quads, .core, .shoulders],
                secondaryMuscles: [.glutes],
                goodCallout: "90° WALL + LOW CRAWL",
                mistakeCallout: "HIPS PIKING HIGH",
                highlightJoint: { $0.pelvis },
                faultJoint: { $0.pelvis }
            )

        case .plankCoreFlow:
            return ExerciseChoreography(
                cycleDuration: 2.6,
                keyframes: [
                    // 01: Straight hollow plank brace
                    DummyPose.make(
                        ankleX: 0.21, ankleY: 0.05, toeOffsetX: 0.02, kneeX: 0.36, kneeY: 0.14, hipX: 0.50, hipY: 0.22,
                        shoulderX: 0.67, shoulderY: 0.30, headX: 0.74, headY: 0.37, headLook: 25,
                        elbowX: 0.66, elbowY: 0.16, handX: 0.66, handY: 0.04
                    ),
                    // 02: Controlled anti-rotation shoulder tap
                    DummyPose.make(
                        ankleX: 0.21, ankleY: 0.05, toeOffsetX: 0.02, kneeX: 0.36, kneeY: 0.14, hipX: 0.50, hipY: 0.23,
                        shoulderX: 0.67, shoulderY: 0.31, headX: 0.74, headY: 0.38, headLook: 25,
                        elbowX: 0.71, elbowY: 0.22, handX: 0.67, handY: 0.30,
                        backElbow: CGPoint(x: 0.66, y: 0.16), backHand: CGPoint(x: 0.66, y: 0.04)
                    ),
                    // 03: Return palm quietly without hip sway
                    DummyPose.make(
                        ankleX: 0.21, ankleY: 0.05, toeOffsetX: 0.02, kneeX: 0.36, kneeY: 0.14, hipX: 0.50, hipY: 0.22,
                        shoulderX: 0.67, shoulderY: 0.30, headX: 0.74, headY: 0.37, headLook: 25,
                        elbowX: 0.66, elbowY: 0.16, handX: 0.66, handY: 0.04
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.21, ankleY: 0.05, kneeX: 0.36, kneeY: 0.14, hipX: 0.50, hipY: 0.22,
                        shoulderX: 0.67, shoulderY: 0.30, headX: 0.74, headY: 0.37,
                        elbowX: 0.66, elbowY: 0.16, handX: 0.66, handY: 0.04
                    ),
                    // Fault: Lower back sag toward floor
                    DummyPose.make(
                        ankleX: 0.21, ankleY: 0.05, kneeX: 0.36, kneeY: 0.09, hipX: 0.48, hipY: 0.09,
                        shoulderX: 0.67, shoulderY: 0.28, headX: 0.74, headY: 0.35,
                        elbowX: 0.66, elbowY: 0.15, handX: 0.66, handY: 0.04
                    )
                ],
                primaryMuscles: [.core, .shoulders],
                secondaryMuscles: [.glutes, .quads],
                goodCallout: "STRAIGHT HOLLOW BRACE",
                mistakeCallout: "LOWER BACK SAG",
                highlightJoint: { $0.pelvis },
                faultJoint: { $0.waist }
            )

        case .gluteBridgePull:
            return ExerciseChoreography(
                cycleDuration: 2.5,
                keyframes: [
                    // 01: Supine setup (hips down, dumbbell pressed vertical)
                    DummyPose.make(
                        ankleX: 0.71, ankleY: 0.04, kneeX: 0.64, kneeY: 0.25, hipX: 0.46, hipY: 0.07,
                        shoulderX: 0.26, shoulderY: 0.07, headX: 0.17, headY: 0.09, headLook: -70,
                        elbowX: 0.28, elbowY: 0.23, handX: 0.29, handY: 0.38
                    ),
                    // 02: Full glute bridge lockout + overhead pullover
                    DummyPose.make(
                        ankleX: 0.71, ankleY: 0.04, kneeX: 0.64, kneeY: 0.26, hipX: 0.46, hipY: 0.20,
                        shoulderX: 0.26, shoulderY: 0.07, headX: 0.17, headY: 0.09, headLook: -70,
                        elbowX: 0.18, elbowY: 0.16, handX: 0.13, handY: 0.24
                    ),
                    // 03: Return bell over chest while hips stabilize
                    DummyPose.make(
                        ankleX: 0.71, ankleY: 0.04, kneeX: 0.64, kneeY: 0.26, hipX: 0.46, hipY: 0.19,
                        shoulderX: 0.26, shoulderY: 0.07, headX: 0.17, headY: 0.09, headLook: -70,
                        elbowX: 0.28, elbowY: 0.23, handX: 0.29, handY: 0.38
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.71, ankleY: 0.04, kneeX: 0.64, kneeY: 0.26, hipX: 0.46, hipY: 0.20,
                        shoulderX: 0.26, shoulderY: 0.07, headX: 0.17, headY: 0.09, headLook: -70,
                        elbowX: 0.28, elbowY: 0.23, handX: 0.29, handY: 0.38
                    ),
                    // Fault: Hyperextended rib flare arch
                    DummyPose.make(
                        ankleX: 0.71, ankleY: 0.04, kneeX: 0.64, kneeY: 0.26, hipX: 0.46, hipY: 0.30,
                        shoulderX: 0.26, shoulderY: 0.07, headX: 0.17, headY: 0.09, headLook: -70,
                        elbowX: 0.20, elbowY: 0.22, handX: 0.15, handY: 0.28
                    )
                ],
                primaryMuscles: [.glutes, .hamstrings, .upperBack],
                secondaryMuscles: [.core],
                goodCallout: "GLUTES LOCKED · RIBS DOWN",
                mistakeCallout: "RIB FLARE ARCH",
                highlightJoint: { $0.pelvis },
                faultJoint: { $0.waist }
            )

        case .cardioStepMarch:
            return ExerciseChoreography(
                cycleDuration: 1.8,
                keyframes: [
                    // 01: Right foot drive onto step pad, opposite arm swing
                    DummyPose.make(
                        ankleX: 0.54, ankleY: 0.13, kneeX: 0.56, kneeY: 0.35, hipX: 0.48, hipY: 0.50,
                        shoulderX: 0.49, shoulderY: 0.72, headX: 0.49, headY: 0.83,
                        elbowX: 0.40, elbowY: 0.56, handX: 0.54, handY: 0.61,
                        backAnkle: CGPoint(x: 0.40, y: 0.03), backKnee: CGPoint(x: 0.42, y: 0.23),
                        backElbow: CGPoint(x: 0.54, y: 0.58), backHand: CGPoint(x: 0.60, y: 0.64)
                    ),
                    // 02: Tall knee drive at top
                    DummyPose.make(
                        ankleX: 0.54, ankleY: 0.13, kneeX: 0.54, kneeY: 0.36, hipX: 0.52, hipY: 0.54,
                        shoulderX: 0.52, shoulderY: 0.76, headX: 0.52, headY: 0.87,
                        elbowX: 0.45, elbowY: 0.60, handX: 0.58, handY: 0.66,
                        backAnkle: CGPoint(x: 0.58, y: 0.24), backKnee: CGPoint(x: 0.64, y: 0.46)
                    ),
                    // 03: Controlled step down
                    DummyPose.make(
                        ankleX: 0.44, ankleY: 0.03, kneeX: 0.46, kneeY: 0.25, hipX: 0.47, hipY: 0.48,
                        shoulderX: 0.48, shoulderY: 0.70, headX: 0.48, headY: 0.81,
                        elbowX: 0.42, elbowY: 0.55, handX: 0.53, handY: 0.59,
                        backAnkle: CGPoint(x: 0.54, y: 0.13), backKnee: CGPoint(x: 0.56, y: 0.34)
                    )
                ],
                mistakeKeyframes: [
                    DummyPose.make(
                        ankleX: 0.47, ankleY: 0.03, kneeX: 0.48, kneeY: 0.25, hipX: 0.48, hipY: 0.48,
                        shoulderX: 0.48, shoulderY: 0.70, headX: 0.48, headY: 0.81,
                        elbowX: 0.42, elbowY: 0.55, handX: 0.53, handY: 0.59
                    ),
                    // Fault: Slouched forward posture restricting breathing
                    DummyPose.make(
                        ankleX: 0.45, ankleY: 0.03, kneeX: 0.47, kneeY: 0.23, hipX: 0.44, hipY: 0.45,
                        shoulderX: 0.55, shoulderY: 0.64, headX: 0.62, headY: 0.71, headLook: 25,
                        elbowX: 0.50, elbowY: 0.50, handX: 0.56, handY: 0.46
                    )
                ],
                primaryMuscles: [.quads, .calves, .glutes],
                secondaryMuscles: [.core],
                goodCallout: "TALL CADENCE · NASAL PACE",
                mistakeCallout: "SLOUCHED POSTURE",
                highlightJoint: { $0.chest },
                faultJoint: { $0.chest }
            )
        }
    }

    // MARK: - Synchronized Studio Equipment Renderer

    static func drawProps(
        for pattern: MovementVisualArchetype,
        pose: DummyPose,
        cycleProgress: Double,
        showingMistake: Bool,
        size: CGSize,
        floorY: CGFloat,
        compactMode: Bool,
        renderer: SideProfileDummyRenderer,
        tint: Color,
        in ctx: inout GraphicsContext
    ) {
        let w = size.width
        let h = size.height
        let propColor = SplitlineTheme.cyan
        let propLine: CGFloat = compactMode ? 1.8 : 2.8

        func pt(_ nx: CGFloat, _ ny: CGFloat) -> CGPoint {
            CGPoint(x: w * nx, y: floorY - h * ny)
        }

        switch pattern {
        case .skiPull:
            var tower = Path()
            tower.move(to: pt(0.22, 0.02))
            tower.addLine(to: pt(0.22, 0.82))
            tower.addLine(to: pt(0.34, 0.77))
            ctx.stroke(tower, with: .color(propColor), lineWidth: propLine)

            let flyCenter = pt(0.22, 0.24)
            let flyR: CGFloat = compactMode ? 5 : 11
            ctx.stroke(Path(ellipseIn: CGRect(x: flyCenter.x - flyR, y: flyCenter.y - flyR, width: flyR * 2, height: flyR * 2)), with: .color(propColor.opacity(0.65)), lineWidth: 1.5)

            var cord = Path()
            cord.move(to: pt(0.34, 0.77))
            cord.addLine(to: pt(pose.frontHand.x, pose.frontHand.y))
            ctx.stroke(cord, with: .color(SplitlineTheme.volt.opacity(0.9)), lineWidth: compactMode ? 1.0 : 1.7)

            if !compactMode {
                let handPt = pt(pose.frontHand.x, pose.frontHand.y)
                ctx.fill(Path(roundedRect: CGRect(x: handPt.x - 4, y: handPt.y - 3, width: 8, height: 6), cornerRadius: 2), with: .color(SplitlineTheme.volt))
            }

        case .sledDrive:
            var sled = Path()
            sled.move(to: pt(0.58, 0.02))
            sled.addLine(to: pt(0.84, 0.02))
            sled.move(to: pt(0.62, 0.02))
            sled.addLine(to: pt(0.62, 0.50))
            sled.move(to: pt(0.78, 0.02))
            sled.addLine(to: pt(0.78, 0.40))
            ctx.stroke(sled, with: .color(propColor), lineWidth: propLine)
            let plateOrigin = pt(0.65, 0.17)
            let plate = CGRect(x: plateOrigin.x, y: plateOrigin.y, width: w * 0.11, height: h * 0.13)
            ctx.fill(Path(roundedRect: plate, cornerRadius: 2), with: .color(propColor.opacity(0.45)))

            if !showingMistake && !compactMode {
                renderer.drawJointAngleArc(
                    vertexNorm: pose.frontAnkle,
                    aNorm: CGPoint(x: pose.frontAnkle.x + 0.14, y: pose.frontAnkle.y),
                    bNorm: pose.chest,
                    label: "45°",
                    color: SplitlineTheme.volt,
                    in: &ctx
                )
            }

        case .sledRopePull:
            var sled = Path()
            sled.move(to: pt(0.14, 0.02))
            sled.addLine(to: pt(0.33, 0.02))
            sled.move(to: pt(0.24, 0.02))
            sled.addLine(to: pt(0.24, 0.24))
            ctx.stroke(sled, with: .color(propColor), lineWidth: propLine)
            let plateOrigin = pt(0.18, 0.15)
            ctx.fill(Path(roundedRect: CGRect(x: plateOrigin.x, y: plateOrigin.y, width: w * 0.12, height: h * 0.11), cornerRadius: 2), with: .color(propColor.opacity(0.45)))

            var rope = Path()
            rope.move(to: pt(0.32, 0.14))
            rope.addLine(to: pt(pose.frontHand.x, pose.frontHand.y))
            ctx.stroke(rope, with: .color(SplitlineTheme.amber), lineWidth: compactMode ? 1.3 : 2.2)

        case .burpeeJump:
            if !compactMode {
                var groundArrow = Path()
                groundArrow.move(to: pt(0.24, 0.015))
                groundArrow.addLine(to: pt(0.84, 0.015))
                ctx.stroke(groundArrow, with: .color(tint.opacity(0.4)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
            }

        case .stepBackBurpee:
            let origin = pt(0.60, 0.22)
            let bench = CGRect(x: origin.x, y: origin.y, width: w * 0.18, height: h * 0.20)
            ctx.fill(Path(roundedRect: bench, cornerRadius: 4), with: .color(propColor.opacity(0.22)))
            ctx.stroke(Path(roundedRect: bench, cornerRadius: 4), with: .color(propColor), lineWidth: compactMode ? 1.2 : 1.8)

        case .ergRow:
            var rail = Path()
            rail.move(to: pt(0.18, 0.15))
            rail.addLine(to: pt(0.82, 0.15))
            ctx.stroke(rail, with: .color(propColor.opacity(0.65)), lineWidth: compactMode ? 1.6 : 2.6)

            let flyCenter = pt(0.20, 0.38)
            let flyR: CGFloat = compactMode ? 5.5 : 12
            ctx.stroke(Path(ellipseIn: CGRect(x: flyCenter.x - flyR, y: flyCenter.y - flyR, width: flyR * 2, height: flyR * 2)), with: .color(propColor), lineWidth: 2)

            // Sliding seat follows pelvis X
            let seatPt = pt(pose.pelvis.x, 0.18)
            ctx.fill(Path(roundedRect: CGRect(x: seatPt.x - 10, y: seatPt.y - 3, width: 20, height: 6), cornerRadius: 2), with: .color(SplitlineTheme.chalk.opacity(0.6)))

            // Moving erg chain to hand
            var chain = Path()
            chain.move(to: pt(0.22, 0.39))
            chain.addLine(to: pt(pose.frontHand.x, pose.frontHand.y))
            ctx.stroke(chain, with: .color(SplitlineTheme.volt.opacity(0.85)), lineWidth: compactMode ? 1.0 : 1.6)

        case .bentRowHinge:
            let handPt = pt(pose.frontHand.x, pose.frontHand.y)
            let db = CGRect(x: handPt.x - (compactMode ? 4 : 9), y: handPt.y - (compactMode ? 2 : 4.5), width: compactMode ? 8 : 18, height: compactMode ? 4 : 9)
            ctx.fill(Path(roundedRect: db, cornerRadius: 2.5), with: .color(propColor))

        case .farmersWalk:
            for hPt in [pose.frontHand, pose.backHand] {
                let hp = pt(hPt.x, hPt.y)
                let bell = CGRect(x: hp.x - (compactMode ? 3 : 6), y: hp.y, width: compactMode ? 6 : 12, height: compactMode ? 7 : 14)
                ctx.fill(Path(roundedRect: bell, cornerRadius: 3), with: .color(propColor))
            }

        case .walkingLunge:
            let sh = pt(pose.frontShoulder.x, pose.frontShoulder.y)
            let bag = CGRect(x: sh.x - (compactMode ? 7 : 15), y: sh.y - (compactMode ? 4 : 7), width: compactMode ? 14 : 26, height: compactMode ? 5 : 10)
            ctx.fill(Path(roundedRect: bag, cornerRadius: 4), with: .color(propColor))

            if !showingMistake && !compactMode {
                renderer.drawJointAngleArc(
                    vertexNorm: pose.frontKnee,
                    aNorm: pose.frontHip,
                    bNorm: pose.frontAnkle,
                    label: "90°",
                    color: SplitlineTheme.mint,
                    in: &ctx
                )
            }

        case .splitSquatStepUp:
            let origin = pt(0.50, 0.16)
            let stepBox = CGRect(x: origin.x, y: origin.y, width: w * 0.24, height: h * 0.16)
            ctx.fill(Path(roundedRect: stepBox, cornerRadius: 3), with: .color(propColor.opacity(0.35)))
            ctx.stroke(Path(roundedRect: stepBox, cornerRadius: 3), with: .color(propColor), lineWidth: 1.5)

        case .wallBallThruster:
            var rig = Path()
            rig.move(to: pt(0.80, 0.02))
            rig.addLine(to: pt(0.80, 0.88))
            ctx.stroke(rig, with: .color(SplitlineTheme.chalk.opacity(0.55)), lineWidth: compactMode ? 1.8 : 3.0)
            let ringCenter = pt(0.76, 0.78)
            let ringR: CGFloat = compactMode ? 4.5 : 10
            ctx.stroke(Path(ellipseIn: CGRect(x: ringCenter.x - ringR, y: ringCenter.y - ringR, width: ringR * 2, height: ringR * 2)), with: .color(SplitlineTheme.volt), lineWidth: compactMode ? 1.3 : 2.2)

            // Parabolic ball flight synchronized with cycleProgress [0.32 -> 0.72]
            let ballPos: CGPoint
            if !showingMistake && cycleProgress > 0.30 && cycleProgress < 0.75 {
                let t = (cycleProgress - 0.30) / 0.45
                let handPt = pt(pose.frontHand.x + 0.03, pose.frontHand.y + 0.03)
                let arcT = sin(t * .pi)
                ballPos = CGPoint(
                    x: handPt.x + (ringCenter.x - handPt.x) * CGFloat(arcT),
                    y: handPt.y + (ringCenter.y - handPt.y) * CGFloat(arcT)
                )
            } else {
                ballPos = pt(pose.frontHand.x + 0.04, pose.frontHand.y + 0.02)
            }
            let ballR: CGFloat = compactMode ? 3.5 : 8.5
            ctx.fill(Path(ellipseIn: CGRect(x: ballPos.x - ballR, y: ballPos.y - ballR, width: ballR * 2, height: ballR * 2)), with: .color(propColor))

        case .boxGobletSquat:
            let origin = pt(0.24, 0.20)
            let box = CGRect(x: origin.x, y: origin.y, width: w * 0.16, height: h * 0.20)
            ctx.fill(Path(roundedRect: box, cornerRadius: 3), with: .color(propColor.opacity(0.30)))
            ctx.stroke(Path(roundedRect: box, cornerRadius: 3), with: .color(propColor), lineWidth: 1.5)
            let handPt = pt(pose.frontHand.x, pose.frontHand.y)
            ctx.fill(Path(roundedRect: CGRect(x: handPt.x - 5, y: handPt.y - 6, width: 10, height: 12), cornerRadius: 2), with: .color(SplitlineTheme.volt))

        case .wallSitCrawl:
            var wall = Path()
            wall.move(to: pt(0.23, 0.02))
            wall.addLine(to: pt(0.23, 0.80))
            ctx.stroke(wall, with: .color(propColor.opacity(0.65)), lineWidth: compactMode ? 1.8 : 3.0)

        case .plankCoreFlow:
            break

        case .gluteBridgePull:
            let handPt = pt(pose.frontHand.x, pose.frontHand.y)
            ctx.fill(Path(roundedRect: CGRect(x: handPt.x - (compactMode ? 4 : 7), y: handPt.y - (compactMode ? 2 : 4), width: compactMode ? 8 : 14, height: compactMode ? 4 : 8), cornerRadius: 2), with: .color(propColor))

        case .cardioStepMarch:
            let origin = pt(0.50, 0.12)
            let stepPad = CGRect(x: origin.x, y: origin.y, width: w * 0.18, height: h * 0.12)
            ctx.fill(Path(roundedRect: stepPad, cornerRadius: 3), with: .color(propColor.opacity(0.35)))
            ctx.stroke(Path(roundedRect: stepPad, cornerRadius: 3), with: .color(propColor), lineWidth: 1.4)
        }
    }
}
