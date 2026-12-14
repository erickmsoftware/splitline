import Foundation

// MARK: - Race-Day Fueling, Station Pacing & Gear Playbook Engine

public struct FuelingGate: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let timingLabel: String
    public let title: String
    public let protocolDetail: String
    public let carbGrams: Int
    public let sodiumMg: Int

    public init(
        id: String,
        timingLabel: String,
        title: String,
        protocolDetail: String,
        carbGrams: Int,
        sodiumMg: Int
    ) {
        self.id = id
        self.timingLabel = timingLabel
        self.title = title
        self.protocolDetail = protocolDetail
        self.carbGrams = carbGrams
        self.sodiumMg = sodiumMg
    }
}

public struct StationTactic: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let station: HybridStation
    public let targetDuration: TimeInterval
    public let specLabel: String
    public let ergSplit500m: TimeInterval?
    public let pacingCue: String
    public let repBreakdown: String
    public let damperHint: String?

    public init(
        id: String,
        station: HybridStation,
        targetDuration: TimeInterval,
        specLabel: String,
        ergSplit500m: TimeInterval?,
        pacingCue: String,
        repBreakdown: String,
        damperHint: String?
    ) {
        self.id = id
        self.station = station
        self.targetDuration = targetDuration
        self.specLabel = specLabel
        self.ergSplit500m = ergSplit500m
        self.pacingCue = pacingCue
        self.repBreakdown = repBreakdown
        self.damperHint = damperHint
    }
}

public struct GearChecklistItem: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let category: String
    public let title: String
    public let detail: String

    public init(id: String, category: String, title: String, detail: String) {
        self.id = id
        self.category = category
        self.title = title
        self.detail = detail
    }
}

public struct RacePlaybook: Hashable, Codable, Sendable {
    public let planName: String
    public let division: RaceDivision
    public let goalSeconds: TimeInterval
    public let totalCarbsGrams: Int
    public let totalSodiumMg: Int
    public let caffeineMgWindow: String
    public let dayBeforeCarbGrams: Int
    public let dayBeforeFluidMl: Int
    public let postRaceRecoverySummary: String
    public let bodyCalibrationBadge: String
    public let fuelingGates: [FuelingGate]
    public let stationTactics: [StationTactic]
    public let gearChecklist: [GearChecklistItem]

    public init(
        planName: String,
        division: RaceDivision,
        goalSeconds: TimeInterval,
        totalCarbsGrams: Int,
        totalSodiumMg: Int,
        caffeineMgWindow: String,
        dayBeforeCarbGrams: Int = 525,
        dayBeforeFluidMl: Int = 3000,
        postRaceRecoverySummary: String = "75g carbs + 26g whey + 500mg sodium within 30 min",
        bodyCalibrationBadge: String = "75 kg · MODERATE SWEAT",
        fuelingGates: [FuelingGate],
        stationTactics: [StationTactic],
        gearChecklist: [GearChecklistItem]
    ) {
        self.planName = planName
        self.division = division
        self.goalSeconds = goalSeconds
        self.totalCarbsGrams = totalCarbsGrams
        self.totalSodiumMg = totalSodiumMg
        self.caffeineMgWindow = caffeineMgWindow
        self.dayBeforeCarbGrams = dayBeforeCarbGrams
        self.dayBeforeFluidMl = dayBeforeFluidMl
        self.postRaceRecoverySummary = postRaceRecoverySummary
        self.bodyCalibrationBadge = bodyCalibrationBadge
        self.fuelingGates = fuelingGates
        self.stationTactics = stationTactics
        self.gearChecklist = gearChecklist
    }
}

