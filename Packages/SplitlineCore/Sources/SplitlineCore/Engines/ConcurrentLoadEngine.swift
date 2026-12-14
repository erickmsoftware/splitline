import Foundation

public enum ConcurrentLoadEngine {
    public static func evaluate(
        profile: AthleteProfile,
        sessions: [RaceSession],
        latestHRV: Double? = nil,
        latestRHR: Int? = nil,
        recentHealthRunMinutes7d: Double = 0,
        recentHealthStrengthMinutes7d: Double = 0,
        hrvBaseline30d: Double? = nil,
        hrvStdDev30d: Double? = nil,
        rhrBaseline30d: Double? = nil,
        latestSleepHours: Double? = nil,
        latestVO2Max: Double? = nil,
        recentHealthRunMinutes28d: Double = 0,
        recentHealthStrengthMinutes28d: Double = 0,
        zoneMinutes7d: (low: Double, mid: Double, high: Double)? = nil
    ) -> ConcurrentLoadSnapshot {
        let now = Date()
        let cal = Calendar.current
        let sevenDaysAgo = cal.date(byAdding: .day, value: -7, to: now) ?? now
        let twentyEightDaysAgo = cal.date(byAdding: .day, value: -28, to: now) ?? now
        let seventyTwoHoursAgo = cal.date(byAdding: .hour, value: -72, to: now) ?? now

        let recentSessions7d = sessions.filter { $0.date >= sevenDaysAgo }
        let recentSessions28d = sessions.filter { $0.date >= twentyEightDaysAgo }

        let sessionRunSeconds7d = recentSessions7d.reduce(0.0) { $0 + $1.totalRunDuration }
        let sessionStationSeconds7d = recentSessions7d.reduce(0.0) { $0 + $1.totalStationDuration }

        let totalRunMinutes = (sessionRunSeconds7d / 60.0) + recentHealthRunMinutes7d
        let totalStrengthMinutes = (sessionStationSeconds7d / 60.0) + recentHealthStrengthMinutes7d

        // Normalize into 0..100 strain index (180 min/wk run ~ 80 load, 150 min/wk strength ~ 80 load)
        let runLoad = min(100, max(12, Int(((totalRunMinutes / 200.0) * 88.0).rounded())))
        let strengthLoad = min(100, max(12, Int(((totalStrengthMinutes / 160.0) * 88.0).rounded())))

        // 1. Intensity-Weighted Banister-style TRIMP & ACWR
        let sessionTrimp7d = recentSessions7d.reduce(0.0) { $0 + sessionTRIMP(session: $1, profile: profile) }
        let healthTrimp7d = (recentHealthRunMinutes7d * 1.45) + (recentHealthStrengthMinutes7d * 1.25)
        let acuteTrimp7d = Int((sessionTrimp7d + healthTrimp7d).rounded())

        let sessionTrimp28d = recentSessions28d.reduce(0.0) { $0 + sessionTRIMP(session: $1, profile: profile) }
        let effectiveHealthRun28d = max(recentHealthRunMinutes28d, recentHealthRunMinutes7d * 3.4)
        let effectiveHealthStrength28d = max(recentHealthStrengthMinutes28d, recentHealthStrengthMinutes7d * 3.4)
        let totalTrimp28d = sessionTrimp28d + (effectiveHealthRun28d * 1.45) + (effectiveHealthStrength28d * 1.25)
        let chronicWeeklyAvg = max(120, Int((totalTrimp28d / 4.0).rounded()))
        let rawACWR = Double(acuteTrimp7d) / Double(max(120, chronicWeeklyAvg))
        let acwr = (min(2.2, max(0.3, rawACWR)) * 100.0).rounded() / 100.0

        // 2. Rolling HRV Z-Score & Autonomic Baseline
        let effectiveHRVBaseline = hrvBaseline30d ?? profile.baselineHRV
        let effectiveHRVStdDev = max(4.0, hrvStdDev30d ?? max(6.0, effectiveHRVBaseline * 0.12))
        let effectiveHRV = latestHRV ?? effectiveHRVBaseline
        let hrvZScore = ((effectiveHRV - effectiveHRVBaseline) / effectiveHRVStdDev * 100.0).rounded() / 100.0

        let effectiveRHRBaseline = rhrBaseline30d ?? Double(profile.restingHeartRate)
        let effectiveRHR = latestRHR ?? profile.restingHeartRate

        // 3. Eccentric Quad Recovery (48-72h memory for heavy sleds, lunges, BBJ, wall balls)
        let eccentricPenalty = computeEccentricPenalty(
            sessions: sessions.filter { $0.date >= seventyTwoHoursAgo },
            now: now,
            sledToBodyweight: profile.sledPushToBodyweightRatio
        )
        let eccentricRecovery = min(100, max(20, Int((100.0 - eccentricPenalty).rounded())))

        // 4. Composite Readiness Score
        var readiness = 82.0
        readiness += max(-22.0, min(14.0, hrvZScore * 11.0))

        let rhrDelta = Double(effectiveRHR) - effectiveRHRBaseline
        readiness -= max(-6.0, rhrDelta * 1.6)

        if let sleep = latestSleepHours {
            let sleepDiff = sleep - profile.sleepHoursBaseline
            if sleep < 6.2 {
                readiness -= (6.2 - sleep) * 9.5
            } else if sleepDiff > 0.5 {
                readiness += min(4.0, sleepDiff * 2.0)
            }
        }
        if acwr > 1.32 {
            readiness -= (acwr - 1.32) * 28.0
        }
        if eccentricRecovery < 60 {
            readiness -= (60.0 - Double(eccentricRecovery)) * 0.25
        }
        let averageStrain = Double(runLoad + strengthLoad) / 2.0
        if averageStrain > 82 {
            readiness -= (averageStrain - 82) * 0.65
        }
        let clampedReadiness = min(98, max(32, Int(readiness.rounded())))

        // 5. 80/20 Polarized Intensity Distribution
        let (lowPct, midPct, highPct) = computePolarizedDistribution(
            zoneMinutes7d: zoneMinutes7d,
            sessions7d: recentSessions7d,
            runMinutes7d: totalRunMinutes,
            strengthMinutes7d: totalStrengthMinutes,
            profile: profile
        )

        // 6. State Classification
        let state: LoadBalanceState
        if profile.trainingMode == .racePrep && profile.daysToRace <= 7 {
            state = .taperFresh
        } else if clampedReadiness < 58 || eccentricRecovery < 48 || acwr > 1.38 {
            state = .muscularFatigue
        } else if strengthLoad - runLoad >= 18 {
            state = .runningDeficit
        } else if runLoad - strengthLoad >= 20 {
            state = .muscularFatigue
        } else if clampedReadiness >= 78 {
            state = .primeReady
        } else {
            state = .balancedBuild
        }

        let prescribed = buildPrescribedWorkout(state: state, profile: profile, acwr: acwr)
        let adaptiveSwap = buildAdaptiveSwapIfNeeded(
            readiness: clampedReadiness,
            hrvZScore: hrvZScore,
            sleepHours: latestSleepHours,
            acwr: acwr,
            eccentricRecovery: eccentricRecovery,
            prescribed: prescribed,
            profile: profile
        )
        let bioTip = buildBiomechanicalTip(profile: profile, eccentricRecovery: eccentricRecovery)

        return ConcurrentLoadSnapshot(
            runLoad7d: runLoad,
            strengthLoad7d: strengthLoad,
            readinessScore: clampedReadiness,
            latestHRV: effectiveHRV,
            latestRHR: effectiveRHR,
            state: state,
            prescribedWorkout: prescribed,
            acwr: acwr,
            acuteTrimp7d: acuteTrimp7d,
            chronicTrimpWeeklyAvg: chronicWeeklyAvg,
            eccentricRecoveryScore: eccentricRecovery,
            zoneLowPct: lowPct,
            zoneMidPct: midPct,
            zoneHighPct: highPct,
            hrvZScore: hrvZScore,
            latestSleepHours: latestSleepHours,
            latestVO2Max: latestVO2Max ?? profile.vo2Max,
            adaptiveSwap: adaptiveSwap,
            biomechanicalTip: bioTip
        )
    }

