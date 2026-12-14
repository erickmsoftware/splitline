import Foundation

// MARK: - HYROX Beginner Academy, Standards, Rules Check & First-Race Estimator

public enum StrengthBackground: String, CaseIterable, Identifiable, Codable, Sendable {
    case runningFirst
    case balancedGym
    case strengthFirst

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .runningFirst: "Runner Background"
        case .balancedGym: "Balanced Fitness"
        case .strengthFirst: "Strength / CrossFit"
        }
    }

    public var subtitle: String {
        switch self {
        case .runningFirst: "Strong aerobic engine, newer to heavy sleds & carries"
        case .balancedGym: "Mix of 5–10 km runs and functional strength classes"
        case .strengthFirst: "Confident on sleds & lunges, building 8 km run stamina"
        }
    }
}

public struct StationTutorial: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let station: HybridStation
    public let orderNumber: Int
    public let officialSpec: String
    public let difficultyBadge: String
    public let movementStandard: String
    public let executionSteps: [String]
    public let judgeNoRepTraps: [String]
    public let beginnerPacingRule: String
    public let scalingDrillTitle: String
    public let scalingDrillDetail: String
    public let estimatedMinutes: Int

    public init(
        id: String,
        station: HybridStation,
        orderNumber: Int,
        officialSpec: String,
        difficultyBadge: String,
        movementStandard: String,
        executionSteps: [String],
        judgeNoRepTraps: [String],
        beginnerPacingRule: String,
        scalingDrillTitle: String,
        scalingDrillDetail: String,
        estimatedMinutes: Int
    ) {
        self.id = id
        self.station = station
        self.orderNumber = orderNumber
        self.officialSpec = officialSpec
        self.difficultyBadge = difficultyBadge
        self.movementStandard = movementStandard
        self.executionSteps = executionSteps
        self.judgeNoRepTraps = judgeNoRepTraps
        self.beginnerPacingRule = beginnerPacingRule
        self.scalingDrillTitle = scalingDrillTitle
        self.scalingDrillDetail = scalingDrillDetail
        self.estimatedMinutes = estimatedMinutes
    }
}

public struct HyroxFoundationsLesson: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let code: String
    public let title: String
    public let subtitle: String
    public let readMinutes: Int
    public let bulletTakeaways: [String]
    public let proTip: String

    public init(
        id: String,
        code: String,
        title: String,
        subtitle: String,
        readMinutes: Int,
        bulletTakeaways: [String],
        proTip: String
    ) {
        self.id = id
        self.code = code
        self.title = title
        self.subtitle = subtitle
        self.readMinutes = readMinutes
        self.bulletTakeaways = bulletTakeaways
        self.proTip = proTip
    }
}

public struct RulesCheckQuestion: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let stationLabel: String
    public let question: String
    public let options: [String]
    public let correctIndex: Int
    public let explanation: String

    public init(
        id: String,
        stationLabel: String,
        question: String,
        options: [String],
        correctIndex: Int,
        explanation: String
    ) {
        self.id = id
        self.stationLabel = stationLabel
        self.question = question
        self.options = options
        self.correctIndex = correctIndex
        self.explanation = explanation
    }
}

public struct FirstRaceEstimate: Hashable, Codable, Sendable {
    public let estimatedFinishSeconds: TimeInterval
    public let projectedRun1kmSeconds: TimeInterval
    public let projectedStationsSeconds: TimeInterval
    public let projectedRoxzoneSeconds: TimeInterval
    public let recommendedArchetype: AthleteArchetype
    public let rationale: String

    public init(
        estimatedFinishSeconds: TimeInterval,
        projectedRun1kmSeconds: TimeInterval,
        projectedStationsSeconds: TimeInterval,
        projectedRoxzoneSeconds: TimeInterval,
        recommendedArchetype: AthleteArchetype,
        rationale: String
    ) {
        self.estimatedFinishSeconds = estimatedFinishSeconds
        self.projectedRun1kmSeconds = projectedRun1kmSeconds
        self.projectedStationsSeconds = projectedStationsSeconds
        self.projectedRoxzoneSeconds = projectedRoxzoneSeconds
        self.recommendedArchetype = recommendedArchetype
        self.rationale = rationale
    }
}

