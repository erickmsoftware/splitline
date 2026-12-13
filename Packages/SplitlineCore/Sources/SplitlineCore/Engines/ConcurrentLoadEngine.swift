import Foundation

public enum ConcurrentLoadEngine {
    public static func evaluate(
        profile: AthleteProfile,
        sessions: [RaceSession],
        latestHRV: Double? = nil,
        latestRHR: Int? = nil,
        recentHealthRunMinutes7d: Double = 0,
        recentHealthStrengthMinutes7d: Double = 0
    ) -> ConcurrentLoadSnapshot {
        let now = Date()
        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now
        let recentSessions = sessions.filter { $0.date >= sevenDaysAgo }

        let sessionRunSeconds = recentSessions.reduce(0.0) { $0 + $1.totalRunDuration }
        let sessionStationSeconds = recentSessions.reduce(0.0) { $0 + $1.totalStationDuration }

        let totalRunMinutes = (sessionRunSeconds / 60.0) + recentHealthRunMinutes7d
        let totalStrengthMinutes = (sessionStationSeconds / 60.0) + recentHealthStrengthMinutes7d

        // Normalize into 0..100 strain index (180 min/wk run ~ 80 load, 150 min/wk strength ~ 80 load)
        let runLoad = min(100, max(12, Int(((totalRunMinutes / 200.0) * 88.0).rounded())))
        let strengthLoad = min(100, max(12, Int(((totalStrengthMinutes / 160.0) * 88.0).rounded())))

        // Compute readiness score from HRV + RHR + acute strain
        var readiness = 82.0
        if let hrv = latestHRV, profile.baselineHRV > 0 {
            let hrvRatio = hrv / profile.baselineHRV
            readiness += (hrvRatio - 1.0) * 32.0
        }
        if let rhr = latestRHR {
            let rhrDelta = Double(rhr - profile.restingHeartRate)
            readiness -= rhrDelta * 1.4
        }
        let averageStrain = Double(runLoad + strengthLoad) / 2.0
        if averageStrain > 82 {
            readiness -= (averageStrain - 82) * 0.8
        }
        let clampedReadiness = min(98, max(35, Int(readiness.rounded())))

        let state: LoadBalanceState
        if profile.daysToRace <= 7 {
            state = .taperFresh
        } else if strengthLoad - runLoad >= 18 {
            state = .runningDeficit
        } else if runLoad - strengthLoad >= 20 || clampedReadiness < 58 {
            state = .muscularFatigue
        } else if clampedReadiness >= 78 {
            state = .primeReady
        } else {
            state = .balancedBuild
        }

        let prescribed = buildPrescribedWorkout(state: state, profile: profile)

        return ConcurrentLoadSnapshot(
            runLoad7d: runLoad,
            strengthLoad7d: strengthLoad,
            readinessScore: clampedReadiness,
            latestHRV: latestHRV ?? profile.baselineHRV,
            latestRHR: latestRHR ?? profile.restingHeartRate,
            state: state,
            prescribedWorkout: prescribed
        )
    }

    private static func buildPrescribedWorkout(state: LoadBalanceState, profile: AthleteProfile) -> PrescribedWorkout {
        let targetPace = SplitlineFormatters.formatPace(profile.threshold10kPaceSecPerKm + 12, useMetric: profile.useMetricUnits)
        switch state {
        case .taperFresh:
            return PrescribedWorkout(
                title: "Sharpness & Roxzone Rehearsal",
                subtitle: "Taper-safe race-pace openers · zero eccentric overload",
                estimatedMinutes: 28,
                launchFormat: .compromisedIntervals,
                blocks: [
                    WorkoutBlock(code: "WU", title: "Aerobic Primer", prescription: "10 min easy run + hip mobility", targetZone: "Z2"),
                    WorkoutBlock(code: "B1", title: "3× (SkiErg 400m + 600m Run)", prescription: "Crisp 20s Roxzone entry/exit @ \(targetPace)", targetZone: "Z4"),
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
                    WorkoutBlock(code: "B2", title: "Burpee BJ + 1 km Run", prescription: "40 m BBJ → 1 km controlled rhythm", targetZone: "Z4"),
                    WorkoutBlock(code: "B3", title: "Farmers + 1 km Run", prescription: "200 m carry → 1 km negative split", targetZone: "Z4"),
                    WorkoutBlock(code: "B4", title: "Lunges + 1 km Run", prescription: "60 m sandbag → 1 km finish fast", targetZone: "Z4-5")
                ]
            )
        case .muscularFatigue:
            return PrescribedWorkout(
                title: "Aerobic Engine & Wall Ball Mechanics",
                subtitle: "Protect lower-body recovery while keeping aerobic cadence",
                estimatedMinutes: 38,
                launchFormat: .halfSim,
                blocks: [
                    WorkoutBlock(code: "B1", title: "Zone 2 Base Run", prescription: "20 min steady aerobic cadence", targetZone: "Z2"),
                    WorkoutBlock(code: "B2", title: "Erg Efficiency", prescription: "2× 1,000 m SkiErg / Row @ 78% effort", targetZone: "Z3"),
                    WorkoutBlock(code: "B3", title: "Wall Ball Rhythm", prescription: "3× 25 unbroken @ target depth, 60s rest", targetZone: "Z3")
                ]
            )
        case .primeReady, .balancedBuild:
            return PrescribedWorkout(
                title: "Half-Sim Race Execution",
                subtitle: "4×1 km + 4 stations · Lock Roxzone under 18s per transition",
                estimatedMinutes: 40,
                launchFormat: .halfSim,
                blocks: [
                    WorkoutBlock(code: "R1", title: "1 km Run → SkiErg", prescription: "1 km @ \(targetPace) → 1,000 m SkiErg", targetZone: "Z3-4"),
                    WorkoutBlock(code: "R2", title: "1 km Run → Sled Push", prescription: "Hold 1:52/lap cadence on sled, smooth exit", targetZone: "Z4"),
                    WorkoutBlock(code: "R3", title: "1 km Run → Row", prescription: "Immediate breath control first 200 m", targetZone: "Z4"),
                    WorkoutBlock(code: "R4", title: "1 km Run → Wall Balls", prescription: "Break into 30/25/25/20 if HR > 92%", targetZone: "Z4-5")
                ]
            )
        }
    }
}
