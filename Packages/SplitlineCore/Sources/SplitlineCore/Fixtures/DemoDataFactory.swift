import Foundation

public enum DemoDataFactory {
    public static func defaultProfile() -> AthleteProfile {
        AthleteProfile(
            athleteName: "Erick M.",
            targetRaceName: "Chicago Hybrid Open",
            targetRaceDate: Calendar.current.date(byAdding: .day, value: 38, to: Date()) ?? Date(),
            division: .openMen,
            archetype: .balancedHybrid,
            goalFinishSeconds: 4380, // 1:13:00
            threshold10kPaceSecPerKm: 244, // 4:04 /km
            maxHeartRate: 188,
            restingHeartRate: 49,
            baselineHRV: 66,
            useMetricUnits: true
        )
    }

    public static func sampleSessions() -> [RaceSession] {
        let now = Date()
        let fullPlan = PacingEngine.generatePlan(
            name: "Chicago Target",
            goalSeconds: 4380,
            division: .openMen,
            format: .fullRace,
            archetype: .balancedHybrid
        )

        // Realistic race variance: Sled Push (+16s) + Post-Sled Run 3 (+14s), Sandbag Lunges -> Run 8 fade (+18s), Roxzone +31s
        let fullActualOffsets: [String: (TimeInterval, Int)] = [
            "fullRace-R1": (-6, 158),
            "fullRace-TZ1": (3, 160),
            "fullRace-SK": (-4, 166),
            "fullRace-R2": (2, 167),
            "fullRace-TZ2": (4, 166),
            "fullRace-SP": (16, 174),
            "fullRace-R3": (14, 173),
            "fullRace-TZ3": (5, 169),
            "fullRace-SL": (6, 171),
            "fullRace-R4": (7, 172),
            "fullRace-TZ4": (4, 170),
            "fullRace-BJ": (11, 177),
            "fullRace-R5": (12, 175),
            "fullRace-TZ5": (3, 170),
            "fullRace-RW": (-5, 172),
            "fullRace-R6": (4, 174),
            "fullRace-TZ6": (3, 171),
            "fullRace-FC": (-3, 173),
            "fullRace-R7": (8, 177),
            "fullRace-TZ7": (5, 174),
            "fullRace-SB": (12, 180),
            "fullRace-R8": (18, 181),
            "fullRace-TZ8": (4, 177),
            "fullRace-WB": (9, 183)
        ]

        let fullSegments = fullPlan.segments.map { seg in
            let offset = fullActualOffsets[seg.id] ?? (0, 168)
            return RecordedSegment(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: seg.title,
                specLabel: seg.specLabel,
                distanceMeters: seg.distanceMeters,
                targetDuration: seg.targetDuration,
                actualDuration: max(8, seg.targetDuration + offset.0),
                averageHeartRate: offset.1,
                maxHeartRate: min(192, offset.1 + 7)
            )
        }

        let recentFull = RaceSession(
            title: "Chicago Hybrid Open Sim",
            date: Calendar.current.date(byAdding: .day, value: -6, to: now) ?? now,
            division: .openMen,
            format: .fullRace,
            source: .garminConnectIQ,
            targetDuration: fullPlan.goalSeconds,
            segments: fullSegments,
            notes: "Simulated race day transitions in chalk bay.",
            isDemoData: true
        )

        let benchmarkOffsets: [String: (TimeInterval, Int)] = [
            "fullRace-R1": (2, 161),
            "fullRace-TZ1": (8, 163),
            "fullRace-SK": (7, 169),
            "fullRace-R2": (10, 170),
            "fullRace-TZ2": (11, 168),
            "fullRace-SP": (28, 177),
            "fullRace-R3": (24, 176),
            "fullRace-TZ3": (12, 172),
            "fullRace-SL": (14, 174),
            "fullRace-R4": (15, 175),
            "fullRace-TZ4": (10, 173),
            "fullRace-BJ": (19, 180),
            "fullRace-R5": (21, 178),
            "fullRace-TZ5": (9, 173),
            "fullRace-RW": (6, 175),
            "fullRace-R6": (13, 177),
            "fullRace-TZ6": (10, 174),
            "fullRace-FC": (8, 176),
            "fullRace-R7": (18, 179),
            "fullRace-TZ7": (11, 177),
            "fullRace-SB": (22, 182),
            "fullRace-R8": (28, 184),
            "fullRace-TZ8": (9, 180),
            "fullRace-WB": (22, 186)
        ]

        let benchmarkSegments = fullPlan.segments.map { seg in
            let offset = benchmarkOffsets[seg.id] ?? (8, 172)
            return RecordedSegment(
                id: "bench-\(seg.id)",
                order: seg.order,
                kind: seg.kind,
                title: seg.title,
                specLabel: seg.specLabel,
                distanceMeters: seg.distanceMeters,
                targetDuration: seg.targetDuration,
                actualDuration: max(8, seg.targetDuration + offset.0),
                averageHeartRate: offset.1,
                maxHeartRate: min(194, offset.1 + 7)
            )
        }

        let benchmarkFull = RaceSession(
            title: "Autumn Benchmark Open",
            date: Calendar.current.date(byAdding: .day, value: -34, to: now) ?? now,
            division: .openMen,
            format: .fullRace,
            source: .garminFITImport,
            targetDuration: fullPlan.goalSeconds,
            segments: benchmarkSegments,
            notes: "Early-block baseline before Roxzone & sled cadence work.",
            isDemoData: true
        )

        let halfPlan = PacingEngine.generatePlan(
            name: "Half Sim",
            goalSeconds: 2220,
            division: .openMen,
            format: .halfSim,
            archetype: .balancedHybrid
        )
        let halfSegments = halfPlan.segments.enumerated().map { idx, seg in
            let delta: TimeInterval = seg.kind.isRun ? Double((idx % 3) * 3 - 2) : (seg.kind.isRoxzone ? 2 : 4)
            return RecordedSegment(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: seg.title,
                specLabel: seg.specLabel,
                distanceMeters: seg.distanceMeters,
                targetDuration: seg.targetDuration,
                actualDuration: max(8, seg.targetDuration + delta),
                averageHeartRate: 164 + (idx % 6) * 2,
                maxHeartRate: 178
            )
        }
        let recentHalf = RaceSession(
            title: "Threshold Half-Sim",
            date: Calendar.current.date(byAdding: .day, value: -3, to: now) ?? now,
            division: .openMen,
            format: .halfSim,
            source: .appleWatch,
            targetDuration: halfPlan.goalSeconds,
            segments: halfSegments,
            isDemoData: true
        )

        let intervalPlan = PacingEngine.generatePlan(
            name: "Compromised 4×1",
            goalSeconds: 1890,
            division: .openMen,
            format: .compromisedIntervals,
            archetype: .balancedHybrid
        )
        let intervalSegments = intervalPlan.segments.enumerated().map { idx, seg in
            let delta: TimeInterval = seg.kind.isRun ? Double(idx % 4) : -2
            return RecordedSegment(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: seg.title,
                specLabel: seg.specLabel,
                distanceMeters: seg.distanceMeters,
                targetDuration: seg.targetDuration,
                actualDuration: max(8, seg.targetDuration + delta),
                averageHeartRate: 168 + (idx % 5) * 2,
                maxHeartRate: 182
            )
        }
        let recentIntervals = RaceSession(
            title: "Sled & Lunge Brick 4×1",
            date: Calendar.current.date(byAdding: .day, value: -5, to: now) ?? now,
            division: .openMen,
            format: .compromisedIntervals,
            source: .garminFITImport,
            targetDuration: intervalPlan.goalSeconds,
            segments: intervalSegments,
            isDemoData: true
        )

        return [recentHalf, recentIntervals, recentFull, benchmarkFull]
    }
}