public struct HyroxGlossaryTerm: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let term: String
    public let tag: String
    public let plainEnglish: String
    public let whyItMatters: String

    public init(id: String, term: String, tag: String, plainEnglish: String, whyItMatters: String) {
        self.id = id
        self.term = term
        self.tag = tag
        self.plainEnglish = plainEnglish
        self.whyItMatters = whyItMatters
    }
}

public enum BeginnerAcademyEngine: Sendable {
    public static func stationTutorials(for division: RaceDivision, useMetric: Bool = true) -> [StationTutorial] {
        HybridStation.allCases.map { station in
            buildTutorial(for: station, division: division, useMetric: useMetric)
        }
    }

    private static func buildTutorial(
        for station: HybridStation,
        division: RaceDivision,
        useMetric: Bool
    ) -> StationTutorial {
        let spec = division.stationSpec(for: station, useMetric: useMetric)

        switch station {
        case .skiErg:
            return StationTutorial(
                id: "tutorial-skierg",
                station: .skiErg,
                orderNumber: 1,
                officialSpec: spec,
                difficultyBadge: "PACING CONTROL",
                movementStandard: "Complete 1,000 m on a Concept2 SkiErg with both feet staying inside your assigned station mat until the monitor hits 0 m.",
                executionSteps: [
                    "Keep heels planted or raise smoothly to tall extension at catch—avoid squatting deep before Run 2.",
                    "Drive handles straight down close to hips using lats and core compression at 36–42 spm.",
                    "Wait for the judge to verify 1,000 m on screen before dropping handles and stepping out."
                ],
                judgeNoRepTraps: [
                    "Stepping off the erg while 1–3 m remain coasting on the flywheel without hitting zero.",
                    "Do not touch the damper lever after the previous heat unless instructed; monitor resets at 1,000 m."
                ],
                beginnerPacingRule: "Save 5–8 s/500 m below your 1 km max test. Winning 4 seconds here often costs 18 seconds on Run 2.",
                scalingDrillTitle: "3×400 m Rhythm Calibration",
                scalingDrillDetail: "Set damper 5–6 and practice locking an even /500 m split within ±1 second across all three sets with 45 s recovery.",
                estimatedMinutes: 14
            )

        case .sledPush:
            return StationTutorial(
                id: "tutorial-sledpush",
                station: .sledPush,
                orderNumber: 2,
                officialSpec: spec,
                difficultyBadge: "QUAD LOAD",
                movementStandard: "Push the loaded sled across 4 × 12.5 m lanes (50 m total). The entire front plate of the sled must clear each turn line.",
                executionSteps: [
                    "Lock elbows straight against the high poles OR press chest/forearms tight into upright bars to avoid triceps fatigue.",
                    "Take short, rapid, pigeon-toed steps while leaning 45° forward so momentum never stalls.",
                    "Drive two steps past each turn line before pausing briefly to switch ends cleanly."
                ],
                judgeNoRepTraps: [
                    "Leaving the lane before the whole sled crosses the line triggers a distance penalty or forced re-push.",
                    "Standing too upright lets carpet friction spike—once the sled stops dead, restarting costs huge heart rate."
                ],
                beginnerPacingRule: "Plan 3–4 short 6 s breathers strictly AT the 12.5 m turn lines—never stop mid-lane.",
                scalingDrillTitle: "4×12.5 m Lock-Arm Drive + 400 m Shakeout",
                scalingDrillDetail: "Practice starting at 75% division weight, walking cleanly out of each push straight into a 400 m relaxed trot.",
                estimatedMinutes: 18
            )

        case .sledPull:
            return StationTutorial(
                id: "tutorial-sledpull",
                station: .sledPull,
                orderNumber: 3,
                officialSpec: spec,
                difficultyBadge: "GRIP & POSTERIOR",
                movementStandard: "Pull the sled 4 × 12.5 m (50 m total) using the rope while staying completely inside the designated athlete standing box.",
                executionSteps: [
                    "Anchor back to the rear edge of the box with tension already pulled tight before flexing hips.",
                    "Take 3–4 heavy walk-back steps leaning low against the rope, then finish the end with quick hand-over-hand pulls.",
                    "Coil/kick the slack rope off to one side rather than under your heels so you don't trip."
                ],
                judgeNoRepTraps: [
                    "Stepping on or outside the white boundary lines of the athlete box = instant warning, then 5 m / 15 s penalty.",
                    "Letting the front of the sled miss the end mark forces an awkward final tug inside cramped space."
                ],
                beginnerPacingRule: "Use legs + bodyweight walk-backs first; save forearm grip for Farmers Carry later in the race.",
                scalingDrillTitle: "Box-Line Rope Walk + Coil Control",
                scalingDrillDetail: "Mark a 1.8 m boundary on gym turf and pull 4×12.5 m alternating walk-backs and fast hand-over-hand pulls.",
                estimatedMinutes: 18
            )

        case .burpeeBroadJump:
            return StationTutorial(
                id: "tutorial-bbj",
                station: .burpeeBroadJump,
                orderNumber: 4,
                officialSpec: spec,
                difficultyBadge: "HEART-RATE SPIKE",
                movementStandard: "Cover 80 m of chest-to-floor burpees followed by two-foot broad jumps. Hands must plant within one foot-length behind your toe line.",
                executionSteps: [
                    "Drop knees softly, touch chest cleanly to floor, then STEP UP (one foot then the other) instead of snapping both feet.",
                    "Bring rear foot smoothly close to hands without crossing the invisible hand line, then explode into a medium controlled jump.",
                    "Breathe out at the top of every step-up to stop heart rate from crossing 95% max before halfway."
                ],
                judgeNoRepTraps: [
                    "Walking or stepping forward with feet after standing before jumping = No Rep or 5 m walk-back.",
                    "Chest not touching floor cleanly, or taking hands off past the front edge of your toes while jumping."
                ],
                beginnerPacingRule: "Medium jump length + rhythmic step-up beats max-distance leaps that blow your calves at 30 m.",
                scalingDrillTitle: "3×20 m Step-Up Cadence Metronome",
                scalingDrillDetail: "Count 'drop – push – step – step – hop' on every rep at ~16 reps/min to automate zero-thinking mechanics.",
                estimatedMinutes: 16
            )

        case .row:
            return StationTutorial(
                id: "tutorial-row",
                station: .row,
                orderNumber: 5,
                officialSpec: spec,
                difficultyBadge: "BREATH RESET",
                movementStandard: "Row 1,000 m on a Concept2 RowErg. Wait for the monitor to display 0 m remaining before unstrapping.",
                executionSteps: [
                    "Strap across the widest ball of each foot once quickly—don't overtighten straps so you can kick out in 2 seconds.",
                    "Push smoothly through heels at 26–28 strokes/min; exhale forcefully during the drive, relax hands on recovery.",
                    "Ease cadence cleanly on the final 30 m while breathing in through nose to prep Run 6."
                ],
                judgeNoRepTraps: [
                    "Leaving straps early while flywheel counts down last 2 meters (judge can pause you back onto seat).",
                    "Pulling with bent arms before leg drive wastes biceps right before Farmers Carry."
                ],
                beginnerPacingRule: "Use Row as an active metabolic reset: hold 5K + 4 s/500 m rather than chasing a single-erg PR.",
                scalingDrillTitle: "2×500 m + Fast Unstrap Exit",
                scalingDrillDetail: "Row 500 m at target pace, unstrap both feet in under 3 seconds, and immediately jog 200 m smoothly.",
                estimatedMinutes: 14
            )

        case .farmersCarry:
            return StationTutorial(
                id: "tutorial-farmers",
                station: .farmersCarry,
                orderNumber: 6,
                officialSpec: spec,
                difficultyBadge: "GRIP & POSTURE",
                movementStandard: "Carry two kettlebells 200 m continuously without dropping them outside brief regulated chalk-free grip resets inside lane.",
                executionSteps: [
                    "Pick up bells cleanly via hinge, pack shoulder blades down and back, and lock eyes 5 m ahead on the lane.",
                    "Use short quick running/fast-walk steps keeping bells away from hitting your knees/IT band.",
                    "If forearms burn at 100 m, set both bells down neatly together, shake fingers 4 s, and drive home."
                ],
                judgeNoRepTraps: [
                    "Dropping/tossing kettlebells forward on the run or letting bells crash unsafely incurs a time penalty.",
                    "Missing a lap count on multi-loop 200 m lanes—count loops aloud and watch your lane judge."
                ],
                beginnerPacingRule: "A planned 5 s reset at 100 m saves 30 s vs frying grip to failure at 160 m.",
                scalingDrillTitle: "2×100 m Loaded Posture March",
                scalingDrillDetail: "Walk briskly holding race kettlebells after 30 s of dead-hang bar grip to simulate pre-fatigued forearms.",
                estimatedMinutes: 14
            )

        case .sandbagLunges:
            return StationTutorial(
                id: "tutorial-lunges",
                station: .sandbagLunges,
                orderNumber: 7,
                officialSpec: spec,
                difficultyBadge: "MENTAL CRUX",
                movementStandard: "Lunge 100 m carrying the sandbag across both shoulders with your rear knee clearly touching the floor on every rep.",
                executionSteps: [
                    "Center the bag evenly over upper traps (never low on neck) and drape wrists lightly over front handles.",
                    "Take shoulder-width alternating steps—don't walk a tightrope—kiss the back knee softly, then drive up.",
                    "Exhale cleanly on every upward drive and keep chest tall so Run 8 legs don't lock up."
                ],
                judgeNoRepTraps: [
                    "Dropping the sandbag to the floor (first drop = warning/penalty zone, second drop = disqualification in strict heats).",
                    "Rear knee hovering 2 cm off carpet = No Rep (step back or re-lunge in place) or shuffling forward between reps."
                ],
                beginnerPacingRule: "Never rush the first 25 m into knee-smash soreness; steady 1 step/2 s beats resting at 60 m.",
                scalingDrillTitle: "4×25 m Metronome Touch-and-Drive",
                scalingDrillDetail: "Practice soft rear-knee taps across 25 m sets focusing on vertical torso and zero bag bounce.",
                estimatedMinutes: 16
            )

        case .wallBalls:
            return StationTutorial(
                id: "tutorial-wallballs",
                station: .wallBalls,
                orderNumber: 8,
                officialSpec: spec,
                difficultyBadge: "FINISH SPRINT",
                movementStandard: "Complete \(division == .openWomen || division == .doublesWomen ? 75 : 100) valid squats below parallel (hip crease < top of knee) throwing the ball to hit the target center.",
                executionSteps: [
                    "Set toes 15–25 cm from rig base, catch ball close to chest with elbows tucked down—never arms stretched forward.",
                    "Ride the catch straight into hip-crease-below-knee depth and drive immediately using legs and hips.",
                    "Break cleanly into disciplined micro-sets (e.g., 20-15-15-15-15-10-10) keeping rests strictly under 6 seconds."
                ],
                judgeNoRepTraps: [
                    "Shallow squat (hip crease stays above knee) = most common No Rep, wasting precious energy.",
                    "Missing target height or dropping hands early instead of riding the bounce off the chest."
                ],
                beginnerPacingRule: "Stop every set 2 reps BEFORE form breaks rather than hitting failure and staring at the ball for 25 s.",
                scalingDrillTitle: "Emom 5 × 15 Deep Standard Throws",
                scalingDrillDetail: "Throw 15 clean reps below parallel every 60 seconds after a 600 m run so squat depth holds under fatigue.",
                estimatedMinutes: 16
            )
        }
    }

