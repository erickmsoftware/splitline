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

        let realSessions = sessions.filter { !$0.isDemoData }
        let activeSessions = realSessions.isEmpty ? [] : realSessions
        let recentSessions7d = activeSessions.filter { $0.date >= sevenDaysAgo }
        let recentSessions28d = activeSessions.filter { $0.date >= twentyEightDaysAgo }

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
        let has28dHealth = recentHealthRunMinutes28d > 0 || recentHealthStrengthMinutes28d > 0
        let effectiveHealthRun28d = has28dHealth ? recentHealthRunMinutes28d : (recentHealthRunMinutes7d * 3.4)
        let effectiveHealthStrength28d = has28dHealth ? recentHealthStrengthMinutes28d : (recentHealthStrengthMinutes7d * 3.4)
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
            sessions: activeSessions.filter { $0.date >= seventyTwoHoursAgo },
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
            healthRunMinutes7d: recentHealthRunMinutes7d,
            healthStrengthMinutes7d: recentHealthStrengthMinutes7d,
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
            state = .strengthDeficit
        } else if clampedReadiness >= 78 {
            state = .primeReady
        } else {
            state = .balancedBuild
        }

        let prescribed = buildPrescribedWorkout(state: state, profile: profile, acwr: acwr)
        let adaptiveSwap = state == .taperFresh
            ? nil
            : buildAdaptiveSwapIfNeeded(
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
        healthRunMinutes7d: Double,
        healthStrengthMinutes7d: Double,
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

        // Start only from non-overlapping HealthKit cardio/strength minutes (never double-counting sessions7d)
        var lowMins = healthRunMinutes7d * 0.72 + healthStrengthMinutes7d * 0.20
        var midMins = healthRunMinutes7d * 0.16 + healthStrengthMinutes7d * 0.25
        var highMins = healthRunMinutes7d * 0.12 + healthStrengthMinutes7d * 0.55

        for session in sessions7d {
            for seg in session.segments {
                let mins = seg.actualDuration / 60.0
                if let hr = seg.averageHeartRate, hr > 0 {
                    if Double(hr) <= z2Top {
                        lowMins += mins
                    } else if Double(hr) <= z3Top {
                        midMins += mins
                    } else {
                        highMins += mins
                    }
                } else if seg.kind.isRecovery {
                    lowMins += mins
                } else if seg.kind.isStation {
                    highMins += mins
                } else {
                    midMins += mins * 0.45
                    lowMins += mins * 0.55
                }
            }
        }

        let totalLogged = lowMins + midMins + highMins
        if totalLogged < 1.0 {
            return (80, 5, 15)
        }
        let low = Int(((lowMins / totalLogged) * 100.0).rounded())
        let mid = Int(((midMins / totalLogged) * 100.0).rounded())
        let high = max(0, 100 - low - mid)
        return (low, mid, high)
    }

    private static func buildPrescribedWorkout(
        state: LoadBalanceState,
        profile: AthleteProfile,
        acwr: Double
    ) -> PrescribedWorkout {
        let metric = profile.useMetricUnits
        let scale = max(0.75, min(1.20, profile.adaptiveDifficultyScale))
        let z2Pace = SplitlineFormatters.formatPace(profile.threshold10kPaceSecPerKm + 45, useMetric: metric)
        let targetPace = SplitlineFormatters.formatPace(profile.threshold10kPaceSecPerKm + 12, useMetric: metric)
        let ltCap = profile.heartRateZones.first(where: { $0.zone == 4 })?.upperBPM ?? profile.lactateThresholdHR
        let runLabel = metric ? "1 km" : "0.62 mi"
        let shortRunLabel = metric ? "600 m" : "0.38 mi"
        let d400 = metric ? "400 m" : "0.25 mi"
        let d500 = metric ? "500 m" : "550 yd"

        let swapFor: (HybridStation) -> StationEquipmentSwap = { st in
            EquipmentSwapEngine.swap(
                for: st,
                equipment: profile.equipmentProfile,
                division: profile.division,
                useMetric: metric,
                activeJoints: profile.activeJointFlags
            )
        }
        let scaledSec: (TimeInterval) -> TimeInterval = { base in
            max(60, (base * scale).rounded())
        }
        let scaledMins: (Int) -> Int = { base in
            max(12, Int((Double(base) * scale).rounded()))
        }

        if profile.experienceLevel == .startingFresh && state != .muscularFatigue && state != .taperFresh {
            let ski = swapFor(.skiErg)
            let carry = swapFor(.farmersCarry)
            let wall = swapFor(.wallBalls)
            return PrescribedWorkout(
                title: "Starter Mixed Walk & Station Flow",
                subtitle: "Gentle joint-friendly effort adapted for your setup",
                estimatedMinutes: scaledMins(24),
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "WU", title: "Brisk Warm-Up Walk", prescription: "5 min conversational pace + ankle & hip circles", targetZone: "Z1-2", kind: .run(1), durationSeconds: 300),
                    WorkoutBlock(code: "ST1", title: ski.substituteTitle, prescription: "\(ski.substituteSpec) · smooth breathing", targetZone: "Z2-3", kind: .station(.skiErg), durationSeconds: scaledSec(180)),
                    WorkoutBlock(code: "WLK", title: "Active Recovery Walk", prescription: "3 min relaxed walk before next station", targetZone: "Z1-2", kind: .recovery(1), durationSeconds: 180),
                    WorkoutBlock(code: "ST2", title: "\(carry.substituteTitle) + \(wall.substituteTitle)", prescription: "2 relaxed rounds · pain-free range", targetZone: "Z3", kind: .station(.farmersCarry), durationSeconds: scaledSec(240)),
                    WorkoutBlock(code: "CD", title: "Cool-Down Walk", prescription: "4 min easy flush walk", targetZone: "Z1", kind: .run(2), durationSeconds: 240)
                ],
                category: .starterOnRamp
            )
        }

        if profile.trainingMode == .hybridLongevity && state != .muscularFatigue {
            let z2Low = profile.heartRateZones.first(where: { $0.zone == 2 })?.lowerBPM ?? 125
            let z2High = profile.heartRateZones.first(where: { $0.zone == 2 })?.upperBPM ?? 148
            let ski = swapFor(.skiErg)
            let carry = swapFor(.farmersCarry)
            return PrescribedWorkout(
                title: acwr > 1.25 ? "Easy Aerobic Run + Erg Flow" : "Cardio & Functional Strength Builder",
                subtitle: "Build lasting endurance (mostly easy pace) + crisp strength",
                estimatedMinutes: scaledMins(40),
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "Z2", title: "22 min Easy Pace Cardio", prescription: "Keep HR in easy zone (\(z2Low)–\(z2High) bpm) @ \(z2Pace)", targetZone: "Z2", kind: .run(1), durationSeconds: scaledSec(1320)),
                    WorkoutBlock(code: "VO2", title: "\(ski.substituteTitle) → \(carry.substituteTitle)", prescription: "4× (\(d500) / 90s move + carry) · HR < \(ltCap) bpm", targetZone: "Z3-4", kind: .station(.skiErg), durationSeconds: scaledSec(600)),
                    WorkoutBlock(code: "CD", title: "Mobility & Core Cool-Down", prescription: "6 min hip & back mobility flow", targetZone: "Z1", kind: .recovery(1), durationSeconds: 360)
                ],
                category: .adaptedGym
            )
        }

        switch state {
        case .taperFresh:
            let ski = swapFor(.skiErg)
            return PrescribedWorkout(
                title: "Race-Week Sharpness & Transitions",
                subtitle: "Short race-pace openers · light on the legs",
                estimatedMinutes: 28,
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "WU", title: "Easy Warm-Up", prescription: "8 min easy run + hip mobility @ \(z2Pace)", targetZone: "Z2", kind: .run(1), durationSeconds: 480),
                    WorkoutBlock(code: "B1", title: "3× (\(ski.substituteTitle) + \(shortRunLabel))", prescription: "Smooth 20s transitions @ \(targetPace) · keep HR < \(ltCap)", targetZone: "Z4", kind: .station(.skiErg), durationSeconds: 420),
                    WorkoutBlock(code: "R2", title: "\(d400) Fast Stride Finish", prescription: "Relaxed tall running mechanics", targetZone: "Z3", kind: .run(2), durationSeconds: 360),
                    WorkoutBlock(code: "CD", title: "Easy Cool-Down", prescription: "6 min relaxed walk or spin", targetZone: "Z1", kind: .recovery(1), durationSeconds: 360)
                ],
                category: .trainingBrick
            )
        case .runningDeficit:
            let push = swapFor(.sledPush)
            let bbj = swapFor(.burpeeBroadJump)
            let carry = swapFor(.farmersCarry)
            let lunge = swapFor(.sandbagLunges)
            return PrescribedWorkout(
                title: metric ? "Station + Run 4×1 km" : "Station + Run 4×0.62 mi",
                subtitle: "Practice running smoothly on tired legs after strength sets",
                estimatedMinutes: scaledMins(36),
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "B1", title: "\(push.substituteTitle) + \(runLabel)", prescription: "\(push.substituteSpec) → \(runLabel) @ \(targetPace)", targetZone: "Z4", kind: .station(.sledPush), durationSeconds: scaledSec(180)),
                    WorkoutBlock(code: "B2", title: "\(bbj.substituteTitle) + \(runLabel)", prescription: "\(bbj.substituteSpec) → \(runLabel) steady rhythm (cap < \(ltCap))", targetZone: "Z4", kind: .station(.burpeeBroadJump), durationSeconds: scaledSec(210)),
                    WorkoutBlock(code: "B3", title: "\(carry.substituteTitle) + \(runLabel)", prescription: "\(carry.substituteSpec) → \(runLabel) strong", targetZone: "Z4", kind: .station(.farmersCarry), durationSeconds: scaledSec(150)),
                    WorkoutBlock(code: "B4", title: "\(lunge.substituteTitle) + \(runLabel)", prescription: "\(lunge.substituteSpec) → \(runLabel) fast finish", targetZone: "Z4-5", kind: .station(.sandbagLunges), durationSeconds: scaledSec(210))
                ],
                category: .trainingBrick
            )
        case .strengthDeficit:
            let push = swapFor(.sledPush)
            let pull = swapFor(.sledPull)
            let lunge = swapFor(.sandbagLunges)
            let wall = swapFor(.wallBalls)
            return PrescribedWorkout(
                title: "Strength Endurance & Control",
                subtitle: "Build compromised leg & upper-body stamina before more run volume",
                estimatedMinutes: scaledMins(34),
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "WU", title: "Dynamic Mobility & Easy Jog", prescription: "6 min warm-up + hip/ankle prep", targetZone: "Z2", kind: .run(1), durationSeconds: 360),
                    WorkoutBlock(code: "S1", title: push.substituteTitle, prescription: push.substituteSpec, targetZone: "Z3-4", kind: .station(.sledPush), durationSeconds: scaledSec(210)),
                    WorkoutBlock(code: "S2", title: pull.substituteTitle, prescription: pull.substituteSpec, targetZone: "Z3-4", kind: .station(.sledPull), durationSeconds: scaledSec(210)),
                    WorkoutBlock(code: "S3", title: "\(lunge.substituteTitle) → \(wall.substituteTitle)", prescription: "Move smooth under breathing fatigue (HR < \(ltCap))", targetZone: "Z4", kind: .station(.wallBalls), durationSeconds: scaledSec(270))
                ],
                category: .trainingBrick
            )
        case .muscularFatigue:
            let ski = swapFor(.skiErg)
            return PrescribedWorkout(
                title: "Easy Cardio & Low-Impact Flow",
                subtitle: "Give sore legs a break while keeping your cardio moving",
                estimatedMinutes: 32,
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "B1", title: "Easy Base Run / Brisk Walk", prescription: "18 min conversational pace @ \(z2Pace)", targetZone: "Z2", kind: .run(1), durationSeconds: 1080),
                    WorkoutBlock(code: "B2", title: ski.substituteTitle, prescription: "Low-impact steady effort · clean posture", targetZone: "Z3", kind: .station(.skiErg), durationSeconds: 420),
                    WorkoutBlock(code: "B3", title: "Mobility + Light Core", prescription: "7 min calf, quad & ankle mobility", targetZone: "Z1", kind: .recovery(1), durationSeconds: 420)
                ],
                category: .adaptedGym,
                isRecoveryWorkout: true
            )
        case .primeReady, .balancedBuild:
            let ski = swapFor(.skiErg)
            let push = swapFor(.sledPush)
            let row = swapFor(.row)
            let wall = swapFor(.wallBalls)
            let category: SessionCategory = (profile.equipmentProfile == .officialHyrox && profile.activeJointFlags.isEmpty) ? .officialRaceSim : .adaptedGym
            return PrescribedWorkout(
                title: "Half Simulation Flow",
                subtitle: "4×\(runLabel) + 4 stations · Keep transitions under 18s",
                estimatedMinutes: scaledMins(40),
                launchFormat: .halfSim,
                blocks: [
                    WorkoutBlock(code: "R1", title: "\(runLabel) → \(ski.substituteTitle)", prescription: "\(runLabel) @ \(targetPace) → \(ski.substituteSpec)", targetZone: "Z3-4", kind: .station(.skiErg), durationSeconds: scaledSec(240)),
                    WorkoutBlock(code: "R2", title: "\(runLabel) → \(push.substituteTitle)", prescription: push.coachingCue, targetZone: "Z4", kind: .station(.sledPush), durationSeconds: scaledSec(180)),
                    WorkoutBlock(code: "R3", title: "\(runLabel) → \(row.substituteTitle)", prescription: "Control breathing on the first 60s", targetZone: "Z4", kind: .station(.row), durationSeconds: scaledSec(240)),
                    WorkoutBlock(code: "R4", title: "\(runLabel) → \(wall.substituteTitle)", prescription: "Break into planned sets before legs fade", targetZone: "Z4-5", kind: .station(.wallBalls), durationSeconds: scaledSec(240))
                ],
                category: category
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
            reasons.append("Low HRV")
        }
        if let sleep = sleepHours, sleep < 6.0 {
            reasons.append(String(format: "%.1fh sleep", sleep))
        }
        if acwr > 1.35 {
            reasons.append("High Load Ratio (\(String(format: "%.2f", acwr)))")
        }
        if eccentricRecovery < 55 {
            reasons.append("Tired Legs (\(eccentricRecovery)%)")
        }
        guard !reasons.isEmpty || readiness < 65 else { return nil }

        let z2Upper = profile.heartRateZones.first(where: { $0.zone == 2 })?.upperBPM ?? 148
        let easyPace = SplitlineFormatters.formatPace(profile.threshold10kPaceSecPerKm + 50, useMetric: profile.useMetricUnits)
        let easyErg = EquipmentSwapEngine.swap(
            for: .skiErg,
            equipment: profile.equipmentProfile,
            division: profile.division,
            useMetric: profile.useMetricUnits,
            activeJoints: profile.activeJointFlags
        )
        let adapted = PrescribedWorkout(
            title: "Easy Recovery Run + Erg Technique",
            subtitle: "Light on your legs — helps you bounce back without losing momentum",
            estimatedMinutes: 28,
            launchFormat: .compromisedIntervals,
            blocks: [
                WorkoutBlock(code: "Z2", title: "16 min Easy Recovery Run", prescription: "Keep HR below \(z2Upper) bpm (~ \(easyPace))", targetZone: "Z2", kind: .run(1), durationSeconds: 960),
                WorkoutBlock(code: "ERG", title: easyErg.substituteTitle, prescription: "Relaxed breathing and clean technique", targetZone: "Z2-3", kind: .station(.skiErg), durationSeconds: 360),
                WorkoutBlock(code: "MOB", title: "6 min Mobility & Breathing", prescription: "Relaxed breathing + hip and hamstring stretch", targetZone: "Z1", kind: .recovery(1), durationSeconds: 360)
            ],
            category: .adaptedGym,
            isRecoveryWorkout: true
        )

        let summary = reasons.isEmpty
            ? "Readiness dipped to \(readiness)%. Swap today's hard session for an easy recovery workout."
            : "Spotted \(reasons.joined(separator: " · ")). Swapping today's hard session for an easy workout protects recovery without losing fitness."

        let why = eccentricRecovery < 55
            ? "Heavy sled and lunge work still needs 24 hours for your legs to rebuild while your recovery score rebounds."
            : "Keeping heart rate in your easy zone (under \(z2Upper) bpm) speeds up recovery and keeps your weekly streak on track."

        return AdaptiveWorkoutSwap(
            reasonBadge: "RECOVERY SWAP · \(reasons.first ?? "READINESS \(readiness)%")",
            summary: summary,
            physiologicalWhy: why,
            originalTitle: prescribed.title,
            adaptedWorkout: adapted
        )
    }

    private static func buildBiomechanicalTip(profile: AthleteProfile, eccentricRecovery: Int) -> String {
        let ratio = profile.sledPushToBodyweightRatio
        if ratio >= 2.15 {
            return "Sled leverage (\(String(format: "%.2f", ratio))× body weight): lock elbows tight behind your hands at 45° and lean your weight into the sled instead of pressing with your arms."
        }
        if profile.heightCm >= 184 {
            return "Taller build (\(profile.formattedHeight)): widen your Wall Ball stance slightly to hit full squat depth cleanly, and use your long reach for smooth SkiErg pulls."
        }
        if eccentricRecovery < 60 {
            return "Leg freshness at \(eccentricRecovery)%: step up cleanly on Burpee Broad Jumps and break Wall Balls into short sets to save your legs."
        }
        return "Balanced build (\(profile.formattedHeight) · \(profile.formattedWeight) · \(String(format: "%.2f", ratio))× sled vs. body weight): keep Runs 1–3 below \(profile.lactateThresholdHR) bpm so Runs 6–8 stay fast."
    }
}
