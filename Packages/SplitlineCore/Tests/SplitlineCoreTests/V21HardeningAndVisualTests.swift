import Foundation
import Testing
@testable import SplitlineCore

@Suite("v2.1 Variation Visuals, Hardening & Backward Compatibility Tests")
struct V21HardeningAndVisualTests {

    @Test("All 22 MovementVisualArchetypes have tags, propStyle, checklists, and complete 3-phase variation guides across every station, gym & joint shield")
    func variationVisualMetadataCompleteAcrossMatrix() {
        #expect(MovementVisualArchetype.allCases.count == 22)
        for pattern in MovementVisualArchetype.allCases {
            #expect(!pattern.shortTag.isEmpty)
        }

        let jointConfigs: [[JointCheckArea]] = [
            [],
            [.knees],
            [.lowerBack],
            [.shoulders],
            [.calvesAchilles],
            [.knees, .shoulders, .lowerBack]
        ]
        var seenPatterns: Set<MovementVisualArchetype> = []
        var seenPropStyles: Set<VariationPropStyle> = []

        for useMetric in [true, false] {
            for gym in GymEquipmentProfile.allCases {
                for joints in jointConfigs {
                    var ids: Set<String> = []
                    for station in HybridStation.allCases {
                        let swap = EquipmentSwapEngine.swap(
                            for: station,
                            equipment: gym,
                            division: .openMen,
                            useMetric: useMetric,
                            activeJoints: joints
                        )
                        seenPatterns.insert(swap.movementPattern)
                        seenPropStyles.insert(swap.propStyle)
                        #expect(ids.insert(swap.id).inserted)
                        #expect(swap.phases.count == 3)
                        for (idx, phase) in swap.phases.enumerated() {
                            #expect(phase.stepIndex == idx)
                            #expect(!phase.code.isEmpty)
                            #expect(!phase.headline.isEmpty)
                            #expect(!phase.cue.isEmpty)
                            #expect(!phase.alignmentTag.isEmpty)
                        }
                        #expect(!swap.focusMuscles.isEmpty)
                        #expect(!swap.tempoLabel.isEmpty)
                        #expect(!swap.breathingCue.isEmpty)
                        #expect(!swap.breathingShortLabel.isEmpty)
                        #expect(!swap.setupChecklist.isEmpty)
                        #expect(!swap.scalingTip.isEmpty)
                        #expect(!swap.commonMistake.isEmpty)
                        #expect(!swap.fixCue.isEmpty)
                        #expect(swap.durationMultiplier > 0)

                        if joints.contains(.knees) && station == .burpeeBroadJump {
                            #expect(swap.movementPattern == .stepBackBurpee || swap.movementPattern == .inclineBurpeeStep)
                        }
                        if gym == .bodyweightPark && joints.contains(.lowerBack) {
                            #expect(!swap.substituteTitle.localizedCaseInsensitiveContains("barbell"))
                            #expect(!swap.substituteTitle.localizedCaseInsensitiveContains("dumbbell"))
                        }
                    }
                }
            }
        }
        #expect(seenPatterns.count >= 20)
        #expect(seenPropStyles.count >= 12)

        for station in HybridStation.allCases {
            let catalog = EquipmentSwapEngine.variationCatalog(for: station, division: .openWomen, useMetric: true)
            #expect(catalog.count >= 4)
            #expect(Set(catalog.map(\.id)).count == catalog.count)
            #expect(Set(catalog.map(\.equipment)).count == GymEquipmentProfile.allCases.count)
            #expect(catalog.contains(where: { !$0.jointFlags.isEmpty }))
        }

        let proWomenMetric = StationVisualGuideEngine.guide(for: .wallBalls, division: .proWomen, useMetric: true)
        #expect(proWomenMetric.standardComparison.ruleBadge.contains("2.70"))
        let proWomenImp = StationVisualGuideEngine.guide(for: .wallBalls, division: .proWomen, useMetric: false)
        #expect(proWomenImp.standardComparison.ruleBadge.contains("9 ft"))
    }