    public static func foundationsLessons() -> [HyroxFoundationsLesson] {
        [
            HyroxFoundationsLesson(
                id: "lesson-architecture",
                code: "01",
                title: "How HYROX Actually Works",
                subtitle: "8 × 1 km runs + 8 sequential stations in a single nonstop clock",
                readMinutes: 3,
                bulletTakeaways: [
                    "Every athlete runs the exact same order: 1 km Run → Station 1 (SkiErg) → 1 km Run → Station 2 (Sled Push)... ending with Wall Balls.",
                    "Running represents over 50% of total race time for almost every athlete—protecting leg freshness matters more than crushing Station 1.",
                    "Watch laps carefully on the indoor run track: your ankle chip counts your transitions, not the arena screen alone."
                ],
                proTip: "Think of HYROX as a 60–95 minute aerobic race interrupted by 8 brief strength tests—never sprint Run 1."
            ),
            HyroxFoundationsLesson(
                id: "lesson-roxzone",
                code: "02",
                title: "Mastering the Roxzone",
                subtitle: "Hidden free speed: jogging smoothly between runs and stations",
                readMinutes: 2,
                bulletTakeaways: [
                    "The Roxzone is the transition corridor connecting the run track to every workout station—the clock keeps ticking while you walk it.",
                    "Beginners routinely lose 5–8 minutes simply walking slowly into stations and hunting for their lane.",
                    "Learn your IN and OUT chutes before your wave starts and jog gently into/out of each station."
                ],
                proTip: "Shaving 15 seconds per Roxzone transition across 8 stations saves a full 2:00 off your finish time with zero extra fitness."
            ),
            HyroxFoundationsLesson(
                id: "lesson-penalties",
                code: "03",
                title: "Judge Standards & Penalties",
                subtitle: "Avoid avoidable 3–5 minute time penalties on race day",
                readMinutes: 3,
                bulletTakeaways: [
                    "Incomplete run laps carry heavy automatic 3–5 minute time penalties added to official results—count laps consistently.",
                    "Leaving a Sled Push early, stepping outside the Sled Pull box, dropping the Sandbag, or shallow Wall Balls trigger immediate judge calls.",
                    "Respect your volunteer judge: fix the movement cue immediately instead of arguing while the race clock rolls."
                ],
                proTip: "Clean movement on every rep is always faster than doing 15 no-repped Wall Balls under high lactate."
            ),
            HyroxFoundationsLesson(
                id: "lesson-first-pacing",
                code: "04",
                title: "Pacing Your First Finish",
                subtitle: "The negative-adrenaline blueprint for finishing strong at Wall Balls",
                readMinutes: 3,
                bulletTakeaways: [
                    "Start Run 1 at 10–15 s/km SLOWER than your standalone 5K pace—tunnel energy tricks 80% of first-timers into burning matches early.",
                    "Expect legs to feel heavy for the first 250 m after Sled Push, Burpee Broad Jumps, and Sandbag Lunges ('compromised running').",
                    "Set micro-break rules before entering the hall (e.g., max 6 s at sled turn lines and wall ball breaks)."
                ],
                proTip: "Train Station → 1 km Run 'bricks' once a week so heavy legs exiting Sled Push feel normal on race day."
            )
        ]
    }

