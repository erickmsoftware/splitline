import Foundation

// MARK: - "Couch to Hybrid" 12-Week On-Ramp, Audio Run/Walk Presets & 10-Min Habit-Savers

public struct HabitSaverWorkout: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let estimatedMinutes: Int
    public let badge: String
    public let focusTag: String
    public let equipmentNote: String
    public let segments: [RaceSegmentPlan]

    public init(
        id: String,
        title: String,
        subtitle: String,
        estimatedMinutes: Int,
        badge: String,
        focusTag: String,
        equipmentNote: String,
        segments: [RaceSegmentPlan]
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.estimatedMinutes = estimatedMinutes
        self.badge = badge
        self.focusTag = focusTag
        self.equipmentNote = equipmentNote
        self.segments = segments
    }
}

public struct GuidedRunWalkPreset: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let weekRange: String
    public let jogSeconds: Int
    public let walkSeconds: Int
    public let rounds: Int
    public let estimatedMinutes: Int

    public init(
        id: String,
        title: String,
        subtitle: String,
        weekRange: String,
        jogSeconds: Int,
        walkSeconds: Int,
        rounds: Int,
        estimatedMinutes: Int
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.weekRange = weekRange
        self.jogSeconds = jogSeconds
        self.walkSeconds = walkSeconds
        self.rounds = rounds
        self.estimatedMinutes = estimatedMinutes
    }
}