public enum RacePlaybookEngine: Sendable {
    public static func build(for plan: RacePlan, profile: AthleteProfile) -> RacePlaybook {
        let referencePlan: RacePlan
        if plan.segments.filter(\.kind.isStation).count == HybridStation.allCases.count {
            referencePlan = plan
        } else {
            referencePlan = PacingEngine.generatePlan(
                name: plan.name,
                goalSeconds: profile.goalFinishSeconds,
                division: profile.division,
                format: .fullRace,
                archetype: profile.archetype,
                useMetricUnits: profile.useMetricUnits
            )
        }

        let goal = plan.format == .fullRace ? plan.goalSeconds : profile.goalFinishSeconds
        let weightKg = max(42.0, min(140.0, profile.weightKg))
        let sweat = profile.sweatRate

        let metric = profile.useMetricUnits
        let gates = buildFuelingGates(goalSeconds: goal, weightKg: weightKg, sweat: sweat, useMetric: metric)
        let totalCarbs = gates.reduce(0) { $0 + $1.carbGrams }
        let totalSodium = gates.reduce(0) { $0 + $1.sodiumMg }

        let cafLow = min(350, max(120, Int((weightKg * 3.0).rounded())))
        let cafHigh = min(400, max(cafLow + 30, Int((weightKg * 4.5).rounded())))
        let caffeineWindow = goal >= 4800 ? "\(cafLow)–\(cafHigh) mg · T-40m" : "\(cafLow) mg · T-35m"

        let dayBeforeCarbs = Int((weightKg * 7.5).rounded())
        let dayBeforeFluid = Int((weightKg * 40.0).rounded())
        let postCarbs = Int((weightKg * 1.0).rounded())
        let postProtein = Int((weightKg * 0.35).rounded())
        let postSodium = sweat.sodiumMgPerLiter
        let postSummary = "\(postCarbs)g carbs + \(postProtein)g protein + \(postSodium)mg sodium within 30 min"
        let calBadge = "\(profile.formattedWeight.uppercased()) · \(sweat.shortBadge)"

        let tactics = HybridStation.allCases.map { station in
            buildStationTactic(
                station: station,
                plan: referencePlan,
                division: profile.division,
                archetype: profile.archetype,
                useMetricUnits: metric
            )
        }

        let checklist = buildGearChecklist(
            ecosystem: profile.watchEcosystem,
            useMetric: metric,
            postCarbs: postCarbs,
            postProtein: postProtein
        )

        return RacePlaybook(
            planName: plan.name,
            division: profile.division,
            goalSeconds: goal,
            totalCarbsGrams: totalCarbs,
            totalSodiumMg: totalSodium,
            caffeineMgWindow: caffeineWindow,
            dayBeforeCarbGrams: dayBeforeCarbs,
            dayBeforeFluidMl: dayBeforeFluid,
            postRaceRecoverySummary: postSummary,
            bodyCalibrationBadge: calBadge,
            fuelingGates: gates,
            stationTactics: tactics,
            gearChecklist: checklist
        )
    }

