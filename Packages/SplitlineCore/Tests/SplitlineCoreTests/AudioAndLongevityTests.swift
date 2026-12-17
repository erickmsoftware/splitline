import Foundation
import Testing
@testable import SplitlineCore

@Suite("v2.2 Audio Coach, Compromised 300m Strategy & Longevity Engine Tests")
struct AudioAndLongevityTests {
    @Test("PacingEngine.compromisedRunStrategy preserves total run duration and models heavy-station shock")
    func compromised300mStrategyAcrossRace() {
        let plan = PacingEngine.generatePlan(
            goalSeconds: 4500,
            division: .openMen,
            format: .fullRace,
            archetype: .balancedHybrid,
            useMetricUnits: true
        )

        let runs = plan.segments.filter { $0.kind.isRun }
        #expect(runs.count == 8)

        let run1Strategy = PacingEngine.compromisedRunStrategy(for: runs[0], in: plan, useMetricUnits: true)
        #expect(run1Strategy != nil)
        #expect(run1Strategy?.precedingStation == nil)
        #expect((run1Strategy?.shockPhaseTargetSeconds ?? 0) + (run1Strategy?.cruisePhaseTargetSeconds ?? 0) == runs[0].targetDuration)

        // Run 3 follows Sled Push (heavy quads); Run 2 follows SkiErg (arms/lats)
        let postSkiStrategy = PacingEngine.compromisedRunStrategy(for: runs[1], in: plan, useMetricUnits: true)
        let postSledPushStrategy = PacingEngine.compromisedRunStrategy(for: runs[2], in: plan, useMetricUnits: true)
        let postLungesStrategy = PacingEngine.compromisedRunStrategy(for: runs[7], in: plan, useMetricUnits: true)

        #expect(postSkiStrategy?.precedingStation == .skiErg)
        #expect(postSledPushStrategy?.precedingStation == .sledPush)
        #expect(postLungesStrategy?.precedingStation == .sandbagLunges)

        for seg in runs {
            let st = PacingEngine.compromisedRunStrategy(for: seg, in: plan, useMetricUnits: true)!
            #expect(st.shockPhaseMeters + st.cruisePhaseMeters == seg.distanceMeters)
            #expect(abs((st.shockPhaseTargetSeconds + st.cruisePhaseTargetSeconds) - seg.targetDuration) < 0.01)
            #expect(st.shockPaceSecPerKm >= st.cruisePaceSecPerKm)
        }

        // Sandbag Lunges (highest weight) creates larger shock penalty than SkiErg
        #expect((postLungesStrategy?.shockPenaltySecPerKm ?? 0) > (postSkiStrategy?.shockPenaltySecPerKm ?? 0))

        // Stations & Roxzone return nil
        let sledSeg = plan.segments.first { $0.kind == .station(.sledPush) }!
        #expect(PacingEngine.compromisedRunStrategy(for: sledSeg, in: plan) == nil)
    }

    @Test("AudioCoachScriptBuilder covers all 5 languages & styles and StationCadenceProfile stays bounded")
    func audioCoachScriptsAndCadence() {
        let langCodes = ["en-US", "es-MX", "de-DE", "fr-FR", "pt-BR"]
        let plan = PacingEngine.generatePlan(goalSeconds: 4380, division: .openMen, format: .fullRace, archetype: .balancedHybrid)
        let run3 = plan.segments.first { $0.kind == .run(3) }!
        let strategy = PacingEngine.compromisedRunStrategy(for: run3, in: plan)
        let stationSeg = plan.segments.first { $0.kind == .station(.wallBalls) }!

        for lang in langCodes {
            for style in CoachVoiceStyle.allCases {
                let preview = AudioCoachScriptBuilder.previewPhrase(style: style, languageCode: lang)
                #expect(!preview.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                let start = AudioCoachScriptBuilder.stageStartPhrase(
                    segment: run3,
                    strategy: strategy,
                    cumulativeDelta: -8,
                    style: style,
                    languageCode: lang
                )
                #expect(start.contains(run3.title))

                let settle = AudioCoachScriptBuilder.shockSettlePhrase(strategy: strategy!, style: style, languageCode: lang)
                #expect(!settle.isEmpty)

                let mid = AudioCoachScriptBuilder.midStationFormCue(
                    segment: stationSeg,
                    fallbackCue: "Hip below knee every throw.",
                    style: style,
                    languageCode: lang
                )
                if style == .minimalTelemetry {
                    #expect(mid == nil)
                } else {
                    #expect(mid != nil && !(mid?.isEmpty ?? true))
                }

                let finish = AudioCoachScriptBuilder.finishPhrase(totalSeconds: 4380, style: style, languageCode: lang)
                #expect(!finish.isEmpty)
            }
        }

