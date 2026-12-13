import Foundation
import Testing
@testable import SplitlineCore

@Suite("Pacing, Load, and Debrief Engine Tests")
struct PacingEngineTests {
    @Test("Full race plan conserves exact goal seconds across all divisions and archetypes")
    func testExactGoalConservation() {
        let goals: [TimeInterval] = [3660, 4380, 5130, 6245]
        for division in [RaceDivision.openMen, .openWomen, .proMen, .doublesMixed] {
            for archetype in AthleteArchetype.allCases {
                for goal in goals {
                    let plan = PacingEngine.generatePlan(
                        goalSeconds: goal,
                        division: division,
                        format: .fullRace,
                        archetype: archetype
                    )
                    let sum = plan.segments.reduce(0.0) { $0 + $1.targetDuration }
                    #expect(sum == goal)
                    #expect(plan.segments.count == 24)
                }
            }
        }
    }

    @Test("Custom segment overrides are preserved while keeping total goal exact")
    func testCustomOverridePreserved() {
        let overrides: [String: TimeInterval] = ["fullRace-SP": 210]
        let plan = PacingEngine.generatePlan(
            goalSeconds: 4500,
            division: .proMen,
            format: .fullRace,
            archetype: .balancedHybrid,
            customOverrides: overrides
        )
        let sledPush = plan.segments.first { $0.id == "fullRace-SP" }
        #expect(sledPush?.targetDuration == 210)
        #expect(sledPush?.isCustomOverride == true)
        let total = plan.segments.reduce(0.0) { $0 + $1.targetDuration }
        #expect(total == 4500)
    }

    @Test("Official division specs return accurate weights and reps")
    func testOfficialDivisionSpecs() {
        #expect(RaceDivision.proMen.stationSpec(for: .sledPush) == "50 m · 202 kg")
        #expect(RaceDivision.openMen.stationSpec(for: .sledPush) == "50 m · 152 kg")
        #expect(RaceDivision.openWomen.stationSpec(for: .wallBalls) == "75 reps · 4 kg")
        #expect(RaceDivision.proWomen.stationSpec(for: .wallBalls) == "100 reps · 6 kg")
    }

    @Test("Compromised drift analyzer identifies trigger station and debrief produces 3 numeric insights")
    func testCompromisedDriftAndDebrief() {
        let sessions = DemoDataFactory.sampleSessions()
        let full = sessions.first { $0.format == .fullRace }!
        let drift = PacingEngine.analyzeDrift(session: full)
        #expect(drift.averageDriftSecPerKm > 0)
        #expect(drift.worstTriggerStation != nil)
        #expect(drift.totalRoxzoneSeconds > 0)

        let insights = DebriefEngine.analyze(session: full)
        #expect(insights.count == 3)
        #expect(insights.allSatisfy { !$0.headline.isEmpty && !$0.metricCallout.isEmpty && !$0.actionPrescription.isEmpty })
    }

    @Test("Concurrent load engine detects taper window and running deficit")
    func testConcurrentLoadEvaluation() {
        var profile = DemoDataFactory.defaultProfile()
        profile.targetRaceDate = Calendar.current.date(byAdding: .day, value: 4, to: Date()) ?? Date()
        let taperSnapshot = ConcurrentLoadEngine.evaluate(
            profile: profile,
            sessions: DemoDataFactory.sampleSessions()
        )
        #expect(taperSnapshot.state == .taperFresh)

        profile.targetRaceDate = Calendar.current.date(byAdding: .day, value: 40, to: Date()) ?? Date()
        let deficitSnapshot = ConcurrentLoadEngine.evaluate(
            profile: profile,
            sessions: [],
            recentHealthRunMinutes7d: 20,
            recentHealthStrengthMinutes7d: 140
        )
        #expect(deficitSnapshot.state == .runningDeficit)
    }

    @Test("RaceComparisonEngine identifies total improvement, sub-category deltas, and biggest gain")
    func testRaceComparisonEngine() {
        let fullSessions = DemoDataFactory.sampleSessions()
            .filter { $0.format == .fullRace }
            .sorted { $0.date > $1.date }
        #expect(fullSessions.count == 2)

        let summary = RaceComparisonEngine.compare(newer: fullSessions[0], older: fullSessions[1])
        #expect(summary.totalDelta < 0)
        #expect(summary.runDelta < 0)
        #expect(summary.stationDelta < 0)
        #expect(summary.roxzoneDelta < 0)
        #expect(summary.biggestGainSeconds < 0)
        #expect(summary.rows.count == 24)
    }

    @Test("ConcurrentLoadEngine covers muscularFatigue, primeReady, and balancedBuild branches")
    func testAllConcurrentLoadBranches() {
        var profile = DemoDataFactory.defaultProfile()
        profile.targetRaceDate = Calendar.current.date(byAdding: .day, value: 45, to: Date()) ?? Date()
        profile.baselineHRV = 60
        profile.restingHeartRate = 50

        let fatigue = ConcurrentLoadEngine.evaluate(
            profile: profile,
            sessions: [],
            latestHRV: 42,
            latestRHR: 58,
            recentHealthRunMinutes7d: 180,
            recentHealthStrengthMinutes7d: 20
        )
        #expect(fatigue.state == .muscularFatigue)

        let prime = ConcurrentLoadEngine.evaluate(
            profile: profile,
            sessions: [],
            latestHRV: 72,
            latestRHR: 47,
            recentHealthRunMinutes7d: 90,
            recentHealthStrengthMinutes7d: 80
        )
        #expect(prime.state == .primeReady)

        let balanced = ConcurrentLoadEngine.evaluate(
            profile: profile,
            sessions: [],
            latestHRV: 56,
            latestRHR: 53,
            recentHealthRunMinutes7d: 90,
            recentHealthStrengthMinutes7d: 80
        )
        #expect(balanced.state == .balancedBuild)
    }

    @Test("RaceComparisonEngine safely compares mismatched formats without crashing")
    func testMismatchedFormatComparison() {
        let sessions = DemoDataFactory.sampleSessions()
        let half = sessions.first { $0.format == .halfSim }!
        let full = sessions.first { $0.format == .fullRace }!
        let summary = RaceComparisonEngine.compare(newer: half, older: full)
        #expect(!summary.rows.isEmpty)
        #expect(summary.totalDelta < 0)
    }
}