    private static func sessionTRIMP(session: RaceSession, profile: AthleteProfile) -> Double {
        let minutes = max(5.0, session.totalDuration / 60.0)
        let rhr = Double(max(35, profile.restingHeartRate))
        let maxHR = Double(max(130, profile.maxHeartRate))
        let avgHR = Double(session.averageHeartRate ?? Int((Double(profile.lactateThresholdHR) * 0.92).rounded()))
        let hrrFraction = min(1.0, max(0.35, (avgHR - rhr) / max(30.0, maxHR - rhr)))
        let rpeBoost = session.rpe.map { 0.8 + (Double($0) * 0.05) } ?? 1.0
        return minutes * hrrFraction * (0.64 * exp(1.92 * hrrFraction)) * rpeBoost
    }

    private static func computeEccentricPenalty(
        sessions: [RaceSession],
        now: Date,
        sledToBodyweight: Double
    ) -> Double {
        var penalty = 0.0
        let heavyStations: Set<HybridStation> = [.sledPush, .sledPull, .burpeeBroadJump, .sandbagLunges, .wallBalls]

        for session in sessions {
            let hoursAgo = max(0.5, now.timeIntervalSince(session.date) / 3600.0)
            let decay = hoursAgo <= 24 ? 1.0 : (hoursAgo <= 48 ? 0.65 : 0.35)
            let eccentricMinutes = session.segments
                .filter { seg in
                    if let st = seg.kind.stationValue { return heavyStations.contains(st) }
                    return false
                }
                .reduce(0.0) { $0 + $1.actualDuration } / 60.0
            let runImpact = (session.totalRunDuration / 60.0) * 0.25
            let ratioFactor = min(1.35, max(0.85, sledToBodyweight / 1.95))
            penalty += ((eccentricMinutes * 2.4) + runImpact) * decay * ratioFactor
        }
        return penalty
    }

