import Foundation

// MARK: - "Train Anywhere" Equipment Swapper, Joint Shield & Variation Visual Metadata

public enum MovementVisualArchetype: String, Codable, CaseIterable, Hashable, Sendable {
    case skiPull
    case sledDrive
    case sledRopePull
    case burpeeJump
    case stepBackBurpee
    case ergRow
    case bentRowHinge
    case farmersWalk
    case walkingLunge
    case splitSquatStepUp
    case wallBallThruster
    case boxGobletSquat
    case wallSitCrawl
    case plankCoreFlow
    case gluteBridgePull
    case cardioStepMarch

    public var shortTag: String {
        switch self {
        case .skiPull: "VERTICAL PULL"
        case .sledDrive: "45° HORIZONTAL DRIVE"
        case .sledRopePull: "POSTERIOR PULL"
        case .burpeeJump: "2-FOOT BROAD HOP"
        case .stepBackBurpee: "ZERO-IMPACT STEP"
        case .ergRow: "LEG-HIP-ARM DRIVE"
        case .bentRowHinge: "BRACED ROW"
        case .farmersWalk: "PACKED CARRY"
        case .walkingLunge: "STACKED LUNGE"
        case .splitSquatStepUp: "KNEE-FRIENDLY SPLIT"
        case .wallBallThruster: "SQUAT + THRUST"
        case .boxGobletSquat: "CONTROLLED BOX SQUAT"
        case .wallSitCrawl: "QUAD ISOMETRIC + CRAWL"
        case .plankCoreFlow: "ANTI-ROTATION CORE"
        case .gluteBridgePull: "SPINE-SAFE HINGE"
        case .cardioStepMarch: "STEADY RHYTHM"
        }
    }
}

public struct MovementPhaseGuide: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let stepIndex: Int
    public let code: String
    public let headline: String
    public let cue: String
    public let alignmentTag: String

    public init(
        id: String? = nil,
        stepIndex: Int,
        code: String,
        headline: String,
        cue: String,
        alignmentTag: String
    ) {
        self.id = id ?? "phase-\(stepIndex)"
        self.stepIndex = stepIndex
        self.code = code
        self.headline = headline
        self.cue = cue
        self.alignmentTag = alignmentTag
    }
}

public struct StationEquipmentSwap: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let station: HybridStation
    public let equipment: GymEquipmentProfile
    public let substituteTitle: String
    public let substituteSpec: String
    public let targetDurationLabel: String
    public let coachingCue: String
    public let isJointModified: Bool
    public let jointNote: String?
    public let movementPattern: MovementVisualArchetype
    public let phases: [MovementPhaseGuide]
    public let focusMuscles: [String]
    public let tempoLabel: String
    public let breathingCue: String
    public let commonMistake: String
    public let fixCue: String
    public let durationMultiplier: Double

    public init(
        id: String,
        station: HybridStation,
        equipment: GymEquipmentProfile,
        substituteTitle: String,
        substituteSpec: String,
        targetDurationLabel: String,
        coachingCue: String,
        isJointModified: Bool = false,
        jointNote: String? = nil,
        movementPattern: MovementVisualArchetype? = nil,
        phases: [MovementPhaseGuide]? = nil,
        focusMuscles: [String]? = nil,
        tempoLabel: String? = nil,
        breathingCue: String? = nil,
        commonMistake: String? = nil,
        fixCue: String? = nil,
        durationMultiplier: Double = 1.0
    ) {
        let resolvedPattern = movementPattern ?? EquipmentSwapEngine.defaultPattern(for: station)
        let profile = EquipmentSwapEngine.visualProfile(for: resolvedPattern)

        self.id = id
        self.station = station
        self.equipment = equipment
        self.substituteTitle = substituteTitle
        self.substituteSpec = substituteSpec
        self.targetDurationLabel = targetDurationLabel
        self.coachingCue = coachingCue
        self.isJointModified = isJointModified
        self.jointNote = jointNote
        self.movementPattern = resolvedPattern
        self.phases = (phases?.isEmpty == false ? phases! : profile.phases)
        self.focusMuscles = (focusMuscles?.isEmpty == false ? focusMuscles! : profile.muscles)
        self.tempoLabel = tempoLabel ?? profile.tempo
        self.breathingCue = breathingCue ?? profile.breathing
        self.commonMistake = commonMistake ?? profile.mistake
        self.fixCue = fixCue ?? profile.fix
        self.durationMultiplier = durationMultiplier
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStation = try container.decode(HybridStation.self, forKey: .station)
        let pattern = try container.decodeIfPresent(MovementVisualArchetype.self, forKey: .movementPattern)
            ?? EquipmentSwapEngine.defaultPattern(for: decodedStation)
        let profile = EquipmentSwapEngine.visualProfile(for: pattern)

        id = try container.decode(String.self, forKey: .id)
        station = decodedStation
        equipment = try container.decode(GymEquipmentProfile.self, forKey: .equipment)
        substituteTitle = try container.decode(String.self, forKey: .substituteTitle)
        substituteSpec = try container.decode(String.self, forKey: .substituteSpec)
        targetDurationLabel = try container.decode(String.self, forKey: .targetDurationLabel)
        coachingCue = try container.decode(String.self, forKey: .coachingCue)
        isJointModified = try container.decodeIfPresent(Bool.self, forKey: .isJointModified) ?? false
        jointNote = try container.decodeIfPresent(String.self, forKey: .jointNote)
        movementPattern = pattern
        phases = try container.decodeIfPresent([MovementPhaseGuide].self, forKey: .phases) ?? profile.phases
        focusMuscles = try container.decodeIfPresent([String].self, forKey: .focusMuscles) ?? profile.muscles
        tempoLabel = try container.decodeIfPresent(String.self, forKey: .tempoLabel) ?? profile.tempo
        breathingCue = try container.decodeIfPresent(String.self, forKey: .breathingCue) ?? profile.breathing
        commonMistake = try container.decodeIfPresent(String.self, forKey: .commonMistake) ?? profile.mistake
        fixCue = try container.decodeIfPresent(String.self, forKey: .fixCue) ?? profile.fix
        durationMultiplier = try container.decodeIfPresent(Double.self, forKey: .durationMultiplier) ?? 1.0
    }
}

public enum EquipmentSwapEngine: Sendable {
    struct PatternProfile {
        let muscles: [String]
        let tempo: String
        let breathing: String
        let mistake: String
        let fix: String
        let phases: [MovementPhaseGuide]
    }

    public static func defaultPattern(for station: HybridStation) -> MovementVisualArchetype {
        switch station {
        case .skiErg: .skiPull
        case .sledPush: .sledDrive
        case .sledPull: .sledRopePull
        case .burpeeBroadJump: .burpeeJump
        case .row: .ergRow
        case .farmersCarry: .farmersWalk
        case .sandbagLunges: .walkingLunge
        case .wallBalls: .wallBallThruster
        }
    }

