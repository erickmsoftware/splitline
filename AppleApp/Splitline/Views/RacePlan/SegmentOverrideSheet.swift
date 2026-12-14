import SwiftUI
import SplitlineCore

struct SegmentOverrideSheet: View {
    @Environment(\.dismiss) private var dismiss
    let segment: RaceSegmentPlan
    let onSave: (TimeInterval?) -> Void

    @State private var seconds: Double

    init(segment: RaceSegmentPlan, onSave: @escaping (TimeInterval?) -> Void) {
        self.segment = segment
        self.onSave = onSave
        self._seconds = State(initialValue: segment.targetDuration)
    }

    private var range: ClosedRange<Double> {
        if segment.kind.isRoxzone {
            let upper = max(180.0, (segment.targetDuration * 2.0 / 5.0).rounded() * 5.0)
            return 8...upper
        }
        let lower = min(45.0, max(15.0, (segment.targetDuration * 0.45 / 5.0).rounded() * 5.0))
        let upper = max(720.0, (segment.targetDuration * 1.65 / 5.0).rounded() * 5.0)
        return lower...upper
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    ChronoPanel(elevated: true) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                SegmentCodeBadge(kind: segment.kind)
                                Text(segment.specLabel)
                                    .font(.caption)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                            }
                            Text(segment.title)
                                .font(.title2.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)

                            Text(SplitlineFormatters.formatClock(seconds))
                                .font(SplitlineTheme.heroDigits(44))
                                .monospacedDigit()
                                .foregroundStyle(SplitlineTheme.volt)
                                .padding(.top, 4)

                            Slider(value: $seconds, in: range, step: 5)
                                .tint(SplitlineTheme.volt)
                                .sensoryFeedback(.selection, trigger: Int(seconds))

                            HStack(spacing: 12) {
                                Button("-5s") { seconds = max(range.lowerBound, seconds - 5) }
                                    .buttonStyle(.bordered)
                                Button("+5s") { seconds = min(range.upperBound, seconds + 5) }
                                    .buttonStyle(.bordered)
                            }
                            .tint(SplitlineTheme.chalk)
                        }
                    }

                    Text("Remaining unlocked segments automatically rebalance so your overall goal finish time stays locked.")
                        .font(.footnote)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: 10) {
                        HardwareVoltButton(title: "Lock Segment Split") {
                            onSave(seconds)
                            dismiss()
                        }
                        if segment.isCustomOverride {
                            HardwareGhostButton(title: "Clear Override", tint: SplitlineTheme.ember) {
                                onSave(nil)
                                dismiss()
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Calibrate Split")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
