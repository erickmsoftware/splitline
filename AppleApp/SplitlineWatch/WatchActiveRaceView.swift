import SwiftUI
import SplitlineCore

struct WatchActiveRaceView: View {
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Bindable var controller: WatchSessionController
    @State private var selectedPage: Int = 0

    private let volt = Color(red: 0.831, green: 1.0, blue: 0.0)
    private let ember = Color(red: 1.0, green: 0.341, blue: 0.133)
    private let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)
    private let mint = Color(red: 0.180, green: 0.898, blue: 0.616)
    private let amber = Color(red: 0.961, green: 0.718, blue: 0.0)

    private func color(for kind: SegmentKind) -> Color {
        switch kind {
        case .run: cyan
        case .roxzone: amber
        case .station: ember
        }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
            let segElapsed = controller.segmentElapsed(at: timeline.date)
            let totalElapsed = controller.accumulatedBeforeSegment + segElapsed
            let targetUpToNow = controller.syncedPlan.segments
                .prefix(controller.currentIndex + 1)
                .reduce(0.0) { $0 + $1.targetDuration }
            let delta = totalElapsed - targetUpToNow

            TabView(selection: $selectedPage) {
                primarySplitHUD(segElapsed: segElapsed, totalElapsed: totalElapsed, delta: delta)
                    .tag(0)

                paceAndZoneHUD(segElapsed: segElapsed)
                    .tag(1)

                controlsHUD
                    .tag(2)
            }
            .tabViewStyle(.page)
            .background(Color.black.ignoresSafeArea())
        }
    }

    private func primarySplitHUD(segElapsed: TimeInterval, totalElapsed: TimeInterval, delta: TimeInterval) -> some View {
        let seg = controller.currentSegment
        let accent = color(for: seg.kind)

        return VStack(spacing: 4) {
            HStack {
                Text("\(seg.kind.code) · \(controller.currentIndex + 1)/\(controller.syncedPlan.segments.count)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
                Spacer()
                Text(SplitlineFormatters.formatDelta(delta))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(delta <= 0 ? mint : ember)
            }

            Text(seg.title.uppercased())
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(SplitlineFormatters.formatClock(segElapsed))
                .font(.system(size: 38, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(isLuminanceReduced ? .white.opacity(0.85) : (controller.isPaused ? amber : .white))

            HStack {
                Text("TOT \(SplitlineFormatters.formatClock(totalElapsed))")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer()
                if controller.liveHeartRate > 0 {
                    Text("\(controller.liveHeartRate) BPM")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(isLuminanceReduced ? .secondary : ember)
                }
            }

            Spacer(minLength: 2)

            if !isLuminanceReduced {
                Button {
                    controller.advanceStage()
                } label: {
                    Text(controller.currentIndex + 1 < controller.syncedPlan.segments.count ? "NEXT →" : "FINISH ✓")
                        .font(.system(size: 14, weight: .heavy))
                        .tracking(1.0)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(volt)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 6)
    }

    private func paceAndZoneHUD(segElapsed: TimeInterval) -> some View {
        let seg = controller.currentSegment
        let hr = controller.liveHeartRate
        let zone = hrZone(for: hr)

        return VStack(alignment: .leading, spacing: 8) {
            Text("COMPROMISED TELEMETRY")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(volt)

            VStack(alignment: .leading, spacing: 2) {
                Text("STAGE TARGET")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                Text(SplitlineFormatters.formatClock(seg.targetDuration))
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
            }

            if let penalty = seg.compromisedPenaltySecPerKm, penalty > 0 {
                Text("EXPECTED DRIFT: +\(Int(penalty.rounded()))s/km")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ember)
            } else {
                Text(seg.specLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(cyan)
            }

            // 5-Zone HR Bar
            HStack(spacing: 3) {
                ForEach(1...5, id: \.self) { z in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(z <= zone ? zoneColor(z) : Color.white.opacity(0.15))
                        .frame(height: 8)
                }
            }

            Text(hr > 0 ? "ZONE \(zone) · \(hr) BPM" : "HR SENSOR READY")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(zoneColor(zone))

            if let next = controller.nextSegment {
                Text("NEXT: \(next.title) (\(SplitlineFormatters.formatClock(next.targetDuration)))")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 6)
    }

    private var controlsHUD: some View {
        VStack(spacing: 8) {
            Button {
                controller.togglePause()
            } label: {
                Text(controller.isPaused ? "RESUME" : "PAUSE")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(controller.isPaused ? mint : amber)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)

            Button {
                controller.undoLastSplit()
                selectedPage = 0
            } label: {
                Text("UNDO LAST SPLIT")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Color.white.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)
            .disabled(controller.completedSegments.isEmpty)

            Button {
                controller.finishAndSaveSession()
            } label: {
                Text("END & SAVE")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ember)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(ember.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 6)
    }

    private func hrZone(for bpm: Int) -> Int {
        switch bpm {
        case ..<120: 1
        case 120..<140: 2
        case 140..<160: 3
        case 160..<175: 4
        default: 5
        }
    }

    private func zoneColor(_ z: Int) -> Color {
        switch z {
        case 1: .gray
        case 2: cyan
        case 3: mint
        case 4: amber
        default: ember
        }
    }
}