    @Test("Starter On-Ramp buildPlan & buildRunWalkPlan use .recovery segments cleanly without duplicate IDs")
    func starterOnRampRecoveryAndUniqueIds() {
        var profile = DemoDataFactory.defaultProfile()
        profile.experienceLevel = .startingFresh
        let weeks = StarterOnRampEngine.generateTwelveWeekOnRamp(profile: profile)
        #expect(weeks.count == 12)

        for week in weeks {
            for item in week.sessions {
                let plan = StarterOnRampEngine.buildPlan(for: item, profile: profile)
                #expect(plan.category == .starterOnRamp)
                #expect(!plan.segments.isEmpty)
                let segIDs = Set(plan.segments.map(\.id))
                #expect(segIDs.count == plan.segments.count)
                for seg in plan.segments {
                    #expect(seg.targetDuration > 0)
                }
            }
        }

        let rwPreset = StarterOnRampEngine.runWalkPresets().first!
        let rwPlan = StarterOnRampEngine.buildRunWalkPlan(preset: rwPreset, profile: profile)
        #expect(rwPlan.category == .runWalk)
        #expect(!rwPlan.segments.contains(where: { $0.kind.isRoxzone }))
        #expect(rwPlan.segments.contains(where: { $0.kind.isRecovery }))
        let codes = rwPlan.segments.map(\.kind.code)
        #expect(Set(codes).count == codes.count)
    }

    @Test("DoublesStrategyEngine buildLivePlan assigns partner allocations and respects Imperial units")
    func doublesLivePlanAndUnits() {
        var profile = DemoDataFactory.defaultProfile()
        profile.division = .doublesMixed
        profile.useMetricUnits = false
        let gp = DoublesStrategyEngine.buildGamePlan(
            partnerAName: "Alex",
            partnerBName: "Sam",
            styleA: .strengthHeavy,
            styleB: .strongRunner,
            division: .doublesMixed,
            goalSeconds: 4000,
            useMetric: false,
            preset: .custom,
            customShares: [:]
        )
        let sledAlloc = gp.allocations.first(where: { $0.station == .sledPush })!
        #expect(sledAlloc.partnerASharePercent > sledAlloc.partnerBSharePercent)
        #expect(sledAlloc.partnerAWorkLabel.contains("ft"))

        let live = DoublesStrategyEngine.buildLivePlan(from: gp, profile: profile)
        #expect(live.category == .doublesRace)
        #expect(live.segments.contains(where: { $0.specLabel.contains("Alex:") && $0.specLabel.contains("Sam:") }))
    }

    @Test("WatchSyncCodec round-trips z5Bpm/.recovery/category and decodes legacy payloads cleanly")
    func watchSyncCodecAndLegacyCompatibility() throws {
        let segs = [
            RaceSegmentPlan(id: "r1", order: 1, kind: .run(1), title: "Jog", specLabel: "400 m", distanceMeters: 400, targetDuration: 150),
            RaceSegmentPlan(id: "rc1", order: 2, kind: .recovery(1), title: "Walk Reset", specLabel: "1:00", distanceMeters: 100, targetDuration: 60),
            RaceSegmentPlan(id: "s1", order: 3, kind: .station(.skiErg), title: "SkiErg", specLabel: "1,000 m", distanceMeters: 0, targetDuration: 240)
        ]
        let custom = RacePlan(
            name: "Mixed Recovery Brick",
            division: .openMen,
            format: .compromisedIntervals,
            archetype: .balancedHybrid,
            goalSeconds: 450,
            segments: segs,
            category: .starterOnRamp
        )
        let data = try WatchSyncCodec.encodePlan(custom, useMetric: true, roxAlertSeconds: 30, coachEnabled: true, mode: "workout", label: "START", z5Bpm: 179)
        let decoded = try WatchSyncCodec.decodePlan(from: data)
        #expect(decoded.z5 == 179)
        let rebuilt = WatchSyncCodec.toRacePlan(from: decoded)
        #expect(rebuilt.segments.count == 3)
        #expect(rebuilt.segments[1].kind == .recovery(1))

        let legacyCompletedJSON = """
        {"title":"Watch Run","div":"OM","fmt":"fullRace","src":"appleWatch","goal":4400,"segs":[{"c":"R1","a":260,"hr":0},{"c":"RC1","a":90,"hr":128}]}
        """
        let completed = try WatchSyncCodec.decodeCompleted(from: Data(legacyCompletedJSON.utf8))
        let session = WatchSyncCodec.toRaceSession(completed, referencePlan: nil)
        #expect(session.segments.count == 2)
        #expect(session.segments[0].averageHeartRate == nil)
        #expect(session.segments[1].kind == .recovery(1))
        #expect(session.segments[1].averageHeartRate == 128)
    }

