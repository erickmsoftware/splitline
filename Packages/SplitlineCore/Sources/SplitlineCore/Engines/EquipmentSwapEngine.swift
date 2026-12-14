import Foundation

// MARK: - "Train Anywhere" Equipment Swapper & Joint-Safe Scaling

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

    public init(
        id: String,
        station: HybridStation,
        equipment: GymEquipmentProfile,
        substituteTitle: String,
        substituteSpec: String,
        targetDurationLabel: String,
        coachingCue: String,
        isJointModified: Bool = false,
        jointNote: String? = nil
    ) {
        self.id = id
        self.station = station
        self.equipment = equipment
        self.substituteTitle = substituteTitle
        self.substituteSpec = substituteSpec
        self.targetDurationLabel = targetDurationLabel
        self.coachingCue = coachingCue
        self.isJointModified = isJointModified
        self.jointNote = jointNote
    }
}

public enum EquipmentSwapEngine: Sendable {
    public static func swap(
        for station: HybridStation,
        equipment: GymEquipmentProfile,
        division: RaceDivision,
        useMetric: Bool = true,
        activeJoints: [JointCheckArea] = []
    ) -> StationEquipmentSwap {
        let jointSet = Set(activeJoints.filter { $0 != .allGood })
        let base = baseSwap(for: station, equipment: equipment, division: division, useMetric: useMetric)

        // Joint-safe automatic overrides take priority for impact or spinal strain
        if jointSet.contains(.knees) || jointSet.contains(.calvesAchilles) {
            switch station {
            case .burpeeBroadJump:
                return StationEquipmentSwap(
                    id: "\(station.rawValue)-\(equipment.rawValue)-knee",
                    station: station,
                    equipment: equipment,
                    substituteTitle: "Step-Back Burpee + Big Step Forward",
                    substituteSpec: useMetric ? "60–80 m (No Jump Impact)" : "65–85 yd (No Jump Impact)",
                    targetDurationLabel: base.targetDurationLabel,
                    coachingCue: "Step one foot back at a time and stride forward instead of hopping to shield knees and Achilles.",
                    isJointModified: true,
                    jointNote: "Joint Shield: Zero-impact jump swap active"
                )
            case .sandbagLunges:
                return StationEquipmentSwap(
                    id: "\(station.rawValue)-\(equipment.rawValue)-knee",
                    station: station,
                    equipment: equipment,
                    substituteTitle: "Shallow Split Squats or Step-Ups",
                    substituteSpec: "40 total controlled reps (Light / Bodyweight)",
                    targetDurationLabel: base.targetDurationLabel,
                    coachingCue: "Use a comfortable pain-free range of motion and push through the whole front foot.",
                    isJointModified: true,
                    jointNote: "Joint Shield: Reduced knee depth & load"
                )
            case .wallBalls:
                return StationEquipmentSwap(
                    id: "\(station.rawValue)-\(equipment.rawValue)-knee",
                    station: station,
                    equipment: equipment,
                    substituteTitle: "Box Goblet Squat to Light Press",
                    substituteSpec: useMetric ? "50–75 reps · Light DB/Ball (5–8 kg)" : "50–75 reps · Light DB/Ball (10–18 lb)",
                    targetDurationLabel: base.targetDurationLabel,
                    coachingCue: "Stop thigh parallel cleanly at a bench/box without crashing deep if knees feel stiff.",
                    isJointModified: true,
                    jointNote: "Joint Shield: Controlled depth & light weight"
                )
            default:
                break
            }
        }

        if jointSet.contains(.lowerBack) {
            switch station {
            case .sledPull:
                return StationEquipmentSwap(
                    id: "\(station.rawValue)-\(equipment.rawValue)-back",
                    station: station,
                    equipment: equipment,
                    substituteTitle: equipment == .bodyweightPark ? "Bent-Row Towel / Fence Pull" : "Chest-Supported Cable or DB Row",
                    substituteSpec: "4 × 15 controlled reps",
                    targetDurationLabel: base.targetDurationLabel,
                    coachingCue: "Brace chest against a pad or wall so upper back does the pulling while spine stays neutral.",
                    isJointModified: true,
                    jointNote: "Joint Shield: Spine-supported pull swap"
                )
            case .sandbagLunges:
                return StationEquipmentSwap(
                    id: "\(station.rawValue)-\(equipment.rawValue)-back",
                    station: station,
                    equipment: equipment,
                    substituteTitle: "Supported Dumbbell Split Squats",
                    substituteSpec: useMetric ? "40 reps · Light DBs by sides (10–15 kg)" : "40 reps · Light DBs by sides (20–35 lb)",
                    targetDurationLabel: base.targetDurationLabel,
                    coachingCue: "Hold dumbbells at your sides instead of loading the shoulders to keep lower back relaxed.",
                    isJointModified: true,
                    jointNote: "Joint Shield: Unloaded spine carry position"
                )
            default:
                break
            }
        }

        if jointSet.contains(.shoulders) {
            switch station {
            case .skiErg:
                return StationEquipmentSwap(
                    id: "\(station.rawValue)-\(equipment.rawValue)-shldr",
                    station: station,
                    equipment: equipment,
                    substituteTitle: equipment == .bodyweightPark ? "Shadow Boxing + Fast Brisk March" : "Rowing Machine or Straight-Arm Pulls (Short Arc)",
                    substituteSpec: "3:30–4:30 steady cardio effort",
                    targetDurationLabel: base.targetDurationLabel,
                    coachingCue: "Keep hands below shoulder height to match heart rate without pinching the shoulder capsule.",
                    isJointModified: true,
                    jointNote: "Joint Shield: Below-shoulder range"
                )
            case .wallBalls:
                return StationEquipmentSwap(
                    id: "\(station.rawValue)-\(equipment.rawValue)-shldr",
                    station: station,
                    equipment: equipment,
                    substituteTitle: "Goblet Squats + Half-Height Push Press",
                    substituteSpec: "50 reps · Light chest-level load",
                    targetDurationLabel: base.targetDurationLabel,
                    coachingCue: "Keep elbows tucked forward and press only as high as feels smooth and pain-free.",
                    isJointModified: true,
                    jointNote: "Joint Shield: Overhead relief swap"
                )
            default:
                break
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
        let hasJointFlags = activeJoints.contains { $0 != .allGood }
        guard equipment != .officialHyrox || hasJointFlags else {
            return plan
        }
        var updated = plan
        updated.segments = plan.segments.map { seg in
            guard let station = seg.kind.stationValue else { return seg }
            let adapted = swap(
                for: station,
                equipment: equipment,
                division: plan.division,
                useMetric: useMetric,
                activeJoints: activeJoints
            )
            return RaceSegmentPlan(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: adapted.substituteTitle,
                specLabel: adapted.substituteSpec,
                distanceMeters: seg.distanceMeters,
                targetDuration: seg.targetDuration,
                baselinePaceSecPerKm: seg.baselinePaceSecPerKm,
                compromisedPenaltySecPerKm: seg.compromisedPenaltySecPerKm,
                isCustomOverride: seg.isCustomOverride
            )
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
                coachingCue: "Train with official division setup and smooth transitions."
            )
        }

        switch (station, equipment) {
        // 1. SkiErg
        case (.skiErg, .commercialGym):
            return StationEquipmentSwap(
                id: "1-comm", station: station, equipment: equipment,
                substituteTitle: "Straight-Arm Cable Pulldown + Row",
                substituteSpec: "4 × 20 fast pulldowns + 500 m Row",
                targetDurationLabel: "3:30–4:30",
                coachingCue: "Keep elbows long and crunch ribs down to mimic SkiErg core + lat power."
            )
        case (.skiErg, .homeDumbbells):
            return StationEquipmentSwap(
                id: "1-home", station: station, equipment: equipment,
                substituteTitle: "High-Band Pullovers or Skier Swings",
                substituteSpec: "3 × 45s brisk band pulls or light DB swings",
                targetDurationLabel: "3:00–4:00",
                coachingCue: "Snap hips and keep arms long to raise heart rate smoothly."
            )
        case (.skiErg, .bodyweightPark):
            return StationEquipmentSwap(
                id: "1-park", station: station, equipment: equipment,
                substituteTitle: "Plank Pull-Throughs + Fast Inchworms",
                substituteSpec: "3 rounds · 45s work / 20s rest",
                targetDurationLabel: "3:15",
                coachingCue: "Drive through lats and core without redlining your arms."
            )

        // 2. Sled Push
        case (.sledPush, .commercialGym):
            return StationEquipmentSwap(
                id: "2-comm", station: station, equipment: equipment,
                substituteTitle: "Unplugged Treadmill Push + Heavy Leg Press",
                substituteSpec: useMetric ? "4 × 20s Deadmill Drive + 20 Step-Ups" : "4 × 20s Deadmill Drive + 20 Step-Ups",
                targetDurationLabel: "2:30–3:30",
                coachingCue: "Turn treadmill OFF, lean forward at 45°, and drive short quick steps."
            )
        case (.sledPush, .homeDumbbells):
            return StationEquipmentSwap(
                id: "2-home", station: station, equipment: equipment,
                substituteTitle: "Heavy Dumbbell Front-Rack Walk / Split Squats",
                substituteSpec: useMetric ? "3 × 16 steps · Moderate DBs (10–15 kg)" : "3 × 16 steps · Moderate DBs (22–35 lb)",
                targetDurationLabel: "2:45–3:30",
                coachingCue: "Slow 2-second lowering phase builds exact quad drive for the sled."
            )
        case (.sledPush, .bodyweightPark):
            return StationEquipmentSwap(
                id: "2-park", station: station, equipment: equipment,
                substituteTitle: "Tempo Wall Sit + Low Hill Bear Crawl",
                substituteSpec: "3 rounds · 30s Wall Sit + 20 m Crawl",
                targetDurationLabel: "2:45",
                coachingCue: "Burn out the quads safely with zero impact, then walk out tall."
            )

        // 3. Sled Pull
        case (.sledPull, .commercialGym):
            return StationEquipmentSwap(
                id: "3-comm", station: station, equipment: equipment,
                substituteTitle: "Seated Cable Row (Hand-Over-Hand or Dual)",
                substituteSpec: "4 × 15–20 strong pulls",
                targetDurationLabel: "3:00–4:00",
                coachingCue: "Lean back slightly with legs braced and pull using hips and lats, not just biceps."
            )
        case (.sledPull, .homeDumbbells):
            return StationEquipmentSwap(
                id: "3-home", station: station, equipment: equipment,
                substituteTitle: "Bent-Over Dumbbell Rows + RDLs",
                substituteSpec: "3 × 15 Rows + 12 Hip Hinges",
                targetDurationLabel: "3:00–3:45",
                coachingCue: "Feel hamstrings, glutes, and upper back work together—save grip with hook thumb lock."
            )
        case (.sledPull, .bodyweightPark):
            return StationEquipmentSwap(
                id: "3-park", station: station, equipment: equipment,
                substituteTitle: "Glute Bridges + Prone Superman Pulls",
                substituteSpec: "3 × 15 Glute Bridges + 15 Snow Angels",
                targetDurationLabel: "3:00",
                coachingCue: "Squeeze shoulder blades back cleanly while keeping glutes engaged."
            )

        // 4. Burpee Broad Jump
        case (.burpeeBroadJump, .commercialGym), (.burpeeBroadJump, .homeDumbbells), (.burpeeBroadJump, .bodyweightPark):
            return StationEquipmentSwap(
                id: "4-any", station: station, equipment: equipment,
                substituteTitle: "Step-Up Burpee Broad Jump (or Big Step)",
                substituteSpec: useMetric ? "40–80 m (or 25–40 clean reps)" : "45–85 yd (or 25–40 clean reps)",
                targetDurationLabel: "3:30–5:00",
                coachingCue: "Same move works anywhere! Step one foot up at a time to save your heart rate and calves."
            )

        // 5. Row
        case (.row, .commercialGym):
            return StationEquipmentSwap(
                id: "5-comm", station: station, equipment: equipment,
                substituteTitle: "Rowing Machine (or AirBike / Elliptical)",
                substituteSpec: "1,000 m Row (or 3:45 steady cardio)",
                targetDurationLabel: "3:45–4:30",
                coachingCue: "Push legs first, lean slightly back, then finish with the handle at lower ribs."
            )
        case (.row, .homeDumbbells):
            return StationEquipmentSwap(
                id: "5-home", station: station, equipment: equipment,
                substituteTitle: "Steady Step-Ups + Renegade / Bent Rows",
                substituteSpec: "4 min continuous low-impact flow",
                targetDurationLabel: "4:00",
                coachingCue: "Keep breathing deep and steady to replicate 1,000 m aerobic pacing."
            )
        case (.row, .bodyweightPark):
            return StationEquipmentSwap(
                id: "5-park", station: station, equipment: equipment,
                substituteTitle: "Fast Brisk Step-Ups / Jumping Jacks",
                substituteSpec: "3:30–4:00 Zone 3–4 cardio block",
                targetDurationLabel: "3:45",
                coachingCue: "Hold steady rhythm for the full interval before heading back to your next walk/run."
            )

        // 6. Farmers Carry
        case (.farmersCarry, .commercialGym):
            return StationEquipmentSwap(
                id: "6-comm", station: station, equipment: equipment,
                substituteTitle: "Heavy Dumbbell or Kettlebell Walk",
                substituteSpec: useMetric ? "200 m (or 2:00 walk with moderate weights)" : "220 yd (or 2:00 walk with moderate weights)",
                targetDurationLabel: "1:45–2:30",
                coachingCue: "Stand tall, shoulders back away from ears, and take short fast steps."
            )
        case (.farmersCarry, .homeDumbbells):
            return StationEquipmentSwap(
                id: "6-home", station: station, equipment: equipment,
                substituteTitle: "Dumbbell or Loaded Backpack Carry",
                substituteSpec: "2 × 60s brisk carry (loop around room/driveway)",
                targetDurationLabel: "2:00",
                coachingCue: "If using a single kettlebell/bag, switch hands at 30 seconds to build core stability."
            )
        case (.farmersCarry, .bodyweightPark):
            return StationEquipmentSwap(
                id: "6-park", station: station, equipment: equipment,
                substituteTitle: "High Plank Shoulder Taps + Loaded Bag Walk",
                substituteSpec: "2 × 45s Plank + 60s tall posture march",
                targetDurationLabel: "2:00",
                coachingCue: "Trains the exact brace and upper-back stamina needed for race carries."
            )

        // 7. Sandbag Lunges
        case (.sandbagLunges, .commercialGym):
            return StationEquipmentSwap(
                id: "7-comm", station: station, equipment: equipment,
                substituteTitle: "Dumbbell Walking Lunges (or Light Barbell)",
                substituteSpec: useMetric ? "50–100 m · Light/Mod DBs (8–16 kg)" : "55–110 yd · Light/Mod DBs (18–35 lb)",
                targetDurationLabel: "3:30–4:45",
                coachingCue: "Keep chest proud and kiss the back knee lightly on every step."
            )
        case (.sandbagLunges, .homeDumbbells):
            return StationEquipmentSwap(
                id: "7-home", station: station, equipment: equipment,
                substituteTitle: "Goblet Reverse or Walking Lunges (or Backpack)",
                substituteSpec: "3 × 20 alternating steps",
                targetDurationLabel: "3:30–4:30",
                coachingCue: "Reverse lunges are friendlier on the knees while building strong legs."
            )
        case (.sandbagLunges, .bodyweightPark):
            return StationEquipmentSwap(
                id: "7-park", station: station, equipment: equipment,
                substituteTitle: "Bodyweight Alternating Reverse Lunges",
                substituteSpec: "40–60 total alternating steps",
                targetDurationLabel: "3:30",
                coachingCue: "Take soft steps back, keep front shin upright, and stand all the way tall."
            )

        // 8. Wall Balls
        case (.wallBalls, .commercialGym):
            return StationEquipmentSwap(
                id: "8-comm", station: station, equipment: equipment,
                substituteTitle: "Light Dumbbell or Med-Ball Thrusters",
                substituteSpec: useMetric ? "50–100 reps · Light pair (4–8 kg)" : "50–100 reps · Light pair (8–18 lb)",
                targetDurationLabel: "3:30–5:00",
                coachingCue: "Squat smoothly, stand fast, and let your hips drive the press overhead."
            )
        case (.wallBalls, .homeDumbbells):
            return StationEquipmentSwap(
                id: "8-home", station: station, equipment: equipment,
                substituteTitle: "Dumbbell Squat-to-Press (Thrusters)",
                substituteSpec: "5 sets of 10–15 reps (10s breathers)",
                targetDurationLabel: "3:45–5:00",
                coachingCue: "Break into small comfortable sets before your shoulders fatigue."
            )
        case (.wallBalls, .bodyweightPark):
            return StationEquipmentSwap(
                id: "8-park", station: station, equipment: equipment,
                substituteTitle: "Air Squat + Overhead Reach (or Jump Squats)",
                substituteSpec: "60–80 crisp squats in sets of 15",
                targetDurationLabel: "3:45",
                coachingCue: "Reach hands overhead on every stand-up to train breathing under leg burn."
            )

        default:
            return StationEquipmentSwap(
                id: "\(station.rawValue)-default",
                station: station,
                equipment: equipment,
                substituteTitle: station.displayName,
                substituteSpec: officialSpec,
                targetDurationLabel: "3:30",
                coachingCue: "Move at a controlled, steady effort."
            )
        }
    }
}
