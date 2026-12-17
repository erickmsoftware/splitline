import CoreML
import CryptoKit
import FluidAudio
import Foundation
import SplitlineCore
#if canImport(UIKit)
import UIKit
#endif

enum NeuralPackKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case kokoroEnglish
    case kokoroSpanish
    case kokoroFrench
    case supertonicMultilingual

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .kokoroEnglish: "Kokoro-82M English"
        case .kokoroSpanish: "Kokoro-82M Español"
        case .kokoroFrench: "Kokoro-82M Français"
        case .supertonicMultilingual: "Supertonic-3 Studio (5 Languages)"
        }
    }

    var shortBadge: String {
        switch self {
        case .kokoroEnglish, .kokoroSpanish, .kokoroFrench: "KOKORO-82M"
        case .supertonicMultilingual: "SUPERTONIC-3"
        }
    }

    var estimatedSizeLabel: String {
        switch self {
        case .kokoroEnglish: "~95 MB"
        case .kokoroSpanish: "~95 MB"
        case .kokoroFrench: "~95 MB"
        case .supertonicMultilingual: "~130 MB"
        }
    }

    var supportedLanguagesSummary: String {
        switch self {
        case .kokoroEnglish: "English (US & UK personas)"
        case .kokoroSpanish: "Español (MX / LATAM)"
        case .kokoroFrench: "Français"
        case .supertonicMultilingual: "EN · ES · DE · FR · PT (44.1 kHz)"
        }
    }

    var folderName: String {
        switch self {
        case .kokoroEnglish: "kokoro-en-v3"
        case .kokoroSpanish: "kokoro-es-v3"
        case .kokoroFrench: "kokoro-fr-v3"
        case .supertonicMultilingual: "supertonic-3"
        }
    }

    var kokoroVariant: KokoroAneVariant? {
        switch self {
        case .kokoroEnglish: .english
        case .kokoroSpanish: .spanish
        case .kokoroFrench: .french
        case .supertonicMultilingual: nil
        }
    }

    var preloadedKokoroVoices: Set<String> {
        switch self {
        case .kokoroEnglish: ["af_heart", "am_michael", "af_bella", "am_fenrir", "bm_george", "bf_emma"]
        case .kokoroSpanish: ["ef_dora", "em_alex"]
        case .kokoroFrench: ["ff_siwis"]
        case .supertonicMultilingual: []
        }
    }

    static func kokoroPack(for languageCode: String) -> NeuralPackKind? {
        let lower = languageCode.lowercased()
        if lower.hasPrefix("en") { return .kokoroEnglish }
        if lower.hasPrefix("es") { return .kokoroSpanish }
        if lower.hasPrefix("fr") { return .kokoroFrench }
        return nil
    }
}

enum NeuralPackInstallState: Equatable, Sendable {
    case notDownloaded
    case downloading(progress: Double, phaseLabel: String)
    case ready
    case failed(String)

    var isReady: Bool {
        if case .ready = self { return true }
        return false
    }

    var isDownloading: Bool {
        if case .downloading = self { return true }
        return false
    }
}

enum NeuralSynthesisEngineUsed: String, Sendable {
    case kokoro82M = "KOKORO-82M"
    case supertonic3 = "SUPERTONIC-3"
    case appleSystem = "APPLE"
}

struct NeuralSynthesizedClip: Sendable {
    let fileURL: URL
    let engine: NeuralSynthesisEngineUsed
}

private enum ResolvedSynthesisTarget: Sendable {
    case kokoro(pack: NeuralPackKind, variant: KokoroAneVariant)
    case supertonic(language: String)
}