    @Test("WidgetSnapshot liveDaysToRace advances cleanly and decodes legacy payloads without targetRaceDate")
    func widgetSnapshotLegacyAndLiveDays() throws {
        let legacyJSON = """
        {"raceName":"Chicago","daysToRace":40,"divisionCode":"OM","goalSeconds":4380,"runLoad7d":52,"strengthLoad7d":48,"readinessScore":84}
        """
        let legacy = try JSONDecoder().decode(WidgetSnapshot.self, from: Data(legacyJSON.utf8))
        #expect(legacy.daysToRace == 40)
        #expect(legacy.liveDaysToRace() == 40)

        let now = Calendar.current.startOfDay(for: Date())
        let tenDaysOut = Calendar.current.date(byAdding: .day, value: 10, to: now)!
        let liveSnap = WidgetSnapshot(
            raceName: "NYC",
            daysToRace: 10,
            targetRaceDate: tenDaysOut,
            divisionCode: "OW",
            goalSeconds: 4500,
            runLoad7d: 40,
            strengthLoad7d: 45,
            readinessScore: 78
        )
        let fourDaysLater = Calendar.current.date(byAdding: .day, value: 4, to: now)!
        #expect(liveSnap.liveDaysToRace(from: fourDaysLater) == 6)
    }

    @Test("Garmin FIT export/import round-trips HR while filtering invalid 254 sentinel")
    func fitRoundTripSanity() throws {
        let fixedDate = Date(timeIntervalSince1970: 1_760_000_000)
        let plan = PacingEngine.generatePlan(goalSeconds: 4200, division: .openMen, format: .fullRace, archetype: .balancedHybrid)
        let recorded = plan.segments.prefix(4).enumerated().map { idx, seg in
            RecordedSegment(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: seg.title,
                specLabel: seg.specLabel,
                distanceMeters: seg.distanceMeters,
                targetDuration: seg.targetDuration,
                actualDuration: seg.targetDuration,
                averageHeartRate: idx == 0 ? 156 : (idx == 1 ? 168 : nil)
            )
        }
        let session = RaceSession(title: "FIT Test", date: fixedDate, division: .openMen, format: .fullRace, source: .iPhoneLive, targetDuration: 1000, segments: recorded)
        let fitData = GarminFITWriter.makeFITData(from: session)
        let parsed = try GarminFITParser.importRaceSession(from: fitData, division: .openMen, plan: nil)
        #expect(parsed.segments.count == 4)
        #expect(parsed.segments[0].averageHeartRate == 156)
        #expect(parsed.segments[1].averageHeartRate == 168)
        #expect(parsed.segments[2].averageHeartRate == nil)
    }

