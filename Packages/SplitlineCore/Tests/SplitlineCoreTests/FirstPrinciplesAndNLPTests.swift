import Foundation
import Testing
@testable import SplitlineCore

@Suite("First-Principles Physiology, Biometrics, Fueling & NLP Tests")
struct FirstPrinciplesAndNLPTests {
    @Test("Legacy AthleteProfile JSON decodes cleanly and computes BMI, Tanaka HR, HR zones, and sled BW ratio")
    func profileBackwardCompatAndBiometrics() throws {
        let legacyJSON = """
        {
          "athleteName": "Legacy",
          "targetRaceName": "London Open",
          "targetRaceDate": 787000000,
          "division": "openMen",
          "archetype": "balancedHybrid",
          "goalFinishSeconds": 4500,
          "threshold10kPaceSecPerKm": 250,
          "maxHeartRate": 190,
          "restingHeartRate": 50,
          "baselineHRV": 65,
          "useMetricUnits": true
        }
        """
        let decoded = try JSONDecoder().decode(AthleteProfile.self, from: Data(legacyJSON.utf8))
        #expect(decoded.heightCm == 176.0)
        #expect(decoded.weightKg == 75.0)
        #expect(decoded.ageYears == 32)
        #expect(decoded.sweatRate == .moderate)
        #expect(decoded.trainingMode == .racePrep)
        #expect(decoded.estimatedTanakaMaxHR == 186)
        #expect(decoded.bmi > 23.5 && decoded.bmi < 25.0)
        #expect(decoded.sledPushToBodyweightRatio > 2.0 && decoded.sledPushToBodyweightRatio < 2.05)
        #expect(decoded.heartRateZones.count == 5)
        #expect(decoded.heartRateZones[3].upperBPM > decoded.heartRateZones[1].upperBPM)
    }

    @Test("ConcurrentLoadEngine computes ACWR, HRV Z-score, eccentric recovery, polarized zones & 1-tap adaptive swap")
    func concurrentLoadTRIMPAndAdaptiveSwap() {
        let profile = AthleteProfile(division: .openMen, restingHeartRate: 48, baselineHRV: 68, heightCm: 186, weightKg: 70)
        let recentHeavySession = RaceSession(
            title: "Brutal Sled & Lunge Sim",
            date: Date().addingTimeInterval(-3600 * 14),
            division: .openMen,
            format: .fullRace,
            source: .garminConnectIQ,
            targetDuration: 4500,
            segments: [
                RecordedSegment(id: "r1", order: 1, kind: .run(1), title: "Run 1", specLabel: "1000m", distanceMeters: 1000, targetDuration: 260, actualDuration: 265, averageHeartRate: 168),
                RecordedSegment(id: "sp", order: 2, kind: .station(.sledPush), title: "Sled Push", specLabel: "152kg", distanceMeters: 0, targetDuration: 190, actualDuration: 280, averageHeartRate: 178),
                RecordedSegment(id: "sl", order: 3, kind: .station(.sandbagLunges), title: "Lunges", specLabel: "20kg", distanceMeters: 0, targetDuration: 220, actualDuration: 340, averageHeartRate: 176),
                RecordedSegment(id: "wb", order: 4, kind: .station(.wallBalls), title: "Wall Balls", specLabel: "100 reps", distanceMeters: 0, targetDuration: 250, actualDuration: 360, averageHeartRate: 180)
            ],
            rpe: 9
        )

        let stressed = ConcurrentLoadEngine.evaluate(
            profile: profile,
            sessions: [recentHeavySession],
            latestHRV: 44,
            latestRHR: 57,
            recentHealthRunMinutes7d: 140,
            recentHealthStrengthMinutes7d: 90,
            hrvBaseline30d: 68,
            hrvStdDev30d: 8,
            rhrBaseline30d: 48,
            latestSleepHours: 5.2,
            recentHealthRunMinutes28d: 260,
            recentHealthStrengthMinutes28d: 180
        )

        #expect(stressed.hrvZScore <= -2.5)
        #expect(stressed.acwr > 1.2)
        #expect(stressed.eccentricRecoveryScore < 95)
        #expect(stressed.zoneLowPct + stressed.zoneMidPct + stressed.zoneHighPct == 100)
        #expect(stressed.adaptiveSwap != nil)
        #expect(stressed.biomechanicalTip?.contains("leverage") == true)
    }