private actor NeuralSynthesisWorker {
    private var activeKokoroVariant: KokoroAneVariant?
    private var kokoroManager: KokoroAneManager?
    private var supertonicManager: Supertonic3Manager?
    private var cachedSupertonicStyles: [String: Supertonic3VoiceStyle] = [:]

    func downloadAndInitializePack(
        _ pack: NeuralPackKind,
        directory: URL,
        progressHandler: @escaping @Sendable (Double, String) -> Void
    ) async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        OnDeviceNeuralVoiceService.excludeFromBackup(directory)

        let bridgeProgress: @Sendable (DownloadProgress) -> Void = { progress in
            let label: String
            switch progress.phase {
            case .listing:
                label = "Checking model manifest…"
            case .downloading(let completed, let total):
                label = "Downloading (\(completed)/\(max(total, 1)))"
            case .compiling:
                label = "Optimizing for Neural Engine…"
            }
            progressHandler(progress.fractionCompleted, label)
        }

        if let variant = pack.kokoroVariant {
            await unloadSupertonic()
            await unloadKokoro()
            try Task.checkCancellation()
            progressHandler(0.15, "Downloading Kokoro-82M v3 models & voices…")
            let manager = KokoroAneManager(
                variant: variant,
                directory: directory,
                version: .v3
            )
            progressHandler(0.55, "Loading \(pack.preloadedKokoroVoices.count) studio voices…")
            try await manager.initialize(preloadVoices: pack.preloadedKokoroVoices)
            kokoroManager = manager
            activeKokoroVariant = variant
        } else {
            await unloadKokoro()
            await unloadSupertonic()
            try Task.checkCancellation()
            _ = try await Supertonic3ResourceDownloader.ensureModels(
                directory: directory,
                veVariant: "ane-int6",
                progressHandler: bridgeProgress
            )
            let voicesToPreload: [Supertonic3Voice] = [.f1, .m1, .f2, .m2, .m3, .f3]
            for (idx, voice) in voicesToPreload.enumerated() {
                try Task.checkCancellation()
                let fraction = 0.80 + (0.14 * Double(idx + 1) / Double(voicesToPreload.count))
                progressHandler(fraction, "Loading studio voice \(idx + 1)/\(voicesToPreload.count)…")
                let loadedStyle = try await Supertonic3ResourceDownloader.loadVoiceStyle(
                    voice,
                    directory: directory
                )
                cachedSupertonicStyles[voice.rawValue] = loadedStyle
            }

            progressHandler(0.95, "Initializing 44.1 kHz synthesizer…")
            let manager = Supertonic3Manager(
                directory: directory,
                computeUnits: .cpuAndNeuralEngine,
                vectorEstimator: .default
            )
            try await manager.initialize()
            supertonicManager = manager
        }

        OnDeviceNeuralVoiceService.excludeFromBackup(directory)
        let marker = directory.appendingPathComponent(".splitline_pack_ready")
        try Data("ready".utf8).write(to: marker, options: .atomic)
        OnDeviceNeuralVoiceService.excludeFromBackup(marker)
        progressHandler(1.0, "Ready")
    }

    func synthesizeKokoro(
        text: String,
        variant: KokoroAneVariant,
        voiceID: String,
        speed: Float,
        directory: URL
    ) async throws -> Data {
        await unloadSupertonic()
        let manager: KokoroAneManager
        if let existing = kokoroManager, activeKokoroVariant == variant {
            manager = existing
        } else {
            await unloadKokoro()
            let fresh = KokoroAneManager(
                variant: variant,
                defaultVoice: voiceID,
                directory: directory,
                version: .v3
            )
            try await fresh.initialize()
            kokoroManager = fresh
            activeKokoroVariant = variant
            manager = fresh
        }

        return try await manager.synthesize(text: text, voice: voiceID, speed: speed)
    }

    func synthesizeSupertonic(
        text: String,
        language: String,
        voiceID: String,
        speed: Float,
        directory: URL
    ) async throws -> Data {
        await unloadKokoro()
        let voice = Supertonic3Voice(name: voiceID) ?? .f1
        let style: Supertonic3VoiceStyle
        if let cached = cachedSupertonicStyles[voice.rawValue] {
            style = cached
        } else {
            let loaded = try await Supertonic3ResourceDownloader.loadVoiceStyle(
                voice,
                directory: directory
            )
            cachedSupertonicStyles[voice.rawValue] = loaded
            style = loaded
        }

        let manager: Supertonic3Manager
        if let existing = supertonicManager {
            manager = existing
        } else {
            let fresh = Supertonic3Manager(
                directory: directory,
                computeUnits: .cpuAndNeuralEngine,
                vectorEstimator: .default
            )
            try await fresh.initialize()
            supertonicManager = fresh
            manager = fresh
        }

        let result = try await manager.synthesize(
            text: text,
            language: language,
            style: style,
            speed: speed
        )
        return Self.encodeMonoFloatSamplesToWAV(samples: result.samples, sampleRate: 44_100)
    }

    func unloadManagers(for pack: NeuralPackKind) async {
        if let variant = pack.kokoroVariant, activeKokoroVariant == variant {
            await unloadKokoro()
        } else if pack == .supertonicMultilingual {
            await unloadSupertonic()
        }
    }

    func unloadAll() async {
        await unloadKokoro()
        await unloadSupertonic()
    }

    private func unloadKokoro() async {
        await kokoroManager?.cleanup()
        kokoroManager = nil
        activeKokoroVariant = nil
    }

    private func unloadSupertonic() async {
        await supertonicManager?.cleanup()
        supertonicManager = nil
        cachedSupertonicStyles.removeAll()
    }

    private static func encodeMonoFloatSamplesToWAV(samples: [Float], sampleRate: Int) -> Data {
        let numSamples = samples.count
        let dataSize = UInt32(numSamples * 2)
        let chunkSize = UInt32(36) + dataSize
        var wav = Data(capacity: 44 + Int(dataSize))

        func appendUInt32LE(_ value: UInt32) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { wav.append(contentsOf: $0) }
        }
        func appendUInt16LE(_ value: UInt16) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { wav.append(contentsOf: $0) }
        }

        wav.append(contentsOf: "RIFF".utf8)
        appendUInt32LE(chunkSize)
        wav.append(contentsOf: "WAVE".utf8)
        wav.append(contentsOf: "fmt ".utf8)
        appendUInt32LE(16) // PCM chunk size
        appendUInt16LE(1)  // AudioFormat = PCM
        appendUInt16LE(1)  // Mono
        appendUInt32LE(UInt32(sampleRate))
        appendUInt32LE(UInt32(sampleRate * 2)) // ByteRate
        appendUInt16LE(2)  // BlockAlign
        appendUInt16LE(16) // BitsPerSample
        wav.append(contentsOf: "data".utf8)
        appendUInt32LE(dataSize)

        for sample in samples {
            let clamped = max(-1.0 as Float, min(1.0 as Float, sample))
            let scaled = Int16((clamped * Float(Int16.max)).rounded())
            var le = scaled.littleEndian
            withUnsafeBytes(of: &le) { wav.append(contentsOf: $0) }
        }
        return wav
    }
}

