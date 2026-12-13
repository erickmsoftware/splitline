import Foundation
import Testing
@testable import SplitlineCore

@Suite("Playbook, Benchmark & Backward-Compatibility Tests")
struct PlaybookAndBenchmarkTests {
    @Test("RacePlaybookEngine scales mid-race fueling gates cleanly and computes exact /500m erg splits")
    func playbookScalingAndErgSplits() {
        let profileFast = AthleteProfile(division: .proMen, archetype: .balancedHybrid, goalFinishSeconds: 3600)
        let planFast = PacingEngine.generatePlan(
            goalSeconds: 3600,
            division: .proMen,
            format: .fullRace,
            archetype: .balancedHybrid
        )
        let fastPlaybook = RacePlaybookEngine.build(for: planFast, profile: profileFast)
        #expect(fastPlaybook.fuelingGates.count == 4) // 3 pre + 1 mid
        #expect(fastPlaybook.stationTactics.count == 8)
        #expect(fastPlaybook.gearChecklist.count == 8)

        let skiTarget = planFast.segments.first { $0.kind == .station(.skiErg) }?.targetDuration ?? 0
        let skiTactic = fastPlaybook.stationTactics.first { $0.station == HybridStation.skiErg }
        #expect(skiTactic?.ergSplit500m == skiTarget / 2.0)

        let profileLong = AthleteProfile(division: .openWomen, archetype: .strengthHeavy, goalFinishSeconds: 5400)
        let planLong = PacingEngine.generatePlan(
            goalSeconds: 5400,
            division: .openWomen,
            format: .fullRace,
            archetype: .strengthHeavy
        )
        let longPlaybook = RacePlaybookEngine.build(for: planLong, profile: profileLong)
        #expect(longPlaybook.fuelingGates.count == 6) // 3 pre + 3 mid
    }

    @Test("StationBenchmarkEngine extracts fastest PRs, honors manual overrides, and balances wall ball rep plans")
    func benchmarkExtractionAndRepPlans() {
        let sessions = DemoDataFactory.sampleSessions()
        let plan = PacingEngine.generatePlan(goalSeconds: 4440, division: .openMen, format: .fullRace, archetype: .balancedHybrid)

        let overview = StationBenchmarkEngine.evaluate(
            sessions: sessions,
            activePlan: plan,
            division: .openMen,
            manualPRs: [HybridStation.sledPush.rawValue: 92]
        )

        #expect(overview.records.count == 8)
        #expect(overview.bestFullRaceSeconds != nil)
        #expect(overview.best1kRunSeconds != nil)
        #expect(overview.bestRoxzoneSeconds != nil)

        let sledRecord = overview.records.first { $0.station == .sledPush }
        #expect(sledRecord?.bestDuration == 92)
        #expect(sledRecord?.sourceLabel == "MANUAL PR")
        #expect((1...99).contains(sledRecord?.percentileEstimate ?? 0))

        #expect(StationBenchmarkEngine.wallBallRepPlan(reps: 100, targetSeconds: 250).reduce(0, +) == 100)
        #expect(StationBenchmarkEngine.wallBallRepPlan(reps: 75, targetSeconds: 260).reduce(0, +) == 75)
        #expect(StationBenchmarkEngine.erg500mSplit(for1000mDuration: 230) == 115)
    }

    @Test("Decoding legacy v1.0 RaceSession JSON without rpe preserves compatibility")
    func legacySessionDecode() throws {
        let legacyJSON = """
        {
          "id": "0E531A92-B78F-4DFC-92F1-99D2AE81B100",
          "title": "Legacy Open Race",
          "date": 756000000,
          "division": "openMen",
          "format": "fullRace",
          "source": "garminFITImport",
          "targetDuration": 4440,
          "segments": []
        }
        """
        let decoded = try JSONDecoder().decode(RaceSession.self, from: Data(legacyJSON.utf8))
        #expect(decoded.title == "Legacy Open Race")
        #expect(decoded.rpe == nil)
        #expect(decoded.isDemoData == false)
    }
}