    @Test("FirstPrinciplesDiagnosticsEngine distinguishes aerobic decoupling vs peripheral fade and ranks cheapest ROI")
    func cardiacDecouplingAndTimeGainROI() {
        let decouplingRuns = [
            RecordedSegment(id: "r1", order: 1, kind: .run(1), title: "Run 1", specLabel: "1k", distanceMeters: 1000, targetDuration: 250, actualDuration: 245, averageHeartRate: 152),
            RecordedSegment(id: "tz1", order: 2, kind: .roxzone(1), title: "TZ1", specLabel: "TZ", distanceMeters: 0, targetDuration: 20, actualDuration: 55),
            RecordedSegment(id: "r2", order: 3, kind: .run(2), title: "Run 2", specLabel: "1k", distanceMeters: 1000, targetDuration: 250, actualDuration: 250, averageHeartRate: 155),
            RecordedSegment(id: "r3", order: 4, kind: .run(3), title: "Run 3", specLabel: "1k", distanceMeters: 1000, targetDuration: 255, actualDuration: 285, averageHeartRate: 171),
            RecordedSegment(id: "r4", order: 5, kind: .run(4), title: "Run 4", specLabel: "1k", distanceMeters: 1000, targetDuration: 255, actualDuration: 300, averageHeartRate: 174),
            RecordedSegment(id: "wb", order: 6, kind: .station(.wallBalls), title: "Wall Balls", specLabel: "100", distanceMeters: 0, targetDuration: 220, actualDuration: 290)
        ]
        let session = RaceSession(
            title: "Hot Arena Full",
            date: Date(),
            division: .openMen,
            format: .fullRace,
            source: .garminConnectIQ,
            targetDuration: 4500,
            segments: decouplingRuns
        )

        let report = FirstPrinciplesDiagnosticsEngine.analyzeCardiacDecoupling(session: session)
        #expect(report.bottleneckType == .centralAerobicDrift)
        #expect(report.decouplingPercent > 10.0)

        let roi = FirstPrinciplesDiagnosticsEngine.analyzeTimeGainROI(session: session, division: .openMen)
        #expect(roi.totalRecoverableSeconds >= 60)
        #expect(!roi.items.isEmpty)
        #expect(roi.items.contains(where: { $0.id == "roi-roxzone" }))
    }

    @Test("RacePlaybookEngine scales carbs, sodium, fluids, and caffeine from bodyweight and sweat rate")
    func playbookWeightAndSweatCalibration() {
        let lightLow = AthleteProfile(division: .openWomen, goalFinishSeconds: 4200, weightKg: 56, sweatRate: .low)
        let heavyHot = AthleteProfile(division: .proMen, goalFinishSeconds: 5600, weightKg: 94, sweatRate: .hotArena)

        let pbLight = RacePlaybookEngine.build(
            for: PacingEngine.generatePlan(goalSeconds: 4200, division: .openWomen, format: .fullRace, archetype: .balancedHybrid),
            profile: lightLow
        )
        let pbHeavy = RacePlaybookEngine.build(
            for: PacingEngine.generatePlan(goalSeconds: 5600, division: .proMen, format: .fullRace, archetype: .balancedHybrid),
            profile: heavyHot
        )

        #expect(pbHeavy.dayBeforeCarbGrams > pbLight.dayBeforeCarbGrams + 200)
        #expect(pbHeavy.dayBeforeFluidMl > pbLight.dayBeforeFluidMl + 1000)
        #expect(pbHeavy.totalSodiumMg > pbLight.totalSodiumMg + 600)
        #expect(pbHeavy.bodyCalibrationBadge.contains("HOT ARENA"))
    }

    @Test("QuickLogNLPParser parses spoken hybrid workouts into structured RaceSession")
    func quickLogNLPParserExtractsStationsPaceAndRPE() {
        let profile = AthleteProfile(division: .openMen, threshold10kPaceSecPerKm: 255)
        let parsed = QuickLogNLPParser.parse(
            "4x1k at 4:20 with 50m sled push and 100m sandbag lunges 34 min total RPE 9 quads cooked",
            profile: profile
        )

        #expect(parsed.runCount == 4)
        #expect(parsed.detectedStations.contains(.sledPush))
        #expect(parsed.detectedStations.contains(.sandbagLunges))
        #expect(abs(parsed.runPaceSecPerKm - 260.0) < 1.0)
        #expect(parsed.totalDurationSeconds == 34 * 60)
        #expect(parsed.rpe == 9)

        let session = parsed.toRaceSession(profile: profile)
        #expect(session.segments.count >= 6)
        #expect(session.rpe == 9)
    }
}