    public static func rulesCheckQuestions() -> [RulesCheckQuestion] {
        [
            RulesCheckQuestion(
                id: "rule-roxzone-clock",
                stationLabel: "ROXZONE & TIMING",
                question: "Does the official race clock pause while you walk through the Roxzone between a 1 km run and a station?",
                options: [
                    "Yes, transition zones stop the clock up to 60 seconds",
                    "No, the race clock runs continuously from start horn to Wall Balls",
                    "Only before Sled Push and Sandbag Lunges"
                ],
                correctIndex: 1,
                explanation: "Official HYROX chip timing runs continuously across all runs, Roxzone transitions, and stations."
            ),
            RulesCheckQuestion(
                id: "rule-sled-pull",
                stationLabel: "03 · SLED PULL",
                question: "During Sled Pull, what happens if your back foot steps onto or outside the rear white boundary line of the athlete box?",
                options: [
                    "It is allowed if the sled keeps moving",
                    "Head judge issues a warning / time penalty because you must pull inside the box",
                    "You restart the full 50 m distance from zero"
                ],
                correctIndex: 1,
                explanation: "Both feet must stay within the marked athlete box while pulling tension on the sled rope."
            ),
            RulesCheckQuestion(
                id: "rule-bbj",
                stationLabel: "04 · BURPEE BROAD JUMP",
                question: "Which movement sequence is legal on Burpee Broad Jumps?",
                options: [
                    "Step back, touch chest to floor, step feet forward near hands, two-foot jump",
                    "Take two giant walking lunges between burpees",
                    "Jump forward on one foot to protect tired calves"
                ],
                correctIndex: 0,
                explanation: "Stepping down and stepping up cleanly is legal—just land the broad jump with both feet and keep feet behind hands on takeoff."
            ),
            RulesCheckQuestion(
                id: "rule-sandbag",
                stationLabel: "07 · SANDBAG LUNGES",
                question: "What causes the most common penalty during the 100 m Sandbag Lunges?",
                options: [
                    "Touching the back knee softly to the floor",
                    "Dropping the sandbag onto the turf or failing to touch the rear knee",
                    "Shifting hand grip on the handles while standing tall"
                ],
                correctIndex: 1,
                explanation: "Every rep requires rear knee floor contact, and dropping the sandbag carries an immediate penalty (second drop can disqualify)."
            ),
            RulesCheckQuestion(
                id: "rule-wallballs",
                stationLabel: "08 · WALL BALLS",
                question: "When does a Wall Ball throw officially count as a valid rep?",
                options: [
                    "When the ball hits the target even on a half-squat",
                    "Only when hip crease descends below parallel AND the ball hits the target zone",
                    "Whenever the athlete catches the ball above waist height"
                ],
                correctIndex: 1,
                explanation: "Both standards must be met on every rep: clear squat depth below knee crease plus clean target contact."
            ),
            RulesCheckQuestion(
                id: "rule-runs",
                stationLabel: "TRACK & LAPS",
                question: "Why should beginners track 1 km laps on both the overhead lap screen and their watch?",
                options: [
                    "Extra run laps give bonus time credit",
                    "Missing a lap before exiting the IN arch results in a multi-minute time penalty",
                    "Judges tap every athlete on the shoulder after 1,000 m"
                ],
                correctIndex: 1,
                explanation: "Athletes are responsible for counting their own run laps; short runs incur steep time penalties."
            )
        ]
    }