@MainActor
@Observable
final class OnDeviceNeuralVoiceService {
    var packStates: [NeuralPackKind: NeuralPackInstallState] = [:]
    var activeEngineLabel: NeuralSynthesisEngineUsed = .appleSystem
    var cachedClipsByteCount: Int = 0
    var installedModelsByteCount: Int = 0
    var lastSynthesisError: String?

    private let worker = NeuralSynthesisWorker()
    private var prewarmTask: Task<Void, Never>?
    private var downloadGenerations: [NeuralPackKind: UInt64] = [:]
    private var downloadTasks: [NeuralPackKind: Task<Void, Never>] = [:]
    @ObservationIgnored private var memoryWarningObserver: (any NSObjectProtocol)?

    init() {
        ensureDirectoriesExist()
        refreshPackStates()
        refreshStorageMetrics()
        #if canImport(UIKit)
        memoryWarningObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.worker.unloadAll()
            }
        }
        #endif
    }

    nonisolated static var isKokoroBnnsRiskOS: Bool {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        if os.majorVersion >= 27 { return true }
        if os.majorVersion == 26 && os.minorVersion >= 4 { return true }
        return false
    }

    private nonisolated static var rootAppSupportURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Splitline", isDirectory: true)
    }

    private nonisolated static var modelsRootURL: URL {
        rootAppSupportURL.appendingPathComponent("NeuralModels", isDirectory: true)
    }

    private nonisolated static var wavCacheRootURL: URL {
        rootAppSupportURL.appendingPathComponent("NeuralVoiceCache", isDirectory: true)
    }

    private nonisolated static func packDirectory(for pack: NeuralPackKind) -> URL {
        modelsRootURL.appendingPathComponent(pack.folderName, isDirectory: true)
    }

    nonisolated static func excludeFromBackup(_ url: URL) {
        var mutableURL = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? mutableURL.setResourceValues(values)
    }

    func state(for pack: NeuralPackKind) -> NeuralPackInstallState {
        packStates[pack] ?? .notDownloaded
    }

    func recommendedPack(
        for languageCode: String,
        preference: NeuralVoiceBackendPreference
    ) -> NeuralPackKind? {
        switch preference {
        case .appleSystemOnly:
            return nil
        case .supertonicNeural:
            return .supertonicMultilingual
        case .kokoroNeural:
            if Self.isKokoroBnnsRiskOS {
                return .supertonicMultilingual
            }
            return NeuralPackKind.kokoroPack(for: languageCode) ?? .supertonicMultilingual
        case .autoRecommended:
            if Self.isKokoroBnnsRiskOS {
                return .supertonicMultilingual
            }
            return NeuralPackKind.kokoroPack(for: languageCode) ?? .supertonicMultilingual
        }
    }

    func isAnyNeuralPackReady(
        for languageCode: String,
        preference: NeuralVoiceBackendPreference
    ) -> Bool {
        if preference == .appleSystemOnly { return false }
        if let primary = recommendedPack(for: languageCode, preference: preference),
           state(for: primary).isReady {
            return true
        }
        if preference == .autoRecommended,
           state(for: .supertonicMultilingual).isReady {
            return true
        }
        return false
    }

    func refreshPackStates() {
        for pack in NeuralPackKind.allCases {
            if case .downloading = packStates[pack] { continue }
            let marker = Self.packDirectory(for: pack).appendingPathComponent(".splitline_pack_ready")
            if FileManager.default.fileExists(atPath: marker.path) {
                packStates[pack] = .ready
            } else if case .failed = packStates[pack] {
                continue
            } else {
                packStates[pack] = .notDownloaded
            }
        }
    }

    func refreshStorageMetrics() {
        Task.detached(priority: .utility) { [weak self] in
            let modelsBytes = Self.directoryByteSize(Self.modelsRootURL)
            let cacheBytes = Self.directoryByteSize(Self.wavCacheRootURL)
            await MainActor.run {
                guard let self else { return }
                self.installedModelsByteCount = modelsBytes
                self.cachedClipsByteCount = cacheBytes
            }
        }
    }

    func downloadPack(_ pack: NeuralPackKind) async {
        guard !state(for: pack).isDownloading else { return }
        if pack.kokoroVariant != nil && Self.isKokoroBnnsRiskOS {
            packStates[pack] = .failed("Unavailable on this iOS version — use Supertonic-3 Studio")
            return
        }
        let gen = (downloadGenerations[pack] ?? 0) &+ 1
        downloadGenerations[pack] = gen
        packStates[pack] = .downloading(progress: 0.02, phaseLabel: "Starting download…")
        let directory = Self.packDirectory(for: pack)

        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                try await self.worker.downloadAndInitializePack(pack, directory: directory) { [weak self] progress, label in
                    Task { @MainActor [weak self] in
                        guard let self,
                              self.downloadGenerations[pack] == gen,
                              self.state(for: pack).isDownloading
                        else { return }
                        self.packStates[pack] = .downloading(progress: min(max(progress, 0.01), 0.99), phaseLabel: label)
                    }
                }
                guard self.downloadGenerations[pack] == gen else { return }
                self.packStates[pack] = .ready
                self.refreshStorageMetrics()
            } catch is CancellationError {
                if self.downloadGenerations[pack] == gen {
                    self.packStates[pack] = .notDownloaded
                }
            } catch {
                if self.downloadGenerations[pack] == gen {
                    self.packStates[pack] = .failed(error.localizedDescription)
                }
            }
            if self.downloadGenerations[pack] == gen {
                self.downloadTasks[pack] = nil
            }
        }
        downloadTasks[pack] = task
        await task.value
    }

    func deletePack(_ pack: NeuralPackKind) async {
        downloadGenerations[pack] = (downloadGenerations[pack] ?? 0) &+ 1
        downloadTasks[pack]?.cancel()
        downloadTasks[pack] = nil
        await worker.unloadManagers(for: pack)
        let directory = Self.packDirectory(for: pack)
        try? FileManager.default.removeItem(at: directory)
        packStates[pack] = .notDownloaded
        refreshStorageMetrics()
    }

    func clearAudioCache() {
        try? FileManager.default.removeItem(at: Self.wavCacheRootURL)
        ensureDirectoriesExist()
        refreshStorageMetrics()
    }

    func synthesizeIfReady(
        text: String,
        languageCode: String,
        style: CoachVoiceStyle,
        persona: NeuralVoicePersona,
        backendPreference: NeuralVoiceBackendPreference
    ) async -> NeuralSynthesizedClip? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, backendPreference != .appleSystemOnly else {
            return nil
        }

        guard let target = resolveReadyTarget(languageCode: languageCode, preference: backendPreference) else {
            return nil
        }

        let speed = persona.speechSpeed(for: style)
        let cacheURL = wavCacheURL(
            target: target,
            persona: persona,
            languageCode: languageCode,
            speed: speed,
            text: trimmed
        )

        let engineUsed: NeuralSynthesisEngineUsed = switch target {
        case .kokoro: .kokoro82M
        case .supertonic: .supertonic3
        }

        if FileManager.default.fileExists(atPath: cacheURL.path) {
            try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: cacheURL.path)
            return NeuralSynthesizedClip(fileURL: cacheURL, engine: engineUsed)
        }

        do {
            let wavData: Data
            switch target {
            case .kokoro(let pack, let variant):
                let voiceID = persona.kokoroVoiceID(for: languageCode)
                wavData = try await worker.synthesizeKokoro(
                    text: trimmed,
                    variant: variant,
                    voiceID: voiceID,
                    speed: speed,
                    directory: Self.packDirectory(for: pack)
                )
            case .supertonic(let lang):
                wavData = try await worker.synthesizeSupertonic(
                    text: trimmed,
                    language: lang,
                    voiceID: persona.supertonicVoiceID,
                    speed: speed,
                    directory: Self.packDirectory(for: .supertonicMultilingual)
                )
            }

            ensureDirectoriesExist()
            try wavData.write(to: cacheURL, options: .atomic)
            Self.excludeFromBackup(cacheURL)
            Task.detached(priority: .utility) {
                Self.pruneWavCacheIfNeeded(maxBytes: 40 * 1024 * 1024)
            }
            lastSynthesisError = nil
            refreshStorageMetrics()
            return NeuralSynthesizedClip(fileURL: cacheURL, engine: engineUsed)
        } catch {
            lastSynthesisError = error.localizedDescription
            return nil
        }
    }

    func prewarmCues(
        _ texts: [String],
        languageCode: String,
        style: CoachVoiceStyle,
        persona: NeuralVoicePersona,
        backendPreference: NeuralVoiceBackendPreference
    ) {
        prewarmTask?.cancel()
        guard backendPreference != .appleSystemOnly else { return }
        guard resolveReadyTarget(languageCode: languageCode, preference: backendPreference) != nil else {
            return
        }

        let uniqueTexts = Array(Set(texts.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }).filter { !$0.isEmpty })
        guard !uniqueTexts.isEmpty else { return }

        prewarmTask = Task(priority: .utility) { [weak self] in
            for cue in uniqueTexts {
                if Task.isCancelled { break }
                _ = await self?.synthesizeIfReady(
                    text: cue,
                    languageCode: languageCode,
                    style: style,
                    persona: persona,
                    backendPreference: backendPreference
                )
            }
        }
    }

    private func resolveReadyTarget(
        languageCode: String,
        preference: NeuralVoiceBackendPreference
    ) -> ResolvedSynthesisTarget? {
        let kokoroPack = NeuralPackKind.kokoroPack(for: languageCode)
        let canUseKokoro = !Self.isKokoroBnnsRiskOS && preference != .supertonicNeural && kokoroPack != nil
        let canUseSupertonic = preference != .kokoroNeural || kokoroPack == nil || Self.isKokoroBnnsRiskOS

        if canUseKokoro,
           let kokoroPack,
           let variant = kokoroPack.kokoroVariant,
           state(for: kokoroPack).isReady {
            return .kokoro(pack: kokoroPack, variant: variant)
        }

        if canUseSupertonic,
           state(for: .supertonicMultilingual).isReady {
            return .supertonic(language: supertonicLanguageCode(for: languageCode))
        }

        return nil
    }

    private func supertonicLanguageCode(for languageCode: String) -> String {
        let lower = languageCode.lowercased()
        if lower.hasPrefix("es") { return "es" }
        if lower.hasPrefix("de") { return "de" }
        if lower.hasPrefix("fr") { return "fr" }
        if lower.hasPrefix("pt") { return "pt" }
        return "en"
    }

    private func wavCacheURL(
        target: ResolvedSynthesisTarget,
        persona: NeuralVoicePersona,
        languageCode: String,
        speed: Float,
        text: String
    ) -> URL {
        let engineKey: String
        let voiceID: String
        switch target {
        case .kokoro(let pack, _):
            engineKey = pack.rawValue
            voiceID = persona.kokoroVoiceID(for: languageCode)
        case .supertonic(let lang):
            engineKey = "supertonic_\(lang)"
            voiceID = persona.supertonicVoiceID
        }

        let payload = "\(engineKey)|\(languageCode)|\(voiceID)|\(String(format: "%.2f", speed))|\(text)"
        let digest = SHA256.hash(data: Data(payload.utf8))
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return Self.wavCacheRootURL.appendingPathComponent("\(hex).wav")
    }

    private func ensureDirectoriesExist() {
        for url in [Self.rootAppSupportURL, Self.modelsRootURL, Self.wavCacheRootURL] {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            Self.excludeFromBackup(url)
        }
    }

    private nonisolated static func directoryByteSize(_ url: URL) -> Int {
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }
        var total = 0
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                  values.isRegularFile == true else { continue }
            total += values.fileSize ?? 0
        }
        return total
    }

    private nonisolated static func pruneWavCacheIfNeeded(maxBytes: Int) {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: wavCacheRootURL,
            includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        struct CachedFile {
            let url: URL
            let date: Date
            let size: Int
        }

        var entries: [CachedFile] = []
        var total = 0
        for file in files where file.pathExtension == "wav" {
            let values = try? file.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
            let size = values?.fileSize ?? 0
            let date = values?.contentModificationDate ?? Date.distantPast
            entries.append(CachedFile(url: file, date: date, size: size))
            total += size
        }

        guard total > maxBytes else { return }
        entries.sort { $0.date < $1.date }
        for entry in entries {
            try? FileManager.default.removeItem(at: entry.url)
            total -= entry.size
            if total <= maxBytes { break }
        }
    }
}