    private static func computePolarizedDistribution(
        zoneMinutes7d: (low: Double, mid: Double, high: Double)?,
        sessions7d: [RaceSession],
        runMinutes7d: Double,
        strengthMinutes7d: Double,
        profile: AthleteProfile
    ) -> (Int, Int, Int) {
        if let z = zoneMinutes7d, (z.low + z.mid + z.high) >= 15 {
            let total = z.low + z.mid + z.high
            let low = Int(((z.low / total) * 100.0).rounded())
            let mid = Int(((z.mid / total) * 100.0).rounded())
            let high = max(0, 100 - low - mid)
            return (low, mid, high)
        }

        let zones = profile.heartRateZones
        let z2Top = Double(zones.first(where: { $0.zone == 2 })?.upperBPM ?? 148)
        let z3Top = Double(zones.first(where: { $0.zone == 3 })?.upperBPM ?? 162)

        var lowMins = max(20.0, runMinutes7d * 0.52)
        var midMins = max(5.0, runMinutes7d * 0.14)
        var highMins = max(8.0, strengthMinutes7d * 0.45)

        for session in sessions7d {
            for seg in session.segments {
                let mins = seg.actualDuration / 60.0
                if let hr = seg.averageHeartRate {
                    if Double(hr) <= z2Top {
                        lowMins += mins
                    } else if Double(hr) <= z3Top {
                        midMins += mins
                    } else {
                        highMins += mins
                    }
                } else if seg.kind.isStation {
                    highMins += mins
                } else {
                    midMins += mins * 0.5
                    lowMins += mins * 0.5
                }
            }
        }

        let sum = max(1.0, lowMins + midMins + highMins)
        let low = Int(((lowMins / sum) * 100.0).rounded())
        let mid = Int(((midMins / sum) * 100.0).rounded())
        let high = max(0, 100 - low - mid)
        return (low, mid, high)
    }

