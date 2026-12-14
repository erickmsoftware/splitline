import SwiftUI
import SplitlineCore

struct PostWorkoutCheckInCard: View {
    @Environment(AppState.self) private var appState
    let session: RaceSession

    @State private var selectedEffort: WorkoutEffortFeedback = .justRight
    @State private var selectedJoints: Set<JointCheckArea> = [.allGood]
    @State private var isEditing = false
    @State private var hasSeeded = false

    private var existingCheckIn: PostWorkoutCheckIn? {
        appState.postWorkoutCheckIns.first { $0.sessionID == session.id }
    }

    var body: some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    MicroLabel("2-TAP RECOVERY & ADAPTATION CHECK", color: SplitlineTheme.mint)
                    Spacer()
                    if let saved = existingCheckIn {
                        StatusBadge(text: "SAVED · \(saved.effort.badge)", tint: SplitlineTheme.mint, filled: true)
                        Button(isEditing ? "Done" : "Edit") {
                            withAnimation(.snappy(duration: 0.2)) {
                                isEditing.toggle()
                            }
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SplitlineTheme.volt)
                    }
                }

                if let saved = existingCheckIn, !isEditing {
                    let jointNames = saved.flaggedJoints.isEmpty
                        ? "All joints felt good"
                        : saved.flaggedJoints.map(\.displayName).joined(separator: ", ")
                    Text("Rated **\(saved.effort.displayName)** · \(jointNames). Next week's volume & joint swaps are tuned automatically.")
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.chalk)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("1. How did this session feel?")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.slate)

                        HStack(spacing: 8) {
                            ForEach(WorkoutEffortFeedback.allCases) { option in
                                let selected = selectedEffort == option
                                Button {
                                    selectedEffort = option
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(option.displayName)
                                            .font(.caption.weight(.bold))
                                        Text(option.badge)
                                            .font(SplitlineTheme.chronoDigits(8.5, weight: .bold))
                                    }
                                    .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(selected ? SplitlineTheme.volt : SplitlineTheme.obsidian)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(selected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: 0.75)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Text("2. Did any area feel tight or sore?")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.slate)
                            .padding(.top, 2)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(JointCheckArea.allCases) { area in
                                    let active = selectedJoints.contains(area)
                                    Button {
                                        toggleJoint(area)
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: area.systemImage)
                                                .font(.caption2.weight(.bold))
                                            Text(area.displayName)
                                                .font(.caption2.weight(.semibold))
                                        }
                                        .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(active ? (area == .allGood ? SplitlineTheme.mint : SplitlineTheme.amber) : SplitlineTheme.obsidian)
                                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(active ? Color.clear : SplitlineTheme.hairline, lineWidth: 0.75)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        HardwareVoltButton(title: "Save & Auto-Scale Next Week", systemImage: "slider.horizontal.3") {
                            let joints = Array(selectedJoints.filter { $0 != .allGood })
                            appState.recordPostWorkoutCheckIn(
                                sessionID: session.id,
                                effort: selectedEffort,
                                joints: joints
                            )
                            isEditing = false
                        }
                    }
                }
            }
        }
        .onAppear {
            guard !hasSeeded else { return }
            hasSeeded = true
            if let saved = existingCheckIn {
                selectedEffort = saved.effort
                selectedJoints = saved.flaggedJoints.isEmpty ? [.allGood] : Set(saved.flaggedJoints)
            } else {
                let active = appState.profile.activeJointFlags.filter { $0 != .allGood }
                selectedJoints = active.isEmpty ? [.allGood] : Set(active)
            }
        }
    }

    private func toggleJoint(_ area: JointCheckArea) {
        if area == .allGood {
            selectedJoints = [.allGood]
            return
        }
        selectedJoints.remove(.allGood)
        if selectedJoints.contains(area) {
            selectedJoints.remove(area)
            if selectedJoints.isEmpty {
                selectedJoints = [.allGood]
            }
        } else {
            selectedJoints.insert(area)
        }
    }
}
