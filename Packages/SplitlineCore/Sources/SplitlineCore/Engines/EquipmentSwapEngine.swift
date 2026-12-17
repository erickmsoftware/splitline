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
    case reverseLunge
    case dumbbellThruster
    case airSquatReach
    case inclineBurpeeStep
    case uprightBikeDrive
    case bearCrawl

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
        case .reverseLunge: "REVERSE LUNGE"
        case .dumbbellThruster: "DB THRUSTER"
        case .airSquatReach: "AIR SQUAT + REACH"
        case .inclineBurpeeStep: "INCLINE STEP BURPEE"
        case .uprightBikeDrive: "UPRIGHT BIKE DRIVE"
        case .bearCrawl: "QUADRUPED CRAWL"
        }
    }
}

public enum VariationPropStyle: String, Codable, CaseIterable, Hashable, Sendable {
    case skiErgTower
    case cablePulldown
    case resistanceBand
    case prowlerSled
    case deadmillTreadmill
    case sledRope
    case ergRower
    case kettlebells
    case dumbbells
    case sandbag
    case wallBallRig
    case plyoBox
    case inclineBench
    case stationaryBike
    case wallSurface
    case floorMat
    case bodyweightNone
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

public struct StationVariationOption: Identifiable, Hashable, Sendable {
    public let id: String
    public let categoryTag: String
    public let equipment: GymEquipmentProfile
    public let jointFlags: [JointCheckArea]
    public let swap: StationEquipmentSwap

    public init(
        id: String,
        categoryTag: String,
        equipment: GymEquipmentProfile,
        jointFlags: [JointCheckArea],
        swap: StationEquipmentSwap
    ) {
        self.id = id
        self.categoryTag = categoryTag
        self.equipment = equipment
        self.jointFlags = jointFlags
        self.swap = swap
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
    public let propStyle: VariationPropStyle
    public let phases: [MovementPhaseGuide]
    public let focusMuscles: [String]
    public let tempoLabel: String
    public let breathingCue: String
    public let breathingShortLabel: String
    public let commonMistake: String
    public let fixCue: String
    public let setupChecklist: String
    public let scalingTip: String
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
        propStyle: VariationPropStyle? = nil,
        phases: [MovementPhaseGuide]? = nil,
        focusMuscles: [String]? = nil,
        tempoLabel: String? = nil,
        breathingCue: String? = nil,
        breathingShortLabel: String? = nil,
        commonMistake: String? = nil,
        fixCue: String? = nil,
        setupChecklist: String? = nil,
        scalingTip: String? = nil,
        durationMultiplier: Double = 1.0
    ) {
        let resolvedPattern = movementPattern ?? EquipmentSwapEngine.defaultPattern(for: station)
        let resolvedProp = propStyle ?? EquipmentSwapEngine.defaultPropStyle(for: resolvedPattern, equipment: equipment)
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
        self.propStyle = resolvedProp
        self.phases = (phases?.isEmpty == false ? phases! : profile.phases)
        self.focusMuscles = (focusMuscles?.isEmpty == false ? focusMuscles! : profile.muscles)
        self.tempoLabel = tempoLabel ?? profile.tempo
        self.breathingCue = breathingCue ?? profile.breathing
        self.breathingShortLabel = breathingShortLabel ?? profile.breathingShort
        self.commonMistake = commonMistake ?? profile.mistake
        self.fixCue = fixCue ?? profile.fix
        self.setupChecklist = setupChecklist ?? profile.setup
        self.scalingTip = scalingTip ?? profile.scaling
        self.durationMultiplier = durationMultiplier
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStation = try container.decode(HybridStation.self, forKey: .station)
        let decodedEquipment = try container.decode(GymEquipmentProfile.self, forKey: .equipment)
        let pattern = try container.decodeIfPresent(MovementVisualArchetype.self, forKey: .movementPattern)
            ?? EquipmentSwapEngine.defaultPattern(for: decodedStation)
        let resolvedProp = try container.decodeIfPresent(VariationPropStyle.self, forKey: .propStyle)
            ?? EquipmentSwapEngine.defaultPropStyle(for: pattern, equipment: decodedEquipment)
        let profile = EquipmentSwapEngine.visualProfile(for: pattern)

        id = try container.decode(String.self, forKey: .id)
        station = decodedStation
        equipment = decodedEquipment
        substituteTitle = try container.decode(String.self, forKey: .substituteTitle)
        substituteSpec = try container.decode(String.self, forKey: .substituteSpec)
        targetDurationLabel = try container.decode(String.self, forKey: .targetDurationLabel)
        coachingCue = try container.decode(String.self, forKey: .coachingCue)
        isJointModified = try container.decodeIfPresent(Bool.self, forKey: .isJointModified) ?? false
        jointNote = try container.decodeIfPresent(String.self, forKey: .jointNote)
        movementPattern = pattern
        propStyle = resolvedProp
        phases = try container.decodeIfPresent([MovementPhaseGuide].self, forKey: .phases) ?? profile.phases
        focusMuscles = try container.decodeIfPresent([String].self, forKey: .focusMuscles) ?? profile.muscles
        tempoLabel = try container.decodeIfPresent(String.self, forKey: .tempoLabel) ?? profile.tempo
        breathingCue = try container.decodeIfPresent(String.self, forKey: .breathingCue) ?? profile.breathing
        breathingShortLabel = try container.decodeIfPresent(String.self, forKey: .breathingShortLabel) ?? profile.breathingShort
        commonMistake = try container.decodeIfPresent(String.self, forKey: .commonMistake) ?? profile.mistake
        fixCue = try container.decodeIfPresent(String.self, forKey: .fixCue) ?? profile.fix
        setupChecklist = try container.decodeIfPresent(String.self, forKey: .setupChecklist) ?? profile.setup
        scalingTip = try container.decodeIfPresent(String.self, forKey: .scalingTip) ?? profile.scaling
        durationMultiplier = try container.decodeIfPresent(Double.self, forKey: .durationMultiplier) ?? 1.0
    }
}

public enum EquipmentSwapEngine: Sendable {
    struct PatternProfile {
        let muscles: [String]
        let tempo: String
        let breathing: String
        let breathingShort: String
        let mistake: String
        let fix: String
        let setup: String
        let scaling: String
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

    public static func defaultPropStyle(
        for pattern: MovementVisualArchetype,
        equipment: GymEquipmentProfile = .officialHyrox
    ) -> VariationPropStyle {
        switch pattern {
        case .skiPull:
            switch equipment {
            case .officialHyrox: return .skiErgTower
            case .commercialGym: return .cablePulldown
            case .homeDumbbells: return .resistanceBand
            case .bodyweightPark: return .bodyweightNone
            }
        case .sledDrive:
            return equipment == .commercialGym ? .deadmillTreadmill : .prowlerSled
        case .sledRopePull:
            return equipment == .commercialGym ? .cablePulldown : .sledRope
        case .burpeeJump, .stepBackBurpee, .airSquatReach, .cardioStepMarch, .bearCrawl:
            return .bodyweightNone
        case .inclineBurpeeStep:
            return .inclineBench
        case .ergRow:
            return .ergRower
        case .uprightBikeDrive:
            return .stationaryBike
        case .bentRowHinge:
            return equipment == .commercialGym ? .inclineBench : .dumbbells
        case .farmersWalk:
            return equipment == .officialHyrox ? .kettlebells : .dumbbells
        case .walkingLunge:
            return equipment == .officialHyrox ? .sandbag : .dumbbells
        case .reverseLunge:
            return equipment == .bodyweightPark ? .bodyweightNone : .dumbbells
        case .splitSquatStepUp:
            return .plyoBox
        case .wallBallThruster:
            return .wallBallRig
        case .dumbbellThruster:
            return .dumbbells
        case .boxGobletSquat:
            return .plyoBox
        case .wallSitCrawl:
            return .wallSurface
        case .plankCoreFlow, .gluteBridgePull:
            return .floorMat
        }
    }