    private static func buildPrescribedWorkout(
        state: LoadBalanceState,
        profile: AthleteProfile,
        acwr: Double
    ) -> PrescribedWorkout {
        let z2Pace = SplitlineFormatters.formatPace(profile.threshold10kPaceSecPerKm + 45, useMetric: profile.useMetricUnits)
        let targetPace = SplitlineFormatters.formatPace(profile.threshold10kPaceSecPerKm + 12, useMetric: profile.useMetricUnits)
        let ltCap = profile.heartRateZones.first(where: { $0.zone == 4 })?.upperBPM ?? profile.lactateThresholdHR

        if profile.trainingMode == .hybridLongevity && state != .muscularFatigue {
            let z2Low = profile.heartRateZones.first(where: { $0.zone == 2 })?.lowerBPM ?? 125
            let z2High = profile.heartRateZones.first(where: { $0.zone == 2 })?.upperBPM ?? 148
            return PrescribedWorkout(
                title: acwr > 1.25 ? "Polarized Zone 2 + Erg Economy" : "VO2max & Functional Strength Builder",
                subtitle: "Long-term aerobic ceiling (Z2 80%) + crisp movement durability",
                estimatedMinutes: 42,
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "Z2", title: "25 min Nasal Zone 2 Engine", prescription: "Lock HR inside Z2 (\(z2Low)–\(z2High) bpm) @ \(z2Pace)", targetZone: "Z2"),
                    WorkoutBlock(code: "VO2", title: "4× (500 m Erg + 60 m Carry)", prescription: "Crisp posture & controlled recovery (< \(ltCap) bpm)", targetZone: "Z4"),
                    WorkoutBlock(code: "CD", title: "Mobility & Core Decompression", prescription: "8 min hip flexor & thoracic flow", targetZone: "Z1")
                ]
            )
        }

        switch state {
        case .taperFresh:
            return PrescribedWorkout(
                title: "Sharpness & Roxzone Rehearsal",
                subtitle: "Taper-safe race-pace openers · zero eccentric overload",
                estimatedMinutes: 28,
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "WU", title: "Aerobic Primer", prescription: "10 min easy run + hip mobility @ \(z2Pace)", targetZone: "Z2"),
                    WorkoutBlock(code: "B1", title: "3× (SkiErg 400m + 600m Run)", prescription: "Crisp 20s Roxzone entry/exit @ \(targetPace) · cap HR < \(ltCap)", targetZone: "Z4"),
                    WorkoutBlock(code: "CD", title: "Flush Spin / Walk", prescription: "6 min nasal breathing cooldown", targetZone: "Z1")
                ]
            )
        case .runningDeficit:
            return PrescribedWorkout(
                title: "Compromised Threshold 4×1 km",
                subtitle: "Build lactate clearance after heavy sled & lunge stress",
                estimatedMinutes: 36,
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "B1", title: "Sled Push + 1 km Run", prescription: "50 m @ \(profile.division.stationSpec(for: .sledPush, useMetric: profile.useMetricUnits)) → 1 km @ \(targetPace)", targetZone: "Z4"),
                    WorkoutBlock(code: "B2", title: "Burpee BJ + 1 km Run", prescription: "40 m BBJ → 1 km controlled rhythm (cap < \(ltCap) bpm)", targetZone: "Z4"),
                    WorkoutBlock(code: "B3", title: "Farmers + 1 km Run", prescription: "200 m carry → 1 km negative split", targetZone: "Z4"),
                    WorkoutBlock(code: "B4", title: "Lunges + 1 km Run", prescription: "60 m sandbag → 1 km finish fast", targetZone: "Z4-5")
                ]
            )
        case .muscularFatigue:
            return PrescribedWorkout(
                title: "Aerobic Engine & Erg Efficiency",
                subtitle: "Protect lower-body eccentric recovery while keeping aerobic cadence",
                estimatedMinutes: 36,
                launchFormat: .halfSim,
                blocks: [
                    WorkoutBlock(code: "B1", title: "Zone 2 Base Flush", prescription: "20 min steady aerobic cadence @ \(z2Pace)", targetZone: "Z2"),
                    WorkoutBlock(code: "B2", title: "Concentric Erg Efficiency", prescription: "2× 1,000 m SkiErg / Row @ 76% effort (zero knee impact)", targetZone: "Z3"),
                    WorkoutBlock(code: "B3", title: "Mobility + Light Core", prescription: "8 min calf, quad & ankle mobility", targetZone: "Z1")
                ]
            )
        case .primeReady, .balancedBuild:
            return PrescribedWorkout(
                title: "Half-Sim Race Execution",
                subtitle: "4×1 km + 4 stations · Lock Roxzone under 18s per transition",
                estimatedMinutes: 40,
                launchFormat: .halfSim,
                blocks: [
                    WorkoutBlock(code: "R1", title: "1 km Run → SkiErg", prescription: "1 km @ \(targetPace) → 1,000 m SkiErg (HR < \(ltCap))", targetZone: "Z3-4"),
                    WorkoutBlock(code: "R2", title: "1 km Run → Sled Push", prescription: "Short drive cadence on sled, smooth jogging exit", targetZone: "Z4"),
                    WorkoutBlock(code: "R3", title: "1 km Run → Row", prescription: "Immediate breath control first 200 m", targetZone: "Z4"),
                    WorkoutBlock(code: "R4", title: "1 km Run → Wall Balls", prescription: "Break into crisp sets before depth slips", targetZone: "Z4-5")
                ]
            )
        }
    }

    private static func buildAdaptiveSwapIfNeeded(
        readiness: Int,
        hrvZScore: Double,
        sleepHours: Double?,
        acwr: Double,
        eccentricRecovery: Int,
        prescribed: PrescribedWorkout,
        profile: AthleteProfile
    ) -> AdaptiveWorkoutSwap? {
        var reasons: [String] = []
        if hrvZScore <= -1.0 {
            reasons.append("HRV \(String(format: "%.1f", hrvZScore)) SD")
        }
        if let sleep = sleepHours, sleep < 6.0 {
            reasons.append(String(format: "%.1fh sleep", sleep))
        }
        if acwr > 1.35 {
            reasons.append("ACWR \(String(format: "%.2f", acwr))")
        }
        if eccentricRecovery < 55 {
            reasons.append("Quad Rec \(eccentricRecovery)%")
        }
        guard !reasons.isEmpty || readiness < 65 else { return nil }

        let z2Upper = profile.heartRateZones.first(where: { $0.zone == 2 })?.upperBPM ?? 148
        let easyPace = SplitlineFormatters.formatPace(profile.threshold10kPaceSecPerKm + 50, useMetric: profile.useMetricUnits)
        let adapted = PrescribedWorkout(
            title: "Adaptive Z2 Flush + Erg Cadence",
            subtitle: "Zero quad overload · clears metabolites & protects supercompensation",
            estimatedMinutes: 30,
            launchFormat: .compromisedIntervals,
            blocks: [
                WorkoutBlock(code: "Z2", title: "18 min Easy Aerobic Run", prescription: "Strict ceiling <= \(z2Upper) bpm (~ \(easyPace))", targetZone: "Z2"),
                WorkoutBlock(code: "ERG", title: "2× 500 m Ski + Row Technique", prescription: "Relaxed nasal breathing, crisp stroke rhythm", targetZone: "Z2-3"),
                WorkoutBlock(code: "MOB", title: "8 min Downregulation", prescription: "Box breathing + hamstring/hip flexor release", targetZone: "Z1")
            ]
        )

        let summary = reasons.isEmpty
            ? "Readiness dipped to \(readiness)%. Swap heavy brick work for a Zone 2 aerobic flush."
            : "Detected \(reasons.joined(separator: " · ")). Swapping heavy loading protects recovery without losing aerobic momentum."

        let why = eccentricRecovery < 55
            ? "Recent eccentric sled/lunge stress still needs 24h for muscle fiber repair while HRV stabilizes."
            : "Keeping strain below LT1 (\(z2Upper) bpm) accelerates parasympathetic rebound and keeps weekly consistency high."

        return AdaptiveWorkoutSwap(
            reasonBadge: "1-TAP ADAPT · \(reasons.first ?? "READINESS \(readiness)%")",
            summary: summary,
            physiologicalWhy: why,
            originalTitle: prescribed.title,
            adaptedWorkout: adapted
        )
    }

    private static func buildBiomechanicalTip(profile: AthleteProfile, eccentricRecovery: Int) -> String {
        let ratio = profile.sledPushToBodyweightRatio
        if ratio >= 2.15 {
            return "Sled leverage (\(String(format: "%.2f", ratio))× bodyweight): lock elbows tight behind hands at 45° and lean bodyweight into the sled rather than pressing with triceps."
        }
        if profile.heightCm >= 184 {
            return "Long-lever frame (\(profile.formattedHeight)): widen Wall Ball stance slightly to keep hip crease below knees cleanly and let your tall SkiErg reach drive 34–36 spm."
        }
        if eccentricRecovery < 60 {
            return "Quad eccentric reserve at \(eccentricRecovery)%: favor step-up Burpee Broad Jumps and short micro-sets on Wall Balls to save leg freshness."
        }
        return "Balanced leverage (\(profile.formattedHeight) · \(profile.formattedWeight) · \(String(format: "%.2f", ratio))× sled BW): cap Run 1–3 below \(profile.lactateThresholdHR) bpm so Runs 6–8 hold target pace."
    }
}