public enum StarterOnRampEngine: Sendable {
    public static func generateTwelveWeekOnRamp(profile: AthleteProfile) -> [TrainingWeekPlan] {
        let eq = profile.equipmentProfile
        let joints = profile.activeJointFlags
        let metric = profile.useMetricUnits
        let d400 = metric ? "400 m" : "0.25 mi"
        let d600 = metric ? "600 m" : "0.38 mi"
        let d600_800 = metric ? "600–800 m" : "0.4–0.5 mi"
        let d800 = metric ? "800 m" : "0.5 mi"
        let d1k = metric ? "1 km" : "0.62 mi"
        let d1000 = metric ? "1,000 m" : "0.62 mi"
        let scale = max(0.75, min(1.20, profile.adaptiveDifficultyScale))
        let scaledMinutes: (Int) -> Int = { base in
            max(14, Int((Double(base) * scale).rounded()))
        }

        let skiSwap = EquipmentSwapEngine.swap(for: .skiErg, equipment: eq, division: profile.division, useMetric: profile.useMetricUnits, activeJoints: joints)
        let pushSwap = EquipmentSwapEngine.swap(for: .sledPush, equipment: eq, division: profile.division, useMetric: profile.useMetricUnits, activeJoints: joints)
        let pullSwap = EquipmentSwapEngine.swap(for: .sledPull, equipment: eq, division: profile.division, useMetric: profile.useMetricUnits, activeJoints: joints)
        let bbjSwap = EquipmentSwapEngine.swap(for: .burpeeBroadJump, equipment: eq, division: profile.division, useMetric: profile.useMetricUnits, activeJoints: joints)
        let rowSwap = EquipmentSwapEngine.swap(for: .row, equipment: eq, division: profile.division, useMetric: profile.useMetricUnits, activeJoints: joints)
        let carrySwap = EquipmentSwapEngine.swap(for: .farmersCarry, equipment: eq, division: profile.division, useMetric: profile.useMetricUnits, activeJoints: joints)
        let lungeSwap = EquipmentSwapEngine.swap(for: .sandbagLunges, equipment: eq, division: profile.division, useMetric: profile.useMetricUnits, activeJoints: joints)
        let wallSwap = EquipmentSwapEngine.swap(for: .wallBalls, equipment: eq, division: profile.division, useMetric: profile.useMetricUnits, activeJoints: joints)

        let scaleSuffix = scale < 0.94 ? " (Scaled lighter after your check-in)" : (scale > 1.04 ? " (+5% progression)" : "")

        let configs: [(Int, TrainingPhase, String, String, [CoachSessionItem])] = [
            // Weeks 1–4: Tendon Shield & Walking Base
            (1, .baseHybrid, "Tendon Shield & Easy Walks", "Build daily energy, healthy joints, and zero-pressure momentum\(scaleSuffix).", [
                CoachSessionItem(id: "onramp-w1-1", weekNumber: 1, dayLabel: "DAY 01", title: "Brisk 20-Min Walk + Posture", focusTag: "CARDIO BASE", estimatedMinutes: scaledMinutes(20),
                                 prescription: "20 min brisk walk at a pace where you can hold a conversation + 5 min gentle ankle circles",
                                 coachingNote: "Start comfortable. Showing up beats going fast in Week 1."),
                CoachSessionItem(id: "onramp-w1-2", weekNumber: 1, dayLabel: "DAY 02", title: "Joint Strength Starter", focusTag: "TENDONS", estimatedMinutes: scaledMinutes(20),
                                 prescription: "2 × 8 box squats + 10 glute bridges + 12 slow calf raises (3s lower) + \(carrySwap.substituteTitle)",
                                 coachingNote: "Slow lowering builds Achilles and knee resilience safely.", drillStation: .farmersCarry),
                CoachSessionItem(id: "onramp-w1-3", weekNumber: 1, dayLabel: "DAY 03", title: "First Easy Mixed Flow", focusTag: "VARIETY", estimatedMinutes: scaledMinutes(22),
                                 prescription: "3 min brisk walk → 45s \(skiSwap.substituteTitle) × 3 relaxed rounds",
                                 coachingNote: "Finish feeling better than when you started.", drillStation: .skiErg)
            ]),
            (2, .baseHybrid, "Easy Breathing & Functional Strength", "Strengthen hips, upper back, and calves with low impact.", [
                CoachSessionItem(id: "onramp-w2-1", weekNumber: 2, dayLabel: "DAY 01", title: "25-Min Steady Brisk Walk", focusTag: "CARDIO BASE", estimatedMinutes: scaledMinutes(25),
                                 prescription: "5 min easy warm-up walk + 15 min steady brisk pace + 5 min cool-down",
                                 coachingNote: "Keep heart rate in Zone 2 (conversational breathing)."),
                CoachSessionItem(id: "onramp-w2-2", weekNumber: 2, dayLabel: "DAY 02", title: "Lower-Body & Push Mechanics", focusTag: "STRENGTH", estimatedMinutes: scaledMinutes(24),
                                 prescription: "3 × (30s \(pushSwap.substituteTitle) + 12 glute bridges + 12 slow calf raises)",
                                 coachingNote: pushSwap.coachingCue, drillStation: .sledPush),
                CoachSessionItem(id: "onramp-w2-3", weekNumber: 2, dayLabel: "DAY 03", title: "Pull & Squat Confidence", focusTag: "MIXED FLOW", estimatedMinutes: scaledMinutes(22),
                                 prescription: "3 rounds: 2 min easy walk + \(pullSwap.substituteTitle) (10 reps) + \(wallSwap.substituteTitle) (10 reps)",
                                 coachingNote: "Smooth transitions—take 60 seconds rest between rounds.", drillStation: .sledPull)
            ]),
            (3, .baseHybrid, "Longer Walks & Light Carries", "Prepare grip, core, and posture for steady mixed workouts.", [
                CoachSessionItem(id: "onramp-w3-1", weekNumber: 3, dayLabel: "DAY 01", title: "28-Min Brisk Incline / Outdoor Walk", focusTag: "CARDIO BASE", estimatedMinutes: scaledMinutes(28),
                                 prescription: "28 min brisk walk (gentle hill or 2% incline if walking indoors)",
                                 coachingNote: "Strong arm swing and tall posture keep low back happy."),
                CoachSessionItem(id: "onramp-w3-2", weekNumber: 3, dayLabel: "DAY 02", title: "Carry, Lunge & Erg Sampler", focusTag: "STRENGTH", estimatedMinutes: scaledMinutes(25),
                                 prescription: "2 rounds: \(carrySwap.substituteTitle) + \(lungeSwap.substituteTitle) (12 steps) + 2 min \(rowSwap.substituteTitle)",
                                 coachingNote: lungeSwap.coachingCue, drillStation: .sandbagLunges),
                CoachSessionItem(id: "onramp-w3-3", weekNumber: 3, dayLabel: "DAY 03", title: "No-Impact Burpee Basics", focusTag: "TECHNIQUE", estimatedMinutes: scaledMinutes(22),
                                 prescription: "3 × (2 min walk + 6–8 reps \(bbjSwap.substituteTitle)) + 5 min hip stretch",
                                 coachingNote: "Step feet smoothly—never drop hard on wrists or knees.", drillStation: .burpeeBroadJump)
            ]),
            (4, .baseHybrid, "Consolidation Week (Walk + Form)", "Lock in your 3x/week habit before introducing gentle jogging.", [
                CoachSessionItem(id: "onramp-w4-1", weekNumber: 4, dayLabel: "DAY 01", title: "30-Min Feel-Good Walk", focusTag: "CARDIO BASE", estimatedMinutes: scaledMinutes(30),
                                 prescription: "30 min continuous brisk walk + 4 × 20s slightly faster walking strides",
                                 coachingNote: "Your joints and lungs are now ready for Run/Walk intervals in Week 5."),
                CoachSessionItem(id: "onramp-w4-2", weekNumber: 4, dayLabel: "DAY 02", title: "Full-Body 4-Move Circuit", focusTag: "CIRCUIT", estimatedMinutes: scaledMinutes(26),
                                 prescription: "3 rounds (60s work / 30s easy): \(skiSwap.substituteTitle), \(pushSwap.substituteTitle), \(carrySwap.substituteTitle), \(wallSwap.substituteTitle)",
                                 coachingNote: "Move continuously at 6/10 effort.", drillStation: .wallBalls),
                CoachSessionItem(id: "onramp-w4-3", weekNumber: 4, dayLabel: "DAY 03", title: "Mobility & Core Check-In", focusTag: "RECOVERY", estimatedMinutes: scaledMinutes(20),
                                 prescription: "12 min easy walk + 8 min ankle, calf, hip, and thoracic mobility",
                                 coachingNote: "Great moment to review Resting HR & Health Wins on Today.")
            ]),

            // Weeks 5–8: Guided Run/Walk Intervals + Starter Stations
            (5, .strengthEngine, "First Walk-Jog Intervals", "Introduce gentle 60-second jogs cushioned by 2-minute walks.", [
                CoachSessionItem(id: "onramp-w5-1", weekNumber: 5, dayLabel: "DAY 01", title: "1m Jog / 2m Walk × 6", focusTag: "RUN-WALK", estimatedMinutes: scaledMinutes(24),
                                 prescription: "5 min walk warm-up → 6 × (1 min easy jog + 2 min brisk walk) → 3 min walk",
                                 coachingNote: "Jog slowly enough that you could still talk—leave fast sprints for later."),
                CoachSessionItem(id: "onramp-w5-2", weekNumber: 5, dayLabel: "DAY 02", title: "Erg + Push Starter Combo", focusTag: "STATION", estimatedMinutes: scaledMinutes(28),
                                 prescription: "2 rounds: \(skiSwap.substituteTitle) (2:30) + 3 min walk + \(pushSwap.substituteTitle) + 3 min walk",
                                 coachingNote: "Notice how legs feel walking right after push work.", drillStation: .sledPush),
                CoachSessionItem(id: "onramp-w5-3", weekNumber: 5, dayLabel: "DAY 03", title: "20-Min Starter Mix", focusTag: "HYBRID FUN", estimatedMinutes: scaledMinutes(24),
                                 prescription: "3 rounds: 2 min easy jog/walk + \(carrySwap.substituteTitle) + \(wallSwap.substituteTitle) (15 reps)",
                                 coachingNote: "Short, energizing, and great for cardio fitness.", drillStation: .wallBalls)
            ]),
            (6, .strengthEngine, "90s Jogging & Confidence on Legs", "Build comfort holding an easy jog after strength sets.", [
                CoachSessionItem(id: "onramp-w6-1", weekNumber: 6, dayLabel: "DAY 01", title: "90s Jog / 90s Walk × 6", focusTag: "RUN-WALK", estimatedMinutes: scaledMinutes(25),
                                 prescription: "4 min walk warm-up → 6 × (90s easy jog + 90s walk) → 3 min cool-down",
                                 coachingNote: "Relax shoulders and keep steps light and quiet."),
                CoachSessionItem(id: "onramp-w6-2", weekNumber: 6, dayLabel: "DAY 02", title: "Pull, Row & Lunge Flow", focusTag: "STRENGTH", estimatedMinutes: scaledMinutes(28),
                                 prescription: "2 rounds: \(pullSwap.substituteTitle) → 2 min \(rowSwap.substituteTitle) → \(lungeSwap.substituteTitle) (16 steps)",
                                 coachingNote: "Rest 90 seconds between stations.", drillStation: .row),
                CoachSessionItem(id: "onramp-w6-3", weekNumber: 6, dayLabel: "DAY 03", title: "2-Station Mini Loop", focusTag: "STARTER SIM", estimatedMinutes: scaledMinutes(26),
                                 prescription: "2 rounds: 3 min jog/walk → \(skiSwap.substituteTitle) → 3 min jog/walk → \(carrySwap.substituteTitle)",
                                 coachingNote: "Your first taste of running-to-station rhythm.", drillStation: .skiErg)
            ]),
            (7, .strengthEngine, "2-Min Jogs & Smooth Transitions", "Teach your body to recover heart rate while walking/jogging between moves.", [
                CoachSessionItem(id: "onramp-w7-1", weekNumber: 7, dayLabel: "DAY 01", title: "2m Jog / 1m Walk × 6", focusTag: "RUN-WALK", estimatedMinutes: scaledMinutes(26),
                                 prescription: "4 min walk → 6 × (2 min easy jog + 1 min walk) → 4 min cool-down",
                                 coachingNote: "Breathe deep during each 1-minute walk break."),
                CoachSessionItem(id: "onramp-w7-2", weekNumber: 7, dayLabel: "DAY 02", title: "Lower-Body Hybrid Circuit", focusTag: "STAMINA", estimatedMinutes: scaledMinutes(30),
                                 prescription: "3 rounds: \(pushSwap.substituteTitle) + \(bbjSwap.substituteTitle) (8 reps) + \(wallSwap.substituteTitle) (15 reps)",
                                 coachingNote: "Pace yourself so Round 3 moves at the same speed as Round 1.", drillStation: .burpeeBroadJump),
                CoachSessionItem(id: "onramp-w7-3", weekNumber: 7, dayLabel: "DAY 03", title: "Station + \(d400) Mix", focusTag: "CONFIDENCE", estimatedMinutes: scaledMinutes(28),
                                 prescription: "3 rounds: \(d400) easy jog → 90s \(rowSwap.substituteTitle) → 60s walk recovery",
                                 coachingNote: "Steady, sustainable rhythm.", drillStation: .row)
            ]),
            (8, .strengthEngine, "Milestone Check: 3-Min Run Blocks", "Bridge from short intervals into steady \(d600_800) loops.", [
                CoachSessionItem(id: "onramp-w8-1", weekNumber: 8, dayLabel: "DAY 01", title: "3m Jog / 1m Walk × 5", focusTag: "RUN-WALK", estimatedMinutes: scaledMinutes(28),
                                 prescription: "4 min warm-up → 5 × (3 min easy jog + 1 min walk) → 4 min cool-down",
                                 coachingNote: "Start right here—audio cues call every switch automatically!"),
                CoachSessionItem(id: "onramp-w8-2", weekNumber: 8, dayLabel: "DAY 02", title: "4-Station Skill Review", focusTag: "FORM", estimatedMinutes: scaledMinutes(32),
                                 prescription: "1 round steady: \(skiSwap.substituteTitle), \(pullSwap.substituteTitle), \(carrySwap.substituteTitle), \(lungeSwap.substituteTitle)",
                                 coachingNote: "Review clean form before bumping effort next month.", drillStation: .farmersCarry),
                CoachSessionItem(id: "onramp-w8-3", weekNumber: 8, dayLabel: "DAY 03", title: "Quarter-Race Mini Mix", focusTag: "MINI SIM", estimatedMinutes: scaledMinutes(28),
                                 prescription: "2 × (\(d600) jog/walk + Station + \(d600) jog/walk + Station)",
                                 coachingNote: "Take 45s relaxed walk between stages.", launchFormat: .compromisedIntervals)
            ]),

            // Weeks 9–12: Half-Race & Doubles Ready
            (9, .compromisedBuild, "Steady \(d800) Loops & Doubles Pace", "Link 4× \(d800) runs with functional stations cleanly.", [
                CoachSessionItem(id: "onramp-w9-1", weekNumber: 9, dayLabel: "DAY 01", title: "4 × \(d800) Easy-Moderate Run", focusTag: "ENDURANCE", estimatedMinutes: scaledMinutes(30),
                                 prescription: "4 × \(d800) steady run with 90s brisk walk between each repeat",
                                 coachingNote: "Build total running confidence without forcing speed."),
                CoachSessionItem(id: "onramp-w9-2", weekNumber: 9, dayLabel: "DAY 02", title: "Upper + Grip Stamina", focusTag: "STRENGTH", estimatedMinutes: scaledMinutes(32),
                                 prescription: "3 rounds: \(skiSwap.substituteTitle) + \(pullSwap.substituteTitle) + \(carrySwap.substituteTitle)",
                                 coachingNote: "Shaking arms out cleanly before runs helps heart rate drop.", drillStation: .sledPull),
                CoachSessionItem(id: "onramp-w9-3", weekNumber: 9, dayLabel: "DAY 03", title: "Half-Effort 4×1 Starter", focusTag: "STATION+RUN", estimatedMinutes: scaledMinutes(32),
                                 prescription: "4 rounds: \(d600) easy run + 60s station work (\(pushSwap.substituteTitle), \(rowSwap.substituteTitle), \(lungeSwap.substituteTitle), \(wallSwap.substituteTitle))",
                                 coachingNote: "Practice jogging the first 30 seconds smoothly out of each station.", launchFormat: .compromisedIntervals)
            ]),
            (10, .compromisedBuild, "Full \(d1k) Segments", "Reach comfortable \(d1k) run repeats paired with real transitions.", [
                CoachSessionItem(id: "onramp-w10-1", weekNumber: 10, dayLabel: "DAY 01", title: "3 × \(d1k) Steady Run", focusTag: "1KM BASE", estimatedMinutes: scaledMinutes(30),
                                 prescription: "3 × \(d1000) at conversational pace with 2 min easy walk between",
                                 coachingNote: "Every official race lap is \(d1k)—you just conquered the core distance."),
                CoachSessionItem(id: "onramp-w10-2", weekNumber: 10, dayLabel: "DAY 02", title: "Leg Stamina & Wall Ball Rhythm", focusTag: "STAMINA", estimatedMinutes: scaledMinutes(34),
                                 prescription: "3 rounds: \(pushSwap.substituteTitle) + \(lungeSwap.substituteTitle) + \(wallSwap.substituteTitle) (3 sets of 10)",
                                 coachingNote: "Short planned breaks keep form crisp.", drillStation: .wallBalls),
                CoachSessionItem(id: "onramp-w10-3", weekNumber: 10, dayLabel: "DAY 03", title: "Doubles Partner Rehearsal", focusTag: "DOUBLES", estimatedMinutes: scaledMinutes(34),
                                 prescription: "Use Splitline Doubles Planner: share 4 stations 50/50 with \(d800) runs between",
                                 coachingNote: "High-fives at station handoffs keep energy high!", launchFormat: .doubles)
            ]),
            (11, .raceSharpening, "Dress Rehearsal · Half Simulation", "Complete 4×\(d1k) + 4 stations at your comfortable target pace.", [
                CoachSessionItem(id: "onramp-w11-1", weekNumber: 11, dayLabel: "DAY 01", title: "Half Race Simulation", focusTag: "HALF SIM", estimatedMinutes: scaledMinutes(38),
                                 prescription: "4 × \(d1k) easy-steady run + 4 stations (walk transitions smoothly in 30–45s)",
                                 coachingNote: "Zero rush—focus on finishing strong and happy.", launchFormat: .halfSim),
                CoachSessionItem(id: "onramp-w11-2", weekNumber: 11, dayLabel: "DAY 02", title: "Brisk 25-Min Recovery Walk", focusTag: "RECOVERY", estimatedMinutes: scaledMinutes(25),
                                 prescription: "25 min easy walk + calf/hip mobility",
                                 coachingNote: "Protect recovery after your biggest rehearsal week."),
                CoachSessionItem(id: "onramp-w11-3", weekNumber: 11, dayLabel: "DAY 03", title: "Weakest Station Polish", focusTag: "CONFIDENCE", estimatedMinutes: scaledMinutes(28),
                                 prescription: "Pick your least-favorite station in Coach → Tutorials and run 2 relaxed rounds",
                                 coachingNote: "Turn nerves into confidence.", drillStation: .sledPush)
            ]),
            (12, .raceSharpening, "Graduation · Ready for First Hybrid Event!", "Celebrate 12 weeks of consistency—you're ready for a Half Sim, Doubles, or Full Open.", [
                CoachSessionItem(id: "onramp-w12-1", weekNumber: 12, dayLabel: "DAY 01", title: "20-Min Shakeout Jog/Walk", focusTag: "FRESH LEGS", estimatedMinutes: 20,
                                 prescription: "20 min super easy jog/walk + dynamic mobility",
                                 coachingNote: "Stay fresh and trust 12 weeks of tendon and heart-rate gains."),
                CoachSessionItem(id: "onramp-w12-2", weekNumber: 12, dayLabel: "DAY 02", title: "10-Min Confidence Opener", focusTag: "SHARPNESS", estimatedMinutes: 15,
                                 prescription: "3 × (1 min brisk \(skiSwap.substituteTitle) + 2 min easy jog) + light stretching",
                                 coachingNote: "Dial in watch setup and race/event plan.", drillStation: .skiErg),
                CoachSessionItem(id: "onramp-w12-3", weekNumber: 12, dayLabel: "GRADUATION", title: "First Hybrid Finish (Doubles / Half / Open)", focusTag: "CELEBRATION", estimatedMinutes: 55,
                                 prescription: "Start calm on Lap 1, break stations into comfortable sets, and cross upright!",
                                 coachingNote: "You built fitness for life—check your Health Wins afterward.", launchFormat: .halfSim)
            ])
        ]

        return configs.map { num, phase, theme, objective, sessions in
            TrainingWeekPlan(
                id: "onramp-week-\(num)",
                weekNumber: num,
                phase: phase,
                themeTitle: theme,
                weeklyObjective: objective,
                sessions: sessions
            )
        }
    }