    private static func buildFuelingGates(
        goalSeconds: TimeInterval,
        weightKg: Double,
        sweat: SweatRateProfile,
        useMetric: Bool = true
    ) -> [FuelingGate] {
        let preMealCarbs = max(45, Int((weightKg * 1.25).rounded()))
        let sodiumPre = max(350, Int((Double(sweat.sodiumMgPerLiter) * 0.65).rounded()))
        let fluidPre = Int((450.0 * (sweat.sweatLitersPerHour / 1.2)).rounded())
        let fluidPreLabel = useMetric ? "\(fluidPre) ml" : "\(Int((Double(fluidPre) / 29.5735).rounded())) fl oz"
        let weightLabel = useMetric ? "\(Int(weightKg.rounded())) kg" : "\(Int((weightKg * 2.20462).rounded())) lb"
        let smallSipLabel = useMetric ? "250 ml" : "8.5 fl oz"
        let sweatRateLabel = useMetric
            ? "\(String(format: "%.1f", sweat.sweatLitersPerHour)) L/hr"
            : "\(Int((sweat.sweatLitersPerHour * 33.814).rounded())) oz/hr"

        var gates: [FuelingGate] = [
            FuelingGate(
                id: "fuel-pre-90",
                timingLabel: "T-3H TO 90M",
                title: "Pre-Race Glycogen Meal (\(preMealCarbs)g)",
                protocolDetail: "Low-fiber simple carbs (~1.25 g/kg for \(weightLabel)) + \(fluidPreLabel) electrolyte mix for clean plasma volume.",
                carbGrams: preMealCarbs,
                sodiumMg: sodiumPre
            ),
            FuelingGate(
                id: "fuel-pre-45",
                timingLabel: "T-45 MIN",
                title: "Sodium & Caffeine Buffer",
                protocolDetail: "\(smallSipLabel) water + sodium citrate (\(sweat.shortBadge) sweat rate ~\(sweatRateLabel)) ahead of warmup strides.",
                carbGrams: 15,
                sodiumMg: max(250, Int((Double(sweat.sodiumMgPerLiter) * 0.45).rounded()))
            ),
            FuelingGate(
                id: "fuel-pre-20",
                timingLabel: "T-20 MIN",
                title: "Start Corral Top-Off",
                protocolDetail: "Fast-absorbing 25g isotonic gel + 2–3 sips of water before tunnel call.",
                carbGrams: 25,
                sodiumMg: 150
            )
        ]

        let midSodium = max(180, Int((Double(sweat.sodiumMgPerLiter) * 0.30).rounded()))

        if goalSeconds < 4500 {
            gates.append(
                FuelingGate(
                    id: "fuel-mid-fast",
                    timingLabel: "OPTIONAL · R5",
                    title: "Sub-75m Mouth Rinse / Single Gel",
                    protocolDetail: "Under 75 min, pre-loaded glycogen suffices. Carry 1 light self-packed gel before Row only if needed (no outside handoffs allowed).",
                    carbGrams: 22,
                    sodiumMg: midSodium
                )
            )
        } else if goalSeconds < 5400 {
            gates.append(
                FuelingGate(
                    id: "fuel-mid-pull",
                    timingLabel: "POST-SLED PULL (R4)",
                    title: "Mid-Race Gate 1 (Self-Carried)",
                    protocolDetail: "Quick isotonic gel entering Run 4 after heavy posterior pull; wash with 1 water cup at station.",
                    carbGrams: 25,
                    sodiumMg: midSodium
                )
            )
            gates.append(
                FuelingGate(
                    id: "fuel-mid-fc",
                    timingLabel: "POST-FARMERS (R7)",
                    title: "Final Quarter Bridge",
                    protocolDetail: "Second gel/chew + electrolyte sip exiting Farmers Carry to protect blood glucose for Lunges & Wall Balls.",
                    carbGrams: 25,
                    sodiumMg: midSodium + 50
                )
            )
        } else {
            gates.append(
                FuelingGate(
                    id: "fuel-long-push",
                    timingLabel: "POST-SLED PUSH (R3)",
                    title: "Early Endurance Anchor (Self-Carried)",
                    protocolDetail: "Take first 25g gel exiting Sled Push while breathing settles along Run 3.",
                    carbGrams: 25,
                    sodiumMg: midSodium + 40
                )
            )
            gates.append(
                FuelingGate(
                    id: "fuel-long-row",
                    timingLabel: "POST-ROW (R6)",
                    title: "Mid-Race Sodium & Carb Reset",
                    protocolDetail: "Second gel + electrolyte cup off RowErg before grip-heavy Farmers Carry.",
                    carbGrams: 25,
                    sodiumMg: midSodium + 80
                )
            )
            gates.append(
                FuelingGate(
                    id: "fuel-long-lunges",
                    timingLabel: "POST-LUNGES (R8)",
                    title: "Wall Ball Kick Fuel",
                    protocolDetail: "Final 20g glucose sip entering Run 8 so CNS drive stays sharp through closing Wall Balls.",
                    carbGrams: 20,
                    sodiumMg: midSodium
                )
            )
        }

        return gates
    }

    private static func buildStationTactic(
        station: HybridStation,
        plan: RacePlan,
        division: RaceDivision,
        archetype: AthleteArchetype,
        useMetricUnits: Bool
    ) -> StationTactic {
        let targetDuration = plan.segments.first(where: { $0.kind.stationValue == station })?.targetDuration
            ?? (180 * station.baselineShareWeight * division.stationDifficultyFactor)
        let spec = division.stationSpec(for: station, useMetric: useMetricUnits)
        let ergSplit = (station == .skiErg || station == .row) ? (targetDuration / 2.0) : nil

        let damper: String? = switch station {
        case .skiErg:
            archetype == .strengthHeavy ? "Damper 6–7 (115–125 DF)" : "Damper 5–6 (105–115 DF)"
        case .row:
            archetype == .strengthHeavy ? "Damper 6 (120–130 DF)" : "Damper 5 (110–120 DF)"
        default:
            nil
        }

        let cue: String
        let breakdown: String
        switch station {
        case .skiErg:
            let splitText = SplitlineFormatters.formatClock(ergSplit ?? (targetDuration / 2.0))
            cue = "Hold \(splitText) /500m from stroke 5 onward. Protect Run 2 legs—avoid redlining the opening 250 m."
            breakdown = "0–250m \(splitText) · 250–850m Lock Rhythm · Last 150m Smooth Exit"
        case .sledPush:
            cue = "Short high-angle steps, locked arms, chest behind hands. Never let the sled lose momentum before the turn line."
            breakdown = "4 × 12.5 m · Max 6–8s Shakeout at Lines 1 & 3"
        case .sledPull:
            cue = "Back-pedal hips low until taut, then hand-over-hand inside box without crossing feet or wasting box depth."
            breakdown = "4 × 12.5 m · Anchor Lean + 5s Grip Reset Between Lengths"
        case .burpeeBroadJump:
            cue = "Two-foot landing close to hands, smooth step-down/step-up cadence instead of high jump height."
            breakdown = "4 × 20 m Tempo Blocks · Steady 16–18 Reps/Min"
        case .row:
            let splitText = SplitlineFormatters.formatClock(ergSplit ?? (targetDuration / 2.0))
            cue = "Drive at 26–28 spm targeting \(splitText) /500m. Unstrap both feet cleanly before standing up for Run 6."
            breakdown = "2 × 500 m · Negative-Split Final 250 m · Calm Grip Shake"
        case .farmersCarry:
            cue = "Depress shoulders, rapid turnover steps, chalk before gripping. Target uninterrupted 100 m turns."
            breakdown = "2 × 100 m Unbroken (or Quick 1×5s Reset at 100 m Marker)"
        case .sandbagLunges:
            cue = "Touch back knee softly, drive through front heel, stand tall between steps to protect Run 8 hip flexors."
            breakdown = "4 × 25 m Steady Metronome · Breath Per Step"
        case .wallBalls:
            let reps = (division == .openWomen || division == .doublesWomen) ? 75 : 100
            let chunks = StationBenchmarkEngine.wallBallRepPlan(reps: reps, targetSeconds: targetDuration)
            cue = "Keep elbows tight on catch, use hip snap off squat bounce, and hold micro-breaks strictly to 5–6 seconds."
            breakdown = chunks.map(String.init).joined(separator: " · ") + " reps"
        }

        return StationTactic(
            id: "tactic-\(station.rawValue)",
            station: station,
            targetDuration: targetDuration,
            specLabel: spec,
            ergSplit500m: ergSplit,
            pacingCue: cue,
            repBreakdown: breakdown,
            damperHint: damper
        )
    }