    static func visualProfile(for archetype: MovementVisualArchetype) -> PatternProfile {
        switch archetype {
        case .skiPull:
            return PatternProfile(
                muscles: ["LATS", "ABS", "TRICEPS"],
                tempo: "1-0-2",
                breathing: "Exhale sharply as hands pass ribs",
                mistake: "Pulling only with elbows upright instead of latching torso ribs down.",
                fix: "Reach tall onto slight forefoot, brace core, and hinge hips back as hands sweep thighs.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 REACH", headline: "Tall Catch & High Hands", cue: "Stack ribs over hips with soft knees and relaxed neck at the top of the reach.", alignmentTag: "LONG LATS"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 DRIVE", headline: "Crouch Ribs Down With Lats", cue: "Pull downward through armpits, hinging hips slightly rather than curling bicep-only.", alignmentTag: "CORE LOCK"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 RESET", headline: "Straight-Arm Hand Return", cue: "Finish past pockets, breathe in as arms glide smoothly back overhead.", alignmentTag: "NO SHRUG")
                ]
            )
        case .sledDrive:
            return PatternProfile(
                muscles: ["QUADS", "GLUTES", "CALVES"],
                tempo: "STEADY",
                breathing: "Short rhythmic breaths on every 2 steps",
                mistake: "Pushing with curved lower back or bent elbows bouncing against uprights.",
                fix: "Lock long arms (or rest shoulder close to pad), tilt body ~45°, and take short choppy steps.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 LEAN", headline: "45° Forward Body Line", cue: "Set hands chest-height, straighten arms or brace forearms, align ankles-hips-shoulders.", alignmentTag: "45° LINE"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 PISTON", headline: "Short Rapid Midfoot Steps", cue: "Push the turf behind you using alternating mid-foot strokes without overstriding.", alignmentTag: "FAST FEET"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 FINISH", headline: "Drive Cleanly Past Line", cue: "Keep leaning forward 2 extra steps until your target distance or mark finishes.", alignmentTag: "NO COAST")
                ]
            )
        case .sledRopePull:
            return PatternProfile(
                muscles: ["UPPER BACK", "POSTERIOR", "GRIP"],
                tempo: "1-0-1",
                breathing: "Exhale cleanly on each arm/hip pull",
                mistake: "Rounding the lumbar spine or crossing the heels out of position.",
                fix: "Sink hips low in an athletic mini-squat and let lats + bodyweight do the pulling.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 SIT", headline: "Low Hip Anchor", cue: "Bend knees slightly, chest lifted, feet shoulder-width to anchor your center of gravity.", alignmentTag: "FLAT BACK"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 PULL", headline: "Drive Elbows Past Ribs", cue: "Pull smooth alternating strokes close to center mass; use hook-thumb grip to save forearms.", alignmentTag: "ELBOWS IN"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 RESET", headline: "Reset Feet Without Tangling", cue: "Coil or drop slack cleanly to your dominant side and reset stance balanced.", alignmentTag: "STABLE BOX")
                ]
            )
        case .burpeeJump:
            return PatternProfile(
                muscles: ["GLUTES", "CHEST", "HIP FLEXORS"],
                tempo: "STEADY",
                breathing: "Exhale stepping/snapping up; inhale at plank",
                mistake: "Sinking hips hard into lower back or stepping feet ahead of hand placement.",
                fix: "Control down into plank, step up softly with flat feet behind hands, hop smoothly forward.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 PLANT", headline: "Controlled Drop to Chest", cue: "Lower chest gently to floor inside hands without slamming lumbar spine.", alignmentTag: "PLANK CORE"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 LOAD", headline: "Wide Flat-Foot Step Up", cue: "Step or pop both feet wide behind your hand line so hips load cleanly.", alignmentTag: "BEHIND HANDS"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 HOP", headline: "Even Two-Foot Takeoff", cue: "Swing arms lightly and hop comfortably from both feet together—land softly.", alignmentTag: "SOFT LAND")
                ]
            )
        case .stepBackBurpee:
            return PatternProfile(
                muscles: ["GLUTES", "CORE", "SHOULDERS"],
                tempo: "2-0-2",
                breathing: "Steady nasal/mouth flow; zero breath-holding",
                mistake: "Holding breath or letting hips sag during the step-back transition.",
                fix: "Step one leg back firmly to plank, tighten glutes, then stride forward flat-footed.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 HINGE", headline: "Soft Knee Squat-Down", cue: "Bend knees slightly to plant hands squarely under shoulders.", alignmentTag: "STACK WRISTS"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 STEP", headline: "Alternating Step-Back Plank", cue: "Step left then right into strong plank (lower chest or stay upright on bench).", alignmentTag: "GLUTE BRACE"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 STRIDE", headline: "Wide Step Up & Stand Tall", cue: "Bring one foot wide outside the hand, step the second flat, stand smooth without jumping.", alignmentTag: "ZERO IMPACT")
                ]
            )
        case .ergRow:
            return PatternProfile(
                muscles: ["QUADS", "HIPS", "MID-BACK"],
                tempo: "1-0-2",
                breathing: "Exhale finishing pull; double inhale on recovery",
                mistake: "Opening torso early before legs drive, or hunching over the catch.",
                fix: "Keep strict sequence: Legs push 60%, torso swings to 11 o'clock, arms finish cleanly.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 CATCH", headline: "Vertical Shins, Long Arms", cue: "Reaches forward from hips with shins vertical and heels grounded.", alignmentTag: "SHINS 90°"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 DRIVE", headline: "Legs → Hips → Handle", cue: "Press platform away before swinging hips slightly back to lower ribs.", alignmentTag: "LEGS FIRST"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 RECOVER", headline: "Arms → Hips → Knees Glide", cue: "Extend handle past knees first, tip hips forward, then roll knees smoothly to recover.", alignmentTag: "2:1 RATIO")
                ]
            )
        case .bentRowHinge:
            return PatternProfile(
                muscles: ["LATS", "RHOMBOIDS", "HAMSTRINGS"],
                tempo: "2-1-1",
                breathing: "Exhale pulling elbows back; inhale lowering",
                mistake: "Rounding mid/lower back or jerking weight with momentum.",
                fix: "Brace spine flat or support chest firmly against bench/pad and pull elbows toward hips.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 BRACE", headline: "Long Neutral Spine", cue: "Hinge at hips (or brace chest onto inclined pad) keeping neck neutral.", alignmentTag: "NEUTRAL SPINE"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 SQUEEZE", headline: "Sweep Elbows to Hips", cue: "Pinch shoulder blades down and back, pulling handles toward waist pockets.", alignmentTag: "BACK PACKED"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 LOWER", headline: "Controlled Full Stretch", cue: "Lower smoothly in 2 seconds without letting torso drop or round.", alignmentTag: "2S CONTROL")
                ]
            )
        case .farmersWalk:
            return PatternProfile(
                muscles: ["FOREARMS", "TRAPS", "OBLIQUES"],
                tempo: "BRISK",
                breathing: "Short belly breaths under abdominal brace",
                mistake: "Leaning sideways or shrugging shoulders tightly toward ears.",
                fix: "Pack shoulder blades down, stare 10 ft ahead, and walk quick crisp steps.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 PICK", headline: "Hinge & Brace To Stand", cue: "Squat-hinge with neutral spine to lift bells cleanly off floor.", alignmentTag: "FLAT BACK"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 PACK", headline: "Tall Ribs & Quick Steps", cue: "Pin shoulders away from ears, lock ribcage over pelvis, march fast.", alignmentTag: "NO SWAY"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 PLACE", headline: "Controlled Tidy Set-Down", cue: "Bend hips and knees together to set weights down softly before resting grip.", alignmentTag: "TIDY SET")
                ]
            )
        case .walkingLunge:
            return PatternProfile(
                muscles: ["GLUTES", "QUADS", "CORE"],
                tempo: "2-0-1",
                breathing: "Inhale lowering; exhale driving front heel",
                mistake: "Front knee caving inward or trailing foot walking on a tightrope.",
                fix: "Step hip-width wide (railroad tracks), keep torso upright, drive front heel.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 STEP", headline: "Hip-Width Railroad Stride", cue: "Step forward comfortably hip-width so balance never wobbles.", alignmentTag: "HIP WIDTH"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 DROP", headline: "90/90 Upright Lower", cue: "Drop back knee vertically beneath hip keeping chest stacked tall.", alignmentTag: "TORSO TALL"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 DRIVE", headline: "Stand Smooth Through Heel", cue: "Push through whole front foot and lock hips cleanly at the top.", alignmentTag: "FULL STAND")
                ]
            )
        case .splitSquatStepUp:
            return PatternProfile(
                muscles: ["GLUTES", "VMO QUAD", "BALANCE"],
                tempo: "2-1-1",
                breathing: "Inhale lower slowly; exhale press upward",
                mistake: "Back knee slamming turf or letting front knee collapse past toes.",
                fix: "Split feet cleanly, stay on pain-free partial/parallel depth, and push front heel.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 SPLIT", headline: "Stable Offset Stance", cue: "Place front foot flat ahead or on low step; back heel raised comfortably.", alignmentTag: "TRIPOD FOOT"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 LOWER", headline: "Pain-Free Depth Control", cue: "Lower straight down only as deep as knees track pain-free over mid-toes.", alignmentTag: "KNEE ALIGN"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 PRESS", headline: "Smooth Front-Leg Stand", cue: "Stand cleanly without bouncing at the bottom or twisting hips.", alignmentTag: "ZERO BOUNCE")
                ]
            )
        case .wallBallThruster:
            return PatternProfile(
                muscles: ["QUADS", "DELTS", "CORE"],
                tempo: "1-0-1",
                breathing: "Inhale catch-squat; exhale throwing/pressing",
                mistake: "Pressing with fatigued arms before legs finish standing, or shallow knees.",
                fix: "Catch close to chest, stand powerfully through heels, then float weight overhead.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 CATCH", headline: "Racked High at Collarbone", cue: "Keep elbows forward underneath load so chest never collapses forward.", alignmentTag: "ELBOWS UP"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 SQUAT", headline: "Crease Clean & Balanced", cue: "Sit hips back and down between heels with weight grounded through whole foot.", alignmentTag: "HIP < KNEE"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 THRUST", headline: "Snap Hips → Fluid Press", cue: "Accelerate out of bottom so leg momentum launches arms upward effortlessly.", alignmentTag: "HIP DRIVE")
                ]
            )
        case .boxGobletSquat:
            return PatternProfile(
                muscles: ["QUADS", "GLUTES", "UPPER BACK"],
                tempo: "2-1-1",
                breathing: "Inhale lowering to box; exhale standing strong",
                mistake: "Dropping abruptly onto bench or rounding chest forward.",
                fix: "Tap bench lightly at thigh-parallel with braced core, then drive straight back up.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 BRACE", headline: "Goblet / Chest Hold", cue: "Cup light weight tight at sternum (or hands prayer-style) with tall chest.", alignmentTag: "TALL CHEST"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 TAP", headline: "Controlled Bench Tap", cue: "Push knees comfortably outward and lightly kiss box at parallel depth.", alignmentTag: "BOX PARALLEL"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 STAND", headline: "Drive Through Heels Tall", cue: "Stand smoothly without relaxing core tension on the bench.", alignmentTag: "KNEE SAFE")
                ]
            )
        case .wallSitCrawl:
            return PatternProfile(
                muscles: ["QUADS", "SHOULDERS", "ABS"],
                tempo: "ISOMETRIC",
                breathing: "Slow steady exhales during wall hold",
                mistake: "Holding breath or letting hips sink higher than safe comfort angle.",
                fix: "Press lower back flat into wall, breathe calmly, then crawl with knees hovering tight.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 STACK", headline: "Spine Pressed Flat to Wall", cue: "Set feet forward comfortably so shins stay vertical and knees feel zero pinch.", alignmentTag: "SHINS VERTICAL"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 HOLD", headline: "Calm Isometric Burn", cue: "Hold steady quad tension while relaxing shoulders and jaw.", alignmentTag: "RELAX JAW"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 CRAWL", headline: "Tight Core Hand-Foot Steps", cue: "Move opposite hand & foot gently keeping hips level to horizon.", alignmentTag: "LEVEL HIPS")
                ]
            )
        case .plankCoreFlow:
            return PatternProfile(
                muscles: ["ABS", "OBLIQUES", "SCAPULAE"],
                tempo: "2-0-2",
                breathing: "Continuous short exhales; never hold breath",
                mistake: "Swinging hips left-to-right on taps or sagging beltline toward floor.",
                fix: "Widen feet slightly, squeeze glutes, and tap slowly like balancing a cup on your back.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 ALIGN", headline: "Head-to-Heel Straight Line", cue: "Stack shoulders over wrists/elbows and tuck tailbone slightly.", alignmentTag: "RIBS DOWN"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 STABILIZE", headline: "Anti-Rotation Freeze", cue: "Shift minimally to keep pelvis completely square to the ground.", alignmentTag: "QUIET HIPS"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 FLOW", headline: "Reset Crisp Breath & March", cue: "Transition cleanly into tall march without collapsing posture.", alignmentTag: "TALL POSTURE")
                ]
            )
        case .gluteBridgePull:
            return PatternProfile(
                muscles: ["GLUTES", "HAMSTRINGS", "MID-BACK"],
                tempo: "2-1-2",
                breathing: "Exhale lifting hips / pinching scapulae",
                mistake: "Overarching the lower back to force extra hip height.",
                fix: "Tuck ribs toward pelvis and squeeze glutes cleanly to straight knee-hip-shoulder line.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 SET", headline: "Heels Close, Ribs Down", cue: "Lie with knees bent, feet flat, lower back resting gently on mat.", alignmentTag: "RIBS TUCKED"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 BRIDGE", headline: "Squeeze Glutes to Straight Line", cue: "Drive through heels to align knee, hip, and shoulder without flaring ribs.", alignmentTag: "GLUTE LOCK"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 RETRACT", headline: "Lower & Squeeze Shoulder Blades", cue: "Lower calmly in 2s and pinch shoulder blades cleanly during upper-back reps.", alignmentTag: "SPINE SAFE")
                ]
            )
        case .cardioStepMarch:
            return PatternProfile(
                muscles: ["AEROBIC BASE", "CALVES", "HIPS"],
                tempo: "RHYTHM",
                breathing: "Conversational 2-in / 2-out nasal rhythm",
                mistake: "Sprinting out of control early and spiking HR above Zone 3–4.",
                fix: "Set an effortless metronome rhythm with soft landings and smooth arm pump.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 POSTURE", headline: "Tall Crown & Soft Knees", cue: "Keep gaze horizontal and land softly under center of mass.", alignmentTag: "QUIET FOOT"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 RHYTHM", headline: "Conversational Cadence", cue: "Match arm swing to comfortable Zone 2–3 leg tempo.", alignmentTag: "STEADY HR"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 TRANSITION", headline: "Smooth Breath Reset", cue: "Exhale long on final 15s to bring heart rate down for your next block.", alignmentTag: "RECOVER FAST")
                ]
            )
        }
    }

    public static func swap(
        for station: HybridStation,
        equipment: GymEquipmentProfile,
        division: RaceDivision,
        useMetric: Bool = true,
        activeJoints: [JointCheckArea] = []
    ) -> StationEquipmentSwap {
        let jointSet = Set(activeJoints.filter { $0 != .allGood })
        let base = baseSwap(for: station, equipment: equipment, division: division, useMetric: useMetric)

        let kneesSore = jointSet.contains(.knees) || jointSet.contains(.calvesAchilles)
        let backSore = jointSet.contains(.lowerBack)
        let shouldersSore = jointSet.contains(.shoulders)

        if jointSet.isEmpty {
            return base
        }

        switch station {
        case .skiErg:
            if shouldersSore {
                switch equipment {
                case .officialHyrox, .commercialGym:
                    return StationEquipmentSwap(
                        id: "1-\(equipment.rawValue)-shldr",
                        station: station, equipment: equipment,
                        substituteTitle: "Low-Impact Row or Elliptical (No Overhead)",
                        substituteSpec: "3:30–4:30 Zone 3–4 cardio",
                        targetDurationLabel: "3:30–4:30",
                        coachingCue: "Keep hands below collarbone to protect shoulders while matching aerobic demand.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Below-shoulder cardio swap",
                        movementPattern: .ergRow,
                        durationMultiplier: 1.05
                    )
                case .homeDumbbells:
                    return StationEquipmentSwap(
                        id: "1-home-shldr",
                        station: station, equipment: equipment,
                        substituteTitle: "Brisk Step-Ups + Fast Tempo March",
                        substituteSpec: "3:15–4:00 rhythmic low-impact step",
                        targetDurationLabel: "3:30",
                        coachingCue: "Keep arms relaxed at ribs and let legs drive steady Zone 3 cardio.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Zero shoulder loading",
                        movementPattern: kneesSore ? .cardioStepMarch : .splitSquatStepUp,
                        durationMultiplier: 1.0
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "1-park-shldr",
                        station: station, equipment: equipment,
                        substituteTitle: "Brisk Power March + Gentle Shadow Jab",
                        substituteSpec: "3 × 60s steady march / 15s easy",
                        targetDurationLabel: "3:30",
                        coachingCue: "Keep elbows tucked below shoulder line; swing smoothly from hips.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Park-safe shoulder relief",
                        movementPattern: .cardioStepMarch,
                        durationMultiplier: 1.0
                    )
                }
            }
            if backSore {
                switch equipment {
                case .officialHyrox:
                    return StationEquipmentSwap(
                        id: "1-off-back",
                        station: station, equipment: equipment,
                        substituteTitle: "Upright Tall-Torso SkiErg (No Deep Hinge)",
                        substituteSpec: base.substituteSpec,
                        targetDurationLabel: base.targetDurationLabel,
                        coachingCue: "Keep ribcage stacked vertically and use gentle arm/tricep speed rather than deep lower-back flexion.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Neutral-spine pull stroke",
                        movementPattern: .skiPull
                    )
                case .commercialGym:
                    return StationEquipmentSwap(
                        id: "1-comm-back",
                        station: station, equipment: equipment,
                        substituteTitle: "Tall-Torso Cable Lat Pulldown + AirBike",
                        substituteSpec: "3 × 15 pulldowns + 2:00 upright bike",
                        targetDurationLabel: "3:30–4:15",
                        coachingCue: "Stay tall against a pad without forward spinal rounding.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Vertical spine posture",
                        movementPattern: .cardioStepMarch,
                        durationMultiplier: 1.05
                    )
                case .homeDumbbells, .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "1-\(equipment.rawValue)-back",
                        station: station, equipment: equipment,
                        substituteTitle: "Tall Posture Shadow Boxing + High Knee March",
                        substituteSpec: "3 × 60s steady · upright ribs",
                        targetDurationLabel: "3:30",
                        coachingCue: "Skip deep hip swings to give your lower back full relief while keeping HR steady.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Hinge-free cardio block",
                        movementPattern: .cardioStepMarch
                    )
                }
            }

        case .sledPush:
            if kneesSore || backSore || shouldersSore {
                switch equipment {
                case .officialHyrox, .commercialGym:
                    if backSore || shouldersSore {
                        return StationEquipmentSwap(
                            id: "2-\(equipment.rawValue)-spine",
                            station: station, equipment: equipment,
                            substituteTitle: equipment == .officialHyrox ? "Lighter Sled Push (70% Load) or Upright Bike" : "Supported Leg Press or Upright Spin Climb",
                            substituteSpec: useMetric ? "4 × 30s crisp drive (pain-free tension)" : "4 × 30s crisp drive (pain-free tension)",
                            targetDurationLabel: "2:45–3:30",
                            coachingCue: "Support upper torso cleanly without hunching shoulders or rounding lumbar spine.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Reduced axial & shoulder load",
                            movementPattern: .cardioStepMarch,
                            durationMultiplier: 1.0
                        )
                    } else {
                        return StationEquipmentSwap(
                            id: "2-\(equipment.rawValue)-knee",
                            station: station, equipment: equipment,
                            substituteTitle: "High-Resistance Upright Bike or Light Glute Walk",
                            substituteSpec: "4 × 30s moderate gear climb (smooth pedal circles)",
                            targetDurationLabel: "2:45–3:30",
                            coachingCue: "Build leg power evenly with zero jarring impact or deep knee compression.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Low knee-shear leg drive",
                            movementPattern: .cardioStepMarch
                        )
                    }
                case .homeDumbbells:
                    return StationEquipmentSwap(
                        id: "2-home-joint",
                        station: station, equipment: equipment,
                        substituteTitle: backSore ? "Glute Bridges + Low Step-Ups" : "Shallow Step-Ups (Bodyweight or Light DBs)",
                        substituteSpec: "3 × 16 alternating reps (controlled tempo)",
                        targetDurationLabel: "2:45–3:30",
                        coachingCue: "Use smooth pain-free depth and keep shins vertical.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Controlled range leg work",
                        movementPattern: backSore ? .gluteBridgePull : .splitSquatStepUp
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "2-park-joint",
                        station: station, equipment: equipment,
                        substituteTitle: kneesSore ? "Glute Bridges + Isometric Wall Hold (Shallow)" : "45° Wall Sit + Upright Incline March",
                        substituteSpec: "3 × 30s shallow hold + 30s crisp march",
                        targetDurationLabel: "2:45",
                        coachingCue: "Keep knee angle comfortable above 90° and avoid shoulder weight-bearing crawls.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Impact-free quad endurance",
                        movementPattern: kneesSore ? .gluteBridgePull : .wallSitCrawl
                    )
                }
            }

        case .sledPull:
            if backSore || shouldersSore {
                switch equipment {
                case .officialHyrox, .commercialGym:
                    return StationEquipmentSwap(
                        id: "3-\(equipment.rawValue)-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Chest-Supported Cable or Machine Row (Short Stroke)",
                        substituteSpec: "4 × 15 controlled pulls · Light/Mod",
                        targetDurationLabel: "3:00–3:45",
                        coachingCue: "Anchor chest firmly to keep lower back neutral and keep elbows close to ribs below shoulder line.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Supported spine & neutral shoulder",
                        movementPattern: .bentRowHinge
                    )
                case .homeDumbbells:
                    return StationEquipmentSwap(
                        id: "3-home-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Incline-Bench Supported DB Row or Band Pull-Aparts",
                        substituteSpec: "4 × 15 gentle controlled reps",
                        targetDurationLabel: "3:00–3:45",
                        coachingCue: "Rest torso on an inclined surface or couch edge to take 100% shear off your lower back.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Spine-braced pulling",
                        movementPattern: .bentRowHinge
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "3-park-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Glute Bridges + Low-Elbow Standing Scapular Pinch",
                        substituteSpec: "3 × 15 Bridges + 20 W-Scap Squeezes",
                        targetDurationLabel: "3:00",
                        coachingCue: "Keep arms low by your ribs (avoid overhead Y-reaches) and squeeze shoulder blades softly.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Floor & upright back activation",
                        movementPattern: .gluteBridgePull
                    )
                }
            }

        case .burpeeBroadJump:
            if kneesSore || backSore || shouldersSore {
                if shouldersSore {
                    return StationEquipmentSwap(
                        id: "4-\(equipment.rawValue)-shldr",
                        station: station, equipment: equipment,
                        substituteTitle: "Hands-Elevated Incline Step-Up + Crisp Step Forward",
                        substituteSpec: useMetric ? "50–70 m (or 25 clean reps on bench/wall)" : "55–75 yd (or 25 clean reps on bench/wall)",
                        targetDurationLabel: base.targetDurationLabel,
                        coachingCue: "Elevate hands on a bench/box and avoid floor drops to take heavy load off shoulders and lower back.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Elevated zero-impact step-burpee",
                        movementPattern: .stepBackBurpee,
                        durationMultiplier: 1.05
                    )
                }
                return StationEquipmentSwap(
                    id: "4-\(equipment.rawValue)-knee",
                    station: station, equipment: equipment,
                    substituteTitle: "Step-Back Burpee + Big Step Forward",
                    substituteSpec: useMetric ? "50–75 m (Zero Jump Impact)" : "55–80 yd (Zero Jump Impact)",
                    targetDurationLabel: base.targetDurationLabel,
                    coachingCue: "Step one foot back at a time and stride smoothly forward without hopping to shield knees, Achilles & spine.",
                    isJointModified: true,
                    jointNote: "Joint Shield: Zero-impact jump swap",
                    movementPattern: .stepBackBurpee,
                    durationMultiplier: 1.05
                )
            }

        case .row:
            if backSore || kneesSore {
                switch equipment {
                case .officialHyrox, .commercialGym:
                    return StationEquipmentSwap(
                        id: "5-\(equipment.rawValue)-joint",
                        station: station, equipment: equipment,
                        substituteTitle: backSore ? "Upright BikeErg or Incline Brisk Walk" : "Short-Stroke Row (Soft Knee Catch) or Upright Bike",
                        substituteSpec: "3:30–4:15 smooth Zone 3–4 cardio",
                        targetDurationLabel: "3:45–4:15",
                        coachingCue: "Stay upright with zero rounded lumbar flexion or forced deep knee flexion.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Spine & knee-friendly erg",
                        movementPattern: .cardioStepMarch
                    )
                case .homeDumbbells:
                    return StationEquipmentSwap(
                        id: "5-home-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Low Step-Ups (or Chest-Supported Slow Band Rows)",
                        substituteSpec: "3:30–4:00 steady low-impact aerobic flow",
                        targetDurationLabel: "3:45",
                        coachingCue: "Skip bent-over rows and deep steps; keep torso stacked tall.",
                        isJointModified: true,
                        jointNote: "Joint Shield: No spinal hinge or jumping",
                        movementPattern: .cardioStepMarch
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "5-park-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Fast Upright Power March (No Jumping Jacks)",
                        substituteSpec: "3:30–4:00 crisp Zone 3 march",
                        targetDurationLabel: "3:45",
                        coachingCue: "Pump arms sharply in rhythm with soft steps—zero jumping impact on knees or calves.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Jump-free aerobic march",
                        movementPattern: .cardioStepMarch
                    )
                }
            }

        case .farmersCarry:
            if backSore || shouldersSore {
                switch equipment {
                case .officialHyrox, .commercialGym, .homeDumbbells:
                    let lightSpec = useMetric
                        ? "2 × 60s Moderate Suitcase/Light Carry (5–12 kg)"
                        : "2 × 60s Moderate Suitcase/Light Carry (12–25 lb)"
                    return StationEquipmentSwap(
                        id: "6-\(equipment.rawValue)-joint",
                        station: station, equipment: equipment,
                        substituteTitle: shouldersSore ? "Hands-Free Brisk Hill Walk or Light Belt/Vest Walk" : "Light Alternating Suitcase Carry (50% Weight)",
                        substituteSpec: shouldersSore ? "2:00 brisk upright walk" : lightSpec,
                        targetDurationLabel: "2:00",
                        coachingCue: "Avoid heavy shoulder traction and spine shear—brace tall and switch sides frequently.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Decompressed spine & shoulder",
                        movementPattern: shouldersSore ? .cardioStepMarch : .farmersWalk
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "6-park-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Standing Dead-Bug Hold + Crisp Posture March",
                        substituteSpec: "2 × 45s upright brace + 60s tall march",
                        targetDurationLabel: "2:00",
                        coachingCue: "Avoid plank weight-bearing on sore shoulders/back while still training trunk endurance.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Shoulder & spine-free core brace",
                        movementPattern: .cardioStepMarch
                    )
                }
            }

        case .sandbagLunges:
            if kneesSore || backSore {
                switch equipment {
                case .officialHyrox, .commercialGym, .homeDumbbells:
                    let spec = (equipment == .officialHyrox || equipment == .commercialGym)
                        ? "40 controlled step-ups or shallow split squats"
                        : "40 slow bodyweight / light side-held split squats"
                    return StationEquipmentSwap(
                        id: "7-\(equipment.rawValue)-joint",
                        station: station, equipment: equipment,
                        substituteTitle: backSore ? "Low Step-Ups (Arms Free or Light DBs at Sides)" : "Shallow Box Step-Ups or Split Squats",
                        substituteSpec: spec,
                        targetDurationLabel: "3:15–4:00",
                        coachingCue: backSore
                            ? "Unload the spine completely—keep weight off shoulders and step tall."
                            : "Work in your pain-free range and drive smoothly through the whole front foot.",
                        isJointModified: true,
                        jointNote: backSore ? "Joint Shield: Unloaded neutral spine" : "Joint Shield: Knee-safe step/split range",
                        movementPattern: .splitSquatStepUp,
                        durationMultiplier: 0.95
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "7-park-joint",
                        station: station, equipment: equipment,
                        substituteTitle: kneesSore ? "Glute Bridges + Shallow Assisted Split Squats" : "Bodyweight Low Bench Step-Ups",
                        substituteSpec: "3 × 14 smooth reps per side",
                        targetDurationLabel: "3:15",
                        coachingCue: "Use a park bench/rail for balance if knees are tender; zero sandbag spinal load.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Bodyweight leg control",
                        movementPattern: kneesSore ? .gluteBridgePull : .splitSquatStepUp
                    )
                }
            }

        case .wallBalls:
            if kneesSore || shouldersSore || backSore {
                // Compose combined constraints carefully: NEVER prescribe overhead press if shouldersSore!
                let spec: String = switch equipment {
                case .officialHyrox, .commercialGym, .homeDumbbells:
                    shouldersSore
                        ? (useMetric ? "50–75 reps · Light Goblet Box Squat (4–8 kg)" : "50–75 reps · Light Goblet Box Squat (8–18 lb)")
                        : (useMetric ? "50–75 reps · Light DB Box Thrusters (4–8 kg)" : "50–75 reps · Light DB Box Thrusters (8–18 lb)")
                case .bodyweightPark:
                    shouldersSore ? "50–60 Pain-Free Air/Box Squats (Hands at Chest)" : "50–60 Crisp Air Squats + Chest Reach"
                }

                if shouldersSore {
                    return StationEquipmentSwap(
                        id: "8-\(equipment.rawValue)-shldr",
                        station: station, equipment: equipment,
                        substituteTitle: kneesSore ? "Shallow Box Squat (Hands at Chest, No Press)" : "Chest-Hold Squat to Parallel (No Overhead Press)",
                        substituteSpec: spec,
                        targetDurationLabel: "3:15–4:15",
                        coachingCue: "Keep elbows tucked at chest height and pause lightly at parallel—zero overhead pressing.",
                        isJointModified: true,
                        jointNote: kneesSore ? "Joint Shield: Knee + shoulder safe squat" : "Joint Shield: Zero overhead shoulder stress",
                        movementPattern: .boxGobletSquat,
                        durationMultiplier: 0.92
                    )
                } else if kneesSore {
                    return StationEquipmentSwap(
                        id: "8-\(equipment.rawValue)-knee",
                        station: station, equipment: equipment,
                        substituteTitle: equipment == .bodyweightPark ? "Shallow Chair/Bench Squat + Reach" : "Box Goblet Squat to Light Press",
                        substituteSpec: spec,
                        targetDurationLabel: "3:15–4:15",
                        coachingCue: "Stop cleanly at comfortable bench/chair height without crashing deep on sore knees or tendons.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Controlled depth box squat",
                        movementPattern: .boxGobletSquat,
                        durationMultiplier: 0.95
                    )
                } else {
                    // lowerBack sore only
                    return StationEquipmentSwap(
                        id: "8-\(equipment.rawValue)-back",
                        station: station, equipment: equipment,
                        substituteTitle: equipment == .bodyweightPark ? "Upright Wall-Supported Bodyweight Squats" : "Supported Box Squat + Light Chest Press",
                        substituteSpec: spec,
                        targetDurationLabel: "3:15–4:15",
                        coachingCue: "Brace ribs down and avoid lumbar butt-wink at the bottom of each rep.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Spine-friendly squat depth",
                        movementPattern: .boxGobletSquat,
                        durationMultiplier: 0.95
                    )
                }
            }
        }

        return base
    }

    public static func allSwaps(
        for station: HybridStation,
        division: RaceDivision,
        useMetric: Bool = true,
        activeJoints: [JointCheckArea] = []
    ) -> [StationEquipmentSwap] {
        GymEquipmentProfile.allCases.map {
            swap(for: station, equipment: $0, division: division, useMetric: useMetric, activeJoints: activeJoints)
        }
    }

    public static func adaptPlan(
        _ plan: RacePlan,
        equipment: GymEquipmentProfile,
        activeJoints: [JointCheckArea],
        useMetric: Bool
    ) -> RacePlan {
        let jointSet = Set(activeJoints.filter { $0 != .allGood })
        let hasJointFlags = !jointSet.isEmpty
        guard equipment != .officialHyrox || hasJointFlags else {
            return plan
        }
        let kneesOrAchilles = jointSet.contains(.knees) || jointSet.contains(.calvesAchilles)

        var updated = plan
        updated.segments = plan.segments.map { seg in
            if seg.kind.isRun && kneesOrAchilles {
                return RaceSegmentPlan(
                    id: seg.id,
                    order: seg.order,
                    kind: seg.kind,
                    title: "Low-Impact Cardio",
                    specLabel: useMetric ? "Brisk Walk / Bike · 1 km eq" : "Brisk Walk / Bike · 0.62 mi eq",
                    distanceMeters: seg.distanceMeters,
                    targetDuration: seg.targetDuration,
                    baselinePaceSecPerKm: seg.baselinePaceSecPerKm,
                    compromisedPenaltySecPerKm: seg.compromisedPenaltySecPerKm,
                    isCustomOverride: seg.isCustomOverride
                )
            }
            guard let station = seg.kind.stationValue else { return seg }
            let adapted = swap(
                for: station,
                equipment: equipment,
                division: plan.division,
                useMetric: useMetric,
                activeJoints: activeJoints
            )
            let scaledTarget = seg.isCustomOverride ? seg.targetDuration : max(30, (seg.targetDuration * adapted.durationMultiplier).rounded())
            return RaceSegmentPlan(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: adapted.substituteTitle,
                specLabel: adapted.substituteSpec,
                distanceMeters: seg.distanceMeters,
                targetDuration: scaledTarget,
                baselinePaceSecPerKm: seg.baselinePaceSecPerKm,
                compromisedPenaltySecPerKm: seg.compromisedPenaltySecPerKm,
                isCustomOverride: seg.isCustomOverride
            )
        }
        updated.goalSeconds = updated.segments.reduce(0) { $0 + $1.targetDuration }
        if updated.category == .officialRaceSim || updated.category == .trainingBrick {
            updated.category = .adaptedGym
        }
        return updated
    }

    private static func baseSwap(
        for station: HybridStation,
        equipment: GymEquipmentProfile,
        division: RaceDivision,
        useMetric: Bool
    ) -> StationEquipmentSwap {
        let officialSpec = division.stationSpec(for: station, useMetric: useMetric)
        if equipment == .officialHyrox {
            return StationEquipmentSwap(
                id: "\(station.rawValue)-official",
                station: station,
                equipment: equipment,
                substituteTitle: station.displayName,
                substituteSpec: officialSpec,
                targetDurationLabel: "3:00–4:30",
                coachingCue: "Train with official division setup and smooth transitions.",
                movementPattern: defaultPattern(for: station)
            )
        }

        switch (station, equipment) {
        // 1. SkiErg
        case (.skiErg, .commercialGym):
            return StationEquipmentSwap(
                id: "1-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Straight-Arm Cable Pulldown + Row",
                substituteSpec: useMetric ? "4 × 20 pulldowns + 500 m Row" : "4 × 20 pulldowns + 550 yd Row",
                targetDurationLabel: "3:30–4:30",
                coachingCue: "Keep elbows long and crunch ribs down to mimic SkiErg core + lat power.",
                movementPattern: .skiPull,
                durationMultiplier: 1.05
            )
        case (.skiErg, .homeDumbbells):
            return StationEquipmentSwap(
                id: "1-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "High-Band Pullovers or Skier Swings",
                substituteSpec: "3 × 45s brisk band pulls or light DB swings",
                targetDurationLabel: "3:00–4:00",
                coachingCue: "Snap hips and keep arms long to raise heart rate smoothly.",
                movementPattern: .skiPull,
                durationMultiplier: 0.95
            )
        case (.skiErg, .bodyweightPark):
            return StationEquipmentSwap(
                id: "1-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Plank Pull-Throughs + Fast Inchworms",
                substituteSpec: "3 rounds · 45s work / 20s rest",
                targetDurationLabel: "3:15",
                coachingCue: "Drive through lats and core without redlining your arms.",
                movementPattern: .plankCoreFlow,
                durationMultiplier: 0.95
            )

        // 2. Sled Push
        case (.sledPush, .commercialGym):
            return StationEquipmentSwap(
                id: "2-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Deadmill Push (Treadmill OFF) + Step-Ups",
                substituteSpec: "4 × 20s Deadmill Drive + 20 Step-Ups",
                targetDurationLabel: "2:30–3:30",
                coachingCue: "Turn treadmill OFF, lean forward at 45°, and drive short quick steps.",
                movementPattern: .sledDrive,
                durationMultiplier: 1.05
            )
        case (.sledPush, .homeDumbbells):
            return StationEquipmentSwap(
                id: "2-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Dumbbell Front-Rack Walk / Split Squats",
                substituteSpec: useMetric ? "3 × 16 steps · Moderate DBs (10–15 kg)" : "3 × 16 steps · Moderate DBs (22–35 lb)",
                targetDurationLabel: "2:45–3:30",
                coachingCue: "Slow 2-second lowering phase builds exact quad drive for the sled.",
                movementPattern: .splitSquatStepUp,
                durationMultiplier: 1.10
            )
        case (.sledPush, .bodyweightPark):
            return StationEquipmentSwap(
                id: "2-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Tempo Wall Sit + Low Hill Bear Crawl",
                substituteSpec: useMetric ? "3 rounds · 30s Wall Sit + 20 m Crawl" : "3 rounds · 30s Wall Sit + 22 yd Crawl",
                targetDurationLabel: "2:45",
                coachingCue: "Burn out the quads safely with zero impact, then walk out tall.",
                movementPattern: .wallSitCrawl,
                durationMultiplier: 1.05
            )

        // 3. Sled Pull
        case (.sledPull, .commercialGym):
            return StationEquipmentSwap(
                id: "3-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Seated Cable Row (Hand-Over-Hand or Dual)",
                substituteSpec: "4 × 15–20 strong pulls",
                targetDurationLabel: "3:00–4:00",
                coachingCue: "Lean back slightly with legs braced and pull using hips and lats, not just biceps.",
                movementPattern: .sledRopePull,
                durationMultiplier: 1.0
            )
        case (.sledPull, .homeDumbbells):
            return StationEquipmentSwap(
                id: "3-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Bent-Over Dumbbell Rows + RDLs",
                substituteSpec: "3 × 15 Rows + 12 Hip Hinges",
                targetDurationLabel: "3:00–3:45",
                coachingCue: "Feel hamstrings, glutes, and upper back work together—save grip with hook thumb lock.",
                movementPattern: .bentRowHinge,
                durationMultiplier: 1.0
            )
        case (.sledPull, .bodyweightPark):
            return StationEquipmentSwap(
                id: "3-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Glute Bridges + Prone Superman Pulls",
                substituteSpec: "3 × 15 Glute Bridges + 15 W-Squeezes",
                targetDurationLabel: "3:00",
                coachingCue: "Squeeze shoulder blades back cleanly while keeping glutes engaged.",
                movementPattern: .gluteBridgePull,
                durationMultiplier: 0.95
            )

        // 4. Burpee Broad Jump
        case (.burpeeBroadJump, .commercialGym), (.burpeeBroadJump, .homeDumbbells), (.burpeeBroadJump, .bodyweightPark):
            return StationEquipmentSwap(
                id: "4-\(equipment.rawValue)", station: station, equipment: equipment,
                substituteTitle: "Step-Up Burpee Broad Jump (or Big Step)",
                substituteSpec: useMetric ? "40–80 m (or 25–40 clean reps)" : "45–85 yd (or 25–40 clean reps)",
                targetDurationLabel: "3:30–5:00",
                coachingCue: "Same move works anywhere! Step one foot up at a time to save heart rate and calves.",
                movementPattern: .stepBackBurpee,
                durationMultiplier: 1.05
            )

        // 5. Row
        case (.row, .commercialGym):
            return StationEquipmentSwap(
                id: "5-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Rowing Machine (or AirBike / Elliptical)",
                substituteSpec: useMetric ? "1,000 m Row (or 3:45 steady cardio)" : "1,100 yd Row (or 3:45 steady cardio)",
                targetDurationLabel: "3:45–4:30",
                coachingCue: "Push legs first, lean slightly back, then finish with the handle at lower ribs.",
                movementPattern: .ergRow,
                durationMultiplier: 1.0
            )
        case (.row, .homeDumbbells):
            return StationEquipmentSwap(
                id: "5-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Steady Step-Ups + Bent Dumbbell Rows",
                substituteSpec: "4 min continuous low-impact flow",
                targetDurationLabel: "4:00",
                coachingCue: "Keep breathing deep and steady to replicate 4-minute aerobic pacing.",
                movementPattern: .bentRowHinge,
                durationMultiplier: 1.0
            )
        case (.row, .bodyweightPark):
            return StationEquipmentSwap(
                id: "5-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Fast Brisk Step-Ups / Power March",
                substituteSpec: "3:30–4:00 Zone 3–4 cardio block",
                targetDurationLabel: "3:45",
                coachingCue: "Hold steady rhythm for the full interval before heading back to your next walk/run.",
                movementPattern: .cardioStepMarch,
                durationMultiplier: 0.95
            )

        // 6. Farmers Carry
        case (.farmersCarry, .commercialGym):
            return StationEquipmentSwap(
                id: "6-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Heavy Dumbbell or Kettlebell Walk",
                substituteSpec: useMetric ? "200 m (or 2:00 walk with moderate weights)" : "220 yd (or 2:00 walk with moderate weights)",
                targetDurationLabel: "1:45–2:30",
                coachingCue: "Stand tall, shoulders back away from ears, and take short fast steps.",
                movementPattern: .farmersWalk,
                durationMultiplier: 1.05
            )
        case (.farmersCarry, .homeDumbbells):
            return StationEquipmentSwap(
                id: "6-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Dumbbell or Loaded Backpack Carry",
                substituteSpec: "2 × 60s brisk carry (loop around room/hall)",
                targetDurationLabel: "2:00",
                coachingCue: "If using a single kettlebell/bag, switch hands at 30 seconds to build core stability.",
                movementPattern: .farmersWalk,
                durationMultiplier: 1.15
            )
        case (.farmersCarry, .bodyweightPark):
            return StationEquipmentSwap(
                id: "6-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "High Plank Shoulder Taps + Tall Posture March",
                substituteSpec: "2 × 45s Plank + 60s tall posture march",
                targetDurationLabel: "2:00",
                coachingCue: "Trains the exact trunk brace and upper-back stamina needed for race carries.",
                movementPattern: .plankCoreFlow,
                durationMultiplier: 1.15
            )

        // 7. Sandbag Lunges
        case (.sandbagLunges, .commercialGym):
            return StationEquipmentSwap(
                id: "7-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Dumbbell Walking Lunges (or Light Barbell)",
                substituteSpec: useMetric ? "50–100 m · Light/Mod DBs (8–16 kg)" : "55–110 yd · Light/Mod DBs (18–35 lb)",
                targetDurationLabel: "3:30–4:45",
                coachingCue: "Keep chest proud and kiss the back knee lightly on every step.",
                movementPattern: .walkingLunge,
                durationMultiplier: 1.0
            )
        case (.sandbagLunges, .homeDumbbells):
            return StationEquipmentSwap(
                id: "7-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Goblet Reverse or Walking Lunges (or Backpack)",
                substituteSpec: "3 × 20 alternating steps",
                targetDurationLabel: "3:30–4:30",
                coachingCue: "Reverse lunges are friendlier on the knees while building strong legs.",
                movementPattern: .splitSquatStepUp,
                durationMultiplier: 1.0
            )
        case (.sandbagLunges, .bodyweightPark):
            return StationEquipmentSwap(
                id: "7-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Bodyweight Alternating Reverse Lunges",
                substituteSpec: "40–60 total alternating steps",
                targetDurationLabel: "3:30",
                coachingCue: "Take soft steps back, keep front shin upright, and stand all the way tall.",
                movementPattern: .splitSquatStepUp,
                durationMultiplier: 0.95
            )

        // 8. Wall Balls
        case (.wallBalls, .commercialGym):
            return StationEquipmentSwap(
                id: "8-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Light Dumbbell or Med-Ball Thrusters",
                substituteSpec: useMetric ? "50–100 reps · Light pair (4–8 kg)" : "50–100 reps · Light pair (8–18 lb)",
                targetDurationLabel: "3:30–5:00",
                coachingCue: "Squat smoothly, stand fast, and let your hips drive the press overhead.",
                movementPattern: .wallBallThruster,
                durationMultiplier: 1.0
            )
        case (.wallBalls, .homeDumbbells):
            return StationEquipmentSwap(
                id: "8-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Dumbbell Squat-to-Press (Thrusters)",
                substituteSpec: "5 sets of 10–15 reps (10s breathers)",
                targetDurationLabel: "3:45–5:00",
                coachingCue: "Break into small comfortable sets before your shoulders fatigue.",
                movementPattern: .wallBallThruster,
                durationMultiplier: 1.05
            )
        case (.wallBalls, .bodyweightPark):
            return StationEquipmentSwap(
                id: "8-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Air Squat + Overhead Reach",
                substituteSpec: "60–80 crisp squats in sets of 15",
                targetDurationLabel: "3:45",
                coachingCue: "Reach hands overhead on every stand-up to train breathing under leg burn.",
                movementPattern: .boxGobletSquat,
                durationMultiplier: 0.95
            )

        default:
            return StationEquipmentSwap(
                id: "\(station.rawValue)-\(equipment.rawValue)",
                station: station,
                equipment: equipment,
                substituteTitle: station.displayName,
                substituteSpec: officialSpec,
                targetDurationLabel: "3:30",
                coachingCue: "Move at a controlled, steady effort.",
                movementPattern: defaultPattern(for: station)
            )
        }
    }
}
