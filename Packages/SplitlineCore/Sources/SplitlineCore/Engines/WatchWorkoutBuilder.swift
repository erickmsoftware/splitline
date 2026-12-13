import Foundation

// MARK: - Daily Watch Workouts & Ghost PR Pacer Plans

public enum WatchWorkoutBuilder: Sendable {
    public static func buildGhostPRPlan(from session: RaceSession, useMetricUnits: Bool = true) -> RacePlan {
        let segments: [RaceSegmentPlan] = session.segments.enumerated().map { idx, rec in
            let target = max(5, rec.actualDuration.rounded())
            let spec: String = if !rec.specLabel.isEmpty {
                rec.specLabel
            } else if let st = rec.kind.stationValue {
                session.division.stationSpec(for: st, useMetric: useMetricUnits)
            } else if rec.kind.isRoxzone {
                "PR Split"
            } else {
                useMetricUnits ? "1,000 m" : "0.62 mi"
            }
            return RaceSegmentPlan(
                id: "ghost-\(idx + 1)-\(rec.kind.code)",
                order: idx + 1,
                kind: rec.kind,
                title: rec.title,
                specLabel: spec,
                distanceMeters: rec.distanceMeters > 0 ? rec.distanceMeters : (rec.kind.isRun ? 1000 : 0),
                targetDuration: target
            )
        }

        let safeSegments = segments.isEmpty
            ? PacingEngine.generatePlan(
                goalSeconds: max(1200, session.totalDuration),
                division: session.division,
                format: session.format,
                archetype: .balancedHybrid,
                useMetricUnits: useMetricUnits
            ).segments
            : segments

        let total = safeSegments.reduce(0.0) { $0 + $1.targetDuration }
        return RacePlan(
            name: "Ghost PR · \(session.format.shortLabel)",
            division: session.division,
            format: session.format,
            archetype: .balancedHybrid,
            goalSeconds: total,
            segments: safeSegments
        )
    }

    public static func buildStructuredWorkoutPlan(from item: CoachSessionItem, profile: AthleteProfile) -> RacePlan {
        if let fmt = item.launchFormat {
            let goal: TimeInterval = switch fmt {
            case .fullRace: profile.goalFinishSeconds
            case .doubles: max(3000, profile.goalFinishSeconds * 0.91)
            case .halfSim: max(1500, profile.goalFinishSeconds * 0.50)
            case .compromisedIntervals: max(1200, profile.goalFinishSeconds * 0.43)
            }
            return PacingEngine.generatePlan(
                name: item.title,
                goalSeconds: goal.rounded(),
                division: profile.division,
                format: fmt,
                archetype: profile.archetype,
                useMetricUnits: profile.useMetricUnits
            )
        }

        if let station = item.drillStation {
            return buildStationBrickWorkout(
                title: item.title,
                station: station,
                rounds: 4,
                profile: profile
            )
        }

        let rounds = 4
        let runTarget = max(180, (profile.threshold10kPaceSecPerKm + 10).rounded())
        let recoveryTarget: TimeInterval = 45
        let stationCycle: [HybridStation] = [.skiErg, .row, .burpeeBroadJump, .wallBalls]
        var segments: [RaceSegmentPlan] = []
        var order = 1

        for idx in 0..<rounds {
            let runSpec = profile.useMetricUnits ? "1,000 m" : "0.62 mi"
            segments.append(
                RaceSegmentPlan(
                    id: "wk-\(item.id)-r-\(idx + 1)",
                    order: order,
                    kind: .run(idx + 1),
                    title: "Run \(idx + 1)",
                    specLabel: runSpec,
                    distanceMeters: 1000,
                    targetDuration: runTarget
                )
            )
            order += 1

            segments.append(
                RaceSegmentPlan(
                    id: "wk-\(item.id)-tz-\(idx + 1)",
                    order: order,
                    kind: .roxzone(idx + 1),
                    title: "Transition",
                    specLabel: "45s Reset",
                    distanceMeters: 0,
                    targetDuration: recoveryTarget
                )
            )
            order += 1

            let st = stationCycle[idx % stationCycle.count]
            segments.append(
                RaceSegmentPlan(
                    id: "wk-\(item.id)-st-\(idx + 1)",
                    order: order,
                    kind: .station(st),
                    title: st.shortName,
                    specLabel: profile.division.stationSpec(for: st, useMetric: profile.useMetricUnits),
                    distanceMeters: 0,
                    targetDuration: 150
                )
            )
            order += 1
        }

        let total = segments.reduce(0.0) { $0 + $1.targetDuration }
        return RacePlan(
            name: item.title,
            division: profile.division,
            format: .compromisedIntervals,
            archetype: profile.archetype,
            goalSeconds: total,
            segments: segments
        )
    }