    @Test("PerformanceTrendEngine and StationBenchmarkEngine exclude non-benchmark sessions from official PRs")
    func benchmarkAndTrendExcludesStarterSessions() {
        let profile = DemoDataFactory.defaultProfile()
        let plan = PacingEngine.generatePlan(goalSeconds: 4380, division: .openMen, format: .fullRace, archetype: .balancedHybrid)
        let starterSegs = [
            RecordedSegment(id: "st1", order: 1, kind: .station(.skiErg), title: "Light Ski", specLabel: "500 m", distanceMeters: 0, targetDuration: 120, actualDuration: 95)
        ]
        let fastStarter = RaceSession(
            title: "Starter Quick Win",
            date: Date(),
            division: .openMen,
            format: .compromisedIntervals,
            source: .iPhoneLive,
            targetDuration: 120,
            segments: starterSegs,
            isDemoData: false,
            category: .starterOnRamp
        )
        let realBrickSegs = [
            RecordedSegment(id: "br1", order: 1, kind: .station(.skiErg), title: "SkiErg", specLabel: "1,000 m", distanceMeters: 0, targetDuration: 240, actualDuration: 235)
        ]
        let realBrick = RaceSession(
            title: "Real Brick",
            date: Date().addingTimeInterval(-3600),
            division: .openMen,
            format: .compromisedIntervals,
            source: .iPhoneLive,
            targetDuration: 235,
            segments: realBrickSegs,
            isDemoData: false,
            category: .trainingBrick
        )
        let overview = StationBenchmarkEngine.evaluate(sessions: [fastStarter, realBrick], activePlan: plan, division: .openMen)
        let skiRecord = overview.records.first(where: { $0.station == .skiErg })
        #expect(skiRecord?.bestDuration == 235)

        let trend = PerformanceTrendEngine.evaluate(sessions: [fastStarter, realBrick], profile: profile, activePlan: plan)
        #expect(trend.currentPredictedFullSeconds > 2000)
    }

    @Test("QuickLogNLPParser respects word boundaries and ConcurrentLoadEngine detects strength deficit")
    func quickLogAndConcurrentLoadHardening() {
        let profile = DemoDataFactory.defaultProfile()
        let runOnly = QuickLogNLPParser.parse("5k easy aerobic run 27:30 RPE 6", profile: profile)
        #expect(runOnly.detectedStations.isEmpty)
        #expect(runOnly.totalDurationSeconds == 1650)

        let highRunProfile = AthleteProfile(
            division: .openMen,
            goalFinishSeconds: 4200,
            threshold10kPaceSecPerKm: 240
        )
        let load = ConcurrentLoadEngine.evaluate(
            profile: highRunProfile,
            sessions: [],
            recentHealthRunMinutes7d: 260,
            recentHealthStrengthMinutes7d: 10
        )
        #expect(load.state == .strengthDeficit)
    }

