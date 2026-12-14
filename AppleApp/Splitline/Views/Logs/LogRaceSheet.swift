import SwiftUI
import SplitlineCore

struct LogRaceSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var date: Date = Date()
    @State private var division: RaceDivision = .openMen
    @State private var format: RaceFormat = .fullRace
    @State private var finishHours: Int = 1
    @State private var finishMinutes: Int = 14
    @State private var finishSeconds: Int = 30
    @State private var avgHeartRate: Int = 168
    @State private var includeHR: Bool = true
    @State private var rpe: Int = 8
    @State private var notes: String = ""

    private var totalSeconds: TimeInterval {
        max(600, TimeInterval(finishHours * 3600 + finishMinutes * 60 + finishSeconds))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ChronoPanel(elevated: true) {
                        VStack(alignment: .leading, spacing: 12) {
                            MicroLabel("OFFICIAL RESULT TIME", color: SplitlineTheme.volt)
                            Text(SplitlineFormatters.formatClock(totalSeconds, alwaysIncludeHours: totalSeconds >= 3600))
                                .font(SplitlineTheme.heroDigits(44))
                                .monospacedDigit()
                                .foregroundStyle(SplitlineTheme.chalk)

                            HStack(spacing: 10) {
                                timeUnitStepper(label: "HOURS", value: $finishHours, range: 0...4)
                                timeUnitStepper(label: "MINUTES", value: $finishMinutes, range: 0...59)
                                timeUnitStepper(label: "SECONDS", value: $finishSeconds, range: 0...59)
                            }
                        }
                    }

                    ChronoPanel {
                        VStack(alignment: .leading, spacing: 12) {
                            MicroLabel("EVENT DETAILS")

                            TextField("Race / Simulation Title", text: $title)
                                .textFieldStyle(.plain)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .padding(10)
                                .background(SplitlineTheme.obsidian)
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            DatePicker("Date", selection: $date, displayedComponents: .date)
                                .font(.subheadline)
                                .foregroundStyle(SplitlineTheme.slate)

                            Picker("Format", selection: $format) {
                                ForEach(RaceFormat.allCases) { fmt in
                                    Text(fmt.shortLabel).tag(fmt)
                                }
                            }
                            .pickerStyle(.segmented)

                            HStack {
                                Text("Division")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Picker("Division", selection: $division) {
                                    ForEach(RaceDivision.allCases) { div in
                                        Text(div.displayName).tag(div)
                                    }
                                }
                                .tint(SplitlineTheme.volt)
                            }
                        }
                    }

                    ChronoPanel {
                        VStack(alignment: .leading, spacing: 12) {
                            MicroLabel("BIOMETRICS & EFFORT")

                            Toggle("Include Avg Heart Rate", isOn: $includeHR)
                                .font(.subheadline)
                                .foregroundStyle(SplitlineTheme.slate)
                                .tint(SplitlineTheme.volt)

                            if includeHR {
                                Stepper(value: $avgHeartRate, in: 110...205) {
                                    HStack {
                                        Text("Avg Heart Rate")
                                            .font(.subheadline)
                                            .foregroundStyle(SplitlineTheme.slate)
                                        Spacer()
                                        Text("\(avgHeartRate) bpm")
                                            .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                                            .foregroundStyle(SplitlineTheme.ember)
                                    }
                                }
                            }

                            HairlineDivider()

                            Stepper(value: $rpe, in: 1...10) {
                                HStack {
                                    Text("Session RPE")
                                        .font(.subheadline)
                                        .foregroundStyle(SplitlineTheme.slate)
                                    Spacer()
                                    Text("\(rpe) / 10")
                                        .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.cyan)
                                }
                            }

                            TextField("Race notes (pacing, sled traction, fueling...)", text: $notes, axis: .vertical)
                                .lineLimit(2...4)
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.chalk)
                                .padding(10)
                                .background(SplitlineTheme.obsidian)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }

                    HardwareVoltButton(title: "Save Official Session", systemImage: "checkmark.circle.fill") {
                        saveLoggedSession()
                    }
                }
                .padding(16)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Log Official Race")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
            .onAppear {
                division = appState.profile.division
                format = appState.selectedFormat
                title = appState.profile.targetRaceName
                let sec = Int(appState.activePlan.goalSeconds.rounded())
                finishHours = sec / 3600
                finishMinutes = (sec % 3600) / 60
                finishSeconds = sec % 60
                avgHeartRate = max(130, appState.profile.maxHeartRate - 18)
            }
        }
    }

    private func saveLoggedSession() {
        let modeled = PacingEngine.generatePlan(
            name: title.isEmpty ? "Official Hybrid Race" : title,
            goalSeconds: totalSeconds,
            division: division,
            format: format,
            archetype: appState.profile.archetype,
            useMetricUnits: appState.profile.useMetricUnits
        )
        let scaleFactor: Double = switch format {
        case .fullRace: 1.0
        case .doubles: 0.91
        case .halfSim: 0.50
        case .compromisedIntervals: 0.43
        }
        let targetRef = PacingEngine.generatePlan(
            name: appState.profile.targetRaceName,
            goalSeconds: max(900, (appState.profile.goalFinishSeconds * scaleFactor).rounded()),
            division: division,
            format: format,
            archetype: appState.profile.archetype,
            useMetricUnits: appState.profile.useMetricUnits
        )
        let segments: [RecordedSegment] = modeled.segments.enumerated().map { idx, seg in
            let refTarget = targetRef.segments.indices.contains(idx) ? targetRef.segments[idx].targetDuration : seg.targetDuration
            return RecordedSegment(
                id: seg.id,
                order: seg.order,
                kind: seg.kind,
                title: seg.title,
                specLabel: seg.specLabel,
                distanceMeters: seg.distanceMeters,
                targetDuration: refTarget,
                actualDuration: seg.targetDuration,
                averageHeartRate: includeHR ? avgHeartRate : nil
            )
        }

        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let session = RaceSession(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Official Hybrid Race" : title,
            date: date,
            division: division,
            format: format,
            source: .manual,
            targetDuration: segments.reduce(0) { $0 + $1.targetDuration },
            segments: segments,
            notes: trimmedNotes.isEmpty ? nil : trimmedNotes,
            rpe: rpe
        )
        appState.saveCompletedSession(session, queuePostDismiss: true)
        appState.showToast("Saved \(session.title)")
        dismiss()
    }

    private func timeUnitStepper(label: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        VStack(spacing: 6) {
            Text(label)
                .font(SplitlineTheme.microHeader(9.5))
                .tracking(1.0)
                .foregroundStyle(SplitlineTheme.slate)
            Stepper(value: value, in: range) {
                EmptyView()
            }
            .labelsHidden()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(SplitlineTheme.obsidian)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