    public static func habitSaverWorkouts(
        useMetric: Bool = true,
        activeJoints: [JointCheckArea] = []
    ) -> [HabitSaverWorkout] {
        let jointSet = Set(activeJoints.filter { $0 != .allGood })
        let noJump = jointSet.contains(.knees) || jointSet.contains(.calvesAchilles)
        let shoulderSafe = jointSet.contains(.shoulders)
        let backSafe = jointSet.contains(.lowerBack)

        let walkDistSpec = useMetric ? "400 m easy" : "0.25 mi easy"
        let recoverySpec = useMetric ? "300 m cool-down" : "0.20 mi cool-down"

        return [
            HabitSaverWorkout(
                id: "habit-walk-mob",
                title: "10-Min Walk & Joint Reset",
                subtitle: "Keep your weekly streak alive when tired, busy, or traveling",
                estimatedMinutes: 10,
                badge: "ZERO IMPACT",
                focusTag: "10M RESET",
                equipmentNote: "Zero gear · Living room, sidewalk, or hotel",
                segments: [
                    RaceSegmentPlan(id: "hm-1", order: 1, kind: .run(1), title: "Brisk Posture Walk", specLabel: walkDistSpec, distanceMeters: 400, targetDuration: 240),
                    RaceSegmentPlan(id: "hm-2", order: 2, kind: .recovery(1), title: (noJump || backSafe) ? "Hip Bridges & Heel Raises" : "Gentle Mobility Squats", specLabel: "3 min flow", distanceMeters: 0, targetDuration: 180),
                    RaceSegmentPlan(id: "hm-3", order: 3, kind: .run(2), title: "Easy Breathing Walk", specLabel: recoverySpec, distanceMeters: 300, targetDuration: 180)
                ]
            ),
            HabitSaverWorkout(
                id: "habit-living-room",
                title: "10-Min Living Room Hybrid",
                subtitle: "Heart-pumping mixed cardio + functional strength in one small rug space",
                estimatedMinutes: 10,
                badge: "ANYWHERE",
                focusTag: "10M MIX",
                equipmentNote: "Zero equipment · Apartment safe",
                segments: [
                    RaceSegmentPlan(id: "hl-1", order: 1, kind: .run(1), title: noJump ? "Brisk Posture March" : "Warm-Up March / Light Jog", specLabel: "2 min easy", distanceMeters: 300, targetDuration: 120),
                    RaceSegmentPlan(id: "hl-2", order: 2, kind: .station(.burpeeBroadJump), title: shoulderSafe ? "Wall/Bench Step-Back Flow" : "Step-Back Burpees (No Jump)", specLabel: "2 min steady", distanceMeters: 0, targetDuration: 120),
                    RaceSegmentPlan(id: "hl-3", order: 3, kind: .station(.wallBalls), title: shoulderSafe ? "Box Squats (Hands at Chest)" : "Squat + Chest Reach", specLabel: "2 min flow", distanceMeters: 0, targetDuration: 120),
                    RaceSegmentPlan(id: "hl-4", order: 4, kind: .station(.farmersCarry), title: (shoulderSafe || backSafe) ? "Tall Standing Core Brace" : "High Plank Shoulder Taps", specLabel: "2 min brace", distanceMeters: 0, targetDuration: 120),
                    RaceSegmentPlan(id: "hl-5", order: 5, kind: .run(2), title: "Cool-Down Stretch", specLabel: "2 min unwind", distanceMeters: 200, targetDuration: 120)
                ]
            ),
            HabitSaverWorkout(
                id: "habit-erg-express",
                title: "10-Min Cardio & Core Booster",
                subtitle: "Short endurance wake-up before work or on a busy lunch break",
                estimatedMinutes: 10,
                badge: "HIGH ENERGY",
                focusTag: "10M BOOST",
                equipmentNote: "Standard gym cardio or fast walk/jog",
                segments: [
                    RaceSegmentPlan(id: "he-1", order: 1, kind: .run(1), title: "Easy Aerobic Warm-Up", specLabel: useMetric ? "400 m build" : "0.25 mi build", distanceMeters: 400, targetDuration: 150),
                    RaceSegmentPlan(id: "he-2", order: 2, kind: .station(.skiErg), title: shoulderSafe ? "Brisk Power March" : "Brisk Pull / Shadow Cardio", specLabel: "2:30 steady", distanceMeters: 0, targetDuration: 150),
                    RaceSegmentPlan(id: "he-3", order: 3, kind: .station(.row), title: backSafe ? "Steady Upright March" : "Moderate Pull + Core Brace", specLabel: "2:30 steady", distanceMeters: 0, targetDuration: 150),
                    RaceSegmentPlan(id: "he-4", order: 4, kind: .run(2), title: "Easy Flush Cool-Down", specLabel: "2:30 recover", distanceMeters: 300, targetDuration: 150)
                ]
            )
        ]
    }