    @Test("WatchWorkoutBuilder, StarterOnRampEngine & CoachingAndRetentionEngine stay accurate across run/recovery/swapped sessions")
    func sessionBuildingAndSwapConsistency() {
        var profile = DemoDataFactory.defaultProfile()
        profile.experienceLevel = .startingFresh
        profile.equipmentProfile = .bodyweightPark

        let eightWeek = CoachingAndRetentionEngine.generateEightWeekPlan(profile: profile)
        let adaptedSessions = eightWeek.flatMap(\.sessions).filter { $0.drillStation != nil }
        #expect(!adaptedSessions.isEmpty)
        for item in adaptedSessions {
            if item.drillStation == .sledPush {
                #expect(!item.prescription.localizedCaseInsensitiveContains("102 kg"))
                #expect(!item.title.localizedCaseInsensitiveContains("Heavy Sled Push"))
            }
            if item.drillStation == .skiErg {
                #expect(!item.title.localizedCaseInsensitiveContains("SkiErg"))
            }
        }

        let twelveWeek = StarterOnRampEngine.generateTwelveWeekOnRamp(profile: profile)
        let w5RunWalk = twelveWeek.first(where: { $0.weekNumber == 5 })?.sessions.first(where: { $0.focusTag == "RUN-WALK" })
        let w6RunWalk = twelveWeek.first(where: { $0.weekNumber == 6 })?.sessions.first(where: { $0.focusTag == "RUN-WALK" })
        #expect(w5RunWalk != nil && w6RunWalk != nil)
        if let w5 = w5RunWalk {
            let plan5 = StarterOnRampEngine.buildPlan(for: w5, profile: profile)
            #expect(plan5.segments.filter { $0.kind.isRecovery }.count == 6)
            #expect(plan5.segments.filter { $0.kind.isRun }.count == 8)
        }
        if let w6 = w6RunWalk {
            let plan6 = StarterOnRampEngine.buildPlan(for: w6, profile: profile)
            #expect(plan6.segments.filter { $0.kind.isRecovery }.count == 6)
            #expect(plan6.segments.filter { $0.kind.isRun }.count == 8)
        }
        let week8PlusSessions = twelveWeek.filter { $0.weekNumber >= 8 }.flatMap(\.sessions)
        #expect(week8PlusSessions.contains(where: { $0.launchFormat != nil }))

        profile.equipmentProfile = .officialHyrox
        let habitLiving = StarterOnRampEngine.habitSaverWorkouts(useMetric: profile.useMetricUnits, activeJoints: profile.activeJointFlags).first(where: { $0.id == "habit-living-room" })!
        let habitLivingPlan = StarterOnRampEngine.buildHabitSaverPlan(habitLiving, profile: profile)
        #expect(!habitLivingPlan.segments.contains(where: { $0.title.localizedCaseInsensitiveContains("Sled") }))

        let pureRunItem = CoachSessionItem(
            id: "w1-run",
            weekNumber: 1,
            dayLabel: "DAY 1",
            title: "Aerobic Base Run",
            focusTag: "AEROBIC",
            estimatedMinutes: 40,
            prescription: "40 min Zone 2 run",
            coachingNote: "Keep HR conversational.",
            launchFormat: nil,
            drillStation: nil
        )
        let pureRunPlan = WatchWorkoutBuilder.buildStructuredWorkoutPlan(from: pureRunItem, profile: profile)
        #expect(!pureRunPlan.segments.contains(where: { $0.kind.isStation }))
        #expect(pureRunPlan.segments.contains(where: { $0.kind.isRun }))

        let namedStationItem = CoachSessionItem(
            id: "w3-combo",
            weekNumber: 3,
            dayLabel: "DAY 3",
            title: "Race Primer Brick",
            focusTag: "STRENGTH",
            estimatedMinutes: 25,
            prescription: "SkiErg, Sled Push, Wall Balls crisp sharp effort",
            coachingNote: "Smooth cadence.",
            launchFormat: nil,
            drillStation: nil
        )
        let namedPlan = WatchWorkoutBuilder.buildStructuredWorkoutPlan(from: namedStationItem, profile: profile)
        let builtStations = Set(namedPlan.segments.compactMap { $0.kind.stationValue })
        #expect(builtStations == Set<HybridStation>([.skiErg, .sledPush, .wallBalls]))

        let runDeficitWorkout = PrescribedWorkout(
            title: "Compromised Run Focus",
            subtitle: "Sled into 1 km",
            estimatedMinutes: 30,
            launchFormat: .compromisedIntervals,
            blocks: [
                WorkoutBlock(code: "S2", title: "Sled Push + 1 km Run", prescription: "50m Sled Push → 1 km run", targetZone: "Z4", kind: .station(.sledPush), durationSeconds: 210),
                WorkoutBlock(code: "WB", title: "Wall Balls", prescription: "60 Wall Balls", targetZone: "Z4", kind: .station(.wallBalls), durationSeconds: 180)
            ]
        )
        let prescribedPlan = WatchWorkoutBuilder.buildPrescribedWorkoutPlan(from: runDeficitWorkout, profile: profile)
        #expect(prescribedPlan.segments.contains(where: { $0.kind.isRun }))

        let jointSafeRun = RaceSegmentPlan(id: "js-r", order: 1, kind: .run(1), title: "Low-Impact Cardio", specLabel: "Walk / Bike · easy", distanceMeters: 1000, targetDuration: 300)
        let jointSafePlan = RacePlan(name: "Joint Safe", division: .openMen, format: .compromisedIntervals, archetype: .balancedHybrid, goalSeconds: 300, segments: [jointSafeRun], category: .adaptedGym)
        let strategy = PacingEngine.compromisedRunStrategy(for: jointSafeRun, in: jointSafePlan, useMetricUnits: true)
        #expect(strategy?.shockHeadline == "Easy Start · Joint-Safe")
    }
}
