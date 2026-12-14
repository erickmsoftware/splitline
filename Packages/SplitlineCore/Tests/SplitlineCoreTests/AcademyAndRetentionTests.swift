import Foundation
import Testing
@testable import SplitlineCore

@Suite("Beginner Academy, 8-Week Coaching & Retention Engine Tests")
struct AcademyAndRetentionTests {

    @Test("Station tutorials cover all 8 stations in order with division-calibrated specs")
    func stationTutorialsCalibratedPerDivision() {
        let proMenTutorials = BeginnerAcademyEngine.stationTutorials(for: .proMen, useMetric: true)
        let openWomenTutorials = BeginnerAcademyEngine.stationTutorials(for: .openWomen, useMetric: true)

        #expect(proMenTutorials.count == 8)
        #expect(openWomenTutorials.count == 8)
        #expect(proMenTutorials.map(\.orderNumber) == [1, 2, 3, 4, 5, 6, 7, 8])

        let proSled = proMenTutorials.first { $0.station == .sledPush }
        let womenWallBalls = openWomenTutorials.first { $0.station == .wallBalls }

        #expect(proSled?.officialSpec.contains("202 kg") == true)
        #expect(womenWallBalls?.officialSpec.contains("75 reps") == true)
        #expect(womenWallBalls?.officialSpec.contains("4 kg") == true)
        #expect(proMenTutorials.allSatisfy { !$0.executionSteps.isEmpty && !$0.judgeNoRepTraps.isEmpty })
    }

    @Test("First-race estimator scales monotonically with 5K time and recommends archetype")
    func firstRaceEstimatorScalesCleanly() {
        let fast = BeginnerAcademyEngine.estimateFirstRace(
            fiveKSeconds: 1200, // 20:00
            strength: .balancedGym,
            division: .openMen
        )
        let slower = BeginnerAcademyEngine.estimateFirstRace(
            fiveKSeconds: 1680, // 28:00
            strength: .balancedGym,
            division: .openMen
        )

        #expect(fast.estimatedFinishSeconds >= 2700)
        #expect(slower.estimatedFinishSeconds <= 9000)
        #expect(slower.estimatedFinishSeconds > fast.estimatedFinishSeconds)
        #expect(fast.recommendedArchetype == .balancedHybrid)

        let runnerEstimate = BeginnerAcademyEngine.estimateFirstRace(
            fiveKSeconds: 1320,
            strength: .runningFirst,
            division: .openWomen
        )
        #expect(runnerEstimate.recommendedArchetype == .strongRunner)
    }

    @Test("8-week coaching plan produces 8 weeks x 4 unique sessions tailored to division")
    func eightWeekPlanStructure() {
        let profile = AthleteProfile(
            division: .proMen,
            archetype: .strengthHeavy,
            goalFinishSeconds: 4600,
            useMetricUnits: true
        )
        let weeks = CoachingAndRetentionEngine.generateEightWeekPlan(profile: profile)

        #expect(weeks.count == 8)
        #expect(weeks.map(\.weekNumber) == [1, 2, 3, 4, 5, 6, 7, 8])

        let allSessions = weeks.flatMap(\.sessions)
        #expect(allSessions.count == 32)
        #expect(Set(allSessions.map(\.id)).count == 32)

        // Pro men sled spec should appear inside week 2/3 coaching prescriptions
        let sledPrescription = allSessions.map(\.prescription).joined(separator: " ")
        #expect(sledPrescription.contains("202 kg"))
    }