    public static func runWalkPresets() -> [GuidedRunWalkPreset] {
        [
            GuidedRunWalkPreset(
                id: "rw-gentle",
                title: "Gentle Starter · 1m Jog / 2m Walk",
                subtitle: "Built for absolute beginners and fresh joints—audio cues call every switch",
                weekRange: "WEEKS 1–5",
                jogSeconds: 60,
                walkSeconds: 120,
                rounds: 5,
                estimatedMinutes: 20
            ),
            GuidedRunWalkPreset(
                id: "rw-steady",
                title: "Steady Builder · 2m Jog / 1m Walk",
                subtitle: "Builds smooth 2-minute running blocks with relaxed 60s walk recovery",
                weekRange: "WEEKS 6–7",
                jogSeconds: 120,
                walkSeconds: 60,
                rounds: 6,
                estimatedMinutes: 23
            ),
            GuidedRunWalkPreset(
                id: "rw-bridge",
                title: "Continuous Base · 3m Jog / 1m Walk",
                subtitle: "Bridges to steady continuous cardio blocks without leg burnout",
                weekRange: "WEEKS 8–10",
                jogSeconds: 180,
                walkSeconds: 60,
                rounds: 5,
                estimatedMinutes: 25
            )
        ]
    }

    public static func buildRunWalkPlan(preset: GuidedRunWalkPreset, profile: AthleteProfile) -> RacePlan {
        let scale = max(0.75, min(1.20, profile.adaptiveDifficultyScale))
        let roundsCount = preset.rounds
        let jogSec = TimeInterval(max(45, Int((Double(preset.jogSeconds) * scale).rounded())))
        let walkSec = TimeInterval(preset.walkSeconds)

        var segs: [RaceSegmentPlan] = [
            RaceSegmentPlan(
                id: "rw-wu",
                order: 1,
                kind: .run(1),
                title: "Warm-Up Walk",
                specLabel: "3:00 brisk walk",
                distanceMeters: 250,
                targetDuration: 180
            )
        ]
        var order = 2
        var runIdx = 2
        for round in 1...roundsCount {
            segs.append(
                RaceSegmentPlan(
                    id: "rw-jog-\(round)",
                    order: order,
                    kind: .run(runIdx),
                    title: "Easy Jog \(round)/\(roundsCount)",
                    specLabel: "\(SplitlineFormatters.formatClock(jogSec)) talk pace",
                    distanceMeters: max(150, Int(jogSec * 2)),
                    targetDuration: jogSec
                )
            )
            order += 1
            runIdx += 1

            segs.append(
                RaceSegmentPlan(
                    id: "rw-walk-\(round)",
                    order: order,
                    kind: .recovery(round),
                    title: "Walk Recovery \(round)/\(roundsCount)",
                    specLabel: "\(SplitlineFormatters.formatClock(walkSec)) relax",
                    distanceMeters: max(80, Int(walkSec)),
                    targetDuration: walkSec
                )
            )
            order += 1
        }
        segs.append(
            RaceSegmentPlan(
                id: "rw-cd",
                order: order,
                kind: .run(runIdx),
                title: "Cool-Down Walk",
                specLabel: "2:00 easy",
                distanceMeters: 150,
                targetDuration: 120
            )
        )
        let total = segs.reduce(0.0) { $0 + $1.targetDuration }
        return RacePlan(
            name: preset.title,
            division: profile.division,
            format: .compromisedIntervals,
            archetype: profile.archetype,
            goalSeconds: total,
            segments: segs,
            category: .runWalk
        )
    }