    static func visualProfile(for archetype: MovementVisualArchetype) -> PatternProfile {
        switch archetype {
        case .skiPull:
            return PatternProfile(
                muscles: ["LATS", "ABS", "TRICEPS"],
                tempo: "1-0-2",
                breathing: "Exhale sharply as hands pass ribs; inhale smoothly overhead",
                breathingShort: "EXHALE ON PULL",
                mistake: "Pulling only with bent elbows while squatting knees deeply toward toes.",
                fix: "Reach tall onto slight forefoot, brace core, and hinge hips back as hands sweep thighs.",
                setup: "Stand one foot-length back from erg frame, damper 5–6, feet hip-width flat on mat.",
                scaling: "Lower damper 1–2 notches or use 35–38 spm rhythm with brief 3 s shakeouts at 500 m.",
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
                breathing: "Short rhythmic breaths on every 2 steps without breath-holding",
                breathingShort: "2-STEP RHYTHM",
                mistake: "Standing tall with arched lumbar spine or bouncing elbows against uprights.",
                fix: "Lock long arms (or rest shoulders close to pad), tilt body ~45°, and take short choppy steps.",
                setup: "Set hands chest-height on uprights, stagger back foot, pre-brace core before weight moves.",
                scaling: "Trim 15–20% sled plates for turnover drills or pause 5 s strictly at each turn line.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 LEAN", headline: "45° Forward Body Line", cue: "Set hands chest-height, lock straight arms or brace forearms, align ankles-hips-shoulders.", alignmentTag: "45° LINE"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 PISTON", headline: "Short Rapid Midfoot Steps", cue: "Push the turf behind you using alternating mid-foot strokes without overstriding.", alignmentTag: "FAST FEET"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 FINISH", headline: "Drive Cleanly Past Line", cue: "Keep leaning forward 2 extra steps until the entire front sled plate clears the line.", alignmentTag: "NO COAST")
                ]
            )
        case .sledRopePull:
            return PatternProfile(
                muscles: ["UPPER BACK", "POSTERIOR", "GRIP"],
                tempo: "1-0-1",
                breathing: "Exhale cleanly on each arm/hip pull; reset lungs between lanes",
                breathingShort: "EXHALE ON PULL",
                mistake: "Standing stiff-legged with a rounded lower back or stepping outside the box.",
                fix: "Sink hips low in an athletic mini-squat and let lats + bodyweight walk-backs pull the load.",
                setup: "Stand near front of box gripping thick rope with relaxed hook-thumb hold, feet hip-width.",
                scaling: "Pull faster 6 m micro-bursts with 4 s grip shakes, or drop weight to keep lumbar flat.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 SIT", headline: "Low Hip Anchor", cue: "Bend knees slightly, chest lifted, both feet well inside the box to anchor center of mass.", alignmentTag: "FLAT BACK"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 PULL", headline: "Drive Elbows Past Ribs", cue: "Pull alternating hand-over-hand strokes close to sternum using lats and body weight.", alignmentTag: "ELBOWS IN"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 RESET", headline: "Sweep Slack Cleanly", cue: "Drop slack rope to one clear side off your shoes and re-anchor balanced before next pull.", alignmentTag: "STABLE BOX")
                ]
            )
        case .burpeeJump:
            return PatternProfile(
                muscles: ["GLUTES", "CHEST", "HIP FLEXORS"],
                tempo: "STEADY",
                breathing: "Inhale down to plank; exhale standing up and launching forward",
                breathingShort: "EXHALE ON RISE",
                mistake: "Sinking lower back hard into floor or stepping feet ahead of hand placement.",
                fix: "Brace plank smoothly down, step feet wide behind your hand line, then hop softly forward.",
                setup: "Track a flat lane ahead; keep feet shoulder-width so every step-up lands stable behind hands.",
                scaling: "Switch from double-foot snap-up to alternating step-up before every broad jump to keep HR < Z5.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 PLANT", headline: "Controlled Drop to Chest", cue: "Lower chest gently to floor inside hands without slamming lumbar spine.", alignmentTag: "PLANK CORE"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 LOAD", headline: "Wide Flat-Foot Step Up", cue: "Bring both feet flat behind your hand line so hips load cleanly for launch.", alignmentTag: "BEHIND HANDS"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 HOP", headline: "Even Two-Foot Takeoff", cue: "Swing arms forward and leap softly from both feet together, absorbing through bent knees.", alignmentTag: "SOFT LAND")
                ]
            )
        case .stepBackBurpee:
            return PatternProfile(
                muscles: ["GLUTES", "CORE", "SHOULDERS"],
                tempo: "2-0-2",
                breathing: "Steady continuous flow: exhale stepping up, inhale standing tall",
                breathingShort: "STEADY NASAL",
                mistake: "Holding breath or letting pelvis sag during the step-back plank transition.",
                fix: "Step one foot back firmly to braced plank, squeeze glutes, then stride forward flat-footed.",
                setup: "Use an open floor mat or grass patch; place hands directly beneath shoulders with spread fingers.",
                scaling: "Skip floor push-up and step straight from high plank to wide lunge stance if wrists or heart rate spike.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 HINGE", headline: "Soft Knee Squat-Down", cue: "Bend knees cleanly to plant palms squarely under shoulders without rounding low back.", alignmentTag: "STACK WRISTS"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 STEP", headline: "Alternating Step-Back Plank", cue: "Step left then right into strong braced plank keeping ribs tucked and glutes engaged.", alignmentTag: "GLUTE BRACE"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 STRIDE", headline: "Wide Step Up & Stand Tall", cue: "Step each foot flat wide outside hands, exhale smoothly upright with zero jump shock.", alignmentTag: "ZERO IMPACT")
                ]
            )
        case .ergRow:
            return PatternProfile(
                muscles: ["QUADS", "HIPS", "MID-BACK"],
                tempo: "1-0-2",
                breathing: "Exhale finishing leg-hip drive; double inhale gliding forward on recovery",
                breathingShort: "1:2 DRIVE/RECOVER",
                mistake: "Opening torso early or bending arms before knees extend on the drive.",
                fix: "Keep strict sequence: Legs push 60%, torso swings to 11 o'clock, arms finish cleanly.",
                setup: "Set damper 4–6, align strap over widest ball of foot so heels lift just slightly at catch.",
                scaling: "Hold 24–26 spm smooth steady rhythm; wait cleanly for 0 m before unstrapping feet.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 CATCH", headline: "Vertical Shins, Long Arms", cue: "Reach forward from hips with vertical shins, flat back, and relaxed grip.", alignmentTag: "SHINS 90°"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 DRIVE", headline: "Legs → Hips → Handle", cue: "Drive platform away with quads before swinging torso slightly back and pulling to sternum.", alignmentTag: "LEGS FIRST"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 RECOVER", headline: "Arms → Hips → Knees Glide", cue: "Extend handle past knees first, tip hips forward, then roll seat calmly in 2× recovery time.", alignmentTag: "2:1 RATIO")
                ]
            )
        case .bentRowHinge:
            return PatternProfile(
                muscles: ["LATS", "RHOMBOIDS", "HAMSTRINGS"],
                tempo: "2-1-1",
                breathing: "Exhale sweeping elbows toward hips; inhale lowering with control",
                breathingShort: "EXHALE ON ROW",
                mistake: "Rounding mid/lower spine or shrugging weights up toward ears with momentum.",
                fix: "Brace flat spine (or lean chest onto inclined bench) and pull elbows smoothly toward pockets.",
                setup: "Set feet hip-width, unlock knees 15°, push hips back to 45° hinge (or chest onto incline pad).",
                scaling: "Drop dumbbell load by 2–4 kg (5–10 lb) per hand or rest chest on bench to eliminate lumbar strain.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 BRACE", headline: "Long Neutral Spine Hang", cue: "Hold flat torso hinge or chest-supported incline with arms long and shoulder blades set.", alignmentTag: "NEUTRAL SPINE"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 SQUEEZE", headline: "Sweep Elbows to Hips", cue: "Pinch shoulder blades down and back, pulling weights toward waist pockets for a 1 s pause.", alignmentTag: "BACK PACKED"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 LOWER", headline: "2-Second Controlled Stretch", cue: "Lower smoothly in 2 seconds keeping ribs braced and lumbar flat.", alignmentTag: "2S CONTROL")
                ]
            )
        case .farmersWalk:
            return PatternProfile(
                muscles: ["FOREARMS", "TRAPS", "OBLIQUES"],
                tempo: "BRISK",
                breathing: "Short belly breaths under abdominal brace; never hold breath under load",
                breathingShort: "BRACED BELLY BREATH",
                mistake: "Letting weights swing into knees or shrugging shoulders tightly toward ears.",
                fix: "Pack shoulder blades down, stare 10 ft ahead, and take quick crisp midfoot steps.",
                setup: "Stand centered between bells, squat-hinge cleanly to grip thick handles dead center.",
                scaling: "Break into planned 40–50 m blocks with a 5 s controlled set-down before grip reaches failure.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 PICK", headline: "Deadlift-Hinge Clean Pick", cue: "Tighten core and stand tall with neutral spine—never twist torso lifting off floor.", alignmentTag: "FLAT BACK"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 PACK", headline: "Tall Ribs & Crisp Gait", cue: "Depress shoulders down away from ears, lock ribcage over pelvis, march fast without sway.", alignmentTag: "NO SWAY"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 PLACE", headline: "Controlled Tidy Set-Down", cue: "Bend hips and knees together to set both weights quietly before shaking out forearms.", alignmentTag: "TIDY SET")
                ]
            )
        case .walkingLunge:
            return PatternProfile(
                muscles: ["GLUTES", "QUADS", "CORE"],
                tempo: "2-0-1",
                breathing: "Inhale stepping forward & lowering; exhale driving front heel upright",
                breathingShort: "EXHALE STANDING UP",
                mistake: "Folding chest forward onto thigh or walking on a narrow tightrope line.",
                fix: "Step hip-width wide (railroad tracks), keep torso upright, drive front heel cleanly.",
                setup: "Center load evenly over upper traps (or hold dumbbells at sides), toes straight forward.",
                scaling: "Switch load to sides or reduce stride depth slightly on tired late-race legs.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 STEP", headline: "Hip-Width Railroad Stride", cue: "Step smoothly hip-width wide so pelvis and front knee stay rock solid.", alignmentTag: "HIP WIDTH"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 DROP", headline: "90/90 Upright Lower", cue: "Lower trailing knee gently toward turf with vertical front shin and stacked ribs.", alignmentTag: "TORSO TALL"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 DRIVE", headline: "Push Front Heel to Stand", cue: "Exhale driving through full front foot and bring trailing leg smoothly through.", alignmentTag: "FULL STAND")
                ]
            )
        case .splitSquatStepUp:
            return PatternProfile(
                muscles: ["GLUTES", "VMO QUAD", "BALANCE"],
                tempo: "2-1-1",
                breathing: "Inhale lowering smoothly; exhale driving front heel to top",
                breathingShort: "EXHALE ON DRIVE",
                mistake: "Pushing off trailing toe behind you or letting chest dive forward.",
                fix: "Plant whole lead foot cleanly on step/floor, keep torso tall, press strictly through front heel.",
                setup: "Choose low 20–30 cm (8–12 in) box or shallow split stance where front shin stays vertical.",
                scaling: "Start bodyweight near a wall or bench rail for light balance before adding light dumbbells.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 PLANT", headline: "Whole Foot Anchored Flat", cue: "Set lead foot squarely flat with vertical shin and chest stacked upright.", alignmentTag: "TRIPOD FOOT"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 DRIVE", headline: "Front-Leg Controlled Lift", cue: "Press cleanly through front heel without springing off trailing calf or twisting pelvis.", alignmentTag: "KNEE ALIGN"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 LOWER", headline: "2-Second Soft Descent", cue: "Control hips straight back down in 2 s keeping front knee quiet over mid-toes.", alignmentTag: "ZERO BOUNCE")
                ]
            )
        case .wallBallThruster:
            return PatternProfile(
                muscles: ["QUADS", "DELTS", "CORE"],
                tempo: "1-0-1",
                breathing: "Inhale absorbing squat; exhale forcefully launching ball upward",
                breathingShort: "EXHALE ON THROW",
                mistake: "Stopping shallow above knee parallel or holding elbows too low away from chest.",
                fix: "Catch tight at collarbone with high elbows, drop crease below knee, then launch from legs.",
                setup: "Measure toes ~20 cm (8 in) from wall, elbows tucked under ball, target lined overhead.",
                scaling: "Use planned micro-sets (10–15 reps + 5 s rest) before arms slow down squat speed.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 CATCH", headline: "High Rack & Soft Elbows", cue: "Absorb ball neatly at chest height with forearms vertical underneath load.", alignmentTag: "ELBOWS UP"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 SQUAT", headline: "Crease Cleanly Below Knee", cue: "Sit hips smoothly between heels with full foot grounded until hip breaks parallel.", alignmentTag: "HIP < KNEE"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 THRUST", headline: "Snap Hips → Target Hit", cue: "Drive powerfully out of bottom so leg momentum launches ball smoothly to center bullseye.", alignmentTag: "HIP DRIVE")
                ]
            )
        case .boxGobletSquat:
            return PatternProfile(
                muscles: ["QUADS", "GLUTES", "UPPER BACK"],
                tempo: "2-1-1",
                breathing: "Inhale lowering smoothly to box; exhale standing tall through heels",
                breathingShort: "EXHALE STANDING UP",
                mistake: "Plopping abruptly onto bench or pitching heels up off floor.",
                fix: "Hold tall chest, tap box lightly for 1 count without relaxing tension, then drive heels down.",
                setup: "Set bench/box at knee or slightly above-parallel height, feet shoulder-width turned slightly out.",
                scaling: "Elevate box with one folded pad if knees feel stiff, or keep hands at chest with zero external weight.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 SET", headline: "Tall Chest Stance & Brace", cue: "Pack elbows down in front of ribs with heels grounded and core softly braced.", alignmentTag: "TALL CHEST"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 TAP", headline: "2-Second Controlled Box Kiss", cue: "Push hips back gently to kiss bench without plopping or dropping torso forward.", alignmentTag: "BOX CONTROL"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 STAND", headline: "Exhale & Drive Vertical", cue: "Push evenly through whole midfoot and squeeze glutes cleanly at full upright lock.", alignmentTag: "KNEE SAFE")
                ]
            )
        case .wallSitCrawl:
            return PatternProfile(
                muscles: ["QUADS", "CORE", "GLUTES"],
                tempo: "ISOMETRIC",
                breathing: "Slow steady exhales during wall hold; zero breath-holding",
                breathingShort: "CALM STEADY BREATH",
                mistake: "Tucking heels close to wall so knees shift painfully over toes.",
                fix: "Walk feet forward until shins are vertical and press lower back flat against the wall.",
                setup: "Press back flat into sturdy wall, step heels forward 45–55 cm (18–22 in) to ~100°–110° knee comfort.",
                scaling: "Slide 5 cm higher up wall for 100° pain-free knee angle, or hold shorter 20 s isometric sets.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 STACK", headline: "Lower Back Pressed to Wall", cue: "Press lumbar flush into wall with heels flat and vertical shins directly under knees.", alignmentTag: "SHINS VERTICAL"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 HOLD", headline: "Calm Isometric Quad Burn", cue: "Keep shoulders relaxed away from ears and hold even breath cadence for full set.", alignmentTag: "RELAX JAW"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 STEP OUT", headline: "Smooth Shakeout Transition", cue: "Press palms gently against thighs to stand smoothly and march in place 10 seconds.", alignmentTag: "CALM EXIT")
                ]
            )
        case .plankCoreFlow:
            return PatternProfile(
                muscles: ["ABS", "OBLIQUES", "SCAPULAE"],
                tempo: "2-0-2",
                breathing: "Continuous quiet exhales through pursed lips; never hold breath",
                breathingShort: "CONTINUOUS BREATH",
                mistake: "Piking hips high or rocking beltline side-to-side on every shoulder tap.",
                fix: "Widen feet slightly, squeeze glutes, and imagine balancing a water bottle on your lower back.",
                setup: "Stack wrists cleanly beneath shoulders on floor/mat, feet slightly wider than hip-width.",
                scaling: "Elevate hands onto bench or drop softly to knees while maintaining rigid ear-to-hip line.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 ALIGN", headline: "Head-to-Heel Straight Line", cue: "Stack shoulders directly over wrists, tuck pelvis gently, and push floor away.", alignmentTag: "RIBS DOWN"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 TAP", headline: "Anti-Rotation Shoulder Tap", cue: "Press opposite palm firmly into mat while tapping shoulder softly without hip sway.", alignmentTag: "QUIET HIPS"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 MARCH", headline: "Walk-Up to Tall Posture", cue: "Step cleanly back toward feet or switch arms calmly while keeping ribs stacked.", alignmentTag: "TALL POSTURE")
                ]
            )
        case .gluteBridgePull:
            return PatternProfile(
                muscles: ["GLUTES", "HAMSTRINGS", "MID-BACK"],
                tempo: "2-1-2",
                breathing: "Exhale driving heels & hips up; inhale lowering calmly to mat",
                breathingShort: "EXHALE AT TOP",
                mistake: "Flaring ribs upward and overarching the lumbar spine at lockout.",
                fix: "Tuck ribs toward pelvis and squeeze glutes cleanly until knee-hip-shoulder forms a straight line.",
                setup: "Lie on mat with knees bent 90°, heels hip-width flat near glutes, palms resting beside hips.",
                scaling: "Pause 2 s at top glute squeeze or perform single-leg bridges cleanly once bilateral feels easy.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 SET", headline: "Heels Planted, Ribs Tucked", cue: "Rest shoulder blades flat on mat with feet grounded and pelvis gently braced.", alignmentTag: "RIBS TUCKED"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 BRIDGE", headline: "Drive Heels to Straight Line", cue: "Push through heels to lift hips smoothly until knee, hip, and shoulder align cleanly.", alignmentTag: "GLUTE LOCK"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 LOWER", headline: "2-Second Controlled Descent", cue: "Unroll spine softly back to mat keeping core tension without letting knees cave.", alignmentTag: "SPINE SAFE")
                ]
            )
        case .cardioStepMarch:
            return PatternProfile(
                muscles: ["AEROBIC BASE", "CALVES", "HIPS"],
                tempo: "RHYTHM",
                breathing: "Conversational 2-in / 2-out nasal or relaxed mouth rhythm",
                breathingShort: "2-IN · 2-OUT",
                mistake: "Slouching upper back or stomping hard into heels every step.",
                fix: "Stand tall through crown of head, pump bent elbows crisply, and land softly mid-foot.",
                setup: "Use open turf, treadmill belt, or indoor floor space; keep gaze 5 m ahead.",
                scaling: "Lower knee lift height for Zone 2 recovery, or increase arm drive cadence to hit Zone 3–4 HR.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 POSTURE", headline: "Tall Crown & Soft Knees", cue: "Stack ears, ribs, and hips vertically while driving first knee cleanly waist-high.", alignmentTag: "QUIET FOOT"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 RHYTHM", headline: "Alternating Arm-Leg Cadence", cue: "Pump opposite elbow forward smoothly at steady Zone 2–3 aerobic pace.", alignmentTag: "STEADY HR"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 RESET", headline: "Smooth Breath Downshift", cue: "Exhale long over final 15 seconds to drop heart rate cleanly before next block.", alignmentTag: "RECOVER FAST")
                ]
            )
        case .reverseLunge:
            return PatternProfile(
                muscles: ["GLUTES", "QUADS", "CORE"],
                tempo: "2-0-1",
                breathing: "Inhale stepping back smoothly; exhale pushing front heel tall",
                breathingShort: "EXHALE ON DRIVE",
                mistake: "Losing balance on a tightrope or leaning chest steeply forward over knee.",
                fix: "Step straight back hip-width with vertical front shin and soft rear-knee hover or tap.",
                setup: "Hold light dumbbells at sides or goblet-racked at sternum (or hands free on hips) hip-width apart.",
                scaling: "Lightly tap wall/chair for balance and stop at pain-free 3/4 depth on sore knees.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 STEP BACK", headline: "Hip-Width Controlled Reach", cue: "Step one foot smoothly behind you on railroad tracks keeping front shin upright.", alignmentTag: "SHIN VERTICAL"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 LOWER", headline: "Balanced 90/90 Split Drop", cue: "Lower trailing knee smoothly toward ground with proud upright chest.", alignmentTag: "KNEE SAFE"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 DRIVE", headline: "Press Through Front Heel", cue: "Exhale pushing whole front foot down to return standing tall and switch legs.", alignmentTag: "GLUTE POWER")
                ]
            )
        case .dumbbellThruster:
            return PatternProfile(
                muscles: ["QUADS", "SHOULDERS", "CORE"],
                tempo: "1-0-1",
                breathing: "Inhale lowering into squat; exhale pressing bells overhead at top",
                breathingShort: "EXHALE ON PRESS",
                mistake: "Overarching lower back overhead or letting dumbbells drop elbows forward.",
                fix: "Keep dumbbell heads resting lightly at shoulders, squat deep, and let leg drive launch bells.",
                setup: "Clean two light dumbbells onto front of shoulders with elbows pointed slightly forward.",
                scaling: "Perform 10–12 rep micro-sets with 10 s rest, or drop weight to keep squat fluid.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 RACK", headline: "Clean Front-Rack Posture", cue: "Rest dumbbells softly on front delts with stacked ribs and vertical torso.", alignmentTag: "FRONT RACK"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 SQUAT", headline: "Balanced Below-Parallel Depth", cue: "Drop hips cleanly below knee crease while keeping elbows lifted high.", alignmentTag: "HIP < KNEE"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 THRUST", headline: "Leg Drive to Overhead Lock", cue: "Snap hips upright and punch dumbbells straight over ears without flaring ribs.", alignmentTag: "STACKED LOCK")
                ]
            )
        case .airSquatReach:
            return PatternProfile(
                muscles: ["QUADS", "GLUTES", "THORACIC"],
                tempo: "2-0-1",
                breathing: "Inhale descending smoothly; exhale standing tall and reaching high",
                breathingShort: "EXHALE ON REACH",
                mistake: "Lifting heels off ground or rushing shallow half-squats.",
                fix: "Counterbalance arms forward in bottom squat, keep whole foot planted, reach tall standing up.",
                setup: "Stand shoulder-width with toes turned ~15° outward on flat ground or park turf.",
                scaling: "Break into crisp sets of 15 with 5 s breathers or narrow depth slightly if hips tighten.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 SET", headline: "Balanced Shoulder-Width Stance", cue: "Root big toe, pinky toe, and heel before unlocking hips smoothly backward.", alignmentTag: "TRIPOD FOOT"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 SQUAT", headline: "Depth + Forward Arm Balance", cue: "Reach hands forward at chest level as hips sink below knees with tall spine.", alignmentTag: "FULL DEPTH"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 REACH", headline: "Stand Strong & Overhead Reach", cue: "Drive through heels and sweep long arms overhead to open chest and reset breath.", alignmentTag: "FULL EXTEND")
                ]
            )
        case .inclineBurpeeStep:
            return PatternProfile(
                muscles: ["CORE", "GLUTES", "ARMS"],
                tempo: "2-0-2",
                breathing: "Steady exhales stepping up and driving stride forward",
                breathingShort: "STEADY BREATH",
                mistake: "Dropping hips downward toward bench or slapping palms carelessly.",
                fix: "Grip bench edge firmly with braced abs, step quietly back and forth, then stride forward.",
                setup: "Place sturdy plyo box or park bench securely at mid-thigh height facing flat lane.",
                scaling: "Use higher wall/rail elevation to drop wrist and shoulder pressure near zero.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 PLANT", headline: "Grip Elevated Bench Firmly", cue: "Set hands shoulder-width on sturdy bench edge with elbows unlocked and shoulders packed.", alignmentTag: "ELEVATED SAFE"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 STEP", headline: "Incline Plank Step-Back", cue: "Step both feet cleanly back into straight incline plank without letting beltline dip.", alignmentTag: "PLANK LINE"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 STRIDE", headline: "Crisp Step-In & Forward Walk", cue: "Step feet smoothly toward bench base and stand tall with brisk controlled forward stride.", alignmentTag: "ZERO IMPACT")
                ]
            )
        case .uprightBikeDrive:
            return PatternProfile(
                muscles: ["QUADS", "GLUTES", "AEROBIC"],
                tempo: "85 RPM",
                breathing: "Deep rhythmic belly breaths across smooth 360° pedal circles",
                breathingShort: "DEEP RHYTHMIC",
                mistake: "Hunching spine over handlebars or stomping pedals with toe-pointed ankles.",
                fix: "Adjust saddle to hip height, keep light hands on bars, and push evenly around full pedal circle.",
                setup: "Set saddle so knee holds 25°–30° bend at bottom stroke; dial moderate gear for 80–90 RPM.",
                scaling: "Drop resistance 2 clicks while spinning faster (90 RPM) to spare sore knees or calves.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 TOP", headline: "Neutral Spine & Top Push", cue: "Rest hands lightly on bars with relaxed neck and drive knee cleanly over ball of foot.", alignmentTag: "UPRIGHT BACK"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 DRIVE", headline: "Full Midfoot Power Stroke", cue: "Press smoothly downward through heel-midfoot level rather than pointing toes steeply.", alignmentTag: "SMOOTHER CIRCLE"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 SWEEP", headline: "Light Upstroke Pull-Back", cue: "Scrape foot gently backward at bottom of stroke so opposite leg takes over seamlessly.", alignmentTag: "NO BOUNCE")
                ]
            )
        case .bearCrawl:
            return PatternProfile(
                muscles: ["QUADS", "SHOULDERS", "CORE"],
                tempo: "CONTROLLED",
                breathing: "Steady quiet nasal/mouth flow under tight trunk brace",
                breathingShort: "STEADY BRACE",
                mistake: "Piking hips high into down-dog or rocking hips dramatically side to side.",
                fix: "Hover shins 5 cm (2 in) parallel to turf and advance opposite hand and foot simultaneously.",
                setup: "Start in tabletop with wrists under shoulders, knees under hips, toes tucked firmly.",
                scaling: "Crawl short 10 m shuttles with 5 s tall standing shakeouts between sets.",
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 HOVER", headline: "5 cm Tabletop Shin Hover", cue: "Lift both knees just off turf keeping shins level and spine flat like a table.", alignmentTag: "LOW HIPS"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 STEP L/R", headline: "Opposite Hand & Foot Reach", cue: "Advance left hand and right knee softly together with small 20 cm steps.", alignmentTag: "CONTRALATERAL"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 STEP R/L", headline: "Level Pelvis Switch", cue: "Switch smoothly to right hand and left foot keeping head neutral between shoulders.", alignmentTag: "QUIET TORSO")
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
                    if backSore {
                        return StationEquipmentSwap(
                            id: "1-\(equipment.rawValue)-shldr-back",
                            station: station, equipment: equipment,
                            substituteTitle: "Upright BikeErg (Hands Low, Tall Back)",
                            substituteSpec: "3:30–4:30 Zone 3–4 upright spin",
                            targetDurationLabel: "3:30–4:30",
                            coachingCue: "Keep hands relaxed below shoulders and torso tall to spare both shoulders and lower back.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Upright zero-hinge & zero-overhead cardio",
                            movementPattern: .uprightBikeDrive,
                            propStyle: .stationaryBike,
                            durationMultiplier: 1.05
                        )
                    }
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
                        propStyle: .ergRower,
                        durationMultiplier: 1.05
                    )
                case .homeDumbbells:
                    let useMarch = kneesSore || backSore
                    return StationEquipmentSwap(
                        id: "1-home-shldr",
                        station: station, equipment: equipment,
                        substituteTitle: useMarch ? "Brisk Upright Tempo March" : "Low Step-Ups + Tempo March",
                        substituteSpec: "3:15–4:00 rhythmic low-impact step",
                        targetDurationLabel: "3:30",
                        coachingCue: "Keep arms relaxed at ribs and let legs drive steady Zone 3 cardio.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Zero shoulder loading",
                        movementPattern: useMarch ? .cardioStepMarch : .splitSquatStepUp,
                        propStyle: useMarch ? .bodyweightNone : .plyoBox,
                        durationMultiplier: 1.0
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "1-park-shldr",
                        station: station, equipment: equipment,
                        substituteTitle: "Brisk Power March + Relaxed Elbow Swing",
                        substituteSpec: "3 × 60s steady march / 15s easy",
                        targetDurationLabel: "3:30",
                        coachingCue: "Keep elbows tucked below shoulder line; drive crisp smooth Zone 3 rhythm.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Park-safe shoulder relief",
                        movementPattern: .cardioStepMarch,
                        propStyle: .bodyweightNone,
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
                        coachingCue: "Keep ribcage stacked vertically and use crisp arm/tricep speed rather than deep lower-back flexion.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Neutral-spine pull stroke",
                        movementPattern: .skiPull,
                        propStyle: .skiErgTower,
                        setupChecklist: "Stand closer to erg mast (20 cm / 8 in), soften knees slightly, keep beltline tall.",
                        scalingTip: "Drop damper to 4–5 and limit stroke finish cleanly at pocket height."
                    )
                case .commercialGym:
                    return StationEquipmentSwap(
                        id: "1-comm-back",
                        station: station, equipment: equipment,
                        substituteTitle: "Upright AirBike + Seated Tall Lat Pulldown",
                        substituteSpec: "2:30 upright spin + 3 × 15 tall pulldowns",
                        targetDurationLabel: "3:30–4:15",
                        coachingCue: "Stay stacked upright against seat/pad without forward lumbar rounding.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Vertical spine posture",
                        movementPattern: .uprightBikeDrive,
                        propStyle: .stationaryBike,
                        durationMultiplier: 1.05
                    )
                case .homeDumbbells, .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "1-\(equipment.rawValue)-back",
                        station: station, equipment: equipment,
                        substituteTitle: "Tall Posture High-Knee March + Elbow Pump",
                        substituteSpec: "3 × 60s steady · upright ribs",
                        targetDurationLabel: "3:30",
                        coachingCue: "Skip deep hip hinges to give your lower back full relief while keeping heart rate steady.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Hinge-free cardio block",
                        movementPattern: .cardioStepMarch,
                        propStyle: .bodyweightNone
                    )
                }
            }

        case .sledPush:
            if kneesSore || backSore || shouldersSore {
                switch equipment {
                case .officialHyrox, .commercialGym:
                    if kneesSore {
                        return StationEquipmentSwap(
                            id: "2-\(equipment.rawValue)-knee",
                            station: station, equipment: equipment,
                            substituteTitle: "High-Resistance Upright Bike (Smooth Spin)",
                            substituteSpec: "4 × 30s moderate gear climb (90 RPM circles)",
                            targetDurationLabel: "2:45–3:30",
                            coachingCue: "Build leg power evenly with zero jarring turf stops or deep knee compression.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Low knee-shear leg drive",
                            movementPattern: .uprightBikeDrive,
                            propStyle: .stationaryBike
                        )
                    } else {
                        return StationEquipmentSwap(
                            id: "2-\(equipment.rawValue)-spine",
                            station: station, equipment: equipment,
                            substituteTitle: "Upright Heavy Spin Climb (Low Bars)",
                            substituteSpec: "4 × 30s crisp seated torque (pain-free tension)",
                            targetDurationLabel: "2:45–3:30",
                            coachingCue: "Stay tall in saddle with relaxed shoulders so lumbar spine never rounds under load.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Zero axial spine & shoulder load",
                            movementPattern: .uprightBikeDrive,
                            propStyle: .stationaryBike,
                            durationMultiplier: 1.0
                        )
                    }
                case .homeDumbbells:
                    return StationEquipmentSwap(
                        id: "2-home-joint",
                        station: station, equipment: equipment,
                        substituteTitle: backSore ? "Glute Bridges + Bodyweight Shallow Step-Ups" : "Shallow Step-Ups (Hands Free, Pain-Free)",
                        substituteSpec: "3 × 16 alternating reps (controlled tempo)",
                        targetDurationLabel: "2:45–3:30",
                        coachingCue: "Use smooth pain-free range and keep front shin completely vertical.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Controlled range leg work",
                        movementPattern: backSore ? .gluteBridgePull : .splitSquatStepUp,
                        propStyle: backSore ? .floorMat : .plyoBox
                    )
                case .bodyweightPark:
                    if shouldersSore || kneesSore {
                        return StationEquipmentSwap(
                            id: "2-park-joint-safe",
                            station: station, equipment: equipment,
                            substituteTitle: "Glute Bridges + Shallow Assisted Wall Sit",
                            substituteSpec: "3 × 15 bridges + 25s shallow wall hold (115° knee)",
                            targetDurationLabel: "2:45",
                            coachingCue: "Keep knees comfortable above 90° and avoid plank/bear-crawl shoulder pressure.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Impact-free glute & quad endurance",
                            movementPattern: .gluteBridgePull,
                            propStyle: .floorMat
                        )
                    }
                    return StationEquipmentSwap(
                        id: "2-park-back",
                        station: station, equipment: equipment,
                        substituteTitle: "Supported Shallow Wall Sit + Tall March",
                        substituteSpec: "3 × 30s back-supported wall hold + 30s crisp march",
                        targetDurationLabel: "2:45",
                        coachingCue: "Press lower back flush into wall so quads burn safely with zero lumbar shear.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Wall-supported quad endurance",
                        movementPattern: .wallSitCrawl,
                        propStyle: .wallSurface
                    )
                }
            }

        case .sledPull:
            if backSore || shouldersSore || kneesSore {
                switch equipment {
                case .officialHyrox, .commercialGym:
                    return StationEquipmentSwap(
                        id: "3-\(equipment.rawValue)-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Chest-Supported Incline Row (Low Elbow Stroke)",
                        substituteSpec: "4 × 15 controlled pulls · Light/Mod",
                        targetDurationLabel: "3:00–3:45",
                        coachingCue: "Anchor chest firmly onto pad to protect lower back and keep elbows tucked below shoulder line.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Supported spine, knees & neutral shoulder",
                        movementPattern: .bentRowHinge,
                        propStyle: .inclineBench,
                        setupChecklist: "Set bench to 45°, plant feet comfortably on floor, let arms hang long below shoulders.",
                        scalingTip: "Drop 25% weight and pause 1 s squeezing shoulder blades at ribs."
                    )
                case .homeDumbbells:
                    return StationEquipmentSwap(
                        id: "3-home-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Chest-Supported Incline DB Row or Seated Band Row",
                        substituteSpec: "4 × 15 gentle controlled reps",
                        targetDurationLabel: "3:00–3:45",
                        coachingCue: "Rest chest on bench or sofa arm to take 100% shear off lower back and knees.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Spine & knee-unloaded pulling",
                        movementPattern: .bentRowHinge,
                        propStyle: .inclineBench,
                        setupChecklist: "Support torso cleanly on an inclined pad/bench at ~45°, keeping neck neutral."
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "3-park-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Glute Bridges + Low-Elbow W-Scapular Pinch",
                        substituteSpec: "3 × 15 Bridges + 20 Low W-Squeezes",
                        targetDurationLabel: "3:00",
                        coachingCue: "Keep arms low beside ribs (never overhead Y-reaches) and drive hips smoothly.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Mat-safe posterior chain & upper back",
                        movementPattern: .gluteBridgePull,
                        propStyle: .floorMat
                    )
                }
            }

        case .burpeeBroadJump:
            if kneesSore || backSore || shouldersSore {
                if shouldersSore {
                    return StationEquipmentSwap(
                        id: "4-\(equipment.rawValue)-shldr",
                        station: station, equipment: equipment,
                        substituteTitle: "Hands-Elevated Incline Step-Burpee + Brisk Step",
                        substituteSpec: useMetric ? "50–70 m (or 25 clean reps on bench)" : "55–75 yd (or 25 clean reps on bench)",
                        targetDurationLabel: base.targetDurationLabel,
                        coachingCue: "Elevate hands onto a sturdy bench/box and step cleanly without floor drops or jumping.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Elevated zero-impact step-burpee",
                        movementPattern: .inclineBurpeeStep,
                        propStyle: .inclineBench,
                        durationMultiplier: 1.05
                    )
                }
                return StationEquipmentSwap(
                    id: "4-\(equipment.rawValue)-knee",
                    station: station, equipment: equipment,
                    substituteTitle: "Step-Back Burpee + Big Flat Step Forward",
                    substituteSpec: useMetric ? "50–75 m (Zero Jump Impact)" : "55–80 yd (Zero Jump Impact)",
                    targetDurationLabel: base.targetDurationLabel,
                    coachingCue: "Step one foot back at a time and stride smoothly forward without hopping to shield knees, Achilles & spine.",
                    isJointModified: true,
                    jointNote: "Joint Shield: Zero-impact jump swap",
                    movementPattern: .stepBackBurpee,
                    propStyle: .bodyweightNone,
                    durationMultiplier: 1.05
                )
            }

        case .row:
            if backSore || kneesSore || shouldersSore {
                switch equipment {
                case .officialHyrox, .commercialGym:
                    if shouldersSore && !backSore {
                        return StationEquipmentSwap(
                            id: "5-\(equipment.rawValue)-shldr",
                            station: station, equipment: equipment,
                            substituteTitle: "Upright BikeErg (Hands Relaxed, No Reach)",
                            substituteSpec: "3:45–4:15 smooth Zone 3–4 cardio",
                            targetDurationLabel: "3:45–4:15",
                            coachingCue: "Rest hands lightly on upright bars—eliminates shoulder traction from rowing finish.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Zero shoulder traction",
                            movementPattern: .uprightBikeDrive,
                            propStyle: .stationaryBike
                        )
                    }
                    return StationEquipmentSwap(
                        id: "5-\(equipment.rawValue)-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Upright BikeErg or Incline Brisk Walk",
                        substituteSpec: "3:30–4:15 smooth Zone 3–4 cardio",
                        targetDurationLabel: "3:45–4:15",
                        coachingCue: "Stay upright in saddle with zero rounded lumbar catch or deep knee compression.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Spine & knee-friendly erg",
                        movementPattern: .uprightBikeDrive,
                        propStyle: .stationaryBike
                    )
                case .homeDumbbells:
                    return StationEquipmentSwap(
                        id: "5-home-joint",
                        station: station, equipment: equipment,
                        substituteTitle: (kneesSore || backSore) ? "Fast Upright Tempo March" : "Low Step-Ups + Light Chest-Supported Row",
                        substituteSpec: "3:30–4:00 steady low-impact aerobic flow",
                        targetDurationLabel: "3:45",
                        coachingCue: "Keep torso stacked upright with zero spinal hinge or deep knee stress.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Upright hinge-free cardio",
                        movementPattern: .cardioStepMarch,
                        propStyle: .bodyweightNone
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "5-park-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Fast Upright Power March (Zero Jumps)",
                        substituteSpec: "3:30–4:00 crisp Zone 3 march",
                        targetDurationLabel: "3:45",
                        coachingCue: "Pump elbows low beside ribs in rhythm with soft steps—zero impact on knees, calves, or shoulders.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Jump-free aerobic march",
                        movementPattern: .cardioStepMarch,
                        propStyle: .bodyweightNone
                    )
                }
            }

        case .farmersCarry:
            if backSore || shouldersSore || kneesSore {
                switch equipment {
                case .officialHyrox, .commercialGym, .homeDumbbells:
                    let lightSpec = useMetric
                        ? "2 × 60s Light Alternating Suitcase Carry (5–12 kg)"
                        : "2 × 60s Light Alternating Suitcase Carry (12–25 lb)"
                    if shouldersSore || kneesSore {
                        return StationEquipmentSwap(
                            id: "6-\(equipment.rawValue)-joint",
                            station: station, equipment: equipment,
                            substituteTitle: kneesSore ? "Seated/Upright Light Belt March or Short Grip Squeeze" : "Hands-Free Brisk Upright Walk (Light Posture Brace)",
                            substituteSpec: "2:00 brisk tall cadence",
                            targetDurationLabel: "2:00",
                            coachingCue: "Unload heavy downward traction from shoulders and knees while keeping core tall.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Zero heavy carry load",
                            movementPattern: .cardioStepMarch,
                            propStyle: .bodyweightNone
                        )
                    }
                    return StationEquipmentSwap(
                        id: "6-\(equipment.rawValue)-back",
                        station: station, equipment: equipment,
                        substituteTitle: "Light Alternating Suitcase Carry (50% Weight)",
                        substituteSpec: lightSpec,
                        targetDurationLabel: "2:00",
                        coachingCue: "Cut load by half, switch sides every 30 s, and keep ribcage stacked squarely over pelvis.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Reduced axial spine load",
                        movementPattern: .farmersWalk,
                        propStyle: .dumbbells
                    )
                case .bodyweightPark:
                    return StationEquipmentSwap(
                        id: "6-park-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Standing Dead-Bug Hold + Crisp Posture March",
                        substituteSpec: "2 × 45s upright brace + 60s tall march",
                        targetDurationLabel: "2:00",
                        coachingCue: "Trains upright core endurance with zero plank shoulder pressure or spine shear.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Shoulder & spine-free core brace",
                        movementPattern: .cardioStepMarch,
                        propStyle: .bodyweightNone
                    )
                }
            }

        case .sandbagLunges:
            if kneesSore || backSore || shouldersSore {
                switch equipment {
                case .officialHyrox, .commercialGym, .homeDumbbells:
                    if kneesSore {
                        return StationEquipmentSwap(
                            id: "7-\(equipment.rawValue)-knee",
                            station: station, equipment: equipment,
                            substituteTitle: backSore ? "Glute Bridges + Isometric Wall Hold (Shallow)" : "Low Box Step-Ups or Shallow Split Squats",
                            substituteSpec: "3 × 14 smooth pain-free reps per leg",
                            targetDurationLabel: "3:15–4:00",
                            coachingCue: backSore
                                ? "Use glute bridges to train posterior leg drive with zero deep knee bend or spinal compression."
                                : "Step onto a low 20 cm (8 in) box in your pain-free range—never force rear knee to floor.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Pain-free knee depth",
                            movementPattern: backSore ? .gluteBridgePull : .splitSquatStepUp,
                            propStyle: backSore ? .floorMat : .plyoBox,
                            durationMultiplier: 0.95
                        )
                    }
                    if backSore || shouldersSore {
                        let lightDB = useMetric ? "Light side-held DBs (6–12 kg)" : "Light side-held DBs (12–25 lb)"
                        return StationEquipmentSwap(
                            id: "7-\(equipment.rawValue)-spine",
                            station: station, equipment: equipment,
                            substituteTitle: "Suitcase/Bodyweight Reverse Lunges (No Sandbag on Traps)",
                            substituteSpec: shouldersSore ? "40 controlled alternating reverse lunges (hands free)" : "40 controlled reverse lunges · \(lightDB)",
                            targetDurationLabel: "3:15–4:00",
                            coachingCue: "Keep weights off your shoulders and neck—step backward calmly with an upright torso.",
                            isJointModified: true,
                            jointNote: shouldersSore ? "Joint Shield: No shoulder/trap sandbag hoist" : "Joint Shield: Unloaded neutral spine",
                            movementPattern: .reverseLunge,
                            propStyle: shouldersSore ? .bodyweightNone : .dumbbells,
                            durationMultiplier: 0.95
                        )
                    }
                case .bodyweightPark:
                    if kneesSore {
                        return StationEquipmentSwap(
                            id: "7-park-knee",
                            station: station, equipment: equipment,
                            substituteTitle: "Mat Glute Bridges + Shallow Wall Hold",
                            substituteSpec: "3 × 15 smooth glute bridges + 25s hold",
                            targetDurationLabel: "3:15",
                            coachingCue: "Build glute power safely from the mat with zero knee compression.",
                            isJointModified: true,
                            jointNote: "Joint Shield: Zero deep knee flexion",
                            movementPattern: .gluteBridgePull,
                            propStyle: .floorMat
                        )
                    }
                    return StationEquipmentSwap(
                        id: "7-park-joint",
                        station: station, equipment: equipment,
                        substituteTitle: "Bodyweight Alternating Reverse Lunges (Hands at Hips)",
                        substituteSpec: "3 × 14 smooth reps per side",
                        targetDurationLabel: "3:15",
                        coachingCue: "Hands stay on hips or light bench rail—zero sandbag shoulder or spine strain.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Bodyweight hip & leg control",
                        movementPattern: .reverseLunge,
                        propStyle: .bodyweightNone
                    )
                }
            }

        case .wallBalls:
            if kneesSore || shouldersSore || backSore {
                let spec: String = switch equipment {
                case .officialHyrox, .commercialGym, .homeDumbbells:
                    shouldersSore
                        ? (useMetric ? "50–75 reps · Light Goblet Box Squat (4–8 kg)" : "50–75 reps · Light Goblet Box Squat (8–18 lb)")
                        : (useMetric ? "50–75 reps · Controlled Box Thrusters (4–8 kg)" : "50–75 reps · Controlled Box Thrusters (8–18 lb)")
                case .bodyweightPark:
                    "50–60 Pain-Free Bench/Chair Box Squats (Hands at Chest)"
                }

                if shouldersSore {
                    return StationEquipmentSwap(
                        id: "8-\(equipment.rawValue)-shldr",
                        station: station, equipment: equipment,
                        substituteTitle: kneesSore ? "Shallow Box Squat (Hands at Chest, No Press)" : "Chest-Hold Box Squat (No Overhead Press)",
                        substituteSpec: spec,
                        targetDurationLabel: "3:15–4:15",
                        coachingCue: "Keep elbows tucked at chest height and pause lightly on the bench—zero overhead pressing.",
                        isJointModified: true,
                        jointNote: kneesSore ? "Joint Shield: Knee + shoulder safe squat" : "Joint Shield: Zero overhead shoulder stress",
                        movementPattern: .boxGobletSquat,
                        propStyle: .plyoBox,
                        durationMultiplier: 0.92
                    )
                } else if kneesSore {
                    return StationEquipmentSwap(
                        id: "8-\(equipment.rawValue)-knee",
                        station: station, equipment: equipment,
                        substituteTitle: equipment == .bodyweightPark ? "Shallow Chair/Bench Squat + Reach" : "Controlled Box Goblet Squat (Pain-Free Depth)",
                        substituteSpec: spec,
                        targetDurationLabel: "3:15–4:15",
                        coachingCue: "Tap comfortable bench height softly without dropping deep on sore knees or tendons.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Controlled depth box squat",
                        movementPattern: .boxGobletSquat,
                        propStyle: equipment == .bodyweightPark ? .plyoBox : .dumbbells,
                        durationMultiplier: 0.95
                    )
                } else {
                    return StationEquipmentSwap(
                        id: "8-\(equipment.rawValue)-back",
                        station: station, equipment: equipment,
                        substituteTitle: equipment == .bodyweightPark ? "Upright Box-Target Bodyweight Squats" : "Supported Box Squat (Tall Spine)",
                        substituteSpec: spec,
                        targetDurationLabel: "3:15–4:15",
                        coachingCue: "Brace ribs down and stop cleanly at box parallel to avoid lower-back butt-wink.",
                        isJointModified: true,
                        jointNote: "Joint Shield: Spine-friendly squat depth",
                        movementPattern: .boxGobletSquat,
                        propStyle: equipment == .bodyweightPark ? .plyoBox : .dumbbells,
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

    public static func variationCatalog(
        for station: HybridStation,
        division: RaceDivision,
        useMetric: Bool = true
    ) -> [StationVariationOption] {
        var options: [StationVariationOption] = []
        for eq in GymEquipmentProfile.allCases {
            let entry = swap(for: station, equipment: eq, division: division, useMetric: useMetric, activeJoints: [])
            options.append(
                StationVariationOption(
                    id: "\(station.rawValue)-eq-\(eq.rawValue)",
                    categoryTag: eq.shortBadge,
                    equipment: eq,
                    jointFlags: [],
                    swap: entry
                )
            )
        }

        let jointPresets: [(String, [JointCheckArea], GymEquipmentProfile)] = [
            ("KNEE-SAFE", [.knees], .commercialGym),
            ("BACK-SAFE", [.lowerBack], .homeDumbbells),
            ("SHOULDER-SAFE", [.shoulders], .commercialGym)
        ]

        var seenIds = Set(options.map(\.swap.substituteTitle))
        for (label, flags, eq) in jointPresets {
            let candidate = swap(for: station, equipment: eq, division: division, useMetric: useMetric, activeJoints: flags)
            if candidate.isJointModified && seenIds.insert(candidate.substituteTitle).inserted {
                options.append(
                    StationVariationOption(
                        id: "\(station.rawValue)-joint-\(label.lowercased())",
                        categoryTag: label,
                        equipment: eq,
                        jointFlags: flags,
                        swap: candidate
                    )
                )
            }
        }
        return options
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
        let isLighterDivision = (division == .openWomen || division == .doublesWomen)
        if equipment == .officialHyrox {
            let offDetails: (cue: String, dur: String, scale: String) = switch station {
            case .skiErg:
                ("Reach tall with soft knees and pull via lats at steady 36–40 spm; hold 5 s/500 m off max.", "3:30–4:30", "Start 1–2 damper clicks lighter or break into 4 × 250 m smooth blocks.")
            case .sledPush:
                ("Lock arms straight or press chest close at 45°, taking fast short steps past each turn line.", "2:15–3:45", "Plan crisp 6 s breath resets strictly at the end lines—never stop mid-lane.")
            case .sledPull:
                ("Stay centered inside the athlete box, sit hips low, and walk backward before arm-pulling.", "3:00–4:30", "Use legs and lean for first 3 steps every length before pulling hand-over-hand.")
            case .burpeeBroadJump:
                ("Step up wide one foot at a time behind hands, breathe out, then launch a medium two-foot leap.", "3:15–5:00", "Keep jump distance 70% max so calves and HR stay steady through 80 m.")
            case .row:
                ("Legs → torso hinge → handle pull in strict rhythm; wait for 0 m remaining before unstrapping.", "3:45–4:30", "Hold smooth 26–28 spm aerobic pace—use Row as a breathing reset before back-half carries.")
            case .farmersCarry:
                ("Pack shoulders away from ears, look 5 m ahead, and take brisk midfoot steps keeping bells quiet.", "1:45–2:30", "Schedule one tidy 5 s two-hand set-down at 100 m before grip hits failure.")
            case .sandbagLunges:
                ("Center sandbag over upper traps, step hip-width wide, kiss back knee softly, drive tall.", "3:30–5:00", "Break mentally into 4 × 25 m lanes at an even 1 step / 2 s metronome.")
            case .wallBalls:
                ("Catch high at collarbone, crease clearly below knees, launch smoothly from hips to center bullseye.", "3:15–5:30", "Break early into disciplined micro-sets (15–20 reps) with strict 5 s shakes.")
            }
            return StationEquipmentSwap(
                id: "\(station.rawValue)-official",
                station: station,
                equipment: equipment,
                substituteTitle: station.displayName,
                substituteSpec: officialSpec,
                targetDurationLabel: offDetails.dur,
                coachingCue: offDetails.cue,
                movementPattern: defaultPattern(for: station),
                propStyle: defaultPropStyle(for: defaultPattern(for: station), equipment: .officialHyrox),
                scalingTip: offDetails.scale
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
                coachingCue: "Keep elbows long on the cable stack and crunch ribs down before moving smoothly to the rower.",
                movementPattern: .skiPull,
                propStyle: .cablePulldown,
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 SET", headline: "Long Arms at High Pulley", cue: "Step back 1 m from cable tower, hinge torso 15°, lock soft elbows overhead.", alignmentTag: "LONG LATS"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 PULL", headline: "Sweep Bar Smoothly to Thighs", cue: "Crunch ribs down via armpits while keeping wrists neutral and lower back flat.", alignmentTag: "CORE LOCK"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 ROW", headline: "Smooth Transition to Rower", cue: "Move straight into 500 m steady strokes without shrugging shoulders at catch.", alignmentTag: "AEROBIC FLOW")
                ],
                commonMistake: "Bending elbows into a tricep pushdown or jerking the cable stack with momentum.",
                fixCue: "Use moderate pin weight and keep arms nearly straight from eye height to thighs.",
                setupChecklist: "Attach straight bar or long rope to top pulley, step 2 paces back with staggered or hip-width feet.",
                scalingTip: "Drop 1–2 plates on the cable stack so all 4 sets move unbroken at ~1.5 s tempo.",
                durationMultiplier: 1.05
            )
        case (.skiErg, .homeDumbbells):
            return StationEquipmentSwap(
                id: "1-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "High-Band Pullovers or Skier Swings",
                substituteSpec: "3 × 45s brisk band pulls or light DB swings",
                targetDurationLabel: "3:00–4:00",
                coachingCue: "Anchor band high or snap hips cleanly on light skier swings to raise heart rate smoothly.",
                movementPattern: .skiPull,
                propStyle: .resistanceBand,
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 ANCHOR", headline: "Tall Reach Under High Band", cue: "Grip handles high overhead with tension already loaded and core softly braced.", alignmentTag: "TALL RIB"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 SNAP", headline: "Drive Hands Past Hips", cue: "Pull downward crisply through lats and exhale cleanly as hands clear your pockets.", alignmentTag: "LAT CRUNCH"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 RESET", headline: "Controlled Overhead Glide", cue: "Let arms float upward smoothly for 1.5 s without shrugging traps or arching back.", alignmentTag: "NO SHRUG")
                ],
                setupChecklist: "Loop resistance band securely in high door anchor or pull-up bar (or hold light 3–6 kg DBs).",
                scalingTip: "Step 15 cm closer to anchor to lighten resistance if lats fade before 45 s.",
                durationMultiplier: 0.95
            )
        case (.skiErg, .bodyweightPark):
            return StationEquipmentSwap(
                id: "1-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Plank Pull-Throughs + Fast Inchworms",
                substituteSpec: "3 rounds · 45s work / 20s rest",
                targetDurationLabel: "3:15",
                coachingCue: "Walk hands crisply out from feet, tap each shoulder smoothly, and drive through core without redlining.",
                movementPattern: .plankCoreFlow,
                propStyle: .floorMat,
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 WALK OUT", headline: "Crisp Inchworm to High Plank", cue: "Hinge down softly, walk hands to stacked plank under shoulders without sagging hips.", alignmentTag: "RIBS DOWN"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 TAP", headline: "Anti-Rotation Lat Tap", cue: "Brace obliques and tap opposite shoulder softly while keeping pelvis square.", alignmentTag: "QUIET HIPS"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 STAND", headline: "Walk Feet/Hands & Repeat", cue: "Walk hands back to soft knees, stand upright with a deep exhale, and drop straight back in.", alignmentTag: "STEADY PACE")
                ],
                setupChecklist: "Use park grass, turf, or exercise mat with ~2 m clear space in front.",
                scalingTip: "Hold steady plank shoulder taps on a park bench edge if floor inchworms spike heart rate.",
                durationMultiplier: 0.95
            )

        // 2. Sled Push
        case (.sledPush, .commercialGym):
            return StationEquipmentSwap(
                id: "2-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Deadmill Push (Treadmill OFF) + Step-Ups",
                substituteSpec: "4 × 20s Deadmill Drive + 20 Step-Ups",
                targetDurationLabel: "2:30–3:30",
                coachingCue: "Keep treadmill power OFF, lean 45° onto handles/rails, and drive belt fast with short midfoot steps.",
                movementPattern: .sledDrive,
                propStyle: .deadmillTreadmill,
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 SET", headline: "Treadmill OFF · 45° Lean", cue: "Set 8–10% incline first if desired, turn motor OFF, grip side rails chest-high.", alignmentTag: "45° LINE"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 DRIVE", headline: "Piston Short Belt Steps", cue: "Push the unpowered belt backward forcefully with fast midfoot strides while staying low.", alignmentTag: "FAST FEET"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 STEP-UP", headline: "20 Crisp Box Step-Ups", cue: "Step off smoothly and drive through full front heel on a low bench between deadmill bouts.", alignmentTag: "QUAD BURN")
                ],
                commonMistake: "Standing upright on the deadmill belt so it stalls or slipping backward off the edge.",
                fixCue: "Anchor forward lean against side console/handles and take quick, rhythmic 20 cm strokes.",
                setupChecklist: "Turn treadmill belt motor OFF (manual slats/unpowered mode), clear path directly behind deck.",
                scalingTip: "Drop incline to flat 0% or use 15 s deadmill pushes + 12 step-ups if quads burn early.",
                durationMultiplier: 1.05
            )
        case (.sledPush, .homeDumbbells):
            let dbWeight = isLighterDivision
                ? (useMetric ? "6–10 kg" : "13–22 lb")
                : (useMetric ? "10–15 kg" : "22–35 lb")
            return StationEquipmentSwap(
                id: "2-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Dumbbell Front-Rack Step-Ups / Split Squats",
                substituteSpec: "3 × 16 steps · DBs (\(dbWeight))",
                targetDurationLabel: "2:45–3:30",
                coachingCue: "Rest dumbbells lightly on front delts and use a 2 s controlled descent to build exact sled quad drive.",
                movementPattern: .splitSquatStepUp,
                propStyle: .dumbbells,
                setupChecklist: "Hold pair of dumbbells on shoulders cleanly over sternum in front of a low sturdy step or open floor.",
                scalingTip: "Hold weights at sides (or drop to 1 dumbbell goblet-style) if front-rack fatigues forearms." ,
                durationMultiplier: 1.10
            )
        case (.sledPush, .bodyweightPark):
            return StationEquipmentSwap(
                id: "2-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "30s Wall Sit + Low Hill Bear Crawl",
                substituteSpec: useMetric ? "3 rounds · 30s Wall Sit + 20 m Crawl" : "3 rounds · 30s Wall Sit + 22 yd Crawl",
                targetDurationLabel: "2:45",
                coachingCue: "Pre-burn quads cleanly in the wall hold, then crawl low with shins hovering 5 cm off grass.",
                movementPattern: .bearCrawl,
                propStyle: .bodyweightNone,
                durationMultiplier: 1.05
            )

        // 3. Sled Pull
        case (.sledPull, .commercialGym):
            return StationEquipmentSwap(
                id: "3-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Seated Cable Row (Alternating / Dual)",
                substituteSpec: "4 × 15–20 strong pulls",
                targetDurationLabel: "3:00–4:00",
                coachingCue: "Anchor feet cleanly on footrests, sit tall, and pull elbows past ribs using lats instead of bicep curling.",
                movementPattern: .sledRopePull,
                propStyle: .cablePulldown,
                phases: [
                    MovementPhaseGuide(stepIndex: 0, code: "01 BRACE", headline: "Plant Feet & Sit Tall", cue: "Press midfoot firmly into cable row footplate with soft knees and flat neutral lower back.", alignmentTag: "FLAT BACK"),
                    MovementPhaseGuide(stepIndex: 1, code: "02 PULL", headline: "Drive Elbows Past Ribs", cue: "Squeeze shoulder blades together and pull handle smoothly into lower sternum.", alignmentTag: "ELBOWS IN"),
                    MovementPhaseGuide(stepIndex: 2, code: "03 REACH", headline: "Controlled Full Arm Return", cue: "Let handle glide forward cleanly to shoulder stretch without rounding lumbar spine.", alignmentTag: "SAVE GRIP")
                ],
                commonMistake: "Swinging upper body violently backward and rounding lower back at the forward reach.",
                fixCue: "Keep torso between 12 and 1 o'clock only and lead every pull from shoulder blades.",
                setupChecklist: "Attach V-bar or double-rope attachment at seated row station, set moderate challenging pin.",
                scalingTip: "Drop 1 plate pin so final 5 reps per set finish cleanly without jerking lumbar.",
                durationMultiplier: 1.0
            )
        case (.sledPull, .homeDumbbells):
            return StationEquipmentSwap(
                id: "3-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Bent-Over Dumbbell Rows + RDLs",
                substituteSpec: "3 × 15 Rows + 12 Hip Hinges",
                targetDurationLabel: "3:00–3:45",
                coachingCue: "Feel hamstrings, glutes, and upper back work together—keep spine neutral and elbows close.",
                movementPattern: .bentRowHinge,
                propStyle: .dumbbells,
                durationMultiplier: 1.0
            )
        case (.sledPull, .bodyweightPark):
            return StationEquipmentSwap(
                id: "3-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Glute Bridges + Prone Superman Pulls",
                substituteSpec: "3 × 15 Glute Bridges + 15 W-Squeezes",
                targetDurationLabel: "3:00",
                coachingCue: "Drive heels firmly into mat for glutes, then pinch shoulder blades cleanly during W-pulls.",
                movementPattern: .gluteBridgePull,
                propStyle: .floorMat,
                durationMultiplier: 0.95
            )

        // 4. Burpee Broad Jump
        case (.burpeeBroadJump, .commercialGym), (.burpeeBroadJump, .homeDumbbells), (.burpeeBroadJump, .bodyweightPark):
            return StationEquipmentSwap(
                id: "4-\(equipment.rawValue)", station: station, equipment: equipment,
                substituteTitle: "Step-Up Burpee Broad Jump (or Big Step)",
                substituteSpec: useMetric ? "40–80 m (or 25–40 clean reps)" : "45–85 yd (or 25–40 clean reps)",
                targetDurationLabel: "3:30–5:00",
                coachingCue: "Step one foot back to plank and stride wide upright—or step-up into a relaxed forward step.",
                movementPattern: .stepBackBurpee,
                propStyle: .bodyweightNone,
                durationMultiplier: 1.05
            )

        // 5. Row
        case (.row, .commercialGym):
            return StationEquipmentSwap(
                id: "5-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Rowing Machine (or AirBike / Elliptical)",
                substituteSpec: useMetric ? "1,000 m Row (or 3:45 steady cardio)" : "1,100 yd Row (or 3:45 steady cardio)",
                targetDurationLabel: "3:45–4:30",
                coachingCue: "Push legs first, lean subtly to 11 o'clock, then pull handle smoothly to lower ribs.",
                movementPattern: .ergRow,
                propStyle: .ergRower,
                durationMultiplier: 1.0
            )
        case (.row, .homeDumbbells):
            return StationEquipmentSwap(
                id: "5-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Steady Step-Ups + Bent Dumbbell Rows",
                substituteSpec: "4 min continuous low-impact flow",
                targetDurationLabel: "4:00",
                coachingCue: "Alternate 20 step-ups with 15 braced rows smoothly to match 4-minute aerobic erg pacing.",
                movementPattern: .bentRowHinge,
                propStyle: .dumbbells,
                durationMultiplier: 1.0
            )
        case (.row, .bodyweightPark):
            return StationEquipmentSwap(
                id: "5-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Fast Brisk Step-Ups / Power March",
                substituteSpec: "3:30–4:00 Zone 3–4 cardio block",
                targetDurationLabel: "3:45",
                coachingCue: "Hold steady tall cadence for the entire interval before heading out onto your next run/walk.",
                movementPattern: .cardioStepMarch,
                propStyle: .bodyweightNone,
                durationMultiplier: 0.95
            )

        // 6. Farmers Carry
        case (.farmersCarry, .commercialGym):
            let spec = useMetric ? "200 m (or 2:00 walk with heavy DBs/KBs)" : "220 yd (or 2:00 walk with heavy DBs/KBs)"
            return StationEquipmentSwap(
                id: "6-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Heavy Dumbbell or Kettlebell Walk",
                substituteSpec: spec,
                targetDurationLabel: "1:45–2:30",
                coachingCue: "Stand tall, pin shoulders down away from ears, and take short quick steps clearing legs cleanly.",
                movementPattern: .farmersWalk,
                propStyle: .dumbbells,
                durationMultiplier: 1.05
            )
        case (.farmersCarry, .homeDumbbells):
            return StationEquipmentSwap(
                id: "6-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Dumbbell or Loaded Backpack Carry",
                substituteSpec: "2 × 60s brisk carry (loop hallway/room)",
                targetDurationLabel: "2:00",
                coachingCue: "Hold bells centered by hips; if using one loaded bag/bell, switch sides at 30 s cleanly.",
                movementPattern: .farmersWalk,
                propStyle: .dumbbells,
                durationMultiplier: 1.15
            )
        case (.farmersCarry, .bodyweightPark):
            return StationEquipmentSwap(
                id: "6-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "High Plank Shoulder Taps + Tall Posture March",
                substituteSpec: "2 × 45s Plank Taps + 60s tall posture march",
                targetDurationLabel: "2:00",
                coachingCue: "Trains anti-rotation trunk stability and upper-back stamina without external weights.",
                movementPattern: .plankCoreFlow,
                propStyle: .floorMat,
                durationMultiplier: 1.15
            )

        // 7. Sandbag Lunges
        case (.sandbagLunges, .commercialGym):
            let dbRange = isLighterDivision
                ? (useMetric ? "6–12 kg" : "13–26 lb")
                : (useMetric ? "10–16 kg" : "22–35 lb")
            let dist = useMetric ? "50–100 m" : "55–110 yd"
            return StationEquipmentSwap(
                id: "7-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Dumbbell Walking Lunges (or Light Barbell)",
                substituteSpec: "\(dist) · DBs (\(dbRange) pair)",
                targetDurationLabel: "3:30–4:45",
                coachingCue: "Hold dumbbells quietly at your sides with packed shoulders and kiss back knee softly every stride.",
                movementPattern: .walkingLunge,
                propStyle: .dumbbells,
                setupChecklist: "Pick pair of moderate dumbbells, clear 15–25 m turf track, keep feet hip-width wide.",
                scalingTip: "Drop dumbbells after halfway and finish with crisp bodyweight strides if quads cramp.",
                durationMultiplier: 1.0
            )
        case (.sandbagLunges, .homeDumbbells):
            return StationEquipmentSwap(
                id: "7-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Goblet Reverse Lunges (DBs or Backpack)",
                substituteSpec: "3 × 20 alternating steps",
                targetDurationLabel: "3:30–4:30",
                coachingCue: "Step straight backward on railroad tracks—kinder on knees while building strong hip & quad drive.",
                movementPattern: .reverseLunge,
                propStyle: .dumbbells,
                durationMultiplier: 1.0
            )
        case (.sandbagLunges, .bodyweightPark):
            return StationEquipmentSwap(
                id: "7-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Bodyweight Alternating Reverse Lunges",
                substituteSpec: "40–60 total alternating steps",
                targetDurationLabel: "3:30",
                coachingCue: "Take soft backward steps, keep front shin upright, and stand tall through your front heel.",
                movementPattern: .reverseLunge,
                propStyle: .bodyweightNone,
                durationMultiplier: 0.95
            )

        // 8. Wall Balls
        case (.wallBalls, .commercialGym):
            let dbRange = isLighterDivision
                ? (useMetric ? "4–6 kg" : "8–13 lb")
                : (useMetric ? "5–8 kg" : "10–18 lb")
            return StationEquipmentSwap(
                id: "8-commercialGym", station: station, equipment: equipment,
                substituteTitle: "Light Dumbbell Thrusters",
                substituteSpec: "50–100 reps · Light pair (\(dbRange))",
                targetDurationLabel: "3:30–5:00",
                coachingCue: "Rack bells cleanly at shoulders, squat below parallel, then let hip drive launch weights overhead.",
                movementPattern: .dumbbellThruster,
                propStyle: .dumbbells,
                durationMultiplier: 1.0
            )
        case (.wallBalls, .homeDumbbells):
            return StationEquipmentSwap(
                id: "8-homeDumbbells", station: station, equipment: equipment,
                substituteTitle: "Dumbbell Squat-to-Press (Thrusters)",
                substituteSpec: "5 sets of 10–15 reps (10s breathers)",
                targetDurationLabel: "3:45–5:00",
                coachingCue: "Break into planned 10–15 rep clusters before shoulder fatigue steals squat depth.",
                movementPattern: .dumbbellThruster,
                propStyle: .dumbbells,
                durationMultiplier: 1.05
            )
        case (.wallBalls, .bodyweightPark):
            return StationEquipmentSwap(
                id: "8-bodyweightPark", station: station, equipment: equipment,
                substituteTitle: "Air Squat + Overhead Reach",
                substituteSpec: "60–80 crisp squats in sets of 15",
                targetDurationLabel: "3:45",
                coachingCue: "Sink below parallel with arms forward, stand fast, and reach long overhead every rep.",
                movementPattern: .airSquatReach,
                propStyle: .bodyweightNone,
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
