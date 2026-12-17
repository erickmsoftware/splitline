import AVFoundation
import Foundation
import HealthKit
import Observation
import SplitlineCore
import WatchConnectivity
import WatchKit

@MainActor
@Observable
final class WatchSessionController: NSObject, WCSessionDelegate {
    nonisolated private static let cachedPlanKey = "splitline_cached_watch_plan_v1"
    nonisolated private static let coachAlertsKey = "splitline_watch_coach_alerts_v1"
    nonisolated private static let voiceCoachKey = "splitline_watch_voice_coach_v1"
    nonisolated private static let useMetricKey = "splitline_watch_use_metric_v1"
    nonisolated private static let roxAlertKey = "splitline_watch_rox_alert_v1"

    var selectedFormat: RaceFormat = .fullRace
    var syncedPlan: RacePlan
    var syncedMode: String = "race"
    var syncedLabel: String?
    var isRunning: Bool = false
    var isPaused: Bool = false
    var currentIndex: Int = 0
    var accumulatedBeforeSegment: TimeInterval = 0
    var currentSegmentStart: Date = Date()
    var pausedAccumulatedInSegment: TimeInterval = 0
    var completedSegments: [RecordedSegment] = []

    var liveHeartRate: Int = 0
    var liveSegmentHRSamples: [Int] = []
    var run1BaselinePace: Double?
    var lastSyncMessage: String = "Standalone Ready"
    var finishedSummaryClock: String?
    var finishedSummaryDelta: TimeInterval?
    var finishedRoxzoneClock: String?
    var finishedCoachTakeaway: String?

    var coachAlertsEnabled: Bool = true
    var voiceCoachEnabled: Bool = false
    var useMetricUnits: Bool = true
    var roxAlertSeconds: TimeInterval = 25
    var redlineThresholdBPM: Int = 175
    var activeCoachAlert: WatchCoachAlert?
    var activeCoachAlertExpiry: Date?

    private var isFinishing: Bool = false
    private var pendingSyncedPlan: (plan: RacePlan, format: RaceFormat, mode: String, label: String?, syncMessage: String)?
    private var firedHalfwayAlert: Bool = false
    private var firedRedlineAlert: Bool = false
    private var firedRoxAlert: Bool = false
    private var firedOverTargetAlert: Bool = false
    private var lastCoachEvalSecond: Int = -1
    private let speechSynthesizer = AVSpeechSynthesizer()

    private let healthStore = HKHealthStore()
    private var workoutSession: HKWorkoutSession?
    private var workoutBuilder: HKLiveWorkoutBuilder?