    public static func buildPrescribedWorkoutPlan(from workout: PrescribedWorkout, profile: AthleteProfile) -> RacePlan {
        var segments: [RaceSegmentPlan] = []
        var order = 1
        let fallbackRun = max(180, (profile.threshold10kPaceSecPerKm + 8).rounded())
        let perBlockSec = max(120, TimeInterval((workout.estimatedMinutes * 60) / max(1, workout.blocks.count * 2)))

        for (idx, block) in workout.blocks.enumerated() {
            let lower = (block.title + " " + block.prescription).lowercased()
            let matchedStation = HybridStation.allCases.first { lower.contains($0.shortName.lowercased()) || lower.contains($0.displayName.lowercased()) }

            if let st = matchedStation {
                segments.append(
                    RaceSegmentPlan(
                        id: "rx-\(idx + 1)-st",
                        order: order,
                        kind: .station(st),
                        title: st.shortName,
                        specLabel: profile.division.stationSpec(for: st, useMetric: profile.useMetricUnits),
                        distanceMeters: 0,
                        targetDuration: min(360, max(120, perBlockSec))
                    )
                )
                order += 1
            }

            let isRunBlock = lower.contains("run") || lower.contains("km") || matchedStation == nil
            if isRunBlock {
                segments.append(
                    RaceSegmentPlan(
                        id: "rx-\(idx + 1)-run",
                        order: order,
                        kind: .run(idx + 1),
                        title: "Run \(idx + 1)",
                        specLabel: profile.useMetricUnits ? "1,000 m" : "0.62 mi",
                        distanceMeters: 1000,
                        targetDuration: fallbackRun
                    )
                )
                order += 1
            }

            if idx < workout.blocks.count - 1 {
                segments.append(
                    RaceSegmentPlan(
                        id: "rx-\(idx + 1)-tz",
                        order: order,
                        kind: .roxzone(idx + 1),
                        title: "Roxzone",
                        specLabel: "Transition",
                        distanceMeters: 0,
                        targetDuration: 20
                    )
                )
                order += 1
            }
        }

        if segments.isEmpty {
            return PacingEngine.generatePlan(
                name: workout.title,
                goalSeconds: workout.launchFormat.defaultGoalSeconds,
                division: profile.division,
                format: workout.launchFormat,
                archetype: profile.archetype,
                useMetricUnits: profile.useMetricUnits
            )
        }

        let total = segments.reduce(0.0) { $0 + $1.targetDuration }
        return RacePlan(
            name: workout.title,
            division: profile.division,
            format: workout.launchFormat,
            archetype: profile.archetype,
            goalSeconds: total,
            segments: segments
        )
    }

    private static func buildStationBrickWorkout(
        title: String,
        station: HybridStation,
        rounds: Int,
        profile: AthleteProfile
    ) -> RacePlan {
        let stationTarget = (165.0 * station.baselineShareWeight * profile.division.stationDifficultyFactor).rounded()
        let runTarget = (profile.threshold10kPaceSecPerKm + (station.compromisedRunPenaltyWeight * 9.0)).rounded()
        let spec = profile.division.stationSpec(for: station, useMetric: profile.useMetricUnits)
        let runSpec = profile.useMetricUnits ? "1,000 m" : "0.62 mi"

        var segments: [RaceSegmentPlan] = []
        var order = 1
        for i in 0..<rounds {
            segments.append(
                RaceSegmentPlan(
                    id: "br-\(station.rawValue)-st-\(i + 1)",
                    order: order,
                    kind: .station(station),
                    title: "\(station.shortName) #\(i + 1)",
                    specLabel: spec,
                    distanceMeters: 0,
                    targetDuration: stationTarget
                )
            )
            order += 1

            segments.append(
                RaceSegmentPlan(
                    id: "br-\(station.rawValue)-tz-\(i + 1)",
                    order: order,
                    kind: .roxzone(i + 1),
                    title: "Roxzone",
                    specLabel: "Transition",
                    distanceMeters: 0,
                    targetDuration: 20
                )
            )
            order += 1

            segments.append(
                RaceSegmentPlan(
                    id: "br-\(station.rawValue)-r-\(i + 1)",
                    order: order,
                    kind: .run(i + 1),
                    title: "Run \(i + 1)",
                    specLabel: runSpec,
                    distanceMeters: 1000,
                    targetDuration: runTarget
                )
            )
            order += 1
        }

        let total = segments.reduce(0.0) { $0 + $1.targetDuration }
        return RacePlan(
            name: title,
            division: profile.division,
            format: .compromisedIntervals,
            archetype: profile.archetype,
            goalSeconds: total,
            segments: segments
        )
    }
}
