import Foundation
import Testing
@testable import SplitlineCore

@Suite("Broad-Audience v2.0 Engines & Backward Compatibility Tests")
struct BroadAudienceV2Tests {

    @Test("EquipmentSwapEngine covers all 8 stations x 4 gym profiles and applies joint-safe overrides")
    func equipmentSwapperAndJointShield() {
        for gym in GymEquipmentProfile.allCases {
            for station in HybridStation.allCases {
                let swap = EquipmentSwapEngine.swap(
                    for: station,
                    equipment: gym,
                    division: .openMen,
                    useMetric: true,
                    activeJoints: []
                )
                #expect(!swap.substituteTitle.isEmpty)
                #expect(!swap.substituteSpec.isEmpty)
                #expect(!swap.coachingCue.isEmpty)
                #expect(!swap.isJointModified)
            }
        }

        let kneeSafeLunges = EquipmentSwapEngine.swap(
            for: .sandbagLunges,
            equipment: .commercialGym,
            division: .openMen,
            useMetric: true,
            activeJoints: [.knees]
        )
        #expect(kneeSafeLunges.isJointModified)
        #expect(kneeSafeLunges.jointNote != nil)

        let backSafeSled = EquipmentSwapEngine.swap(
            for: .sledPull,
            equipment: .homeDumbbells,
            division: .openWomen,
            useMetric: false,
            activeJoints: [.lowerBack]
        )
        #expect(backSafeSled.isJointModified)
        #expect(backSafeSled.jointNote != nil)

        let shoulderSafeWallBalls = EquipmentSwapEngine.swap(
            for: .wallBalls,
            equipment: .bodyweightPark,
            division: .openMen,
            useMetric: true,
            activeJoints: [.shoulders]
        )
        #expect(shoulderSafeWallBalls.isJointModified)
        #expect(shoulderSafeWallBalls.jointNote != nil)

        let achillesSafeBBJ = EquipmentSwapEngine.swap(
            for: .burpeeBroadJump,
            equipment: .officialHyrox,
            division: .openMen,
            useMetric: true,
            activeJoints: [.calvesAchilles]
        )
        #expect(achillesSafeBBJ.isJointModified)
        #expect(achillesSafeBBJ.jointNote != nil)

        let basePlan = PacingEngine.generatePlan(
            name: "Adapt Test",
            goalSeconds: 4800,
            division: .openMen,
            format: .halfSim,
            archetype: .balancedHybrid,
            useMetricUnits: true
        )
        let adaptedPlan = EquipmentSwapEngine.adaptPlan(
            basePlan,
            equipment: .homeDumbbells,
            activeJoints: [.knees],
            useMetric: true
        )
        #expect(adaptedPlan.segments.count == basePlan.segments.count)
        let adaptedStations = adaptedPlan.segments.filter { $0.kind.isStation }
        let baseStations = basePlan.segments.filter { $0.kind.isStation }
        #expect(adaptedStations.map(\.title) != baseStations.map(\.title))
    }

    @Test("StarterOnRampEngine builds 12-week on-ramp, 10-min habit savers, and live run-walk plans")
    func starterOnRampAndQuickWins() {
        let profile = AthleteProfile(experienceLevel: .startingFresh, adaptiveDifficultyScale: 0.90)
        let twelveWeeks = StarterOnRampEngine.generateTwelveWeekOnRamp(profile: profile)
        #expect(twelveWeeks.count == 12)
        #expect(twelveWeeks.map(\.weekNumber) == Array(1...12))
        #expect(twelveWeeks.allSatisfy { $0.sessions.count == 3 })

        let savers = StarterOnRampEngine.habitSaverWorkouts(useMetric: true, activeJoints: [.knees])
        #expect(savers.count == 3)
        #expect(savers.allSatisfy { !$0.segments.isEmpty && $0.estimatedMinutes <= 15 })

        let presets = StarterOnRampEngine.runWalkPresets()
        #expect(presets.count == 3)

        let runWalkPlan = StarterOnRampEngine.buildRunWalkPlan(preset: presets[0], profile: profile)
        #expect(runWalkPlan.goalSeconds > 0)
        #expect(runWalkPlan.segments.count == (presets[0].rounds * 2) + 2)
        #expect(runWalkPlan.segments.first?.title == "Warm-Up Walk")

        let habitPlan = StarterOnRampEngine.buildHabitSaverPlan(savers[0], profile: profile)
        #expect(habitPlan.goalSeconds > 0)
        #expect(habitPlan.segments.count == savers[0].segments.count)
    }

