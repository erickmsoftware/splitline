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
        let gates = buildFuelingGates(goalSeconds: goal)
        let totalCarbs = gates.reduce(0) { $0 + $1.carbGrams }
        let totalSodium = gates.reduce(0) { $0 + $1.sodiumMg }
        let caffeineWindow = goal >= 4800 ? "150–200 mg · T-35m + R5" : "150 mg · T-40m"

        let tactics = HybridStation.allCases.map { station in
            buildStationTactic(
                station: station,
                plan: referencePlan,
                division: profile.division,
                archetype: profile.archetype,
                useMetricUnits: profile.useMetricUnits
            )
        }

        let checklist = buildGearChecklist(ecosystem: profile.watchEcosystem, useMetric: profile.useMetricUnits)

        return RacePlaybook(
            planName: plan.name,
            division: profile.division,
            goalSeconds: plan.goalSeconds,
            totalCarbsGrams: totalCarbs,
            totalSodiumMg: totalSodium,
            caffeineMgWindow: caffeineWindow,
            fuelingGates: gates,
            stationTactics: tactics,
            gearChecklist: checklist
        )
    }

    private static func buildFuelingGates(goalSeconds: TimeInterval) -> [FuelingGate] {
        var gates: [FuelingGate] = [
            FuelingGate(
                id: "fuel-pre-90",
                timingLabel: "T-90 MIN",
                title: "Pre-Race Carb Primer",
                protocolDetail: "Low-fiber simple carbs + 450 ml electrolyte mix. Top off liver & muscle glycogen cleanly.",
                carbGrams: 60,
                sodiumMg: 500
            ),
            FuelingGate(
                id: "fuel-pre-45",
                timingLabel: "T-45 MIN",
                title: "Erg & Caffeine Activation",
                protocolDetail: "200 ml water with caffeine + sodium citrate buffer ahead of warmup strides.",
                carbGrams: 15,
                sodiumMg: 300
            ),
            FuelingGate(
                id: "fuel-pre-20",
                timingLabel: "T-20 MIN",
                title: "Start Corral Top-Off",
                protocolDetail: "Fast-absorbing isotonic gel + 2–3 sips of water right before tunnel call.",
                carbGrams: 25,
                sodiumMg: 150
            )
        ]

        if goalSeconds < 3900 {
            gates.append(
                FuelingGate(
                    id: "fuel-mid-bj",
                    timingLabel: "POST-BURPEE (R5)",
                    title: "Single Mid-Race Glucose Hit",
                    protocolDetail: "Take 1 hydrogel at Run 5 exit or water station before Row to prevent late-race CNS fade.",
                    carbGrams: 25,
                    sodiumMg: 200
                )
            )
        } else if goalSeconds < 5100 {
            gates.append(
                FuelingGate(
                    id: "fuel-mid-pull",
                    timingLabel: "POST-SLED PULL (R4)",
                    title: "Mid-Race Gate 1",
                    protocolDetail: "Quick squeeze gel entering Run 4 after heavy posterior-chain pull; chase with 1 water cup.",
                    carbGrams: 25,
                    sodiumMg: 200
                )
            )
            gates.append(
                FuelingGate(
                    id: "fuel-mid-fc",
                    timingLabel: "POST-FARMERS (R7)",
                    title: "Final Quarter Bridge",
                    protocolDetail: "Second isotonic gel + electrolyte sip exiting Farmers Carry to fuel Lunges and Wall Balls.",
                    carbGrams: 25,
                    sodiumMg: 250
                )
            )
        } else {
            gates.append(
                FuelingGate(
                    id: "fuel-long-push",
                    timingLabel: "POST-SLED PUSH (R3)",
                    title: "Early Endurance Anchor",
                    protocolDetail: "Take first race gel exiting Sled Push while breathing settles along Run 3.",
                    carbGrams: 25,
                    sodiumMg: 250
                )
            )
            gates.append(
                FuelingGate(
                    id: "fuel-long-row",
                    timingLabel: "POST-ROW (R6)",
                    title: "Mid-Race Sodium & Carb Reset",
                    protocolDetail: "Second gel + electrolyte cup coming off Row erg before grip-intensive Farmers Carry.",
                    carbGrams: 25,
                    sodiumMg: 300
                )
            )
            gates.append(
                FuelingGate(
                    id: "fuel-long-lunges",
                    timingLabel: "POST-LUNGES (R8)",
                    title: "Wall Ball Kick Fuel",
                    protocolDetail: "Small glucose/caffeine sip entering Run 8 so blood glucose stays steady through final 100 reps.",
                    carbGrams: 20,
                    sodiumMg: 200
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
        useMetric: Bool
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
                detail: "40 g carbs + 25 g whey + 500 ml electrolytes ready right past finish chute."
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
