@preconcurrency import AVFoundation
import Foundation
import Observation
@preconcurrency import Speech

@MainActor
@Observable
final class VoiceWorkoutTranscriber {
    var transcript: String = ""
    var isRecording: Bool = false
    var statusLabel: String = "Tap the mic to describe your workout, or type below"

    @ObservationIgnored private var audioEngine: AVAudioEngine?
    @ObservationIgnored private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var recognitionTask: SFSpeechRecognitionTask?
    @ObservationIgnored private var isStarting = false
    @ObservationIgnored private var ownsAudioSession = false
    @ObservationIgnored private let speechRecognizer = SFSpeechRecognizer(locale: Locale.current) ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

    func toggleRecording() async {
        if isRecording {
            stopRecording(finalize: true)
        } else {
            await startRecording()
        }
    }

    func startRecording() async {
        guard !isRecording, !isStarting else { return }
        isStarting = true
        defer { isStarting = false }

        let speechAuth = await requestSpeechAuthorization()
        guard speechAuth == .authorized else {
            statusLabel = "Speech access unavailable—type workout below"
            return
        }

        let micAllowed = await AVAudioApplication.requestRecordPermission()
        guard micAllowed else {
            statusLabel = "Microphone permission needed—type workout below"
            return
        }

        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            statusLabel = "Speech recognizer unavailable—type workout below"
            return
        }

        stopRecording(finalize: false)

        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            ownsAudioSession = true

            let engine = AVAudioEngine()
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition

            let inputNode = engine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            guard recordingFormat.channelCount > 0, recordingFormat.sampleRate > 0 else {
                stopRecording(finalize: false)
                statusLabel = "No active microphone input (Simulator)—type workout below"
                return
            }

            Self.installAudioTap(on: inputNode, format: recordingFormat, request: request)
            engine.prepare()
            try engine.start()

            audioEngine = engine
            recognitionRequest = request
            isRecording = true
            statusLabel = "Listening… say your stations, pace, time & effort (1–10)"

            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                let spokenText = result?.bestTranscription.formattedString
                let isFinal = result?.isFinal ?? false
                let hasError = (error != nil)
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let spokenText, !spokenText.isEmpty {
                        self.transcript = spokenText
                    }
                    if isFinal || hasError {
                        self.stopRecording(finalize: false)
                    }
                }
            }
        } catch {
            stopRecording(finalize: false)
            statusLabel = "Audio input unavailable—type workout below"
        }
    }

    func stopRecording(finalize: Bool = false) {
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        if finalize {
            recognitionTask?.finish()
        } else {
            recognitionTask?.cancel()
        }
        audioEngine = nil
        recognitionRequest = nil
        recognitionTask = nil
        if isRecording {
            isRecording = false
            statusLabel = transcript.isEmpty ? "Tap the mic to describe your workout, or type below" : "Transcript ready"
        }
        if ownsAudioSession {
            ownsAudioSession = false
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    nonisolated private static func installAudioTap(
        on node: AVAudioInputNode,
        format: AVAudioFormat,
        request: SFSpeechAudioBufferRecognitionRequest
    ) {
        node.removeTap(onBus: 0)
        node.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
    }
}