    private static func buildGearChecklist(
        ecosystem: WatchEcosystemPreference,
        useMetric: Bool,
        postCarbs: Int = 75,
        postProtein: Int = 26
    ) -> [GearChecklistItem] {
        var items: [GearChecklistItem] = [
            GearChecklistItem(
                id: "gear-shoes",
                category: "FOOTWEAR",
                title: "Sled-Traction Carbon Racers",
                detail: "Verified high-grip outsole tested on turf/carpet sled lanes + heel lock laced."
            ),
            GearChecklistItem(
                id: "gear-hr-strap",
                category: "TELEMETRY",
                title: "Chest HR Strap Wetted & Paired",
                detail: "Optical wrist HR drops on SkiErg/Row/Wall Balls; pair chest strap cleanly."
            ),
            GearChecklistItem(
                id: "gear-watch-sync",
                category: "TELEMETRY",
                title: "\(ecosystem.shortLabel) Plan Loaded",
                detail: "Push current target splits to watch, charge > 85%, verify LAP/NEXT split flow."
            ),
            GearChecklistItem(
                id: "gear-belt",
                category: "RACE KIT",
                title: "Timing Chip Strap + Knee Sleeves",
                detail: "Secure ankle transponder firmly; fold knee/wrist bands cleanly before tunnel."
            ),
            GearChecklistItem(
                id: "gear-gels",
                category: "FUEL",
                title: "Race Gels & Electrolyte Caps Stashed",
                detail: "Pack 2–3 easy-tear isotonic gels in shorts pocket + T-90m sodium bottle."
            ),
            GearChecklistItem(
                id: "gear-chalk",
                category: "RACE KIT",
                title: "Liquid Chalk & Sweat Towel Bag",
                detail: "Applied pre-start; remember no personal chalk carried onto competition floor."
            ),
            GearChecklistItem(
                id: "gear-pacing-card",
                category: "TELEMETRY",
                title: "Checkpoint Wristband / Lock Screen",
                detail: "Export Splitline Pacing Card image with cumulative @ MM:SS gates & \(useMetric ? "kg" : "lb") specs."
            ),
            GearChecklistItem(
                id: "gear-recovery",
                category: "FUEL",
                title: "Post-Finish Recovery Shake + Dry Layers",
                detail: "\(postCarbs)g carbs + \(postProtein)g whey + \(useMetric ? "500 ml" : "17 fl oz") electrolytes ready right past finish chute."
            )
        ]
        if ecosystem == .garmin {
            items[2] = GearChecklistItem(
                id: "gear-watch-sync",
                category: "TELEMETRY",
                title: "Garmin Connect IQ App & Auto-Lap Off",
                detail: "Launch Splitline CIQ app on wrist, confirm GPS + HR lock and manual LAP control."
            )
        }
        return items
    }
}
