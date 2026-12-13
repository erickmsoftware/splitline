import Foundation
import Testing
@testable import SplitlineCore

@Suite("Watch Sync Wire Codec Tests")
struct WatchSyncCodecTests {
    @Test("Plan wire payload round-trips and stays compact (< 4 KB) for Garmin Connect IQ transport")
    func testPlanWireCodec() throws {
        let plan = PacingEngine.generatePlan(
            goalSeconds: 4380,
            division: .openMen,
            format: .fullRace,
            archetype: .balancedHybrid
        )
        let data = try WatchSyncCodec.encodePlan(plan)
        #expect(data.count < 4096)

        let decoded = try WatchSyncCodec.decodePlan(from: data)
        #expect(decoded.goal == 4380)
        #expect(decoded.segs.count == 24)
        #expect(decoded.segs.first?.c == "R1")
    }

    @Test("Completed watch payload converts cleanly into a RaceSession")
    func testCompletedWatchConversion() throws {
        let plan = PacingEngine.generatePlan(
            goalSeconds: 2220,
            division: .proMen,
            format: .halfSim,
            archetype: .strongRunner
        )
        let completed = WatchCompletedSessionPayload(
            title: "Watch Half Sim",
            div: plan.division.shortCode,
            fmt: plan.format.rawValue,
            src: "garmin",
            goal: Int(plan.goalSeconds),
            segs: plan.segments.map { WatchCompletedSegmentWire(c: $0.kind.code, a: Int($0.targetDuration) + 2, hr: 171) }
        )
        let data = try WatchSyncCodec.encodeCompleted(completed)
        let decoded = try WatchSyncCodec.decodeCompleted(from: data)
        let session = WatchSyncCodec.toRaceSession(decoded, referencePlan: plan)

        #expect(session.source == .garminConnectIQ)
        #expect(session.segments.count == plan.segments.count)
        #expect(session.totalDelta == TimeInterval(plan.segments.count * 2))
    }
}
