import SwiftUI
import SplitlineCore

struct VoiceQuickLogSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var transcriber = VoiceWorkoutTranscriber()
    @State private var isEnhancingAI = false
    @State private var customTitle: String = ""
    @State private var customRPE: Int? = nil

    private var currentPreview: ParsedQuickLog {
        var parsed = QuickLogNLPParser.parse(transcriber.transcript, profile: appState.profile)
        if !customTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            parsed.title = customTitle
        }
        if let customRPE {
            parsed.rpe = customRPE
        }
        return parsed
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    micControlCard
                    transcriptInputCard
                    examplesStrip
                    if !transcriber.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        parsedPreviewCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Voice & Quick Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        transcriber.stopRecording()
                        dismiss()
                    }
                    .foregroundStyle(SplitlineTheme.slate)
                }
            }
            .onDisappear {
                transcriber.stopRecording()
            }
        }
    }

    private var micControlCard: some View {
        ChronoPanel(elevated: true) {
            VStack(spacing: 12) {
                HStack {
                    MicroLabel(appState.onDeviceAI.engineBadge, color: SplitlineTheme.cyan)
                    Spacer()
                    Text(transcriber.isRecording ? "REC LIVE" : "READY")
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(transcriber.isRecording ? SplitlineTheme.ember : SplitlineTheme.volt)
                }

                Button {
                    Task {
                        await transcriber.toggleRecording()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(transcriber.isRecording ? SplitlineTheme.ember.opacity(0.22) : SplitlineTheme.volt.opacity(0.16))
                            .frame(width: 78, height: 78)
                        Circle()
                            .strokeBorder(transcriber.isRecording ? SplitlineTheme.ember : SplitlineTheme.volt, lineWidth: 2)
                            .frame(width: 78, height: 78)
                        Image(systemName: transcriber.isRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(transcriber.isRecording ? SplitlineTheme.ember : SplitlineTheme.volt)
                    }
                }
                .buttonStyle(ChronoPressStyle())

                Text(transcriber.statusLabel)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var transcriptInputCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 8) {
                MicroLabel("WORKOUT DESCRIPTION")
                TextEditor(text: $transcriber.transcript)
                    .frame(minHeight: 84)
                    .scrollContentBackground(.hidden)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.chalk)
                    .onChange(of: transcriber.transcript) { _, _ in
                        customTitle = ""
                        customRPE = nil
                    }
            }
        }
    }

    private var examplesStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            MicroLabel("TAP EXAMPLE TO TEST")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    exampleChip("4x1k at 4:25 with 50m sled push and 100m lunges 34 min RPE 8")
                    exampleChip("Half sim SkiErg Sled Push Burpees Row 42 min RPE 9")
                    exampleChip("3 rounds Wall Balls + Farmers Carry at 4:35 pace 26 min RPE 7")
                }
            }
        }
    }

    private func exampleChip(_ sample: String) -> some View {
        Button {
            transcriber.transcript = sample
            customTitle = ""
            customRPE = nil
        } label: {
            Text(sample)
                .font(.caption2.weight(.medium))
                .foregroundStyle(SplitlineTheme.chalk)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(SplitlineTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75))
        }
        .buttonStyle(.plain)
    }

    private var parsedPreviewCard: some View {
        let preview = currentPreview
        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MicroLabel("WORKOUT PREVIEW", color: SplitlineTheme.volt)
                    Spacer()
                    if appState.onDeviceAI.isFoundationModelsAvailable {
                        Button {
                            isEnhancingAI = true
                            Task {
                                let refined = await appState.onDeviceAI.enhanceQuickLog(
                                    transcript: transcriber.transcript,
                                    profile: appState.profile
                                )
                                self.customTitle = refined.title
                                self.customRPE = refined.rpe
                                self.isEnhancingAI = false
                            }
                        } label: {
                            Text(isEnhancingAI ? "Polishing…" : "Polish Title & Effort")
                                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }
                    }
                }

                Text(preview.title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)

                Text(preview.confidenceSummary)
                    .font(SplitlineTheme.chronoDigits(11.5, weight: .semibold))
                    .foregroundStyle(SplitlineTheme.cyan)

                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("DURATION")
                        Text(SplitlineFormatters.formatClock(preview.totalDurationSeconds, alwaysIncludeHours: preview.totalDurationSeconds >= 3600))
                            .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("RUN PACE")
                        Text(SplitlineFormatters.formatPace(preview.runPaceSecPerKm, useMetric: appState.profile.useMetricUnits))
                            .font(SplitlineTheme.chronoDigits(16, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                }

                HardwareVoltButton(title: "Save Session & Update Load", systemImage: "checkmark.circle.fill") {
                    let session = preview.toRaceSession(profile: appState.profile)
                    appState.saveQuickLoggedSession(session, queuePostDismiss: true)
                    dismiss()
                }
            }
        }
    }
}
