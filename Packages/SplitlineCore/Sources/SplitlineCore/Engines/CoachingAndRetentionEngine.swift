import Foundation

// MARK: - Progressive 8-Week Hybrid Coaching Plan & Retention Snapshot Engine

public enum TrainingPhase: String, Codable, CaseIterable, Sendable {
    case baseHybrid
    case strengthEngine
    case compromisedBuild
    case raceSharpening

    public var title: String {
        switch self {
        case .baseHybrid: "PHASE 01 · AEROBIC & FORM BASE"
        case .strengthEngine: "PHASE 02 · SLED & GRIP ENGINE"
        case .compromisedBuild: "PHASE 03 · COMPROMISED RUNNING"
        case .raceSharpening: "PHASE 04 · RACE SHARPENING & TAPER"
        }
    }
}

public struct CoachSessionItem: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let weekNumber: Int
    public let dayLabel: String
    public var title: String
    public let focusTag: String
    public var estimatedMinutes: Int
    public var prescription: String
    public var coachingNote: String
    public let launchFormat: RaceFormat?
    public let drillStation: HybridStation?

    public init(
        id: String,
        weekNumber: Int,
        dayLabel: String,
        title: String,
        focusTag: String,
        estimatedMinutes: Int,
        prescription: String,
        coachingNote: String,
        launchFormat: RaceFormat? = nil,
        drillStation: HybridStation? = nil
    ) {
        self.id = id
        self.weekNumber = weekNumber
        self.dayLabel = dayLabel
        self.title = title
        self.focusTag = focusTag
        self.estimatedMinutes = estimatedMinutes
        self.prescription = prescription
        self.coachingNote = coachingNote
        self.launchFormat = launchFormat
        self.drillStation = drillStation
    }
}

public struct TrainingWeekPlan: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let weekNumber: Int
    public let phase: TrainingPhase
    public let themeTitle: String
    public let weeklyObjective: String
    public var sessions: [CoachSessionItem]

    public init(
        id: String,
        weekNumber: Int,
        phase: TrainingPhase,
        themeTitle: String,
        weeklyObjective: String,
        sessions: [CoachSessionItem]
    ) {
        self.id = id
        self.weekNumber = weekNumber
        self.phase = phase
        self.themeTitle = themeTitle
        self.weeklyObjective = weeklyObjective
        self.sessions = sessions
    }
}

public struct RetentionMilestone: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let code: String
    public let title: String
    public let detail: String
    public let isUnlocked: Bool
    public let progressFraction: Double

    public init(
        id: String,
        code: String,
        title: String,
        detail: String,
        isUnlocked: Bool,
        progressFraction: Double
    ) {
        self.id = id
        self.code = code
        self.title = title
        self.detail = detail
        self.isUnlocked = isUnlocked
        self.progressFraction = progressFraction
    }
}

public struct RetentionSnapshot: Hashable, Codable, Sendable {
    public let currentWeekSessions: Int
    public let weeklyTarget: Int
    public let activeWeekStreak: Int
    public let academyCompletedCount: Int
    public let academyTotalCount: Int
    public let planCompletedCount: Int
    public let planTotalCount: Int
    public let rulesPassedCount: Int
    public let rulesTotalCount: Int
    public let recommendedWeekNumber: Int
    public let readinessCompletionPercent: Int
    public let nextCoachActionTitle: String
    public let nextCoachActionDetail: String
    public let milestones: [RetentionMilestone]

    public init(
        currentWeekSessions: Int,
        weeklyTarget: Int,
        activeWeekStreak: Int,
        academyCompletedCount: Int,
        academyTotalCount: Int,
        planCompletedCount: Int,
        planTotalCount: Int,
        rulesPassedCount: Int,
        rulesTotalCount: Int,
        recommendedWeekNumber: Int,
        readinessCompletionPercent: Int,
        nextCoachActionTitle: String,
        nextCoachActionDetail: String,
        milestones: [RetentionMilestone]
    ) {
        self.currentWeekSessions = currentWeekSessions
        self.weeklyTarget = weeklyTarget
        self.activeWeekStreak = activeWeekStreak
        self.academyCompletedCount = academyCompletedCount
        self.academyTotalCount = academyTotalCount
        self.planCompletedCount = planCompletedCount
        self.planTotalCount = planTotalCount
        self.rulesPassedCount = rulesPassedCount
        self.rulesTotalCount = rulesTotalCount
        self.recommendedWeekNumber = recommendedWeekNumber
        self.readinessCompletionPercent = readinessCompletionPercent
        self.nextCoachActionTitle = nextCoachActionTitle
        self.nextCoachActionDetail = nextCoachActionDetail
        self.milestones = milestones
    }
}