    @Test("Retention snapshot computes streak, weekly progress, milestones, and recommended week")
    func retentionSnapshotCalculation() {
        let now = Date()
        let cal = Calendar.current
        let lastWeek = cal.date(byAdding: .weekOfYear, value: -1, to: now)!
        let twoWeeksAgo = cal.date(byAdding: .weekOfYear, value: -2, to: now)!

        let sampleSeg = RecordedSegment(
            id: "s1",
            order: 0,
            kind: .run(1),
            title: "Run 1",
            specLabel: "1,000 m",
            distanceMeters: 1000,
            targetDuration: 270,
            actualDuration: 268
        )

        let sessions = [
            RaceSession(title: "This Week A", date: now, division: .openMen, format: .halfSim, source: .iPhoneLive, targetDuration: 2200, segments: [sampleSeg]),
            RaceSession(title: "This Week B", date: now, division: .openMen, format: .compromisedIntervals, source: .garminConnectIQ, targetDuration: 1800, segments: [sampleSeg]),
            RaceSession(title: "Last Week", date: lastWeek, division: .openMen, format: .halfSim, source: .appleWatch, targetDuration: 2200, segments: [sampleSeg]),
            RaceSession(title: "Two Weeks Ago", date: twoWeeksAgo, division: .openMen, format: .halfSim, source: .manual, targetDuration: 2200, segments: [sampleSeg])
        ]

        let profile = AthleteProfile(
            targetRaceDate: cal.date(byAdding: .day, value: 25, to: now)!
        )

        let quizIDs = Set(BeginnerAcademyEngine.rulesCheckQuestions().map(\.id))
        let snapshot = CoachingAndRetentionEngine.evaluateRetention(
            sessions: sessions,
            profile: profile,
            completedLessonIDs: ["tutorial-skierg", "tutorial-sledpush", "tutorial-sledpull"],
            completedPlanWorkoutIDs: ["w1-s1", "w1-s2"],
            completedQuizIDs: quizIDs,
            weeklyTarget: 4,
            now: now
        )

        #expect(snapshot.currentWeekSessions == 2)
        #expect(snapshot.weeklyTarget == 4)
        #expect(snapshot.activeWeekStreak == 3)
        #expect(snapshot.rulesPassedCount == 6)
        #expect(snapshot.recommendedWeekNumber == 4)
        #expect(snapshot.milestones.first { $0.id == "ms-telemetry" }?.isUnlocked == true)
        #expect(snapshot.milestones.first { $0.id == "ms-rules" }?.isUnlocked == true)
        #expect(snapshot.milestones.first { $0.id == "ms-cadence" }?.isUnlocked == false)
    }

    @Test("Drift & Debrief engines stay finite on ultra-short 1-5s live test splits")
    func shortLiveSplitSafety() {
        let shortSegs = [
            RecordedSegment(id: "sr1", order: 1, kind: .run(1), title: "Run 1", specLabel: "1,000 m", distanceMeters: 1000, targetDuration: 260, actualDuration: 5),
            RecordedSegment(id: "ssk", order: 2, kind: .station(.skiErg), title: "SkiErg", specLabel: "1,000 m", distanceMeters: 0, targetDuration: 240, actualDuration: 3),
            RecordedSegment(id: "sr2", order: 3, kind: .run(2), title: "Run 2", specLabel: "1,000 m", distanceMeters: 1000, targetDuration: 265, actualDuration: 4)
        ]
        let session = RaceSession(
            title: "Quick Test",
            date: Date(),
            division: .openMen,
            format: .fullRace,
            source: .iPhoneLive,
            targetDuration: 765,
            segments: shortSegs
        )
        let drift = PacingEngine.analyzeDrift(session: session)
        let insights = DebriefEngine.analyze(session: session)

        #expect(drift.run1PaceSecPerKm.isFinite)
        #expect(drift.averageCompromisedPaceSecPerKm.isFinite)
        #expect(drift.averageDriftSecPerKm.isFinite)
        #expect(insights.count == 3)
    }

    @Test("Glossary terms, live coaching cues, and legacy AthleteProfile decoding work cleanly")
    func glossaryLiveCuesAndProfileCompat() throws {
        let terms = BeginnerAcademyEngine.glossaryTerms()
        #expect(terms.count == 12)
        #expect(terms.allSatisfy { !$0.plainEnglish.isEmpty && !$0.whyItMatters.isEmpty })

        // Verify live coach cues across run 1, subsequent run, roxzone, and all 8 stations
        #expect(!BeginnerAcademyEngine.liveCoachCue(for: .run(1)).isEmpty)
        #expect(!BeginnerAcademyEngine.liveCoachCue(for: .run(5)).isEmpty)
        #expect(!BeginnerAcademyEngine.liveCoachCue(for: .roxzone(2)).isEmpty)
        for station in HybridStation.allCases {
            #expect(!BeginnerAcademyEngine.liveCoachCue(for: .station(station)).isEmpty)
        }

        // Legacy AthleteProfile JSON without experienceLevel decodes cleanly
        let legacyJSON = """
        {
          "athleteName": "Legacy",
          "targetRaceName": "Open Test",
          "targetRaceDate": 0,
          "division": "openMen",
          "archetype": "balancedHybrid",
          "goalFinishSeconds": 4500,
          "threshold10kPaceSecPerKm": 260,
          "maxHeartRate": 185,
          "restingHeartRate": 50,
          "baselineHRV": 60,
          "useMetricUnits": true
        }
        """
        let decoded = try JSONDecoder().decode(AthleteProfile.self, from: Data(legacyJSON.utf8))
        #expect(decoded.experienceLevel == .returning)
        #expect(WatchEcosystemPreference.iPhoneOnly.shortLabel == "IPHONE ONLY")
    }