    @Test("HealthspanEngine evaluates WHO cardio & strength rings, RHR delta, and monthly Rest Passes")
    func healthspanScoreboardAndRestPasses() {
        let cal = Calendar.current
        let now = Date()
        let earlier = cal.date(byAdding: .day, value: -14, to: now) ?? now
        let yesterday = cal.date(byAdding: .day, value: -1, to: now) ?? now

        let profile = AthleteProfile(restingHeartRate: 58, trainingMode: .hybridLongevity)
        let load = ConcurrentLoadEngine.evaluate(profile: profile, sessions: [])

        let history = [
            BodyMetricEntry(date: earlier, restingHeartRate: 62, vo2Max: 41.0),
            BodyMetricEntry(date: yesterday, restingHeartRate: 57, vo2Max: 43.0)
        ]

        let session = RaceSession(
            title: "Brisk Flow",
            date: now,
            division: .openMen,
            format: .compromisedIntervals,
            source: .iPhoneLive,
            targetDuration: 1800,
            segments: [
                RecordedSegment(id: "r1", order: 1, kind: .run(1), title: "Run", specLabel: "1 km", distanceMeters: 1000, targetDuration: 420, actualDuration: 420),
                RecordedSegment(id: "s1", order: 2, kind: .station(.row), title: "Row", specLabel: "1,000 m", distanceMeters: 1000, targetDuration: 300, actualDuration: 1380)
            ]
        )

        let snapshot = HealthspanEngine.evaluate(
            profile: profile,
            sessions: [session],
            bodyHistory: history,
            load: load,
            restPassDates: [now],
            recentHealthRunMinutes7d: 45,
            recentHealthStrengthMinutes7d: 25,
            now: now
        )

        #expect(snapshot.weeklyAerobicMinutes >= 75)
        #expect(snapshot.weeklyStrengthSessions >= 2)
        #expect(snapshot.longevitySweetSpotPercent > 0 && snapshot.longevitySweetSpotPercent <= 100)
        #expect(snapshot.restingHRDelta == -5)
        #expect(snapshot.hasUsedRestPassThisWeek == true)
        #expect(snapshot.restPassesRemainingThisMonth == 1)
        #expect(!snapshot.healthWins.isEmpty)
    }

    @Test("DoublesStrategyEngine splits all 8 stations conserving 100% across every preset")
    func doublesStrategySplitsSumTo100Percent() {
        for preset in DoublesSplitPreset.allCases {
            let gamePlan = DoublesStrategyEngine.buildGamePlan(
                partnerAName: "Alex",
                partnerBName: "Sam",
                styleA: .strengthHeavy,
                styleB: .strongRunner,
                division: .doublesMixed,
                goalSeconds: 4500,
                useMetric: true,
                preset: preset,
                customShares: preset == .custom ? [.sledPush: 70, .wallBalls: 40] : [:]
            )
            #expect(gamePlan.allocations.count == 8)
            #expect(gamePlan.allocations.map(\.station) == HybridStation.allCases)
            #expect(gamePlan.allocations.allSatisfy { $0.partnerASharePercent + $0.partnerBSharePercent == 100 })
        }
    }

    @Test("CoachingAndRetentionEngine forgiving streaks count Rest Passes without breaking streaks")
    func forgivingStreakHonorsRestPasses() {
        var cal = Calendar.current
        cal.firstWeekday = 2
        let now = Date()
        let thisWeek = now
        let lastWeek = cal.date(byAdding: .weekOfYear, value: -1, to: now)!
        let twoWeeksAgo = cal.date(byAdding: .weekOfYear, value: -2, to: now)!

        let seg = RecordedSegment(id: "r1", order: 1, kind: .run(1), title: "Run", specLabel: "1 km", distanceMeters: 1000, targetDuration: 300, actualDuration: 300)
        let sThisWeek = RaceSession(title: "W0", date: thisWeek, division: .openMen, format: .compromisedIntervals, source: .iPhoneLive, targetDuration: 300, segments: [seg])
        let sTwoWeeksAgo = RaceSession(title: "W-2", date: twoWeeksAgo, division: .openMen, format: .compromisedIntervals, source: .iPhoneLive, targetDuration: 300, segments: [seg])

        let profile = AthleteProfile()
        let broken = CoachingAndRetentionEngine.evaluateRetention(
            sessions: [sThisWeek, sTwoWeeksAgo],
            profile: profile,
            completedLessonIDs: [],
            completedPlanWorkoutIDs: [],
            completedQuizIDs: [],
            weeklyTarget: 3,
            restPassDates: [],
            now: now
        )
        #expect(broken.activeWeekStreak == 1)

        let saved = CoachingAndRetentionEngine.evaluateRetention(
            sessions: [sThisWeek, sTwoWeeksAgo],
            profile: profile,
            completedLessonIDs: [],
            completedPlanWorkoutIDs: [],
            completedQuizIDs: [],
            weeklyTarget: 3,
            restPassDates: [lastWeek],
            now: now
        )
        #expect(saved.activeWeekStreak == 3)
    }

    @Test("Legacy AthleteProfile JSON without v2.0 fields decodes safely with backward-compatible defaults")
    func legacyAthleteProfileBackwardCompatibility() throws {
        let legacyJSON = """
        {
          "athleteName": "Legacy Athlete",
          "targetRaceName": "Chicago Hybrid Open",
          "targetRaceDate": 787363200,
          "division": "openMen",
          "archetype": "balancedHybrid",
          "goalFinishSeconds": 4440,
          "threshold10kPaceSecPerKm": 248,
          "maxHeartRate": 188,
          "restingHeartRate": 49,
          "baselineHRV": 64,
          "useMetricUnits": true
        }
        """
        let data = try #require(legacyJSON.data(using: .utf8))
        let decoded = try JSONDecoder().decode(AthleteProfile.self, from: data)
        #expect(decoded.athleteName == "Legacy Athlete")
        #expect(decoded.equipmentProfile == .officialHyrox)
        #expect(decoded.activeJointFlags.isEmpty)
        #expect(decoded.adaptiveDifficultyScale == 1.0)
    }
}