    override init() {
        var initialMetric = true
        if UserDefaults.standard.object(forKey: Self.useMetricKey) != nil {
            initialMetric = UserDefaults.standard.bool(forKey: Self.useMetricKey)
        }
        self.useMetricUnits = initialMetric

        var initialRox = 25.0
        if UserDefaults.standard.object(forKey: Self.roxAlertKey) != nil {
            let stored = UserDefaults.standard.double(forKey: Self.roxAlertKey)
            if stored >= 10 && stored <= 90 { initialRox = stored }
        }
        self.roxAlertSeconds = initialRox

        if let data = UserDefaults.standard.data(forKey: Self.cachedPlanKey),
           let decoded = try? WatchSyncCodec.decodePlan(from: data) {
            let format = RaceFormat(rawValue: decoded.fmt) ?? .fullRace
            let resolvedMetric = decoded.metric ?? initialMetric
            self.useMetricUnits = resolvedMetric
            if let rox = decoded.rox, rox >= 10, rox <= 90 {
                self.roxAlertSeconds = TimeInterval(rox)
            }
            if let coach = decoded.coach {
                self.coachAlertsEnabled = coach
            }
            if let z5 = decoded.z5, (145...215).contains(z5) {
                self.redlineThresholdBPM = z5
            }
            self.selectedFormat = format
            let resolvedMode = decoded.mode ?? "race"
            self.syncedMode = resolvedMode
            self.syncedLabel = decoded.label
            let rebuilt = WatchSyncCodec.toRacePlan(from: decoded, fallbackMetric: resolvedMetric)
            self.syncedPlan = rebuilt
            if resolvedMode == "ghost" {
                self.lastSyncMessage = "Ghost PR Ready · \(resolvedMetric ? "KM" : "MI")"
            } else if resolvedMode == "workout" {
                self.lastSyncMessage = "Workout Ready · \(resolvedMetric ? "KM" : "MI")"
            } else {
                self.lastSyncMessage = "Synced · \(rebuilt.division.shortCode) · \(resolvedMetric ? "KM" : "MI")"
            }
        } else {
            self.syncedPlan = PacingEngine.generatePlan(
                name: "Default Plan",
                goalSeconds: 4380,
                division: .openMen,
                format: .fullRace,
                archetype: .balancedHybrid,
                useMetricUnits: initialMetric
            )
        }

        if UserDefaults.standard.object(forKey: Self.coachAlertsKey) != nil {
            self.coachAlertsEnabled = UserDefaults.standard.bool(forKey: Self.coachAlertsKey)
        }
        if UserDefaults.standard.object(forKey: Self.voiceCoachKey) != nil {
            self.voiceCoachEnabled = UserDefaults.standard.bool(forKey: Self.voiceCoachKey)
        }

        super.init()

        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    func switchFormat(_ format: RaceFormat) {
        selectedFormat = format
        syncedMode = "race"
        syncedLabel = nil
        let goal: TimeInterval = switch format {
        case .fullRace: 4380
        case .doubles: 4080
        case .halfSim: 2220
        case .compromisedIntervals: 1920
        }
        syncedPlan = PacingEngine.generatePlan(
            name: format.displayName,
            goalSeconds: goal,
            division: syncedPlan.division,
            format: format,
            archetype: syncedPlan.archetype,
            useMetricUnits: useMetricUnits
        )
    }

    func adjustGoalMinutes(_ deltaMinutes: Int) {
        let range: ClosedRange<TimeInterval> = switch selectedFormat {
        case .fullRace, .doubles: 2700...9000
        case .halfSim, .compromisedIntervals: 1200...4500
        }
        let nextGoal = min(range.upperBound, max(range.lowerBound, syncedPlan.goalSeconds + TimeInterval(deltaMinutes * 60)))
        syncedPlan = PacingEngine.generatePlan(
            name: syncedPlan.name,
            goalSeconds: nextGoal,
            division: syncedPlan.division,
            format: selectedFormat,
            archetype: syncedPlan.archetype,
            useMetricUnits: useMetricUnits
        )
    }

    func cycleDivision() {
        let supported = RaceDivision.allCases
        let idx = supported.firstIndex(of: syncedPlan.division) ?? 0
        let nextDiv = supported[(idx + 1) % supported.count]
        syncedPlan = PacingEngine.generatePlan(
            name: syncedPlan.name,
            goalSeconds: syncedPlan.goalSeconds,
            division: nextDiv,
            format: selectedFormat,
            archetype: syncedPlan.archetype,
            useMetricUnits: useMetricUnits
        )
        WKInterfaceDevice.current().play(.click)
    }

    func toggleUnits() {
        useMetricUnits.toggle()
        UserDefaults.standard.set(useMetricUnits, forKey: Self.useMetricKey)
        if syncedMode == "race" && (syncedPlan.category == .officialRaceSim || syncedPlan.category == .doublesRace) {
            syncedPlan = PacingEngine.generatePlan(
                name: syncedPlan.name,
                goalSeconds: syncedPlan.goalSeconds,
                division: syncedPlan.division,
                format: selectedFormat,
                archetype: syncedPlan.archetype,
                useMetricUnits: useMetricUnits
            )
        } else {
            let updatedSegments = syncedPlan.segments.map { seg in
                guard seg.kind.isRun, seg.distanceMeters == 1000 else { return seg }
                return RaceSegmentPlan(
                    id: seg.id,
                    order: seg.order,
                    kind: seg.kind,
                    title: useMetricUnits ? "1 km Run" : "0.62 mi Run",
                    specLabel: useMetricUnits ? "1,000 m" : "0.62 mi",
                    distanceMeters: seg.distanceMeters,
                    targetDuration: seg.targetDuration,
                    baselinePaceSecPerKm: seg.baselinePaceSecPerKm,
                    compromisedPenaltySecPerKm: seg.compromisedPenaltySecPerKm,
                    isCustomOverride: seg.isCustomOverride
                )
            }
            syncedPlan = RacePlan(
                id: syncedPlan.id,
                name: syncedPlan.name,
                division: syncedPlan.division,
                format: syncedPlan.format,
                archetype: syncedPlan.archetype,
                goalSeconds: syncedPlan.goalSeconds,
                segments: updatedSegments,
                category: syncedPlan.category
            )
        }
        WKInterfaceDevice.current().play(.click)
    }

    var currentSegment: RaceSegmentPlan {
        syncedPlan.segments[min(currentIndex, max(0, syncedPlan.segments.count - 1))]
    }

    var nextSegment: RaceSegmentPlan? {
        let next = currentIndex + 1
        return next < syncedPlan.segments.count ? syncedPlan.segments[next] : nil
    }

    var relevantStation: HybridStation {
        if let st = currentSegment.kind.stationValue {
            return st
        }
        for idx in (currentIndex + 1)..<syncedPlan.segments.count {
            if let st = syncedPlan.segments[idx].kind.stationValue {
                return st
            }
        }
        return .skiErg
    }

    var currentDriftSecPerKm: Double? {
        guard let baseline = run1BaselinePace else { return nil }
        guard let latestRun = completedSegments.reversed().first(where: { $0.kind.isRun && $0.distanceMeters > 0 }) else {
            return nil
        }
        if latestRun.kind == .run(1) { return 0 }
        let latestPace = latestRun.actualDuration / (Double(latestRun.distanceMeters) / 1000.0)
        return latestPace - baseline
    }

    func toggleCoachAlerts() {
        coachAlertsEnabled.toggle()
        UserDefaults.standard.set(coachAlertsEnabled, forKey: Self.coachAlertsKey)
        if !coachAlertsEnabled {
            activeCoachAlert = nil
            activeCoachAlertExpiry = nil
        }
        WKInterfaceDevice.current().play(.click)
    }

    func toggleVoiceCoach() {
        voiceCoachEnabled.toggle()
        UserDefaults.standard.set(voiceCoachEnabled, forKey: Self.voiceCoachKey)
        if !voiceCoachEnabled {
            speechSynthesizer.stopSpeaking(at: .immediate)
        } else {
            speak("Voice coach enabled")
        }
        WKInterfaceDevice.current().play(.click)
    }

    func currentCoachingDirective(at now: Date, cumulativeDelta: TimeInterval) -> LiveWatchCoachDirective {
        LiveWatchCoachEngine.liveDirective(
            segment: currentSegment,
            segmentElapsed: segmentElapsed(at: now),
            cumulativeDelta: cumulativeDelta,
            heartRate: liveHeartRate,
            driftSecPerKm: currentDriftSecPerKm,
            roxAlertSeconds: roxAlertSeconds,
            useMetric: useMetricUnits,
            redlineHRThreshold: redlineThresholdBPM,
            precedingStation: precedingStationForCurrentSegment
        )
    }

    var precedingStationForCurrentSegment: HybridStation? {
        guard currentSegment.kind.isRun, currentIndex > 0, !syncedPlan.segments.isEmpty else { return nil }
        let startBack = min(currentIndex - 1, syncedPlan.segments.count - 1)
        guard startBack >= 0 else { return nil }
        for back in stride(from: startBack, through: 0, by: -1) {
            if case .station(let st) = syncedPlan.segments[back].kind {
                return st
            }
            if syncedPlan.segments[back].kind.isRun { break }
        }
        return nil
    }

    func evaluateLiveCoaching(at now: Date) {
        if let expiry = activeCoachAlertExpiry, now >= expiry {
            activeCoachAlert = nil
            activeCoachAlertExpiry = nil
        }

        guard isRunning, !isPaused else { return }
        let segElapsed = segmentElapsed(at: now)
        let wholeSec = Int(segElapsed)
        guard wholeSec != lastCoachEvalSecond else { return }
        lastCoachEvalSecond = wholeSec

        let seg = currentSegment
        if seg.kind.isRoxzone, !firedRoxAlert, segElapsed >= roxAlertSeconds {
            firedRoxAlert = true
            let roxSecInt = Int(roxAlertSeconds.rounded())
            if coachAlertsEnabled {
                triggerCoachAlert(
                    WatchCoachAlert(
                        title: "ROXZONE OVER \(roxSecInt)S",
                        detail: "Jog now — spot your lane early",
                        spokenText: "Roxzone over \(roxSecInt) seconds. Jog in smoothly.",
                        tone: .alert
                    ),
                    haptic: .notification
                )
            }
            return
        }

        let earlyRunOrRox: Bool = switch seg.kind {
        case .run(let num): num <= 5
        case .roxzone: true
        case .station, .recovery: false
        }

        if !firedRedlineAlert, earlyRunOrRox, segElapsed >= 15, liveHeartRate >= redlineThresholdBPM {
            firedRedlineAlert = true
            if coachAlertsEnabled {
                triggerCoachAlert(
                    WatchCoachAlert(
                        title: "HR REDLINE Z5",
                        detail: useMetricUnits ? "Exhale long, ease 5s/km now" : "Exhale long, ease 8s/mi now",
                        spokenText: "Heart rate redline. Exhale and ease pace.",
                        tone: .alert
                    ),
                    haptic: .notification
                )
            }
            return
        }

        if !firedOverTargetAlert, seg.targetDuration > 0, !seg.kind.isRoxzone, segElapsed >= seg.targetDuration {
            firedOverTargetAlert = true
            if coachAlertsEnabled {
                triggerCoachAlert(
                    WatchCoachAlert(
                        title: "OVER STAGE TARGET",
                        detail: "Keep moving — zero dead stops",
                        spokenText: "Over stage target. Keep moving cleanly.",
                        tone: .caution
                    ),
                    haptic: .retry
                )
            }
            return
        }

        if !firedHalfwayAlert, !seg.kind.isRoxzone, seg.targetDuration >= 60, segElapsed >= (seg.targetDuration * 0.5) {
            firedHalfwayAlert = true
            if coachAlertsEnabled {
                let completedDelta = completedSegments.reduce(0.0) { $0 + $1.delta }
                let delta = completedDelta + max(0.0, segElapsed - seg.targetDuration)
                let msg = delta > 15 ? "Halfway: lift cadence cleanly" : (delta < -15 ? "Halfway: ahead, hold smooth form" : "Halfway: right on target pace")
                triggerCoachAlert(
                    WatchCoachAlert(
                        title: delta > 15 ? "HALFWAY · LIFT" : (delta < -15 ? "HALFWAY · AHEAD" : "HALFWAY · ON PACE"),
                        detail: msg,
                        spokenText: msg,
                        tone: delta > 15 ? .caution : .optimal
                    ),
                    haptic: .click
                )
            }
        }
    }

    private func triggerCoachAlert(_ alert: WatchCoachAlert, haptic: WKHapticType) {
        activeCoachAlert = alert
        activeCoachAlertExpiry = Date().addingTimeInterval(5.5)
        if coachAlertsEnabled {
            WKInterfaceDevice.current().play(haptic)
        }
        if voiceCoachEnabled {
            speak(alert.spokenText)
        }
    }

    private func resetStageAlertGuards() {
        firedHalfwayAlert = false
        firedRedlineAlert = false
        firedRoxAlert = false
        firedOverTargetAlert = false
        lastCoachEvalSecond = -1
    }

    private func speak(_ text: String) {
        guard voiceCoachEnabled else { return }
        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = bestWatchVoice()
        utterance.rate = 0.50
        utterance.pitchMultiplier = 0.98
        utterance.volume = 0.92
        speechSynthesizer.speak(utterance)
    }

    private func bestWatchVoice() -> AVSpeechSynthesisVoice? {
        let novelty = ["albert", "bubbles", "cellos", "zarvox", "trinoids", "boing", "whisper", "wobble", "bad news", "good news"]
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { v in
            v.language.lowercased().hasPrefix("en") &&
            !novelty.contains(where: { v.name.lowercased().contains($0) })
        }
        if let neural = voices.first(where: { $0.quality == .premium }) ?? voices.first(where: { $0.quality == .enhanced }) ?? voices.first {
            return neural
        }
        return AVSpeechSynthesisVoice(language: "en-US")
    }

    func segmentElapsed(at now: Date) -> TimeInterval {
        if isPaused { return pausedAccumulatedInSegment }
        return pausedAccumulatedInSegment + max(0, now.timeIntervalSince(currentSegmentStart))
    }

    func startSession() {
        currentIndex = 0
        accumulatedBeforeSegment = 0
        pausedAccumulatedInSegment = 0
        currentSegmentStart = Date()
        completedSegments = []
        liveSegmentHRSamples = []
        run1BaselinePace = nil
        finishedSummaryClock = nil
        finishedSummaryDelta = nil
        finishedRoxzoneClock = nil
        finishedCoachTakeaway = nil
        activeCoachAlert = nil
        activeCoachAlertExpiry = nil
        resetStageAlertGuards()
        isFinishing = false
        isPaused = false
        isRunning = true

        WKInterfaceDevice.current().play(.start)
        startHealthKitWorkoutIfAvailable()
        if coachAlertsEnabled {
            let cue = BeginnerAcademyEngine.liveCoachCue(for: currentSegment.kind)
            triggerCoachAlert(
                WatchCoachAlert(
                    title: currentSegment.title.uppercased(),
                    detail: cue,
                    spokenText: "Start \(currentSegment.title). \(cue)",
                    tone: .info
                ),
                haptic: .start
            )
        }
    }

    func togglePause() {
        let now = Date()
        if isPaused {
            currentSegmentStart = now
            isPaused = false
            workoutSession?.resume()
            WKInterfaceDevice.current().play(.click)
        } else {
            pausedAccumulatedInSegment += max(0, now.timeIntervalSince(currentSegmentStart))
            isPaused = true
            workoutSession?.pause()
            WKInterfaceDevice.current().play(.stop)
        }
    }

    func advanceStage() {
        let now = Date()
        let actual = max(1, segmentElapsed(at: now))
        let seg = currentSegment
        let avgHR = liveSegmentHRSamples.isEmpty ? (liveHeartRate > 0 ? liveHeartRate : nil) : (liveSegmentHRSamples.reduce(0, +) / liveSegmentHRSamples.count)

        if seg.kind == .run(1), seg.distanceMeters > 0 {
            run1BaselinePace = actual / (Double(seg.distanceMeters) / 1000.0)
        }

        completedSegments.append(
            RecordedSegment(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: seg.title,
                specLabel: seg.specLabel,
                distanceMeters: seg.distanceMeters,
                targetDuration: seg.targetDuration,
                actualDuration: actual.rounded(),
                averageHeartRate: avgHR
            )
        )

        accumulatedBeforeSegment += actual
        liveSegmentHRSamples.removeAll()

        if currentIndex + 1 < syncedPlan.segments.count {
            currentIndex += 1
            pausedAccumulatedInSegment = 0
            currentSegmentStart = now
            isPaused = false
            resetStageAlertGuards()
            playHaptic(for: currentSegment.kind)
            if coachAlertsEnabled {
                let cue = BeginnerAcademyEngine.liveCoachCue(for: currentSegment.kind)
                triggerCoachAlert(
                    WatchCoachAlert(
                        title: currentSegment.title.uppercased(),
                        detail: cue,
                        spokenText: "\(currentSegment.title). \(cue)",
                        tone: .info
                    ),
                    haptic: .click
                )
            }
        } else {
            finishAndSaveSession()
        }
    }

    func undoLastSplit() {
        guard let last = completedSegments.popLast() else { return }
        let now = Date()
        currentIndex = max(0, currentIndex - 1)
        accumulatedBeforeSegment = max(0, accumulatedBeforeSegment - last.actualDuration)
        pausedAccumulatedInSegment = last.actualDuration + segmentElapsed(at: now)
        currentSegmentStart = now
        isPaused = false
        resetStageAlertGuards()
        activeCoachAlert = nil
        activeCoachAlertExpiry = nil
        WKInterfaceDevice.current().play(.retry)
    }

    func finishAndSaveSession() {
        guard !isFinishing else { return }
        isFinishing = true

        let now = Date()
        if completedSegments.count == currentIndex && currentIndex < syncedPlan.segments.count {
            let rem = segmentElapsed(at: now)
            if rem >= 2 || completedSegments.isEmpty {
                let seg = currentSegment
                completedSegments.append(
                    RecordedSegment(
                        id: seg.id,
                        order: seg.order,
                        kind: seg.kind,
                        title: seg.title,
                        specLabel: seg.specLabel,
                        distanceMeters: seg.distanceMeters,
                        targetDuration: seg.targetDuration,
                        actualDuration: max(1, rem.rounded()),
                        averageHeartRate: liveHeartRate > 0 ? liveHeartRate : nil
                    )
                )
            }
        }

        let total = completedSegments.reduce(0.0) { $0 + $1.actualDuration }
        let targetSum = completedSegments.reduce(0.0) { $0 + $1.targetDuration }
        let roxTotal = completedSegments.filter { $0.kind.isRoxzone }.reduce(0.0) { $0 + $1.actualDuration }
        let totalDelta = total - targetSum
        finishedSummaryClock = SplitlineFormatters.formatClock(total, alwaysIncludeHours: total >= 3600)
        finishedSummaryDelta = totalDelta
        finishedRoxzoneClock = SplitlineFormatters.formatClock(roxTotal)
        finishedCoachTakeaway = LiveWatchCoachEngine.postRaceTakeaway(completedSegments: completedSegments, totalDelta: totalDelta)
        activeCoachAlert = nil
        activeCoachAlertExpiry = nil
        isRunning = false
        WKInterfaceDevice.current().play(.success)
        if voiceCoachEnabled {
            speak("Race complete in \(finishedSummaryClock ?? ""). \(finishedCoachTakeaway ?? "")")
        }
        endHealthKitWorkout()
        sendCompletedToPhone()
        applyPendingSyncedPlanIfNeeded()
    }

    func discardSession() {
        isRunning = false
        isPaused = false
        completedSegments = []
        activeCoachAlert = nil
        activeCoachAlertExpiry = nil
        speechSynthesizer.stopSpeaking(at: .immediate)
        workoutSession?.end()
        workoutSession = nil
        workoutBuilder = nil
        applyPendingSyncedPlanIfNeeded()
    }

    private func applyPendingSyncedPlanIfNeeded() {
        guard let pending = pendingSyncedPlan else { return }
        pendingSyncedPlan = nil
        selectedFormat = pending.format
        syncedMode = pending.mode
        syncedLabel = pending.label
        syncedPlan = pending.plan
        lastSyncMessage = pending.syncMessage
    }

    private func playHaptic(for kind: SegmentKind) {
        switch kind {
        case .roxzone: WKInterfaceDevice.current().play(.notification)
        case .station: WKInterfaceDevice.current().play(.directionUp)
        case .run: WKInterfaceDevice.current().play(.start)
        case .recovery: WKInterfaceDevice.current().play(.directionDown)
        }
    }

    private func sendCompletedToPhone() {
        guard WCSession.isSupported() else { return }
        let wireSegs = completedSegments.map {
            WatchCompletedSegmentWire(c: $0.kind.code, a: Int($0.actualDuration.rounded()), hr: $0.averageHeartRate)
        }
        let payload = WatchCompletedSessionPayload(
            title: "Apple Watch · \(syncedPlan.format.shortLabel(useMetric: useMetricUnits))",
            div: syncedPlan.division.shortCode,
            fmt: syncedPlan.format.rawValue,
            src: "appleWatch",
            goal: Int(syncedPlan.goalSeconds.rounded()),
            cat: syncedPlan.category.rawValue,
            segs: wireSegs
        )
        if let data = try? WatchSyncCodec.encodeCompleted(payload) {
            WCSession.default.transferUserInfo(["splitline_completed_v1": data])
        }
    }

    // MARK: - HealthKit Live Workout (Real Hardware / Safe on Simulator)

    private func startHealthKitWorkoutIfAvailable() {
        #if targetEnvironment(simulator)
        liveHeartRate = 154
        #else
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let shareTypes: Set<HKSampleType> = [HKObjectType.workoutType()]
        var readTypes: Set<HKObjectType> = [HKObjectType.workoutType()]
        if let hrType = HKObjectType.quantityType(forIdentifier: .heartRate) {
            readTypes.insert(hrType)
        }
        Task { @MainActor [weak self] in
            guard let self else { return }
            _ = try? await self.healthStore.requestAuthorization(toShare: shareTypes, read: readTypes)
            guard self.isRunning, self.workoutSession == nil else { return }
            let config = HKWorkoutConfiguration()
            config.activityType = .mixedCardio
            config.locationType = .indoor
            do {
                let session = try HKWorkoutSession(healthStore: self.healthStore, configuration: config)
                let builder = session.associatedWorkoutBuilder()
                builder.dataSource = HKLiveWorkoutDataSource(healthStore: self.healthStore, workoutConfiguration: config)
                session.delegate = self
                builder.delegate = self
                self.workoutSession = session
                self.workoutBuilder = builder
                let start = Date()
                session.startActivity(with: start)
                try? await builder.beginCollection(at: start)
            } catch {
                // Non-fatal fallback
            }
        }
        #endif
    }

    private func endHealthKitWorkout() {
        #if !targetEnvironment(simulator)
        let session = workoutSession
        let builder = workoutBuilder
        workoutSession = nil
        workoutBuilder = nil
        let end = Date()
        session?.end()
        Task {
            try? await builder?.endCollection(at: end)
            _ = try? await builder?.finishWorkout()
        }
        #endif
    }

    // MARK: - WCSessionDelegate

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?) {}

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext["splitline_plan_v1"] as? Data else { return }
        ingestPlanData(data)
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        ingestPlanData(messageData)
    }

    private nonisolated func ingestPlanData(_ data: Data) {
        guard let decoded = try? WatchSyncCodec.decodePlan(from: data) else { return }
        UserDefaults.standard.set(data, forKey: Self.cachedPlanKey)
        let format = RaceFormat(rawValue: decoded.fmt) ?? .fullRace
        let syncedMetric = decoded.metric
        let syncedRox = decoded.rox
        let syncedCoach = decoded.coach
        let syncedZ5 = decoded.z5
        let nextMode = decoded.mode ?? "race"
        let nextLabel = decoded.label

        Task { @MainActor in
            if let syncedMetric {
                self.useMetricUnits = syncedMetric
                UserDefaults.standard.set(syncedMetric, forKey: Self.useMetricKey)
            }
            if let syncedRox, syncedRox >= 10, syncedRox <= 90 {
                self.roxAlertSeconds = TimeInterval(syncedRox)
                UserDefaults.standard.set(self.roxAlertSeconds, forKey: Self.roxAlertKey)
            }
            if let syncedCoach {
                self.coachAlertsEnabled = syncedCoach
                UserDefaults.standard.set(syncedCoach, forKey: Self.coachAlertsKey)
            }
            if let syncedZ5, (145...215).contains(syncedZ5) {
                self.redlineThresholdBPM = syncedZ5
            }
            let effectiveMetric = self.useMetricUnits
            let rebuilt = WatchSyncCodec.toRacePlan(from: decoded, fallbackMetric: effectiveMetric)
            let syncMsg: String = if nextMode == "ghost" {
                "Ghost PR Ready · \(effectiveMetric ? "KM" : "MI")"
            } else if nextMode == "workout" {
                "Workout Ready · \(effectiveMetric ? "KM" : "MI")"
            } else {
                "Synced · \(rebuilt.division.shortCode) · \(effectiveMetric ? "KM" : "MI")"
            }
            if self.isRunning {
                self.pendingSyncedPlan = (rebuilt, format, nextMode, nextLabel, syncMsg)
                self.lastSyncMessage = "Plan queued until workout ends"
            } else {
                self.selectedFormat = format
                self.syncedMode = nextMode
                self.syncedLabel = nextLabel
                self.syncedPlan = rebuilt
                self.lastSyncMessage = syncMsg
            }
            WKInterfaceDevice.current().play(.notification)
        }
    }
}

#if !targetEnvironment(simulator)
extension WatchSessionController: HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState, from fromState: HKWorkoutSessionState, date: Date) {}
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: any Error) {}

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate),
              collectedTypes.contains(hrType),
              let stats = workoutBuilder.statistics(for: hrType),
              let quantity = stats.mostRecentQuantity() else { return }
        let bpm = Int(quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute())).rounded())
        Task { @MainActor in
            self.liveHeartRate = bpm
            self.liveSegmentHRSamples.append(bpm)
        }
    }
}
#endif
