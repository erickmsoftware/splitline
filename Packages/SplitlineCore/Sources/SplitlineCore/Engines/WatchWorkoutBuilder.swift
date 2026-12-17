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
            name: "Ghost PR · \(session.format.shortLabel(useMetric: useMetricUnits))",
            division: session.division,
            format: session.format,
            archetype: .balancedHybrid,
            goalSeconds: total,
            segments: safeSegments,
            category: session.category
        )
    }

    public static func buildStructuredWorkoutPlan(from item: CoachSessionItem, profile: AthleteProfile) -> RacePlan {
        if item.id.hasPrefix("onramp-") {
            return StarterOnRampEngine.buildPlan(for: item, profile: profile)
        }

        if let fmt = item.launchFormat {
            let goal: TimeInterval = switch fmt {
            case .fullRace: profile.goalFinishSeconds
            case .doubles: max(3000, profile.goalFinishSeconds * 0.91)
            case .halfSim: max(1500, profile.goalFinishSeconds * 0.50)
            case .compromisedIntervals: max(1200, profile.goalFinishSeconds * 0.43)
            }
            let generated = PacingEngine.generatePlan(
                name: item.title,
                goalSeconds: goal.rounded(),
                division: profile.division,
                format: fmt,
                archetype: profile.archetype,
                useMetricUnits: profile.useMetricUnits
            )
            return EquipmentSwapEngine.adaptPlan(
                generated,
                equipment: profile.equipmentProfile,
                activeJoints: profile.activeJointFlags,
                useMetric: profile.useMetricUnits
            )
        }

        if let station = item.drillStation {
            return EquipmentSwapEngine.adaptPlan(
                buildStationBrickWorkout(
                    title: item.title,
                    station: station,
                    rounds: 4,
                    profile: profile
                ),
                equipment: profile.equipmentProfile,
                activeJoints: profile.activeJointFlags,
                useMetric: profile.useMetricUnits
            )
        }

        let tag = item.focusTag.uppercased()
        let lowerTitle = item.title.lowercased()
        let lowerRx = item.prescription.lowercased()
        let pureAerobicTags: Set<String> = ["ENGINE", "AEROBIC", "RUN PACE", "SPEED END", "RECOVERY", "ZONE 2", "TAPER", "FUELING", "RACE PREP"]
        if pureAerobicTags.contains(tag) || tag.contains("RUN") || lowerRx.contains("race playbook checklist") {
            let totalSec = max(900, TimeInterval(item.estimatedMinutes * 60))
            let joints = Set(profile.activeJointFlags.filter { $0 != .allGood })
            let lowImpact = joints.contains(.knees) || joints.contains(.calvesAchilles)
            let runSpec = lowImpact
                ? (profile.useMetricUnits ? "Walk / Bike · easy" : "Walk / Bike · easy")
                : (profile.useMetricUnits ? "1,000 m" : "0.62 mi")

            if tag == "RECOVERY" || tag == "FUELING" || tag == "RACE PREP" {
                let warmSec = (totalSec * 0.25).rounded()
                let mainSec = (totalSec * 0.50).rounded()
                let coolSec = max(180, totalSec - warmSec - mainSec)
                let segs = [
                    RaceSegmentPlan(id: "wk-\(item.id)-wu", order: 1, kind: .run(1), title: lowImpact ? "Easy Mobility Spin" : "Easy Warm-Up Flush", specLabel: SplitlineFormatters.formatClock(warmSec), distanceMeters: lowImpact ? 0 : 1200, targetDuration: warmSec),
                    RaceSegmentPlan(id: "wk-\(item.id)-main", order: 2, kind: .recovery(1), title: item.title, specLabel: item.prescription, distanceMeters: 0, targetDuration: mainSec),
                    RaceSegmentPlan(id: "wk-\(item.id)-cd", order: 3, kind: .recovery(2), title: "Mobility & Breath Reset", specLabel: SplitlineFormatters.formatClock(coolSec), distanceMeters: 0, targetDuration: coolSec)
                ]
                return RacePlan(
                    name: item.title,
                    division: profile.division,
                    format: .compromisedIntervals,
                    archetype: profile.archetype,
                    goalSeconds: segs.reduce(0) { $0 + $1.targetDuration },
                    segments: segs,
                    category: .trainingBrick
                )
            }

            // Threshold / Tempo / Taper / Easy Base Run intervals
            let intervalCount = (tag == "ENGINE" || tag == "ZONE 2") ? 1 : 4
            if intervalCount == 1 {
                let mainDur = max(600, totalSec - 360)
                let segs = [
                    RaceSegmentPlan(id: "wk-\(item.id)-wu", order: 1, kind: .run(1), title: "Easy Warm-Up", specLabel: "6:00 Z1–Z2", distanceMeters: 1000, targetDuration: 360),
                    RaceSegmentPlan(id: "wk-\(item.id)-main", order: 2, kind: .run(2), title: item.title, specLabel: item.prescription, distanceMeters: lowImpact ? 0 : 5000, targetDuration: mainDur)
                ]
                return RacePlan(
                    name: item.title,
                    division: profile.division,
                    format: .compromisedIntervals,
                    archetype: profile.archetype,
                    goalSeconds: segs.reduce(0) { $0 + $1.targetDuration },
                    segments: segs,
                    category: .trainingBrick
                )
            } else {
                let segRunTarget = max(165, (profile.threshold10kPaceSecPerKm + (tag == "TAPER" ? 0 : 8)).rounded())
                var segs: [RaceSegmentPlan] = [
                    RaceSegmentPlan(id: "wk-\(item.id)-wu", order: 1, kind: .run(1), title: "Warm-Up Jog", specLabel: "6:00 easy", distanceMeters: 1000, targetDuration: 360)
                ]
                var ord = 2
                for i in 1...intervalCount {
                    segs.append(
                        RaceSegmentPlan(id: "wk-\(item.id)-rep-\(i)", order: ord, kind: .run(i + 1), title: lowImpact ? "Tempo Effort \(i)" : "Run Interval \(i)", specLabel: runSpec, distanceMeters: lowImpact ? 0 : 1000, targetDuration: segRunTarget)
                    )
                    ord += 1
                    segs.append(
                        RaceSegmentPlan(id: "wk-\(item.id)-rec-\(i)", order: ord, kind: .recovery(i), title: "Easy Float Rest \(i)", specLabel: "90s", distanceMeters: 0, targetDuration: 90)
                    )
                    ord += 1
                }
                let plan = RacePlan(
                    name: item.title,
                    division: profile.division,
                    format: .compromisedIntervals,
                    archetype: profile.archetype,
                    goalSeconds: segs.reduce(0) { $0 + $1.targetDuration },
                    segments: segs,
                    category: .trainingBrick
                )
                return EquipmentSwapEngine.adaptPlan(plan, equipment: profile.equipmentProfile, activeJoints: profile.activeJointFlags, useMetric: profile.useMetricUnits)
            }
        }

        // Named multi-station workouts without a single drillStation
        let stationCycle: [HybridStation] = {
            if lowerTitle.contains("erg") { return [.skiErg, .row, .skiErg, .row] }
            if lowerTitle.contains("back-half") { return [.row, .farmersCarry, .sandbagLunges, .wallBalls] }
            if lowerTitle.contains("flush + carry") || lowerTitle.contains("carry") { return [.farmersCarry] }
            if lowerTitle.contains("primer") || lowerTitle.contains("activation") { return [.skiErg, .sledPush, .wallBalls] }
            return [.skiErg, .row, .burpeeBroadJump, .wallBalls]
        }()
        let rounds = stationCycle.count
        let runTarget = max(180, (profile.threshold10kPaceSecPerKm + 10).rounded())
        let recoveryTarget: TimeInterval = 45
        var segments: [RaceSegmentPlan] = []
        var order = 1

        for idx in 0..<rounds {
            let runSpec = profile.useMetricUnits ? "1,000 m" : "0.62 mi"
            if !lowerTitle.contains("erg") {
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
            }

            let st = stationCycle[idx]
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
        let base = RacePlan(
            name: item.title,
            division: profile.division,
            format: .compromisedIntervals,
            archetype: profile.archetype,
            goalSeconds: total,
            segments: segments,
            category: .trainingBrick
        )
        return EquipmentSwapEngine.adaptPlan(
            base,
            equipment: profile.equipmentProfile,
            activeJoints: profile.activeJointFlags,
            useMetric: profile.useMetricUnits
        )
    }

    public static func buildPrescribedWorkoutPlan(from workout: PrescribedWorkout, profile: AthleteProfile) -> RacePlan {
        let hasExplicitStructure = workout.blocks.contains { $0.kind != nil }
        if hasExplicitStructure {
            var segments: [RaceSegmentPlan] = []
            var order = 1
            let runSpec = profile.useMetricUnits ? "1,000 m" : "0.62 mi"
            let fallbackRun = max(180, (profile.threshold10kPaceSecPerKm + 10).rounded())

            for (idx, block) in workout.blocks.enumerated() {
                let blockDur = max(60, block.durationSeconds ?? 180)
                guard let kind = block.kind else { continue }
                let includesFollowedRun = kind.isStation && (
                    block.title.localizedCaseInsensitiveContains("1 km")
                    || block.title.localizedCaseInsensitiveContains("0.62 mi")
                    || block.prescription.contains("→ 1 km")
                    || block.prescription.contains("→ 0.62 mi")
                )

                if workout.launchFormat == .halfSim, let st = kind.stationValue {
                    segments.append(
                        RaceSegmentPlan(
                            id: "rx-\(idx + 1)-run",
                            order: order,
                            kind: .run(idx + 1),
                            title: "Run \(idx + 1)",
                            specLabel: runSpec,
                            distanceMeters: 1000,
                            targetDuration: fallbackRun
                        )
                    )
                    order += 1
                    segments.append(
                        RaceSegmentPlan(
                            id: "rx-\(idx + 1)-tz",
                            order: order,
                            kind: .roxzone(idx + 1),
                            title: "Transition",
                            specLabel: "Roxzone",
                            distanceMeters: 0,
                            targetDuration: 18
                        )
                    )
                    order += 1
                    segments.append(
                        RaceSegmentPlan(
                            id: "rx-\(idx + 1)-st",
                            order: order,
                            kind: .station(st),
                            title: block.title,
                            specLabel: block.prescription,
                            distanceMeters: 0,
                            targetDuration: blockDur
                        )
                    )
                    order += 1
                } else {
                    segments.append(
                        RaceSegmentPlan(
                            id: "rx-\(idx + 1)-\(kind.code)",
                            order: order,
                            kind: kind,
                            title: block.title,
                            specLabel: block.prescription,
                            distanceMeters: kind.isRun ? 1000 : 0,
                            targetDuration: blockDur
                        )
                    )
                    order += 1
                    if includesFollowedRun {
                        segments.append(
                            RaceSegmentPlan(
                                id: "rx-\(idx + 1)-run",
                                order: order,
                                kind: .run(idx + 1),
                                title: "Run \(idx + 1)",
                                specLabel: runSpec,
                                distanceMeters: 1000,
                                targetDuration: fallbackRun
                            )
                        )
                        order += 1
                    }
                }
            }

            if !segments.isEmpty {
                let total = segments.reduce(0.0) { $0 + $1.targetDuration }
                let plan = RacePlan(
                    name: workout.title,
                    division: profile.division,
                    format: workout.launchFormat,
                    archetype: profile.archetype,
                    goalSeconds: total,
                    segments: segments,
                    category: workout.category
                )
                return EquipmentSwapEngine.adaptPlan(
                    plan,
                    equipment: profile.equipmentProfile,
                    activeJoints: profile.activeJointFlags,
                    useMetric: profile.useMetricUnits
                )
            }
        }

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

            let isRunBlock = (lower.contains("run") || lower.contains("km") || lower.contains("mi") || matchedStation == nil)
                && !lower.contains("mobility") && !lower.contains("recovery")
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
        }

        if segments.isEmpty {
            return EquipmentSwapEngine.adaptPlan(
                PacingEngine.generatePlan(
                    name: workout.title,
                    goalSeconds: workout.launchFormat.defaultGoalSeconds,
                    division: profile.division,
                    format: workout.launchFormat,
                    archetype: profile.archetype,
                    useMetricUnits: profile.useMetricUnits
                ),
                equipment: profile.equipmentProfile,
                activeJoints: profile.activeJointFlags,
                useMetric: profile.useMetricUnits
            )
        }

        let total = segments.reduce(0.0) { $0 + $1.targetDuration }
        let plan = RacePlan(
            name: workout.title,
            division: profile.division,
            format: workout.launchFormat,
            archetype: profile.archetype,
            goalSeconds: total,
            segments: segments,
            category: workout.category
        )
        return EquipmentSwapEngine.adaptPlan(
            plan,
            equipment: profile.equipmentProfile,
            activeJoints: profile.activeJointFlags,
            useMetric: profile.useMetricUnits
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
