import Foundation

// MARK: - On-Watch Real-Time Coaching, Alerts & Station Specs

public enum WatchCoachTone: String, Codable, Sendable, Equatable {
    case optimal
    case caution
    case alert
    case info
}

public struct LiveWatchCoachDirective: Sendable, Equatable {
    public let badge: String
    public let headline: String
    public let formCue: String
    public let noRepGuard: String
    public let tone: WatchCoachTone

    public init(
        badge: String,
        headline: String,
        formCue: String,
        noRepGuard: String,
        tone: WatchCoachTone
    ) {
        self.badge = badge
        self.headline = headline
        self.formCue = formCue
        self.noRepGuard = noRepGuard
        self.tone = tone
    }
}

public struct WatchCoachAlert: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let title: String
    public let detail: String
    public let spokenText: String
    public let tone: WatchCoachTone

    public init(
        id: UUID = UUID(),
        title: String,
        detail: String,
        spokenText: String,
        tone: WatchCoachTone
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.spokenText = spokenText
        self.tone = tone
    }
}

public enum LiveWatchCoachEngine: Sendable {
    public static func liveDirective(
        segment: RaceSegmentPlan,
        segmentElapsed: TimeInterval,
        cumulativeDelta: TimeInterval,
        heartRate: Int,
        driftSecPerKm: Double?,
        roxAlertSeconds: TimeInterval = 25,
        useMetric: Bool = true,
        redlineHRThreshold: Int = 175,
        precedingStation: HybridStation? = nil
    ) -> LiveWatchCoachDirective {
        let formCue = BeginnerAcademyEngine.liveCoachCue(for: segment.kind)
        let guardCue = noRepGuard(for: segment.kind)

        let badge: String
        let headline: String
        let tone: WatchCoachTone

        let isEarlyRunOrRox: Bool = switch segment.kind {
        case .run(let num): num <= 5
        case .roxzone: true
        case .station, .recovery: false
        }

        if let prevStation = precedingStation,
           segment.kind.isRun,
           segmentElapsed < max(35, segment.targetDuration * 0.32),
           heartRate < redlineHRThreshold,
           !(segment.targetDuration > 0 && segmentElapsed > segment.targetDuration) {
            return LiveWatchCoachDirective(
                badge: useMetric ? "300M SHOCK RESET" : "0.19MI RESET",
                headline: "Short quick steps — flush \(prevStation.shortName) fatigue before cruising",
                formCue: formCue,
                noRepGuard: guardCue,
                tone: .info
            )
        } else if segment.kind.isRoxzone, segmentElapsed >= roxAlertSeconds {
            badge = "ROXZONE BURN"
            headline = "Jog now — spot your lane early"
            tone = .alert
        } else if heartRate >= redlineHRThreshold, isEarlyRunOrRox {
            badge = "REDLINE Z5"
            headline = useMetric
                ? "Drop shoulders, exhale long, ease 5s/km"
                : "Drop shoulders, exhale long, ease 8s/mi"
            tone = .alert
        } else if segment.targetDuration > 0, segmentElapsed > segment.targetDuration {
            badge = "OVER TARGET"
            headline = "Keep moving smoothly — avoid stalling"
            tone = .caution
        } else if segment.kind.isRun, let drift = driftSecPerKm, drift > 12 {
            let scaled = useMetric ? drift : drift * 1.60934
            badge = "DRIFT +\(Int(scaled.rounded()))s"
            headline = useMetric ? "Short quick cadence for 200m, then settle" : "Short quick cadence for 220yd, then settle"
            tone = .caution
        } else if cumulativeDelta > 20 {
            badge = "BEHIND PLAN"
            headline = "Trim transitions and hold crisp turnover"
            tone = .caution
        } else if cumulativeDelta < -20 {
            badge = "AHEAD · PROTECT"
            headline = "Bank energy — keep effort smooth and controlled"
            tone = .optimal
        } else {
            let isHalfway = segment.targetDuration >= 45 && segmentElapsed >= (segment.targetDuration * 0.5)
            badge = isHalfway ? "HALFWAY · ON PACE" : "ON PACE"
            tone = .optimal
            switch segment.kind {
            case .run(let num):
                headline = num <= 1
                    ? "Controlled start — hold target rhythm"
                    : "Relax grip & stride smoothly into rhythm"
            case .roxzone:
                headline = "Clear entrance fast, prep breathing early"
            case .station:
                headline = "Smooth mechanical reps — protect transition"
            case .recovery:
                headline = "Walk tall, deep belly breaths, drop HR cleanly"
            }
        }

        return LiveWatchCoachDirective(
            badge: badge,
            headline: headline,
            formCue: formCue,
            noRepGuard: guardCue,
            tone: tone
        )
    }

    public static func noRepGuard(for kind: SegmentKind) -> String {
        switch kind {
        case .run:
            return "Watch lap count on indoor tracks before turning into Roxzone."
        case .roxzone:
            return "Race clock never stops in Roxzone — keep a light jog."
        case .recovery:
            return "Recover smoothly with tall posture until the next interval."
        case .station(let station):
            switch station {
            case .skiErg:
                return "Wait for monitor to read 0 m before dropping handles."
            case .sledPush:
                return "Front sled plate must clear each 12.5 m line completely."
            case .sledPull:
                return "Keep both feet inside box lines; don't cross white tape."
            case .burpeeBroadJump:
                return "Chest to floor; no walking or stepping forward before jump."
            case .row:
                return "Wait for 0 m on Concept2 screen before unstrapping feet."
            case .farmersCarry:
                return "Carry safely in lane; never toss or drop kettlebells forward."
            case .sandbagLunges:
                return "Rear knee must kiss floor each rep; never drop sandbag."
            case .wallBalls:
                return "Hip crease below knee every throw and hit target line."
            }
        }
    }

    public static func divisionSpec(for station: HybridStation, division: RaceDivision, useMetric: Bool = true) -> String {
        division.stationSpec(for: station, useMetric: useMetric)
    }

    public static func postRaceTakeaway(completedSegments: [RecordedSegment], totalDelta: TimeInterval) -> String {
        let totalTime = completedSegments.reduce(0.0) { $0 + $1.actualDuration }
        let roxTime = completedSegments.filter { $0.kind.isRoxzone }.reduce(0.0) { $0 + $1.actualDuration }

        if totalTime > 0, (roxTime / totalTime) > 0.10 {
            return "Jog Roxzone transitions to save 2–4 min."
        }

        let runs = completedSegments.filter { $0.kind.isRun && $0.distanceMeters > 0 }
        if let run1 = runs.first, let latestRun = runs.last, runs.count >= 2 {
            let run1Pace = run1.actualDuration / (Double(run1.distanceMeters) / 1000.0)
            let latestPace = latestRun.actualDuration / (Double(latestRun.distanceMeters) / 1000.0)
            if (latestPace - run1Pace) > 15 {
                return "Ease Run 1 by 5–10s to curb late run drift."
            }
        }

        if totalDelta <= -15 {
            return "Ahead of plan — ready to lower goal by 2 min."
        }
        if totalDelta > 45 {
            return "Build station stamina with 4×1km brick blocks."
        }
        return "Disciplined even pacing — keep building engine."
    }
}
