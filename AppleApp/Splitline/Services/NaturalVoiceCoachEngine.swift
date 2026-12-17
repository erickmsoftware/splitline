import AVFoundation
import Foundation
import Observation
import SplitlineCore

public enum VoiceQualityTier: String, Codable, Hashable, Sendable, Comparable {
    case standard
    case enhanced
    case neuralHD

    public var badge: String {
        switch self {
        case .neuralHD: "NEURAL HD"
        case .enhanced: "ENHANCED"
        case .standard: "STANDARD"
        }
    }

    private var rank: Int {
        switch self {
        case .neuralHD: 3
        case .enhanced: 2
        case .standard: 1
        }
    }

    public static func < (lhs: VoiceQualityTier, rhs: VoiceQualityTier) -> Bool {
        lhs.rank < rhs.rank
    }
}

public struct CoachVoiceOption: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let language: String
    public let qualityTier: VoiceQualityTier
    public let genderLabel: String
    public let isCuratedNatural: Bool

    public var displayLabel: String {
        "\(name) · \(qualityTier.badge)"
    }
}

@MainActor
@Observable
final class NaturalVoiceCoachEngine: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    private static let excludedVoiceKeywords: [String] = [
        "albert", "bad news", "bahh", "bells", "boing", "bubbles", "cellos",
        "good news", "jester", "organ", "superstar", "trinoids", "whisper",
        "wobble", "zarvox", "fred", "junior", "kathy", "ralph", "eddy",
        "flo", "grandma", "grandpa", "reed", "rocko", "sandy", "shelley",
        "eloquence"
    ]

    private static let curatedNaturalNames: [String] = [
        "zoe", "evan", "ava", "allison", "stephanie", "daniel", "samantha",
        "nicky", "aaron", "nora", "nathan", "paulina", "juan", "dalia",
        "carlos", "angelica", "jimena", "anna", "viktor", "petra", "markus",
        "amélie", "amelie", "thomas", "audrey", "aurelie", "luciana", "felipe",
        "rafael", "camila"
    ]

    var isSpeaking: Bool = false
    var isMetronomeRunning: Bool = false
    var currentMetronomeBPM: Int = 22
    var metronomeBeatCount: Int = 0
    var activeEngineUsed: NeuralSynthesisEngineUsed = .appleSystem

    let neuralService = OnDeviceNeuralVoiceService()

    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private var neuralPlayer: AVAudioPlayer?
    @ObservationIgnored private var neuralSpeechTask: Task<Void, Never>?
    @ObservationIgnored private var isSynthesizingNeural = false
    @ObservationIgnored private var speechGeneration: UInt64 = 0
    @ObservationIgnored private var audioEngine: AVAudioEngine?
    @ObservationIgnored private var playerNode: AVAudioPlayerNode?
    @ObservationIgnored private var audioFormat: AVAudioFormat?
    @ObservationIgnored private var earconBuffer: AVAudioPCMBuffer?
    @ObservationIgnored private var tickBuffer: AVAudioPCMBuffer?
    @ObservationIgnored private var accentTickBuffer: AVAudioPCMBuffer?
    @ObservationIgnored private var isEnginePrepared = false
    @ObservationIgnored private var sessionActive = false
    @ObservationIgnored private var isDuckingMusic = false
    @ObservationIgnored private var metronomeTimer: Timer?
    @ObservationIgnored private var metronomeAccentEvery: Int = 4
    @ObservationIgnored private var interruptionObserver: (any NSObjectProtocol)?
    @ObservationIgnored private var routeChangeObserver: (any NSObjectProtocol)?

    override init() {
        super.init()
        synthesizer.delegate = self
        installAudioSessionObservers()
    }

    // MARK: - Voice Discovery & Ranking

    func availableVoices(for speechLanguageCode: String) -> [CoachVoiceOption] {
        let langPrefix = AudioCoachScriptBuilder.normalizedLangCode(speechLanguageCode)
        let targetLower = speechLanguageCode.lowercased()

        let filtered = AVSpeechSynthesisVoice.speechVoices().filter { voice in
            let vLang = voice.language.lowercased()
            let vName = voice.name.lowercased()
            let vID = voice.identifier.lowercased()
            guard vLang.hasPrefix(langPrefix) else { return false }
            let isExcluded = Self.excludedVoiceKeywords.contains { kw in
                vName.contains(kw) || vID.contains(kw)
            }
            return !isExcluded
        }

        let mapped: [CoachVoiceOption] = filtered.map { voice in
            let tier: VoiceQualityTier
            switch voice.quality {
            case .premium:
                tier = .neuralHD
            case .enhanced:
                tier = .enhanced
            default:
                tier = .standard
            }
            let lowerName = voice.name.lowercased()
            let curated = Self.curatedNaturalNames.contains { lowerName.contains($0) }
            let genderText: String = switch voice.gender {
            case .male: "Warm"
            case .female: "Crisp"
            default: "Balanced"
            }
            return CoachVoiceOption(
                id: voice.identifier,
                name: voice.name,
                language: voice.language,
                qualityTier: tier,
                genderLabel: genderText,
                isCuratedNatural: curated
            )
        }

        return mapped.sorted { lhs, rhs in
            if lhs.qualityTier != rhs.qualityTier {
                return lhs.qualityTier > rhs.qualityTier
            }
            let lhsExactLocale = lhs.language.lowercased() == targetLower
            let rhsExactLocale = rhs.language.lowercased() == targetLower
            if lhsExactLocale != rhsExactLocale {
                return lhsExactLocale
            }
            if lhs.isCuratedNatural != rhs.isCuratedNatural {
                return lhs.isCuratedNatural
            }
            return lhs.name < rhs.name
        }
    }

    func hasEnhancedOrPremiumVoice(for speechLanguageCode: String) -> Bool {
        availableVoices(for: speechLanguageCode).contains { $0.qualityTier >= .enhanced }
    }

    func resolveBestVoice(
        languageCode: String,
        timbre: CoachVoiceTimbre,
        preferredIdentifier: String?
    ) -> AVSpeechSynthesisVoice? {
        let langPrefix = AudioCoachScriptBuilder.normalizedLangCode(languageCode)

        if let preferredIdentifier,
           !preferredIdentifier.isEmpty,
           let direct = AVSpeechSynthesisVoice(identifier: preferredIdentifier),
           direct.language.lowercased().hasPrefix(langPrefix) {
            return direct
        }

        let candidates = availableVoices(for: languageCode)
        switch timbre {
        case .auto:
            if let top = candidates.first, let voice = AVSpeechSynthesisVoice(identifier: top.id) {
                return voice
            }
        case .warmDeep:
            if let match = candidates.first(where: { $0.genderLabel == "Warm" }) ?? candidates.first,
               let voice = AVSpeechSynthesisVoice(identifier: match.id) {
                return voice
            }
        case .crispBright:
            if let match = candidates.first(where: { $0.genderLabel == "Crisp" }) ?? candidates.first,
               let voice = AVSpeechSynthesisVoice(identifier: match.id) {
                return voice
            }
        }

        return AVSpeechSynthesisVoice(language: languageCode)
    }

    // MARK: - Natural Speech & Music Ducking

    func speak(
        _ text: String,
        languageCode: String = "en-US",
        style: CoachVoiceStyle = .calmStrategist,
        timbre: CoachVoiceTimbre = .auto,
        preferredVoiceID: String? = nil,
        persona: NeuralVoicePersona = .defaultPersona,
        backendPreference: NeuralVoiceBackendPreference = .autoRecommended,
        playEarcon: Bool = true
    ) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        speechGeneration &+= 1
        let generation = speechGeneration
        neuralSpeechTask?.cancel()
        neuralSpeechTask = nil
        isSynthesizingNeural = false

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        if neuralPlayer?.isPlaying == true {
            neuralPlayer?.stop()
        }
        neuralPlayer = nil

        configureAudioSession(duckMusic: true)
        prepareAudioEngineIfNeeded()

        if playEarcon {
            playBuffer(earconBuffer)
        }

        if neuralService.isAnyNeuralPackReady(for: languageCode, preference: backendPreference) {
            isSpeaking = true
            isSynthesizingNeural = true
            neuralSpeechTask = Task { @MainActor [weak self] in
                guard let self else { return }
                let clip = await self.neuralService.synthesizeIfReady(
                    text: trimmed,
                    languageCode: languageCode,
                    style: style,
                    persona: persona,
                    backendPreference: backendPreference
                )
                guard !Task.isCancelled, self.speechGeneration == generation else { return }

                if let clip {
                    if playEarcon {
                        try? await Task.sleep(for: .milliseconds(90))
                        guard !Task.isCancelled, self.speechGeneration == generation else { return }
                    }
                    self.isSynthesizingNeural = false
                    self.neuralSpeechTask = nil
                    if self.playNeuralClip(clip) {
                        return
                    }
                }

                self.isSynthesizingNeural = false
                self.neuralSpeechTask = nil
                self.speakAppleSystem(
                    trimmed,
                    languageCode: languageCode,
                    style: style,
                    timbre: timbre,
                    preferredVoiceID: preferredVoiceID,
                    preDelay: 0.02
                )
            }
            return
        }

        speakAppleSystem(
            trimmed,
            languageCode: languageCode,
            style: style,
            timbre: timbre,
            preferredVoiceID: preferredVoiceID,
            preDelay: playEarcon ? 0.14 : 0.02
        )
    }

    func prewarmCues(
        _ texts: [String],
        languageCode: String,
        style: CoachVoiceStyle,
        persona: NeuralVoicePersona,
        backendPreference: NeuralVoiceBackendPreference
    ) {
        neuralService.prewarmCues(
            texts,
            languageCode: languageCode,
            style: style,
            persona: persona,
            backendPreference: backendPreference
        )
    }

    private func playNeuralClip(_ clip: NeuralSynthesizedClip) -> Bool {
        do {
            let player = try AVAudioPlayer(contentsOf: clip.fileURL)
            player.delegate = self
            player.volume = 0.96
            player.prepareToPlay()
            guard player.play() else { return false }
            neuralPlayer = player
            activeEngineUsed = clip.engine
            neuralService.activeEngineLabel = clip.engine
            isSpeaking = true
            return true
        } catch {
            return false
        }
    }

    private func speakAppleSystem(
        _ text: String,
        languageCode: String,
        style: CoachVoiceStyle,
        timbre: CoachVoiceTimbre,
        preferredVoiceID: String?,
        preDelay: TimeInterval
    ) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = resolveBestVoice(
            languageCode: languageCode,
            timbre: timbre,
            preferredIdentifier: preferredVoiceID
        )
        utterance.rate = style.speechRate
        utterance.pitchMultiplier = style.pitchMultiplier
        utterance.preUtteranceDelay = preDelay
        utterance.postUtteranceDelay = 0.08
        utterance.volume = 0.94

        activeEngineUsed = .appleSystem
        neuralService.activeEngineLabel = .appleSystem
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        speechGeneration &+= 1
        neuralSpeechTask?.cancel()
        neuralSpeechTask = nil
        isSynthesizingNeural = false
        neuralPlayer?.stop()
        neuralPlayer = nil
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
        restoreOrDeactivateAudioSession()
    }

    // MARK: - Cadence Metronome

    func startMetronome(bpm: Int, accentEvery: Int) {
        let clampedBPM = max(8, min(160, bpm))
        currentMetronomeBPM = clampedBPM
        metronomeAccentEvery = max(2, accentEvery)
        metronomeBeatCount = 0
        isMetronomeRunning = true

        configureAudioSession(duckMusic: isActivelySpeaking)
        prepareAudioEngineIfNeeded()

        metronomeTimer?.invalidate()
        let interval = 60.0 / Double(clampedBPM)
        fireMetronomeBeat()
        metronomeTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.fireMetronomeBeat()
            }
        }
    }

    func updateMetronome(bpm: Int, accentEvery: Int) {
        let clampedBPM = max(8, min(160, bpm))
        let clampedAccent = max(2, accentEvery)
        guard isMetronomeRunning else {
            currentMetronomeBPM = clampedBPM
            metronomeAccentEvery = clampedAccent
            return
        }
        guard clampedBPM != currentMetronomeBPM || clampedAccent != metronomeAccentEvery else { return }
        startMetronome(bpm: clampedBPM, accentEvery: clampedAccent)
    }

    func stopMetronome() {
        metronomeTimer?.invalidate()
        metronomeTimer = nil
        isMetronomeRunning = false
        metronomeBeatCount = 0
        if !isActivelySpeaking {
            restoreOrDeactivateAudioSession()
        }
    }

    func stopAll() {
        speechGeneration &+= 1
        neuralSpeechTask?.cancel()
        neuralSpeechTask = nil
        isSynthesizingNeural = false
        metronomeTimer?.invalidate()
        metronomeTimer = nil
        isMetronomeRunning = false
        metronomeBeatCount = 0
        neuralPlayer?.stop()
        neuralPlayer = nil
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
        playerNode?.stop()
        if let audioEngine, audioEngine.isRunning {
            audioEngine.pause()
        }
        deactivateAudioSession()
    }

    private var isActivelySpeaking: Bool {
        synthesizer.isSpeaking || (neuralPlayer?.isPlaying == true) || isSynthesizingNeural
    }

    private func installAudioSessionObservers() {
        let center = NotificationCenter.default
        interruptionObserver = center.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            let typeRaw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            Task { @MainActor [weak self] in
                guard let self,
                      let typeRaw,
                      let type = AVAudioSession.InterruptionType(rawValue: typeRaw)
                else { return }
                switch type {
                case .began:
                    self.stopSpeaking()
                    self.stopMetronome()
                    self.audioEngine?.stop()
                    self.isEnginePrepared = false
                    self.sessionActive = false
                    self.isDuckingMusic = false
                case .ended:
                    self.sessionActive = false
                    self.isEnginePrepared = false
                @unknown default:
                    break
                }
            }
        }

        routeChangeObserver = center.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            let reasonRaw = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            Task { @MainActor [weak self] in
                guard let self,
                      let reasonRaw,
                      let reason = AVAudioSession.RouteChangeReason(rawValue: reasonRaw)
                else { return }
                if reason == .oldDeviceUnavailable {
                    self.stopSpeaking()
                    self.stopMetronome()
                    self.audioEngine?.stop()
                    self.isEnginePrepared = false
                    self.sessionActive = false
                } else {
                    self.isEnginePrepared = false
                }
            }
        }
    }

    // MARK: - Private Audio Engine & Session Helpers

    private func fireMetronomeBeat() {
        guard isMetronomeRunning else { return }
        metronomeBeatCount += 1
        let isAccent = (metronomeBeatCount % max(2, metronomeAccentEvery) == 0)
        // Keep ticks soft when the spoken coach is actively talking
        playerNode?.volume = isActivelySpeaking ? 0.25 : 0.72
        playBuffer(isAccent ? accentTickBuffer : tickBuffer)
    }

    private func playBuffer(_ buffer: AVAudioPCMBuffer?) {
        guard let buffer, let playerNode, let audioEngine else { return }
        do {
            if !audioEngine.isRunning {
                try audioEngine.start()
            }
            if !playerNode.isPlaying {
                playerNode.play()
            }
            playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        } catch {
            // Non-fatal on Simulator or restricted audio contexts
        }
    }

    private func configureAudioSession(duckMusic: Bool) {
        if sessionActive && isDuckingMusic == duckMusic { return }
        do {
            let session = AVAudioSession.sharedInstance()
            if duckMusic {
                try session.setCategory(
                    .playback,
                    mode: .voicePrompt,
                    options: [.duckOthers, .mixWithOthers, .interruptSpokenAudioAndMixWithOthers]
                )
            } else {
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            }
            try session.setActive(true)
            sessionActive = true
            isDuckingMusic = duckMusic
        } catch {
            // Non-fatal on Simulator or restricted audio routes
        }
    }

    private func restoreOrDeactivateAudioSession() {
        if isMetronomeRunning {
            configureAudioSession(duckMusic: false)
        } else {
            deactivateAudioSession()
        }
    }

    private func deactivateAudioSession() {
        guard sessionActive else { return }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        sessionActive = false
        isDuckingMusic = false
    }

    private func prepareAudioEngineIfNeeded() {
        guard !isEnginePrepared else { return }
        isEnginePrepared = true

        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1) else { return }

        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)

        self.audioEngine = engine
        self.playerNode = player
        self.audioFormat = format
        self.earconBuffer = makeEarconBuffer(format: format)
        self.tickBuffer = makeTickBuffer(format: format, frequency: 920.0, durationSec: 0.022, amplitude: 0.36)
        self.accentTickBuffer = makeTickBuffer(format: format, frequency: 1380.0, durationSec: 0.032, amplitude: 0.50)

        try? engine.start()
        player.play()
    }

    private func makeEarconBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let duration = 0.115
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        guard let data = buffer.floatChannelData?[0] else { return nil }

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let attack = min(1.0, t / 0.008)
            let decay = exp(-t * 28.0)
            let tone = sin(2.0 * .pi * 587.33 * t) * 0.55 + sin(2.0 * .pi * 880.0 * t) * 0.45
            data[i] = Float(tone * attack * decay * 0.28)
        }
        return buffer
    }

    private func makeTickBuffer(
        format: AVAudioFormat,
        frequency: Double,
        durationSec: Double,
        amplitude: Double
    ) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let frameCount = AVAudioFrameCount(sampleRate * durationSec)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        guard let data = buffer.floatChannelData?[0] else { return nil }

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let attack = min(1.0, t / 0.0015)
            let decay = exp(-t * 140.0)
            let body = sin(2.0 * .pi * frequency * t) + 0.35 * sin(2.0 * .pi * frequency * 1.9 * t)
            data[i] = Float(body * attack * decay * amplitude)
        }
        return buffer
    }

    // MARK: - AVSpeechSynthesizerDelegate

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isSpeaking = self.isActivelySpeaking
            if !self.isActivelySpeaking {
                self.restoreOrDeactivateAudioSession()
            }
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isSpeaking = self.isActivelySpeaking
            if !self.isActivelySpeaking {
                self.restoreOrDeactivateAudioSession()
            }
        }
    }

    // MARK: - AVAudioPlayerDelegate

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if self.neuralPlayer === player {
                self.neuralPlayer = nil
            }
            self.isSpeaking = self.isActivelySpeaking
            if !self.isActivelySpeaking {
                self.restoreOrDeactivateAudioSession()
            }
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if self.neuralPlayer === player {
                self.neuralPlayer = nil
            }
            self.isSpeaking = self.isActivelySpeaking
            if !self.isActivelySpeaking {
                self.restoreOrDeactivateAudioSession()
            }
        }
    }
}