public enum CoachingAndRetentionEngine: Sendable {
    public static func generateEightWeekPlan(profile: AthleteProfile) -> [TrainingWeekPlan] {
        let division = profile.division
        let sledPushSpec = division.stationSpec(for: .sledPush, useMetric: profile.useMetricUnits)
        let sledPullSpec = division.stationSpec(for: .sledPull, useMetric: profile.useMetricUnits)
        let wallBallSpec = division.stationSpec(for: .wallBalls, useMetric: profile.useMetricUnits)
        let lungeSpec = division.stationSpec(for: .sandbagLunges, useMetric: profile.useMetricUnits)
        let farmersSpec = division.stationSpec(for: .farmersCarry, useMetric: profile.useMetricUnits)

        let runCue = profile.archetype == .strengthHeavy
            ? "Keep Run 1–4 cadence calm at Z2–Z3 so legs build 8 km durability."
            : "Pair clean run turnover with patient station setup—zero rushed exits."

        let baseWeeks = [
            TrainingWeekPlan(
                id: "week-1",
                weekNumber: 1,
                phase: .baseHybrid,
                themeTitle: "Erg Technique & Aerobic Rhythm",
                weeklyObjective: "Learn Zone 2–3 pacing and build efficient SkiErg + Row movement patterns.",
                sessions: [
                    CoachSessionItem(
                        id: "w1-s1",
                        weekNumber: 1,
                        dayLabel: "DAY 01",
                        title: "SkiErg Rhythm + Easy 1 km",
                        focusTag: "FORM",
                        estimatedMinutes: 35,
                        prescription: "3 × (400 m SkiErg @ controlled pace + 800 m Zone 2 jog), 60 s rest",
                        coachingNote: "Keep heels quiet and arms straight at top of pull. Protect Run 2 legs.",
                        drillStation: .skiErg
                    ),
                    CoachSessionItem(
                        id: "w1-s2",
                        weekNumber: 1,
                        dayLabel: "DAY 02",
                        title: "Zone 2 Aerobic Base Run",
                        focusTag: "ENGINE",
                        estimatedMinutes: 40,
                        prescription: "6 km continuous conversational pace (Zone 2, nasal-check breathing)",
                        coachingNote: runCue
                    ),
                    CoachSessionItem(
                        id: "w1-s3",
                        weekNumber: 1,
                        dayLabel: "DAY 03",
                        title: "Rowing Posture & Core Strength",
                        focusTag: "MECHANICS",
                        estimatedMinutes: 38,
                        prescription: "3 × 500 m Row @ 26 spm + 3 × 12 goblet squats + dead bugs",
                        coachingNote: "Push with legs first, keep elbows low, practice quick 3-second foot unstrap.",
                        drillStation: .row
                    ),
                    CoachSessionItem(
                        id: "w1-s4",
                        weekNumber: 1,
                        dayLabel: "DAY 04",
                        title: "First Compromised Intro",
                        focusTag: "BRICK",
                        estimatedMinutes: 35,
                        prescription: "1,000 m SkiErg → Roxzone jog → 1 km steady run @ Z3",
                        coachingNote: "Feel how arm fatigue lightly touches early breathing without rushing your first 400 m.",
                        drillStation: .skiErg
                    )
                ]
            ),
            TrainingWeekPlan(
                id: "week-2",
                weekNumber: 2,
                phase: .baseHybrid,
                themeTitle: "Leg Durability & Burpee Cadence",
                weeklyObjective: "Automate step-up Burpee Broad Jumps and introduce official lunging depth.",
                sessions: [
                    CoachSessionItem(
                        id: "w2-s1",
                        weekNumber: 2,
                        dayLabel: "DAY 01",
                        title: "Threshold 1 km Repeats",
                        focusTag: "RUN PACE",
                        estimatedMinutes: 42,
                        prescription: "4 × 1,000 m @ 5K pace + 10 s/km, 90 s jog rest",
                        coachingNote: "Dial in exact split awareness so Run 1 on race day feels effortless."
                    ),
                    CoachSessionItem(
                        id: "w2-s2",
                        weekNumber: 2,
                        dayLabel: "DAY 02",
                        title: "Burpee Metronome Calibration",
                        focusTag: "TECHNIQUE",
                        estimatedMinutes: 36,
                        prescription: "4 × 20 m Step-Up Burpee Broad Jumps + 400 m jog recovery",
                        coachingNote: "Step up cleanly without hopping both feet; save calves for the second half of the race.",
                        drillStation: .burpeeBroadJump
                    ),
                    CoachSessionItem(
                        id: "w2-s3",
                        weekNumber: 2,
                        dayLabel: "DAY 03",
                        title: "Sled Push Lane Mechanics",
                        focusTag: "STRENGTH",
                        estimatedMinutes: 40,
                        prescription: "6 × 12.5 m Sled Push (\(sledPushSpec) or 80% load) · 45 s rest",
                        coachingNote: "Lock arms straight, drive from glutes, keep moving across turn lines.",
                        drillStation: .sledPush
                    ),
                    CoachSessionItem(
                        id: "w2-s4",
                        weekNumber: 2,
                        dayLabel: "DAY 04",
                        title: "Lunges Standard + Easy 5 km",
                        focusTag: "DURABILITY",
                        estimatedMinutes: 45,
                        prescription: "4 × 25 m Lunges (light/bodyweight) → 4 km relaxed Zone 2 run",
                        coachingNote: "Touch back knee softly every rep; build hip flexor tolerance early.",
                        drillStation: .sandbagLunges
                    )
                ]
            ),
            TrainingWeekPlan(
                id: "week-3",
                weekNumber: 3,
                phase: .strengthEngine,
                themeTitle: "Sleds, Rope Pull & Grip Resilience",
                weeklyObjective: "Build confidence under official division sled/kettlebell loads without blowing grip.",
                sessions: [
                    CoachSessionItem(
                        id: "w3-s1",
                        weekNumber: 3,
                        dayLabel: "DAY 01",
                        title: "Heavy Sled Push → Run Brick",
                        focusTag: "COMPROMISED",
                        estimatedMinutes: 44,
                        prescription: "50 m Sled Push (\(sledPushSpec)) + immediate 1 km run × 2 rounds",
                        coachingNote: "Expect heavy quads for 250 m—keep stride quick and turnover light.",
                        drillStation: .sledPush
                    ),
                    CoachSessionItem(
                        id: "w3-s2",
                        weekNumber: 3,
                        dayLabel: "DAY 02",
                        title: "Sled Pull Box & Farmers Grip",
                        focusTag: "PULL ENGINE",
                        estimatedMinutes: 42,
                        prescription: "50 m Sled Pull (\(sledPullSpec)) + 200 m Farmers (\(farmersSpec)) × 2",
                        coachingNote: "Back-pedal low with legs first, save forearms for Farmers Carry.",
                        drillStation: .sledPull
                    ),
                    CoachSessionItem(
                        id: "w3-s3",
                        weekNumber: 3,
                        dayLabel: "DAY 03",
                        title: "Tempo Run 2×2 km + Mobility",
                        focusTag: "AEROBIC",
                        estimatedMinutes: 40,
                        prescription: "2 × 2,000 m @ Z3–Z4 tempo pace, 2 min easy jog between",
                        coachingNote: "Practice nose-mouth rhythmic breathing under mild fatigue."
                    ),
                    CoachSessionItem(
                        id: "w3-s4",
                        weekNumber: 3,
                        dayLabel: "DAY 04",
                        title: "Wall Ball Depth Under Fatigue",
                        focusTag: "FINISHER",
                        estimatedMinutes: 35,
                        prescription: "5 × (300 m run + 20 clean deep Wall Balls · \(wallBallSpec))",
                        coachingNote: "Keep hip crease below parallel even when lungs burn.",
                        drillStation: .wallBalls
                    )
                ]
            ),
            TrainingWeekPlan(
                id: "week-4",
                weekNumber: 4,
                phase: .strengthEngine,
                themeTitle: "Transition Speed & Roxzone Flow",
                weeklyObjective: "Eliminate dead transition seconds and link stations back-to-back cleanly.",
                sessions: [
                    CoachSessionItem(
                        id: "w4-s1",
                        weekNumber: 4,
                        dayLabel: "DAY 01",
                        title: "Compromised 4×1 Brick Session",
                        focusTag: "SIMULATION",
                        estimatedMinutes: 45,
                        prescription: "Splitline Compromised 4×1 (Sled Push, Burpee BJ, Row, Lunges + 1 km)",
                        coachingNote: "Keep every Roxzone transition under 25 s using light jog flow.",
                        launchFormat: .compromisedIntervals
                    ),
                    CoachSessionItem(
                        id: "w4-s2",
                        weekNumber: 4,
                        dayLabel: "DAY 02",
                        title: "Sandbag Lunge Micro-Set Flow",
                        focusTag: "LEG STAMINA",
                        estimatedMinutes: 40,
                        prescription: "100 m Sandbag Lunges (\(lungeSpec)) + 1 km @ race pace × 2",
                        coachingNote: "Tall posture between every step protects Run 8 hip drive.",
                        drillStation: .sandbagLunges
                    ),
                    CoachSessionItem(
                        id: "w4-s3",
                        weekNumber: 4,
                        dayLabel: "DAY 03",
                        title: "8×500 m Negative Split Ergs",
                        focusTag: "PACING",
                        estimatedMinutes: 38,
                        prescription: "Alternate 500 m SkiErg & 500 m Row holding even /500 m target",
                        coachingNote: "Build discipline not to sprint strokes 1–10."
                    ),
                    CoachSessionItem(
                        id: "w4-s4",
                        weekNumber: 4,
                        dayLabel: "DAY 04",
                        title: "60-Min Aerobic Flush + Carry",
                        focusTag: "ENDURANCE",
                        estimatedMinutes: 60,
                        prescription: "50 min Zone 2 run + 3 × 100 m Farmers Carry finish",
                        coachingNote: "Steady shoulders packed down and quick turnover stride."
                    )
                ]
            ),
            TrainingWeekPlan(
                id: "week-5",
                weekNumber: 5,
                phase: .compromisedBuild,
                themeTitle: "Half-HYROX Milestone Simulation",
                weeklyObjective: "Execute a timed Half Sim (4×1 km + 4 stations) to lock your real race baseline.",
                sessions: [
                    CoachSessionItem(
                        id: "w5-s1",
                        weekNumber: 5,
                        dayLabel: "DAY 01",
                        title: "Half Sim Official Time Trial",
                        focusTag: "MILESTONE",
                        estimatedMinutes: 45,
                        prescription: "4 × 1 km Run + SkiErg, Sled Push, Row & Wall Balls at race specs",
                        coachingNote: "Run it on Apple Watch or Garmin Splitline so telemetry calibrates your Week 6 targets.",
                        launchFormat: .halfSim
                    ),
                    CoachSessionItem(
                        id: "w5-s2",
                        weekNumber: 5,
                        dayLabel: "DAY 02",
                        title: "Recovery Flush & Thoracic Openers",
                        focusTag: "RECOVERY",
                        estimatedMinutes: 30,
                        prescription: "30 min easy spin/jog Zone 1–2 + hip flexor & ankle mobility",
                        coachingNote: "Absorb Half Sim strain before heavy weekend bricks."
                    ),
                    CoachSessionItem(
                        id: "w5-s3",
                        weekNumber: 5,
                        dayLabel: "DAY 03",
                        title: "Burpee → 1 km Threshold Brick",
                        focusTag: "CONVERSION",
                        estimatedMinutes: 40,
                        prescription: "80 m Burpee Broad Jumps + immediate 1 km run at target pace",
                        coachingNote: "Control breathing in final 20 m of burpees so Run 5 settles cleanly.",
                        drillStation: .burpeeBroadJump
                    ),
                    CoachSessionItem(
                        id: "w5-s4",
                        weekNumber: 5,
                        dayLabel: "DAY 04",
                        title: "100 Wall Balls Micro-Set Test",
                        focusTag: "FINISH TEST",
                        estimatedMinutes: 35,
                        prescription: "2 km warm run → full \(wallBallSpec) broken into strict 5 s rest sets",
                        coachingNote: "Practice exact rep plan (20-15-15-15-15-10-10) to avoid single-rep pauses.",
                        drillStation: .wallBalls
                    )
                ]
            ),
            TrainingWeekPlan(
                id: "week-6",
                weekNumber: 6,
                phase: .compromisedBuild,
                themeTitle: "Back-Half Fatigue Proofing",
                weeklyObjective: "Master Stations 5–8 (Row, Farmers, Lunges, Wall Balls) on pre-fatigued legs.",
                sessions: [
                    CoachSessionItem(
                        id: "w6-s1",
                        weekNumber: 6,
                        dayLabel: "DAY 01",
                        title: "Back-Half Race Dress Rehearsal",
                        focusTag: "RACE SIM",
                        estimatedMinutes: 55,
                        prescription: "Row 1 km → 1 km run → Farmers 200 m → 1 km run → Lunges 100 m → Wall Balls",
                        coachingNote: "Practice your mid-race gel timing and race shoes + HR strap setup."
                    ),
                    CoachSessionItem(
                        id: "w6-s2",
                        weekNumber: 6,
                        dayLabel: "DAY 02",
                        title: "Broken 1 km Threshold Progression",
                        focusTag: "SPEED END",
                        estimatedMinutes: 44,
                        prescription: "5 × 1,000 m negative-splitting final 2 reps by 4 s/km",
                        coachingNote: "Stay relaxed through shoulders when pace picks up."
                    ),
                    CoachSessionItem(
                        id: "w6-s3",
                        weekNumber: 6,
                        dayLabel: "DAY 03",
                        title: "Dual Sled Efficiency Check",
                        focusTag: "STANDARDS",
                        estimatedMinutes: 42,
                        prescription: "50 m Sled Push (\(sledPushSpec)) + 50 m Sled Pull (\(sledPullSpec)) × 2",
                        coachingNote: "Zero foul line steps and smooth continuous turn transitions.",
                        drillStation: .sledPull
                    ),
                    CoachSessionItem(
                        id: "w6-s4",
                        weekNumber: 6,
                        dayLabel: "DAY 04",
                        title: "Compromised 4×1 Final Push",
                        focusTag: "BRICK",
                        estimatedMinutes: 40,
                        prescription: "Launch 4×1 Compromised mode and aim for < +10 s/km drift",
                        coachingNote: "Use voice coach or Garmin HR alert to cap Zone 4 ceiling.",
                        launchFormat: .compromisedIntervals
                    )
                ]
            ),
            TrainingWeekPlan(
                id: "week-7",
                weekNumber: 7,
                phase: .raceSharpening,
                themeTitle: "Peak Dress Rehearsal & Nutrition Lock",
                weeklyObjective: "Final big volume touch at 75% race scope + full Race Playbook fueling test.",
                sessions: [
                    CoachSessionItem(
                        id: "w7-s1",
                        weekNumber: 7,
                        dayLabel: "DAY 01",
                        title: "6-Station Race Pacing Rehearsal",
                        focusTag: "DRESS REH",
                        estimatedMinutes: 58,
                        prescription: "Half Sim + Farmers Carry & Lunges add-on using exact Race Playbook gels",
                        coachingNote: "Wear race socks, racers, and test watch button workflow under sweat.",
                        launchFormat: .halfSim
                    ),
                    CoachSessionItem(
                        id: "w7-s2",
                        weekNumber: 7,
                        dayLabel: "DAY 02",
                        title: "Easy Aerobic 45-Min Rebuild",
                        focusTag: "ZONE 2",
                        estimatedMinutes: 45,
                        prescription: "45 min flat Zone 2 shakeout run + calf/quad rolling",
                        coachingNote: "Keep heart rate firmly below 75% maxHR."
                    ),
                    CoachSessionItem(
                        id: "w7-s3",
                        weekNumber: 7,
                        dayLabel: "DAY 03",
                        title: "Sharp Erg & Wall Ball Touch",
                        focusTag: "SHARPNESS",
                        estimatedMinutes: 32,
                        prescription: "2 × 500 m SkiErg @ race pace + 2 × 20 clean Wall Balls",
                        coachingNote: "Crisp mechanics, full 90 s rest—leave the gym feeling energized.",
                        drillStation: .wallBalls
                    ),
                    CoachSessionItem(
                        id: "w7-s4",
                        weekNumber: 7,
                        dayLabel: "DAY 04",
                        title: "Gear Check & Checkpoint Card Export",
                        focusTag: "RACE PREP",
                        estimatedMinutes: 20,
                        prescription: "Review Race Playbook checklist, export Pacing Card, and sync Garmin/Apple Watch",
                        coachingNote: "Eliminate all race-morning guesswork before taper week begins."
                    )
                ]
            ),
            TrainingWeekPlan(
                id: "week-8",
                weekNumber: 8,
                phase: .raceSharpening,
                themeTitle: "Race Week Taper & Execution",
                weeklyObjective: "Drop fatigue 45%, stay snappy aerobically, and arrive primed at the start tunnel.",
                sessions: [
                    CoachSessionItem(
                        id: "w8-s1",
                        weekNumber: 8,
                        dayLabel: "DAY 01",
                        title: "Light Primer 3×800 m",
                        focusTag: "TAPER",
                        estimatedMinutes: 28,
                        prescription: "10 min easy warm jog + 3 × 800 m @ Run 1 target pace + strides",
                        coachingNote: "Zero soreness allowed—cut off immediately if legs feel heavy."
                    ),
                    CoachSessionItem(
                        id: "w8-s2",
                        weekNumber: 8,
                        dayLabel: "DAY 02",
                        title: "20-Min Neural Activation",
                        focusTag: "PRIMER",
                        estimatedMinutes: 20,
                        prescription: "250 m SkiErg, 12.5 m light Sled Push, 10 Wall Balls × 2 rounds",
                        coachingNote: "Confirm crisp movement standards without building fatigue."
                    ),
                    CoachSessionItem(
                        id: "w8-s3",
                        weekNumber: 8,
                        dayLabel: "DAY 03",
                        title: "Shakedown 15-Min Jog + Carb Load",
                        focusTag: "FUELING",
                        estimatedMinutes: 20,
                        prescription: "15 min effortless jog + execute T-24h carb & sodium hydration gates",
                        coachingNote: "Finalize chip timing strap, liquids, and Splitline wrist setup."
                    ),
                    CoachSessionItem(
                        id: "w8-s4",
                        weekNumber: 8,
                        dayLabel: "RACE DAY",
                        title: "Execute Full 24-Stage Race Plan",
                        focusTag: "RACE DAY",
                        estimatedMinutes: 75,
                        prescription: "Follow Splitline checkpoint targets: stay calm on Run 1, negative-split Row & Wall Balls",
                        coachingNote: "Trust your 8-week engine—smooth Roxzones, legal reps, relentless finish.",
                        launchFormat: .fullRace
                    )
                ]
            )
        ]

        let scale = max(0.75, min(1.20, profile.adaptiveDifficultyScale))
        let hasAdaptation = profile.equipmentProfile != .officialHyrox || profile.activeJointFlags.contains { $0 != .allGood }
        return baseWeeks.map { week in
            var copy = week
            copy.sessions = week.sessions.map { item in
                var s = item
                if scale != 1.0 && item.launchFormat != .fullRace {
                    s.estimatedMinutes = max(15, Int((Double(item.estimatedMinutes) * scale).rounded()))
                }
                if !profile.useMetricUnits {
                    s.title = s.title
                        .replacingOccurrences(of: "1 km", with: "0.62 mi")
                        .replacingOccurrences(of: "5 km", with: "3.1 mi")
                        .replacingOccurrences(of: "800 m", with: "0.5 mi")
                    s.prescription = s.prescription
                        .replacingOccurrences(of: "1,000 m", with: "0.62 mi")
                        .replacingOccurrences(of: "1 km", with: "0.62 mi")
                        .replacingOccurrences(of: "800 m", with: "0.5 mi")
                        .replacingOccurrences(of: "6 km", with: "3.7 mi")
                        .replacingOccurrences(of: "5 km", with: "3.1 mi")
                        .replacingOccurrences(of: "4 km", with: "2.5 mi")
                        .replacingOccurrences(of: "2 km", with: "1.25 mi")
                        .replacingOccurrences(of: "2,000 m", with: "1.25 mi")
                        .replacingOccurrences(of: "12.5 m", with: "41 ft")
                        .replacingOccurrences(of: "200 m", with: "220 yd")
                        .replacingOccurrences(of: "100 m", with: "110 yd")
                        .replacingOccurrences(of: "s/km", with: "s/mi")
                }
                if hasAdaptation, let station = item.drillStation {
                    let adapted = EquipmentSwapEngine.swap(
                        for: station,
                        equipment: profile.equipmentProfile,
                        division: profile.division,
                        useMetric: profile.useMetricUnits,
                        activeJoints: profile.activeJointFlags
                    )
                    let jointSet = Set(profile.activeJointFlags.filter { $0 != .allGood })
                    let lowImpact = jointSet.contains(.knees) || jointSet.contains(.calvesAchilles)
                    let hasRunComponent = s.prescription.localizedCaseInsensitiveContains("run")
                        || s.prescription.localizedCaseInsensitiveContains("jog")
                        || s.prescription.contains("1 km")
                        || s.prescription.contains("0.62 mi")
                    if hasRunComponent {
                        let cardioTag = lowImpact
                            ? "low-impact bike / brisk walk intervals"
                            : (profile.useMetricUnits ? "steady 400–1,000 m aerobic intervals" : "steady 0.25–0.62 mi aerobic intervals")
                        s.prescription = "\(adapted.substituteTitle) (\(adapted.substituteSpec)) + \(cardioTag)"
                    } else {
                        s.prescription = "\(adapted.substituteTitle) · \(adapted.substituteSpec) (\(adapted.targetDurationLabel))"
                    }
                    if s.title.localizedCaseInsensitiveContains(station.shortName) || s.title.localizedCaseInsensitiveContains(station.displayName) {
                        s.title = "\(adapted.substituteTitle) Block"
                    }
                    s.coachingNote = adapted.jointNote ?? adapted.coachingCue
                }
                return s
            }
            return copy
        }
    }