    public static func estimateFirstRace(
        fiveKSeconds: TimeInterval,
        strength: StrengthBackground,
        division: RaceDivision,
        useMetric: Bool = true
    ) -> FirstRaceEstimate {
        let clamped5k = min(max(fiveKSeconds, 960), 2700) // 16:00 .. 45:00
        let fresh1k = clamped5k / 5.0

        // Compromised 8km total pacing factor varies with strength resilience
        let fatigueRunFactor: Double
        let stationBaselineSeconds: Double
        let recommendedArchetype: AthleteArchetype

        switch strength {
        case .runningFirst:
            fatigueRunFactor = 1.15
            stationBaselineSeconds = 2120 // ~35:20
            recommendedArchetype = .strongRunner
        case .balancedGym:
            fatigueRunFactor = 1.11
            stationBaselineSeconds = 1860 // ~31:00
            recommendedArchetype = .balancedHybrid
        case .strengthFirst:
            fatigueRunFactor = 1.08
            stationBaselineSeconds = 1650 // ~27:30
            recommendedArchetype = .strengthHeavy
        }

        let projected1k = (fresh1k * fatigueRunFactor).rounded()
        let projectedRuns = projected1k * 8.0
        let projectedStations = (stationBaselineSeconds * division.stationDifficultyFactor).rounded()
        let roxzonePerTurn = min(max(fresh1k * 0.14, 24), 52).rounded()
        let projectedRoxzone = roxzonePerTurn * 8.0

        let rawTotal = projectedRuns + projectedStations + projectedRoxzone
        let clampedTotal = min(max(rawTotal, 2700), 9000)

        let rationale = "Based on a \(SplitlineFormatters.formatClock(clamped5k)) 5K and \(strength.displayName.lowercased()), your sustainable compromised run target is \(SplitlineFormatters.formatPace(projected1k, useMetric: useMetric)) with \(SplitlineFormatters.formatClock(projectedStations)) across all 8 \(division.displayName) stations."

        return FirstRaceEstimate(
            estimatedFinishSeconds: clampedTotal,
            projectedRun1kmSeconds: projected1k,
            projectedStationsSeconds: projectedStations,
            projectedRoxzoneSeconds: projectedRoxzone,
            recommendedArchetype: recommendedArchetype,
            rationale: rationale
        )
    }