    public static func buildHabitSaverPlan(_ workout: HabitSaverWorkout, profile: AthleteProfile) -> RacePlan {
        // Walk Reset & Living Room Hybrid are intentionally zero-equipment & already joint-adapted
        guard workout.id == "habit-erg-express" else {
            let total = workout.segments.reduce(0.0) { $0 + $1.targetDuration }
            return RacePlan(
                name: workout.title,
                division: profile.division,
                format: .compromisedIntervals,
                archetype: profile.archetype,
                goalSeconds: total,
                segments: workout.segments,
                category: .habitSaver
            )
        }
        let cleanedJoints = profile.activeJointFlags.filter { $0 != .allGood }
        let adaptedSegments = workout.segments.map { seg in
            guard let station = seg.kind.stationValue else { return seg }
            if profile.equipmentProfile == .officialHyrox && cleanedJoints.isEmpty {
                return seg
            }
            let swap = EquipmentSwapEngine.swap(
                for: station,
                equipment: profile.equipmentProfile,
                division: profile.division,
                useMetric: profile.useMetricUnits,
                activeJoints: cleanedJoints
            )
            return RaceSegmentPlan(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: swap.substituteTitle,
                specLabel: seg.specLabel,
                distanceMeters: seg.distanceMeters,
                targetDuration: seg.targetDuration
            )
        }
        let total = adaptedSegments.reduce(0.0) { $0 + $1.targetDuration }
        return RacePlan(
            name: workout.title,
            division: profile.division,
            format: .compromisedIntervals,
            archetype: profile.archetype,
            goalSeconds: total,
            segments: adaptedSegments,
            category: .habitSaver
        )
    }

