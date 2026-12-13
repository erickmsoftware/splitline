#if canImport(ActivityKit) && os(iOS)
import ActivityKit
import Foundation

public struct SplitlineLiveAttributes: ActivityAttributes, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var stageIndex: Int
        public var stageCode: String
        public var stageTitle: String
        public var stageSpec: String
        public var stageCategory: String // "run" | "roxzone" | "station"
        public var stageStartDate: Date
        public var targetDurationSec: Int
        public var cumulativeDeltaSec: Int
        public var isPaused: Bool
        public var pausedElapsedSec: Int

        public init(
            stageIndex: Int,
            stageCode: String,
            stageTitle: String,
            stageSpec: String,
            stageCategory: String,
            stageStartDate: Date,
            targetDurationSec: Int,
            cumulativeDeltaSec: Int,
            isPaused: Bool,
            pausedElapsedSec: Int
        ) {
            self.stageIndex = stageIndex
            self.stageCode = stageCode
            self.stageTitle = stageTitle
            self.stageSpec = stageSpec
            self.stageCategory = stageCategory
            self.stageStartDate = stageStartDate
            self.targetDurationSec = targetDurationSec
            self.cumulativeDeltaSec = cumulativeDeltaSec
            self.isPaused = isPaused
            self.pausedElapsedSec = pausedElapsedSec
        }
    }

    public var raceTitle: String
    public var divisionCode: String
    public var totalStages: Int

    public init(raceTitle: String, divisionCode: String, totalStages: Int) {
        self.raceTitle = raceTitle
        self.divisionCode = divisionCode
        self.totalStages = totalStages
    }
}
#endif
