#if canImport(ActivityKit) && os(iOS)
import ActivityKit
import Foundation
import SplitlineCore

@MainActor
final class LiveActivityManager {
    private var currentActivityID: String?
    private var lastLifecycleTask: Task<Void, Never>?

    func start(plan: RacePlan, segmentIndex: Int, startDate: Date) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard let segment = plan.segments[safeIndex: segmentIndex] else { return }

        let attributes = SplitlineLiveAttributes(
            raceTitle: plan.name,
            divisionCode: plan.division.shortCode,
            totalStages: plan.segments.count
        )
        let state = makeContentState(
            segment: segment,
            stageIndex: segmentIndex,
            startDate: startDate,
            cumulativeDelta: 0,
            isPaused: false,
            pausedElapsedSec: 0
        )

        do {
            // End any orphaned activities before starting a fresh one
            let existingIDs = Activity<SplitlineLiveAttributes>.activities.map(\.id)
            if !existingIDs.isEmpty {
                let prev = lastLifecycleTask
                lastLifecycleTask = Task.detached {
                    await prev?.value
                    for staleID in existingIDs {
                        await Self.performEnd(id: staleID)
                    }
                }
            }
            let activity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: nil),
                pushType: nil
            )
            currentActivityID = activity.id
        } catch {
            // Live Activities unavailable or denied
        }
    }

    func update(
        plan: RacePlan,
        segmentIndex: Int,
        stageStartDate: Date,
        cumulativeDelta: TimeInterval,
        isPaused: Bool,
        pausedElapsed: TimeInterval
    ) {
        guard let id = currentActivityID,
              let segment = plan.segments[safeIndex: segmentIndex] else { return }

        let state = makeContentState(
            segment: segment,
            stageIndex: segmentIndex,
            startDate: stageStartDate,
            cumulativeDelta: Int(cumulativeDelta.rounded()),
            isPaused: isPaused,
            pausedElapsedSec: Int(pausedElapsed.rounded())
        )
        let prev = lastLifecycleTask
        lastLifecycleTask = Task.detached {
            await prev?.value
            await Self.performUpdate(id: id, state: state)
        }
    }

    func end() {
        let id = currentActivityID
        currentActivityID = nil
        let prev = lastLifecycleTask
        lastLifecycleTask = Task.detached {
            await prev?.value
            if let id {
                await Self.performEnd(id: id)
            }
        }
    }

    private nonisolated static func performUpdate(id: String, state: SplitlineLiveAttributes.ContentState) async {
        guard let activity = Activity<SplitlineLiveAttributes>.activities.first(where: { $0.id == id }) else {
            return
        }
        await activity.update(ActivityContent(state: state, staleDate: nil))
    }

    private nonisolated static func performEnd(id: String) async {
        guard let activity = Activity<SplitlineLiveAttributes>.activities.first(where: { $0.id == id }) else {
            return
        }
        await activity.end(nil, dismissalPolicy: .immediate)
    }

    private func makeContentState(
        segment: RaceSegmentPlan,
        stageIndex: Int,
        startDate: Date,
        cumulativeDelta: Int,
        isPaused: Bool,
        pausedElapsedSec: Int
    ) -> SplitlineLiveAttributes.ContentState {
        let cat: String = switch segment.kind {
        case .run: "run"
        case .roxzone, .recovery: "roxzone"
        case .station: "station"
        }
        return SplitlineLiveAttributes.ContentState(
            stageIndex: stageIndex,
            stageCode: segment.kind.code,
            stageTitle: segment.title,
            stageSpec: segment.specLabel,
            stageCategory: cat,
            stageStartDate: startDate,
            targetDurationSec: Int(segment.targetDuration.rounded()),
            cumulativeDeltaSec: cumulativeDelta,
            isPaused: isPaused,
            pausedElapsedSec: pausedElapsedSec
        )
    }
}

private extension Array {
    subscript(safeIndex index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
#endif