    public static func glossaryTerms() -> [HyroxGlossaryTerm] {
        [
            HyroxGlossaryTerm(
                id: "gl-format",
                term: "HYROX Race Format",
                tag: "BASICS",
                plainEnglish: "Every race runs the exact same sequence: 1 km Run followed by 1 workout station, repeated 8 times (SkiErg, Sled Push, Sled Pull, Burpee Broad Jump, Row, Farmers Carry, Sandbag Lunges, Wall Balls).",
                whyItMatters: "You can train the exact order before race day so there are zero surprises on the floor."
            ),
            HyroxGlossaryTerm(
                id: "gl-roxzone",
                term: "Roxzone (Transitions)",
                tag: "AMBER · CLOCK",
                plainEnglish: "The corridor linking the indoor running track to each workout station. Your total race clock keeps ticking while you walk or jog through it.",
                whyItMatters: "Lightly jogging into and out of stations easily saves 3–6 minutes over walking slowly."
            ),
            HyroxGlossaryTerm(
                id: "gl-compromised",
                term: "Compromised Running",
                tag: "CYAN · PACE",
                plainEnglish: "Running 1 km immediately after heavy legs or grip fatigue—like exiting Sled Push or Sandbag Lunges.",
                whyItMatters: "Splitline intentionally scales your target run paces slightly slower on later laps instead of guessing flat 5K splits."
            ),
            HyroxGlossaryTerm(
                id: "gl-divisions",
                term: "Open vs. Pro Division",
                tag: "WEIGHTS",
                plainEnglish: "Same running distance for all athletes, but Pro divisions carry heavier sleds, kettlebells, sandbags, and Wall Balls. Doubles split stations 50/50 with a partner.",
                whyItMatters: "Most first-timers pick Open (or Doubles) to build confidence before stepping up to Pro."
            ),
            HyroxGlossaryTerm(
                id: "gl-norep",
                term: "No-Rep & Time Penalties",
                tag: "JUDGES",
                plainEnglish: "Volunteer judges check standards like squat depth on Wall Balls, back knee floor contact on Lunges, and staying inside the Sled Pull box. Short runs add 3–5 min penalties.",
                whyItMatters: "Review the Judge No-Rep Traps inside Coach → Tutorials so you keep 100% clean reps."
            ),
            HyroxGlossaryTerm(
                id: "gl-erg",
                term: "Erg Damper & /500m Split",
                tag: "STATIONS 1 & 5",
                plainEnglish: "The Concept2 flywheel lever (1–10) adjusts air resistance, while the screen displays your pace per 500 meters.",
                whyItMatters: "Beginners perform best at damper 5–6 with smooth strokes rather than cranking damper 10 and burning out."
            ),
            HyroxGlossaryTerm(
                id: "gl-archetype",
                term: "Pacing Style (Runner / Balanced / Strength)",
                tag: "RACE PLAN",
                plainEnglish: "Controls whether your race goal puts slightly more time toward steady runs or fast heavy stations.",
                whyItMatters: "Pick Strength if you move sleds quickly, or Runner if running is where you make up time."
            ),
            HyroxGlossaryTerm(
                id: "gl-load",
                term: "Weekly Balance & Readiness",
                tag: "TODAY SCORE",
                plainEnglish: "Tracks your 7-day running and strength workload alongside sleep, resting heart rate, and recovery signals from Apple Health.",
                whyItMatters: "Helps you pair hard race-style sessions with easy days so your legs show up fresh."
            ),
            HyroxGlossaryTerm(
                id: "gl-zones",
                term: "Heart Rate Zones (Z1–Z5)",
                tag: "TRAINING",
                plainEnglish: "Five effort levels based on your personal heart rate—Z2 is conversational easy cardio, while Z4–Z5 are hard race efforts.",
                whyItMatters: "Keeping most training in Z2 builds endurance without burning you out before race-pace sessions."
            ),
            HyroxGlossaryTerm(
                id: "gl-hrv",
                term: "HRV (Recovery Score)",
                tag: "RECOVERY",
                plainEnglish: "Heart Rate Variability measures tiny beat-to-beat timing changes while resting. Higher than your normal range usually means you are recovered.",
                whyItMatters: "A sharp drop in HRV alongside poor sleep signals that an easy Z2 day beats an all-out workout."
            ),
            HyroxGlossaryTerm(
                id: "gl-loadratio",
                term: "Weekly Load Ratio",
                tag: "WORKLOAD",
                plainEnglish: "Compares this week's training load against your 4-week average. Between 0.8 and 1.3 is the sweet spot for steady progress.",
                whyItMatters: "Spikes above 1.35 mean workload jumped fast—a cue to steady out before soreness or injury builds."
            ),
            HyroxGlossaryTerm(
                id: "gl-vo2",
                term: "VO2max (Cardio Fitness)",
                tag: "LONGEVITY",
                plainEnglish: "Estimates how much oxygen your body can use at peak effort—the clearest single measure of overall aerobic fitness.",
                whyItMatters: "Raising your cardio ceiling makes both 1 km runs and long workout stations feel noticeably smoother."
            )
        ]
    }