    private struct WeekKey: Hashable {
        let year: Int
        let week: Int

        init(_ date: Date, calendar: Calendar) {
            let comps = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
            self.year = comps.yearForWeekOfYear ?? 0
            self.week = comps.weekOfYear ?? 0
        }

        func previousWeek(calendar: Calendar) -> WeekKey? {
            var comps = DateComponents()
            comps.yearForWeekOfYear = year
            comps.weekOfYear = week
            comps.weekday = calendar.firstWeekday
            guard let d = calendar.date(from: comps),
                  let prev = calendar.date(byAdding: .weekOfYear, value: -1, to: d) else {
                return nil
            }
            return WeekKey(prev, calendar: calendar)
        }
    }

    public static func evaluateRetention(
        sessions: [RaceSession],
        profile: AthleteProfile,
        completedLessonIDs: Set<String>,
        completedPlanWorkoutIDs: Set<String>,
        completedQuizIDs: Set<String>,
        weeklyTarget: Int,
        restPassDates: [Date] = [],
        now: Date = Date()
    ) -> RetentionSnapshot {
        let clampedTarget = max(1, min(7, weeklyTarget))
        var calendar = Calendar(identifier: .iso8601)
        calendar.firstWeekday = 2
        let realSessions = sessions.filter { !$0.isDemoData && $0.date <= now }

        let currentWeek = WeekKey(now, calendar: calendar)
        let currentWeekCount = realSessions.filter { session in
            WeekKey(session.date, calendar: calendar) == currentWeek
        }.count

        var activeWeekCounts: [WeekKey: Int] = [:]
        for session in realSessions {
            activeWeekCounts[WeekKey(session.date, calendar: calendar), default: 0] += 1
        }
        for passDate in restPassDates {
            activeWeekCounts[WeekKey(passDate, calendar: calendar), default: 0] += 1
        }
        var streak = 0
        var cursorWeek: WeekKey? = currentWeek
        if let cw = cursorWeek, (activeWeekCounts[cw] ?? 0) == 0 {
            cursorWeek = cw.previousWeek(calendar: calendar)
        }
        while let cw = cursorWeek, (activeWeekCounts[cw] ?? 0) > 0 {
            streak += 1
            cursorWeek = cw.previousWeek(calendar: calendar)
        }

        let hasRestThisWeek = restPassDates.contains { WeekKey($0, calendar: calendar) == currentWeek }

        let academyTotal = HybridStation.allCases.count + BeginnerAcademyEngine.foundationsLessons().count
        let academyCompleted = min(academyTotal, completedLessonIDs.count)

        let isStarter = (profile.experienceLevel == .startingFresh)
        let starterWeeks = isStarter ? StarterOnRampEngine.generateTwelveWeekOnRamp(profile: profile) : []
        let planTotal = isStarter ? 36 : 32
        let trackCompletedCount = isStarter
            ? completedPlanWorkoutIDs.filter { $0.hasPrefix("onramp-") }.count
            : completedPlanWorkoutIDs.filter { !$0.hasPrefix("onramp-") }.count
        let planCompleted = min(planTotal, trackCompletedCount)

        let rulesTotal = BeginnerAcademyEngine.rulesCheckQuestions().count
        let rulesPassed = min(rulesTotal, completedQuizIDs.count)

        let recommendedWeek: Int
        if isStarter {
            recommendedWeek = starterWeeks.first(where: { week in
                week.sessions.contains { !completedPlanWorkoutIDs.contains($0.id) }
            })?.weekNumber ?? 12
        } else {
            let weeksOut = max(0, min(7, (profile.daysToRace + 6) / 7))
            recommendedWeek = max(1, min(8, 8 - weeksOut))
        }

        // Composite readiness score combining Academy (30%), Rules (20%), Plan (35%), Telemetry (15%)
        let academyRatio = Double(academyCompleted) / Double(max(1, academyTotal))
        let rulesRatio = Double(rulesPassed) / Double(max(1, rulesTotal))
        let planRatio = Double(planCompleted) / Double(max(1, planTotal))
        let telemetryRatio = min(1.0, Double(realSessions.count) / 3.0)
        let readinessPercent = Int(((academyRatio * 0.30 + rulesRatio * 0.20 + planRatio * 0.35 + telemetryRatio * 0.15) * 100.0).rounded())

        let nextTitle: String
        let nextDetail: String
        if hasRestThisWeek {
            nextTitle = "Recovery Pass Active · Streak Protected"
            nextDetail = "Intentional recovery locks in adaptation. Resume Week \(recommendedWeek) whenever you feel fresh."
        } else if academyCompleted < 3 && profile.trainingMode == .racePrep {
            nextTitle = "Study 3 Station Tutorials"
            nextDetail = "Master SkiErg, Sled Push & Sled Pull standards in Coach → Tutorials to lock race-legal form."
        } else if rulesPassed < rulesTotal && profile.trainingMode == .racePrep {
            nextTitle = "Pass the Rules Check"
            nextDetail = "\(rulesPassed)/\(rulesTotal) rule scenarios cleared. Take 90s in Coach → Basics to avoid penalties."
        } else if currentWeekCount < clampedTarget {
            let remaining = clampedTarget - currentWeekCount
            let streakCopy = streak > 0 ? "keep your \(streak)-week streak alive" : "start your weekly momentum streak"
            nextTitle = "Complete \(remaining) More Session\(remaining == 1 ? "" : "s") This Week"
            nextDetail = "Jump into Week \(recommendedWeek) in the Coach tab or log a watch workout to \(streakCopy)."
        } else {
            nextTitle = "Weekly Target Hit · Review Week \(recommendedWeek)"
            nextDetail = "All \(clampedTarget) weekly sessions logged. Stay fresh and keep recovery sharp."
        }

        let milestones: [RetentionMilestone] = [
            RetentionMilestone(
                id: "ms-telemetry",
                code: "01",
                title: "FIRST WORKOUT",
                detail: "Log a live workout, Garmin .FIT, or Apple Watch session",
                isUnlocked: !realSessions.isEmpty,
                progressFraction: realSessions.isEmpty ? 0 : 1
            ),
            RetentionMilestone(
                id: "ms-scholar",
                code: "02",
                title: "FORM SCHOLAR",
                detail: "Master all 8 station tutorials & standards (\(academyCompleted)/\(academyTotal))",
                isUnlocked: academyCompleted >= 8,
                progressFraction: min(1.0, Double(academyCompleted) / 8.0)
            ),
            RetentionMilestone(
                id: "ms-rules",
                code: "03",
                title: "RACE-LEGAL",
                detail: "Pass all \(rulesTotal) judge & penalty checks",
                isUnlocked: rulesPassed >= rulesTotal,
                progressFraction: Double(rulesPassed) / Double(max(1, rulesTotal))
            ),
            RetentionMilestone(
                id: "ms-brick",
                code: "04",
                title: "WORKOUT BUILDER",
                detail: "Check off 8+ coaching plan workouts (\(planCompleted)/8)",
                isUnlocked: planCompleted >= 8,
                progressFraction: min(1.0, Double(planCompleted) / 8.0)
            ),
            RetentionMilestone(
                id: "ms-cadence",
                code: "05",
                title: "WEEKLY RHYTHM",
                detail: "Hit your \(clampedTarget)-session weekly target",
                isUnlocked: currentWeekCount >= clampedTarget,
                progressFraction: min(1.0, Double(currentWeekCount) / Double(clampedTarget))
            ),
            RetentionMilestone(
                id: "ms-ready",
                code: "06",
                title: "EVENT READY",
                detail: "Reach 80%+ total Coaching & Academy readiness",
                isUnlocked: readinessPercent >= 80,
                progressFraction: min(1.0, Double(readinessPercent) / 80.0)
            )
        ]

        return RetentionSnapshot(
            currentWeekSessions: currentWeekCount,
            weeklyTarget: clampedTarget,
            activeWeekStreak: streak,
            academyCompletedCount: academyCompleted,
            academyTotalCount: academyTotal,
            planCompletedCount: planCompleted,
            planTotalCount: planTotal,
            rulesPassedCount: rulesPassed,
            rulesTotalCount: rulesTotal,
            recommendedWeekNumber: recommendedWeek,
            readinessCompletionPercent: readinessPercent,
            nextCoachActionTitle: nextTitle,
            nextCoachActionDetail: nextDetail,
            milestones: milestones
        )
    }

    private static func startOfWeek(for date: Date, calendar: Calendar) -> Date {
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }
}