    public static func buildPlan(for item: CoachSessionItem, profile: AthleteProfile) -> RacePlan {
        if item.focusTag == "RUN-WALK" {
            let presets = runWalkPresets()
            let preset: GuidedRunWalkPreset = switch item.weekNumber {
            case 5:
                GuidedRunWalkPreset(
                    id: "rw-w5",
                    title: item.title,
                    subtitle: presets[0].subtitle,
                    weekRange: "WEEK 5",
                    jogSeconds: 60,
                    walkSeconds: 120,
                    rounds: 6,
                    estimatedMinutes: item.estimatedMinutes
                )
            case 6:
                GuidedRunWalkPreset(
                    id: "rw-w6",
                    title: item.title,
                    subtitle: presets[0].subtitle,
                    weekRange: "WEEK 6",
                    jogSeconds: 90,
                    walkSeconds: 90,
                    rounds: 6,
                    estimatedMinutes: item.estimatedMinutes
                )
            case 7:
                presets[1]
            default:
                presets[2]
            }
            var plan = buildRunWalkPlan(preset: preset, profile: profile)
            plan.name = item.title
            plan.category = .starterOnRamp
            return plan
        }

        if let fmt = item.launchFormat, item.weekNumber >= 8 {
            let goal: TimeInterval = switch fmt {
            case .fullRace: profile.goalFinishSeconds
            case .doubles: max(3000, profile.goalFinishSeconds * 0.91)
            case .halfSim: max(1800, profile.goalFinishSeconds * 0.56)
            case .compromisedIntervals: max(1400, profile.goalFinishSeconds * 0.45)
            }
            var generated = PacingEngine.generatePlan(
                name: item.title,
                goalSeconds: goal.rounded(),
                division: profile.division,
                format: fmt,
                archetype: profile.archetype,
                useMetricUnits: profile.useMetricUnits
            )
            generated = EquipmentSwapEngine.adaptPlan(
                generated,
                equipment: profile.equipmentProfile,
                activeJoints: profile.activeJointFlags,
                useMetric: profile.useMetricUnits
            )
            generated.category = .starterOnRamp
            return generated
        }

        let totalSec = max(600, TimeInterval(item.estimatedMinutes * 60))
        if let station = item.drillStation {
            let swap = EquipmentSwapEngine.swap(
                for: station,
                equipment: profile.equipmentProfile,
                division: profile.division,
                useMetric: profile.useMetricUnits,
                activeJoints: profile.activeJointFlags
            )
            let rounds = 3
            let warmupSec: TimeInterval = 240
            let cooldownSec: TimeInterval = 180
            let loopBudget = max(360, totalSec - warmupSec - cooldownSec)
            let workSec = ((loopBudget / Double(rounds)) * 0.48).rounded()
            let walkSec = ((loopBudget / Double(rounds)) * 0.52).rounded()

            var segs: [RaceSegmentPlan] = [
                RaceSegmentPlan(id: "\(item.id)-wu", order: 1, kind: .run(1), title: "Warm-Up Walk", specLabel: "4:00 easy", distanceMeters: 300, targetDuration: warmupSec)
            ]
            var order = 2
            for r in 1...rounds {
                segs.append(
                    RaceSegmentPlan(
                        id: "\(item.id)-st-\(r)",
                        order: order,
                        kind: .station(station),
                        title: swap.substituteTitle,
                        specLabel: swap.substituteSpec,
                        distanceMeters: 0,
                        targetDuration: workSec
                    )
                )
                order += 1
                segs.append(
                    RaceSegmentPlan(
                        id: "\(item.id)-rc-\(r)",
                        order: order,
                        kind: .recovery(r),
                        title: item.weekNumber >= 7 ? "Easy Jog / Walk \(r)" : "Walk & Breathe \(r)",
                        specLabel: SplitlineFormatters.formatClock(walkSec),
                        distanceMeters: 250,
                        targetDuration: walkSec
                    )
                )
                order += 1
            }
            segs.append(
                RaceSegmentPlan(id: "\(item.id)-cd", order: order, kind: .run(2), title: "Cool-Down & Stretch", specLabel: "3:00 unwind", distanceMeters: 200, targetDuration: cooldownSec)
            )
            let sum = segs.reduce(0.0) { $0 + $1.targetDuration }
            return RacePlan(
                name: item.title,
                division: profile.division,
                format: .compromisedIntervals,
                archetype: profile.archetype,
                goalSeconds: sum,
                segments: segs,
                category: .starterOnRamp
            )
        }

        // Pure aerobic walk / mobility / shakeout session
        let warmSec = (totalSec * 0.20).rounded()
        let mainSec = (totalSec * 0.60).rounded()
        let coolSec = max(120, totalSec - warmSec - mainSec)
        let segs = [
            RaceSegmentPlan(id: "\(item.id)-wu", order: 1, kind: .run(1), title: "Gentle Warm-Up", specLabel: SplitlineFormatters.formatClock(warmSec), distanceMeters: 250, targetDuration: warmSec),
            RaceSegmentPlan(id: "\(item.id)-main", order: 2, kind: .run(2), title: item.title, specLabel: SplitlineFormatters.formatClock(mainSec), distanceMeters: max(400, Int(mainSec * 1.4)), targetDuration: mainSec),
            RaceSegmentPlan(id: "\(item.id)-cd", order: 3, kind: .recovery(1), title: "Cool-Down & Mobility", specLabel: SplitlineFormatters.formatClock(coolSec), distanceMeters: 150, targetDuration: coolSec)
        ]
        return RacePlan(
            name: item.title,
            division: profile.division,
            format: .compromisedIntervals,
            archetype: profile.archetype,
            goalSeconds: segs.reduce(0) { $0 + $1.targetDuration },
            segments: segs,
            category: .starterOnRamp
        )
    }
}