    @Test("LiveWatchCoachEngine produces adaptive directives, division specs, and post-race takeaways")
    func liveWatchCoachDirectivesSpecsAndTakeaways() {
        let roxSeg = RaceSegmentPlan(id: "tz1", order: 2, kind: .roxzone(1), title: "Roxzone 1", specLabel: "Transition", distanceMeters: 60, targetDuration: 20)
        let roxBurn = LiveWatchCoachEngine.liveDirective(segment: roxSeg, segmentElapsed: 28, cumulativeDelta: 5, heartRate: 158, driftSecPerKm: nil)
        #expect(roxBurn.badge == "ROXZONE BURN")
        #expect(roxBurn.tone == .alert)

        let runSeg = RaceSegmentPlan(id: "r3", order: 5, kind: .run(3), title: "Run 3", specLabel: "1000m", distanceMeters: 1000, targetDuration: 245)
        let redline = LiveWatchCoachEngine.liveDirective(segment: runSeg, segmentElapsed: 90, cumulativeDelta: 0, heartRate: 178, driftSecPerKm: 4)
        #expect(redline.badge == "REDLINE Z5")
        #expect(redline.tone == .alert)

        let driftDir = LiveWatchCoachEngine.liveDirective(segment: runSeg, segmentElapsed: 100, cumulativeDelta: 0, heartRate: 162, driftSecPerKm: 16)
        #expect(driftDir.badge == "DRIFT +16s")
        #expect(driftDir.tone == .caution)

        let impDriftDir = LiveWatchCoachEngine.liveDirective(segment: runSeg, segmentElapsed: 100, cumulativeDelta: 0, heartRate: 162, driftSecPerKm: 16, useMetric: false)
        #expect(impDriftDir.badge == "DRIFT +26s")
        let impRedline = LiveWatchCoachEngine.liveDirective(segment: runSeg, segmentElapsed: 90, cumulativeDelta: 0, heartRate: 178, driftSecPerKm: 4, useMetric: false)
        #expect(impRedline.headline.contains("/mi"))

        let aheadDir = LiveWatchCoachEngine.liveDirective(segment: runSeg, segmentElapsed: 100, cumulativeDelta: -25, heartRate: 155, driftSecPerKm: 3)
        #expect(aheadDir.badge == "AHEAD · PROTECT")
        #expect(aheadDir.tone == .optimal)

        let behindDir = LiveWatchCoachEngine.liveDirective(segment: runSeg, segmentElapsed: 100, cumulativeDelta: 26, heartRate: 162, driftSecPerKm: 5)
        #expect(behindDir.badge == "BEHIND PLAN")
        #expect(behindDir.tone == .caution)

        #expect(LiveWatchCoachEngine.divisionSpec(for: .sledPush, division: .proMen).contains("202"))
        #expect(LiveWatchCoachEngine.divisionSpec(for: .wallBalls, division: .openWomen).contains("75 reps"))

        let roxHeavySegs = [
            RecordedSegment(id: "r1", order: 1, kind: .run(1), title: "Run 1", specLabel: "1km", distanceMeters: 1000, targetDuration: 240, actualDuration: 240, averageHeartRate: 158),
            RecordedSegment(id: "tz1", order: 2, kind: .roxzone(1), title: "Roxzone", specLabel: "TZ", distanceMeters: 60, targetDuration: 20, actualDuration: 45, averageHeartRate: 160)
        ]
        #expect(LiveWatchCoachEngine.postRaceTakeaway(completedSegments: roxHeavySegs, totalDelta: 25) == "Jog Roxzone transitions to save 2–4 min.")

        let fastSegs = [
            RecordedSegment(id: "r1", order: 1, kind: .run(1), title: "Run 1", specLabel: "1km", distanceMeters: 1000, targetDuration: 250, actualDuration: 230, averageHeartRate: 156),
            RecordedSegment(id: "r2", order: 2, kind: .run(2), title: "Run 2", specLabel: "1km", distanceMeters: 1000, targetDuration: 255, actualDuration: 235, averageHeartRate: 160)
        ]
        #expect(LiveWatchCoachEngine.postRaceTakeaway(completedSegments: fastSegs, totalDelta: -40) == "Ahead of plan — ready to lower goal by 2 min.")
    }
}