        for station in HybridStation.allCases {
            let prof = StationCadenceProfile.recommended(for: .station(station))
            #expect((prof.minBPM...prof.maxBPM).contains(prof.bpm))
            #expect(prof.accentEvery >= 4)
        }
        let runProf = StationCadenceProfile.recommended(for: .run(1))
        #expect((runProf.minBPM...runProf.maxBPM).contains(runProf.bpm))
    }

    @Test("LongevityEngine computes FRIEND-normed Cardio Age, decade-out reserve & Grip/Structural Resilience")
    func longevityEngineCardioAgeAndResilience() {
        let fitMale = AthleteProfile(
            division: .openMen,
            threshold10kPaceSecPerKm: 230,
            maxHeartRate: 190,
            restingHeartRate: 46,
            weightKg: 75,
            ageYears: 38,
            vo2Max: 55.2,
            biologicalSex: .male
        )
        let fitReport = LongevityEngine.evaluateCardioAge(profile: fitMale, latestHealthKitVO2: nil, latestHealthKitRHR: nil)
        #expect(!fitReport.isVO2Estimated)
        #expect(fitReport.vo2SourceLabel == "PROFILE LOG")
        #expect(fitReport.cardioAge < fitReport.chronologicalAge)
        #expect(fitReport.ageDeltaYears < 0)
        #expect(fitReport.percentileForAge >= 80)
        #expect(fitReport.projectedVO2At80 > fitReport.sedentaryVO2At80)
        #expect(fitReport.trajectoryPoints.count >= 6)
        for idx in 1..<fitReport.trajectoryPoints.count {
            #expect(fitReport.trajectoryPoints[idx].trainedVO2 <= fitReport.trajectoryPoints[idx - 1].trainedVO2)
            #expect(fitReport.trajectoryPoints[idx].trainedVO2 >= fitReport.trajectoryPoints[idx].sedentaryVO2)
        }

        // HealthKit VO2 overrides profile value & estimated path works when VO2 is nil
        var estProfile = fitMale
        estProfile.vo2Max = nil
        let estReport = LongevityEngine.evaluateCardioAge(profile: estProfile, latestHealthKitVO2: nil, latestHealthKitRHR: 48)
        #expect(estReport.isVO2Estimated)
        #expect(estReport.vo2Max >= 24 && estReport.vo2Max <= 76)

        let hkOverride = LongevityEngine.evaluateCardioAge(profile: estProfile, latestHealthKitVO2: 51.4, latestHealthKitRHR: 48)
        #expect(!hkOverride.isVO2Estimated)
        #expect(hkOverride.vo2SourceLabel == "APPLE HEALTH")
        #expect(hkOverride.vo2Max == 51.4)

        // Female norms reflect biological sex reference cleanly
        let femaleProfile = AthleteProfile(division: .openWomen, weightKg: 62, ageYears: 40, vo2Max: 44.0, biologicalSex: .female)
        let femaleReport = LongevityEngine.evaluateCardioAge(profile: femaleProfile, latestHealthKitVO2: nil, latestHealthKitRHR: nil)
        #expect(femaleReport.cardioAge < 40)
        #expect(femaleReport.percentileForAge >= 75)

        // Structural Resilience with logged grip benchmarks vs empty baseline
        let load = ConcurrentLoadEngine.evaluate(profile: fitMale, sessions: [])
        let healthspan = HealthspanEngine.evaluate(profile: fitMale, sessions: [], bodyHistory: [], load: load, restPassDates: [])

        let emptyResilience = LongevityEngine.evaluateStructuralResilience(
            profile: fitMale,
            entries: [],
            sessions: [],
            healthspan: healthspan
        )
        #expect(!emptyResilience.hasLoggedBenchmarks)
        #expect(emptyResilience.gripScore == 55)

        let entry = StructuralResilienceEntry(
            deadHangSeconds: 78,
            farmersHoldSeconds: 65,
            farmersHoldLoadKgPerHand: 32,
            gripDynamometerKg: 52,
            squatToBodyweightRatio: 1.6,
            hingeToBodyweightRatio: 2.0
        )
        let strongResilience = LongevityEngine.evaluateStructuralResilience(
            profile: fitMale,
            entries: [entry],
            sessions: [],
            healthspan: healthspan
        )
        #expect(strongResilience.hasLoggedBenchmarks)
        #expect(strongResilience.gripScore >= 85)
        #expect(strongResilience.lowerBodyNSI >= 75)
        #expect(strongResilience.latestFarmersHoldSummary?.contains("65s") == true)
    }

    @Test("AthleteProfile without biologicalSex in legacy JSON decodes cleanly")
    func legacyProfileWithoutSexField() throws {
        let json = """
        {
          "athleteName": "Test",
          "targetRaceName": "Berlin Open",
          "targetRaceDate": 787000000,
          "division": "openWomen",
          "archetype": "balancedHybrid",
          "goalFinishSeconds": 4800,
          "threshold10kPaceSecPerKm": 270,
          "maxHeartRate": 185,
          "restingHeartRate": 52,
          "baselineHRV": 60,
          "useMetricUnits": true
        }
        """
        let decoded = try JSONDecoder().decode(AthleteProfile.self, from: Data(json.utf8))
        #expect(decoded.biologicalSex == .unspecified)
        #expect(BiologicalSexReference.inferred(from: decoded.division) == .female)
    }

    @Test("LiveWatchCoachEngine emits 300m shock reset directive early in compromised runs")
    func watchShockResetDirective() {
        let plan = PacingEngine.generatePlan(goalSeconds: 4500, division: .openMen, format: .fullRace, archetype: .balancedHybrid)
        let run3 = plan.segments.first { $0.kind == .run(3) }!
        let directive = LiveWatchCoachEngine.liveDirective(
            segment: run3,
            segmentElapsed: 18,
            cumulativeDelta: 0,
            heartRate: 158,
            driftSecPerKm: nil,
            useMetric: true,
            redlineHRThreshold: 175,
            precedingStation: .sledPush
        )
        #expect(directive.badge == "300M SHOCK RESET")
        #expect(directive.tone == .info)
    }

    @Test("NeuralVoicePersona catalog maps multilingual Kokoro & Supertonic voice IDs cleanly")
    func neuralVoicePersonaCatalogAndBackendPreferences() {
        #expect(NeuralVoicePersona.allPersonas.count == 6)
        #expect(NeuralVoicePersona.defaultPersona.id == "coach_claire")
        #expect(NeuralVoicePersona.persona(for: nil).id == "coach_claire")
        #expect(NeuralVoicePersona.persona(for: "nonexistent").id == "coach_claire")

        let marcus = NeuralVoicePersona.persona(for: "coach_marcus")
        #expect(marcus.displayName == "Marcus")
        #expect(marcus.kokoroVoiceID(for: "en-US") == "am_michael")
        #expect(marcus.kokoroVoiceID(for: "es-MX") == "em_alex")
        #expect(marcus.kokoroVoiceID(for: "fr-FR") == "ff_siwis")

        let claire = NeuralVoicePersona.persona(for: "coach_claire")
        #expect(claire.kokoroVoiceID(for: "en-US") == "af_heart")
        #expect(claire.kokoroVoiceID(for: "es-MX") == "ef_dora")
        #expect(claire.kokoroVoiceID(for: "fr-FR") == "ff_siwis")

        for persona in NeuralVoicePersona.allPersonas {
            #expect(!persona.supertonicVoiceID.isEmpty)
            for style in CoachVoiceStyle.allCases {
                let speed = persona.speechSpeed(for: style)
                #expect(speed >= 0.85 && speed <= 1.2)
            }
        }

        #expect(NeuralVoiceBackendPreference.allCases.count == 4)
        for pref in NeuralVoiceBackendPreference.allCases {
            #expect(!pref.displayName.isEmpty)
            #expect(!pref.shortBadge.isEmpty)
            #expect(!pref.summary.isEmpty)
        }
    }

    @Test("WatchSyncCodec preserves legacy DOUBLES division and SessionCategory across plan and completed payloads")
    func watchSyncCodecPreservesDoublesAndCategory() throws {
        let basePlan = RacePlan(
            name: "Starter Walk Recovery",
            division: .doublesMixed,
            format: .halfSim,
            archetype: .balancedHybrid,
            goalSeconds: 1800,
            segments: [
                RaceSegmentPlan(id: "r1", order: 1, kind: .run(1), title: "Run 1", specLabel: "1000m", distanceMeters: 1000, targetDuration: 300),
                RaceSegmentPlan(id: "rc1", order: 2, kind: .recovery(1), title: "Walk Reset", specLabel: "90s", distanceMeters: 0, targetDuration: 90),
            ],
            category: .habitSaver
        )
        let encodedPlan = try WatchSyncCodec.encodePlan(basePlan)
        let decodedPlanWire = try WatchSyncCodec.decodePlan(from: encodedPlan)
        #expect(decodedPlanWire.cat == SessionCategory.habitSaver.rawValue)

        let rebuiltPlan = WatchSyncCodec.toRacePlan(from: decodedPlanWire)
        #expect(rebuiltPlan.category == .habitSaver)

        let legacyDoublesCompleted = WatchCompletedSessionPayload(
            title: "Garmin · DOUBLES",
            div: "DOUBLES",
            fmt: RaceFormat.halfSim.rawValue,
            src: "garmin",
            goal: 1800,
            cat: SessionCategory.trainingBrick.rawValue,
            segs: [
                WatchCompletedSegmentWire(c: "SK", a: 240, hr: 158),
                WatchCompletedSegmentWire(c: "RC1", a: 90, hr: 132),
            ]
        )
        let converted = WatchSyncCodec.toRaceSession(legacyDoublesCompleted, referencePlan: nil)
        #expect(converted.division == .doublesMixed)
        #expect(converted.category == .trainingBrick)
        #expect(converted.segments.count == 2)
    }

    @Test("AudioCoachScriptBuilder adapts station cues to swaps without cross-language leaks")
    func variationAudioCuesAndNoLocaleLeaks() {
        let langCodes = ["en-US", "es-MX", "de-DE", "fr-FR", "pt-BR"]
        let plan = PacingEngine.generatePlan(goalSeconds: 4380, division: .openMen, format: .fullRace, archetype: .balancedHybrid, useMetricUnits: false)
        let run3 = plan.segments.first { $0.kind == .run(3) }!
        let strategy = PacingEngine.compromisedRunStrategy(for: run3, in: plan, useMetricUnits: false)!
        let lungeSeg = plan.segments.first { $0.kind == .station(.sandbagLunges) }!
        let swap = EquipmentSwapEngine.swap(
            for: .sandbagLunges,
            equipment: .homeDumbbells,
            division: .openMen,
            useMetric: false,
            activeJoints: [.knees]
        )

        let startEn = AudioCoachScriptBuilder.stageStartPhrase(
            segment: run3,
            strategy: strategy,
            cumulativeDelta: 0,
            style: .calmStrategist,
            languageCode: "en-US",
            useMetric: false
        )
        #expect(!startEn.localizedCaseInsensitiveContains("trescientos"))

        let settleEsImperial = AudioCoachScriptBuilder.shockSettlePhrase(
            strategy: strategy,
            style: .calmStrategist,
            languageCode: "es-MX",
            useMetric: false
        )
        #expect(!settleEsImperial.localizedCaseInsensitiveContains("half a mile"))

        for lang in langCodes {
            let walkthrough = AudioCoachScriptBuilder.variationWalkthroughPhrase(swap: swap, languageCode: lang)
            #expect(!walkthrough.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            let adaptedCue = AudioCoachScriptBuilder.midStationFormCue(
                segment: lungeSeg,
                fallbackCue: "Official lunges",
                adaptedSwap: swap,
                style: .technicalForm,
                languageCode: lang
            )
            #expect(adaptedCue != nil && !(adaptedCue?.isEmpty ?? true))

            let minimalCue = AudioCoachScriptBuilder.midStationFormCue(
                segment: lungeSeg,
                fallbackCue: "Official lunges",
                adaptedSwap: swap,
                style: .minimalTelemetry,
                languageCode: lang
            )
            #expect(minimalCue == nil)
        }
    }
}