    public static func liveCoachCue(for kind: SegmentKind) -> String {
        switch kind {
        case .run(let num):
            if num <= 1 {
                return "Stay calm off the tunnel—settle 10s slower than 5K pace and protect your legs."
            }
            return "First 200 m feels heavy—shorten stride, relax shoulders, then lock into target pace."
        case .roxzone:
            return "Clock is rolling: jog smoothly, spot your station lane early, and clear one transition step."
        case .recovery:
            return "Walk upright, relax shoulders, breathe deep in through your nose and long out through your mouth."
        case .station(let station):
            switch station {
            case .skiErg:
                return "Tall posture, long pulls at 36–40 spm; don't sprint the first 250 m before Run 2."
            case .sledPush:
                return "Lock arms straight, lean 45° forward, rapid steps—never pause mid-lane."
            case .sledPull:
                return "Keep both feet inside the box lines; walk hips back low, then coil rope clear."
            case .burpeeBroadJump:
                return "Step up cleanly on each burpee, exhale at top, and use steady medium two-foot hops."
            case .row:
                return "Drive heels first at 26–28 spm; wait for 0 m on screen, then kick straps fast."
            case .farmersCarry:
                return "Pack shoulders down, eyes forward, short fast steps—plan one brief 5 s reset at 100 m if needed."
            case .sandbagLunges:
                return "Kiss back knee softly every rep, keep chest tall, and protect your bag off the floor."
            case .wallBalls:
                return "Full squat below parallel on every throw—take disciplined 5 s breaks before hitting failure."
            }
        }
    }
}
