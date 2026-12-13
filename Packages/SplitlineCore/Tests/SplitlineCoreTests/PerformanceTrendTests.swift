import Foundation
import Testing
@testable import SplitlineCore

@Suite("Milestone A Trend, Percentiles & Watch Workout Tests")
struct PerformanceTrendTests {
    @Test("PerformanceTrendEngine tracks improvement delta and calibrates division percentiles")
    func trendPredictionAndPercentiles() {
        let profile = AthleteProfile(division: .openMen, goalFinishSeconds: 4500)
        let activePlan = PacingEngine.generatePlan(goalSeconds: 4500, division: .openMen, format: .fullRace, archetype: .balancedHybrid)

        let slowRunSegs = [
            RecordedSegment(id: "r1", order: 1, kind: .run(1), title: "Run 1", specLabel: "1000m", distanceMeters: 1000, targetDuration: 270, actualDuration: 300),
            RecordedSegment(id: "tz1", order: 2, kind: .roxzone(1), title: "Roxzone", specLabel: "TZ", distanceMeters: 0, targetDuration: 25, actualDuration: 45),
            RecordedSegment(id: "s1", order: 3, kind: .station(.sledPush), title: "Sled Push", specLabel: "152kg", distanceMeters: 0, targetDuration: 180, actualDuration: 220)
        ]
        let fasterFullSegs: [RecordedSegment] = (1...8).flatMap { idx in
            [
                RecordedSegment(id: "f-r\(idx)", order: idx * 3 - 2, kind: .run(idx), title: "Run \(idx)", specLabel: "1000m", distanceMeters: 1000, targetDuration: 250, actualDuration: 245),
                RecordedSegment(id: "f-tz\(idx)", order: idx * 3 - 1, kind: .roxzone(idx), title: "Roxzone", specLabel: "TZ", distanceMeters: 0, targetDuration: 22, actualDuration: 24),
                RecordedSegment(id: "f-s\(idx)", order: idx * 3, kind: .station(HybridStation(rawValue: idx)!), title: HybridStation(rawValue: idx)!.shortName, specLabel: "Spec", distanceMeters: 0, targetDuration: 190, actualDuration: 185)
            ]
        }

        let older = RaceSession(
            title: "Earlier Half Sim",
            date: Date().addingTimeInterval(-86400 * 14),
            division: .openMen,
            format: .halfSim,
            source: .appleWatch,
            targetDuration: 2400,
            segments: slowRunSegs + slowRunSegs + slowRunSegs + slowRunSegs
        )
        let newer = RaceSession(
            title: "PR Full Sim",
            date: Date().addingTimeInterval(-86400 * 2),
            division: .openMen,
            format: .fullRace,
            source: .garminConnectIQ,
            targetDuration: 4400,
            segments: fasterFullSegs
        )

        let snap = PerformanceTrendEngine.evaluate(sessions: [newer, older], profile: profile, activePlan: activePlan)
        #expect(snap.historyPoints.count == 2)
        #expect(snap.historyPoints.first?.id == older.id)
        #expect(snap.historyPoints.last?.id == newer.id)
        #expect((snap.deltaVsBaselineSeconds ?? 0) < 0)
        #expect(snap.bestFullRaceSessionID == newer.id)
        #expect(snap.overallTopPercentile > 0 && snap.overallTopPercentile < 50)
        #expect(snap.categoryStandings.count == 4)
    }

    @Test("WatchWorkoutBuilder and WatchSyncCodec preserve exact Ghost PR & daily workout segments")
    func watchWorkoutBuilderAndCodecExactReconstruction() throws {
        let profile = DemoDataFactory.defaultProfile()
        let prSession = RaceSession(
            title: "Sub-70 PR",
            date: Date(),
            division: .openWomen,
            format: .halfSim,
            source: .garminConnectIQ,
            targetDuration: 2300,
            segments: [
                RecordedSegment(id: "g1", order: 1, kind: .run(1), title: "Run 1", specLabel: "1,000 m", distanceMeters: 1000, targetDuration: 260, actualDuration: 238),
                RecordedSegment(id: "g2", order: 2, kind: .roxzone(1), title: "Roxzone", specLabel: "TZ", distanceMeters: 0, targetDuration: 25, actualDuration: 17),
                RecordedSegment(id: "g3", order: 3, kind: .station(.sledPush), title: "Sled Push", specLabel: "102kg", distanceMeters: 0, targetDuration: 180, actualDuration: 162)
            ]
        )

        let ghostPlan = WatchWorkoutBuilder.buildGhostPRPlan(from: prSession, useMetricUnits: false)
        #expect(ghostPlan.segments.count == 3)
        #expect(ghostPlan.segments[0].targetDuration == 238)
        #expect(ghostPlan.segments[2].targetDuration == 162)

        let wireData = try WatchSyncCodec.encodePlan(
            ghostPlan,
            useMetric: false,
            roxAlertSeconds: 20,
            coachEnabled: true,
            mode: "ghost",
            label: "GHOST PR"
        )
        let decoded = try WatchSyncCodec.decodePlan(from: wireData)
        #expect(decoded.mode == "ghost")
        #expect(decoded.label == "GHOST PR")

        let rebuilt = WatchSyncCodec.toRacePlan(from: decoded)
        #expect(rebuilt.division == .openWomen)
        #expect(rebuilt.segments.count == 3)
        #expect(rebuilt.segments[0].targetDuration == 238)
        #expect(rebuilt.segments[1].kind.isRoxzone)
        #expect(rebuilt.segments[2].targetDuration == 162)

        let item = CoachSessionItem(
            id: "w3-brick",
            weekNumber: 3,
            dayLabel: "WED",
            title: "Sled Push Brick",
            focusTag: "BRICK",
            estimatedMinutes: 35,
            prescription: "4x50m Sled + 1km Run",
            coachingNote: "Stay low",
            launchFormat: nil,
            drillStation: .sledPush
        )
        let brickPlan = WatchWorkoutBuilder.buildStructuredWorkoutPlan(from: item, profile: profile)
        #expect(brickPlan.segments.count == 12)
        #expect(brickPlan.segments.first?.kind == .station(.sledPush))

        let loadSnap = ConcurrentLoadEngine.evaluate(profile: profile, sessions: DemoDataFactory.sampleSessions())
        let rxPlan = WatchWorkoutBuilder.buildPrescribedWorkoutPlan(from: loadSnap.prescribedWorkout, profile: profile)
        #expect(!rxPlan.segments.isEmpty)
    }
}
