import Foundation

// MARK: - Hands-Free Audio Coach Styles, Cadence Profiles & Multilingual Scripts

public enum CoachVoiceStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case calmStrategist
    case highEnergyPacer
    case minimalTelemetry
    case technicalForm

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .calmStrategist: "Calm Strategist"
        case .highEnergyPacer: "High-Energy Pacer"
        case .minimalTelemetry: "Minimal Telemetry"
        case .technicalForm: "Form & Breath Coach"
        }
    }

    public var badge: String {
        switch self {
        case .calmStrategist: "CALM"
        case .highEnergyPacer: "ENERGY"
        case .minimalTelemetry: "MINIMAL"
        case .technicalForm: "FORM"
        }
    }

    public var subtitle: String {
        switch self {
        case .calmStrategist: "Composed pacing & smooth breathing cues"
        case .highEnergyPacer: "Upbeat drive, snappy transitions & countdowns"
        case .minimalTelemetry: "Short splits & transitions only — ideal with music"
        case .technicalForm: "Posture, cadence & judge-standard reminders"
        }
    }

    public var systemImage: String {
        switch self {
        case .calmStrategist: "waveform.path.ecg"
        case .highEnergyPacer: "bolt.heart.fill"
        case .minimalTelemetry: "music.note.list"
        case .technicalForm: "figure.strengthtraining.traditional"
        }
    }

    public var speechRate: Float {
        switch self {
        case .calmStrategist: 0.48
        case .highEnergyPacer: 0.53
        case .minimalTelemetry: 0.51
        case .technicalForm: 0.49
        }
    }

    public var pitchMultiplier: Float {
        switch self {
        case .calmStrategist: 0.96
        case .highEnergyPacer: 1.06
        case .minimalTelemetry: 1.00
        case .technicalForm: 0.98
        }
    }

    public var speaksMidStationFormCues: Bool {
        switch self {
        case .minimalTelemetry: false
        case .calmStrategist, .highEnergyPacer, .technicalForm: true
        }
    }
}

public enum CoachVoiceTimbre: String, Codable, CaseIterable, Identifiable, Sendable {
    case auto
    case warmDeep
    case crispBright

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .auto: "Auto Best Neural"
        case .warmDeep: "Warm / Deep"
        case .crispBright: "Crisp / Bright"
        }
    }

    public var shortLabel: String {
        switch self {
        case .auto: "AUTO"
        case .warmDeep: "WARM"
        case .crispBright: "CRISP"
        }
    }
}

public enum NeuralVoiceBackendPreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case autoRecommended
    case kokoroNeural
    case supertonicNeural
    case appleSystemOnly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .autoRecommended: "Auto Neural + Fallback"
        case .kokoroNeural: "Kokoro-82M Neural"
        case .supertonicNeural: "Supertonic-3 (44.1 kHz)"
        case .appleSystemOnly: "Apple System Voices"
        }
    }

    public var shortBadge: String {
        switch self {
        case .autoRecommended: "AUTO NEURAL"
        case .kokoroNeural: "KOKORO-82M"
        case .supertonicNeural: "SUPERTONIC-3"
        case .appleSystemOnly: "APPLE"
        }
    }

    public var summary: String {
        switch self {
        case .autoRecommended:
            "Uses Kokoro-82M on supported OS versions for EN/ES/FR, Supertonic-3 for DE/PT or iOS 26.4+, and falls back to Apple voices when offline packs are not installed."
        case .kokoroNeural:
            "Offline 82M-parameter expressive neural synthesis (~95 MB download). Warm natural cadence for English, Spanish, and French."
        case .supertonicNeural:
            "44.1 kHz studio CoreML voices across all 5 app languages (EN, ES, DE, FR, PT) with full iOS 26.4+ compatibility."
        case .appleSystemOnly:
            "Uses built-in iOS Enhanced & Siri voices immediately with zero extra model storage."
        }
    }
}

public struct NeuralVoicePersona: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let displayName: String
    public let roleTag: String
    public let description: String
    public let accentLabel: String
    public let isMasculine: Bool
    public let recommendedStyle: CoachVoiceStyle
    public let timbreHint: CoachVoiceTimbre
    public let enKokoroVoiceID: String
    public let supertonicVoiceID: String

    public init(
        id: String,
        displayName: String,
        roleTag: String,
        description: String,
        accentLabel: String,
        isMasculine: Bool,
        recommendedStyle: CoachVoiceStyle,
        timbreHint: CoachVoiceTimbre,
        enKokoroVoiceID: String,
        supertonicVoiceID: String
    ) {
        self.id = id
        self.displayName = displayName
        self.roleTag = roleTag
        self.description = description
        self.accentLabel = accentLabel
        self.isMasculine = isMasculine
        self.recommendedStyle = recommendedStyle
        self.timbreHint = timbreHint
        self.enKokoroVoiceID = enKokoroVoiceID
        self.supertonicVoiceID = supertonicVoiceID
    }

    public func kokoroVoiceID(for languageCode: String) -> String {
        let normalized = languageCode.lowercased()
        if normalized.hasPrefix("es") {
            return isMasculine ? "em_alex" : "ef_dora"
        }
        if normalized.hasPrefix("fr") {
            return "ff_siwis"
        }
        return enKokoroVoiceID
    }

    public func speechSpeed(for style: CoachVoiceStyle) -> Float {
        switch style {
        case .calmStrategist: 0.95
        case .highEnergyPacer: 1.08
        case .minimalTelemetry: 1.04
        case .technicalForm: 0.98
        }
    }

    public static let allPersonas: [NeuralVoicePersona] = [
        NeuralVoicePersona(
            id: "coach_claire",
            displayName: "Claire",
            roleTag: "Calm Strategist",
            description: "Warm, poised studio cadence tuned for steady aerobic pacing and calm compromised-run resets.",
            accentLabel: "US",
            isMasculine: false,
            recommendedStyle: .calmStrategist,
            timbreHint: .warmDeep,
            enKokoroVoiceID: "af_heart",
            supertonicVoiceID: "f1"
        ),
        NeuralVoicePersona(
            id: "coach_marcus",
            displayName: "Marcus",
            roleTag: "Driven Pacer",
            description: "Crisp, authoritative race-day delivery built for split accountability and fast sled transitions.",
            accentLabel: "US",
            isMasculine: true,
            recommendedStyle: .highEnergyPacer,
            timbreHint: .warmDeep,
            enKokoroVoiceID: "am_michael",
            supertonicVoiceID: "m1"
        ),
        NeuralVoicePersona(
            id: "coach_maya",
            displayName: "Maya",
            roleTag: "Warm Endurance",
            description: "Encouraging, conversational tone that keeps breathing rhythm relaxed through the middle laps.",
            accentLabel: "US",
            isMasculine: false,
            recommendedStyle: .calmStrategist,
            timbreHint: .crispBright,
            enKokoroVoiceID: "af_bella",
            supertonicVoiceID: "f2"
        ),
        NeuralVoicePersona(
            id: "coach_darius",
            displayName: "Darius",
            roleTag: "Power & Form",
            description: "Deep, grounded voice ideal for heavy sled pushes, lunges, and posture discipline under fatigue.",
            accentLabel: "US",
            isMasculine: true,
            recommendedStyle: .technicalForm,
            timbreHint: .warmDeep,
            enKokoroVoiceID: "am_fenrir",
            supertonicVoiceID: "m2"
        ),
        NeuralVoicePersona(
            id: "coach_oliver",
            displayName: "Oliver",
            roleTag: "Focused Telemetry",
            description: "Composed British broadcast clarity optimized for short telemetry callouts over loud music.",
            accentLabel: "UK",
            isMasculine: true,
            recommendedStyle: .minimalTelemetry,
            timbreHint: .crispBright,
            enKokoroVoiceID: "bm_george",
            supertonicVoiceID: "m3"
        ),
        NeuralVoicePersona(
            id: "coach_elena",
            displayName: "Elena",
            roleTag: "Technical Cadence",
            description: "Clear, articulate British coaching voice focused on stroke rhythm, judge standards, and efficiency.",
            accentLabel: "UK",
            isMasculine: false,
            recommendedStyle: .technicalForm,
            timbreHint: .crispBright,
            enKokoroVoiceID: "bf_emma",
            supertonicVoiceID: "f3"
        )
    ]

    public static var defaultPersona: NeuralVoicePersona {
        allPersonas[0]
    }

    public static func persona(for id: String?) -> NeuralVoicePersona {
        guard let id, let match = allPersonas.first(where: { $0.id == id }) else {
            return defaultPersona
        }
        return match
    }
}

public struct StationCadenceProfile: Codable, Hashable, Sendable {
    public let bpm: Int
    public let unitLabel: String
    public let accentEvery: Int
    public let minBPM: Int
    public let maxBPM: Int
    public let summaryLabel: String

    public init(
        bpm: Int,
        unitLabel: String,
        accentEvery: Int,
        minBPM: Int,
        maxBPM: Int,
        summaryLabel: String
    ) {
        self.bpm = bpm
        self.unitLabel = unitLabel
        self.accentEvery = accentEvery
        self.minBPM = minBPM
        self.maxBPM = maxBPM
        self.summaryLabel = summaryLabel
    }

    public static func recommended(for kind: SegmentKind) -> StationCadenceProfile {
        switch kind {
        case .station(let st):
            switch st {
            case .wallBalls:
                return StationCadenceProfile(bpm: 22, unitLabel: "RPM", accentEvery: 10, minBPM: 14, maxBPM: 30, summaryLabel: "22 RPM · 10-REP CHIME")
            case .skiErg:
                return StationCadenceProfile(bpm: 40, unitLabel: "SPM", accentEvery: 10, minBPM: 30, maxBPM: 54, summaryLabel: "40 SPM PULL")
            case .row:
                return StationCadenceProfile(bpm: 28, unitLabel: "SPM", accentEvery: 10, minBPM: 20, maxBPM: 36, summaryLabel: "28 SPM DRIVE")
            case .burpeeBroadJump:
                return StationCadenceProfile(bpm: 14, unitLabel: "RPM", accentEvery: 5, minBPM: 8, maxBPM: 22, summaryLabel: "14 RPM · 5-REP CHIME")
            case .sandbagLunges:
                return StationCadenceProfile(bpm: 34, unitLabel: "SPM", accentEvery: 10, minBPM: 22, maxBPM: 48, summaryLabel: "34 STEPS/M")
            case .sledPush:
                return StationCadenceProfile(bpm: 56, unitLabel: "SPM", accentEvery: 8, minBPM: 40, maxBPM: 72, summaryLabel: "56 STEPS/M DRIVE")
            case .sledPull:
                return StationCadenceProfile(bpm: 38, unitLabel: "SPM", accentEvery: 6, minBPM: 26, maxBPM: 52, summaryLabel: "38 PULLS/M")
            case .farmersCarry:
                return StationCadenceProfile(bpm: 112, unitLabel: "SPM", accentEvery: 8, minBPM: 88, maxBPM: 136, summaryLabel: "112 QUICK STEPS")
            }
        case .run:
            return StationCadenceProfile(bpm: 88, unitLabel: "SPM", accentEvery: 4, minBPM: 76, maxBPM: 98, summaryLabel: "176 CADENCE")
        case .roxzone:
            return StationCadenceProfile(bpm: 100, unitLabel: "SPM", accentEvery: 4, minBPM: 80, maxBPM: 120, summaryLabel: "CHUTE JOG")
        case .recovery:
            return StationCadenceProfile(bpm: 88, unitLabel: "SPM", accentEvery: 4, minBPM: 72, maxBPM: 108, summaryLabel: "EASY RESET")
        }
    }
}

public enum AudioCoachScriptBuilder: Sendable {
    public static func normalizedLangCode(_ speechCode: String) -> String {
        let lower = speechCode.lowercased()
        if lower.hasPrefix("es") { return "es" }
        if lower.hasPrefix("de") { return "de" }
        if lower.hasPrefix("fr") { return "fr" }
        if lower.hasPrefix("pt") { return "pt" }
        return "en"
    }

    public static func spokenDuration(_ seconds: TimeInterval, lang: String) -> String {
        let total = max(1, Int(seconds.rounded()))
        let mins = total / 60
        let secs = total % 60
        switch lang {
        case "es":
            if mins == 0 { return "\(secs) segundos" }
            if secs == 0 { return mins == 1 ? "1 minuto" : "\(mins) minutos" }
            return "\(mins) minutos \(secs)"
        case "de":
            if mins == 0 { return "\(secs) Sekunden" }
            if secs == 0 { return mins == 1 ? "eine Minute" : "\(mins) Minuten" }
            return "\(mins) Minuten \(secs)"
        case "fr":
            if mins == 0 { return "\(secs) secondes" }
            if secs == 0 { return mins == 1 ? "une minute" : "\(mins) minutes" }
            return "\(mins) minutes \(secs)"
        case "pt":
            if mins == 0 { return "\(secs) segundos" }
            if secs == 0 { return mins == 1 ? "um minuto" : "\(mins) minutos" }
            return "\(mins) minutos e \(secs)"
        default:
            if mins == 0 { return "\(secs) seconds" }
            if secs == 0 { return mins == 1 ? "one minute" : "\(mins) minutes" }
            return "\(mins) minutes \(secs)"
        }
    }

    public static func previewPhrase(style: CoachVoiceStyle, languageCode: String) -> String {
        let lang = normalizedLangCode(languageCode)
        switch (lang, style) {
        case ("es", .calmStrategist):
            return "Sal del trineo con pasos cortos y sueltos. Respira hondo los primeros trescientos metros antes de buscar tu ritmo."
        case ("es", .highEnergyPacer):
            return "Vamos con todo, trineo listo. Cadencia rápida al salir, hombros relajados y directo al ritmo de carrera."
        case ("es", .minimalTelemetry):
            return "Carrera cuatro. Cuatro minutos quince. Tres segundos arriba del plan."
        case ("es", .technicalForm):
            return "Pecho alto, cadera firme y exhalación en cada empuje. Cuida el estándar del juez en cada repetición."

        case ("de", .calmStrategist):
            return "Ruhig aus dem Schlitten starten. Kurze, lockere Schritte auf den ersten dreihundert Metern, dann ins Tempo finden."
        case ("de", .highEnergyPacer):
            return "Sauberer Übergang, jetzt Tempo aufnehmen! Schnelle Frequenz halten und die Zeit reinholen."
        case ("de", .minimalTelemetry):
            return "Lauf vier. Ziel vier Minuten fünfzehn. Drei Sekunden im Plan."
        case ("de", .technicalForm):
            return "Rumpf stabil, Blick nach vorn, gleichmäßig ausatmen. Jede Wiederholung sauber bis zum Standard."

        case ("fr", .calmStrategist):
            return "Sors du traîneau en foulées courtes et relâchées. Respire profondément sur trois cents mètres avant d'accélérer."
        case ("fr", .highEnergyPacer):
            return "Super transition, garde le rythme ! Appuis rapides dès la sortie du couloir, on va chercher le chrono."
        case ("fr", .minimalTelemetry):
            return "Course quatre. Objectif quatre minutes quinze. Dans les temps."
        case ("fr", .technicalForm):
            return "Dos droit, épaules basses et souffle régulier. Valide chaque répétition selon le standard juge."

        case ("pt", .calmStrategist):
            return "Saia do trenó com passadas curtas e soltas. Respire fundo nos primeiros trezentos metros antes de firmar o ritmo."
        case ("pt", .highEnergyPacer):
            return "Excelente transição! Cadência rápida agora, ombros soltos e foco total na parcial."
        case ("pt", .minimalTelemetry):
            return "Corrida quatro. Meta quatro minutos e quinze. No ritmo do plano."
        case ("pt", .technicalForm):
            return "Postura firme, olhar à frente e expiração controlada em cada repetição."

        case (_, .calmStrategist):
            return "Ease out of the sled with quick, relaxed steps. Let the first three hundred meters clear before locking your cruise pace."
        case (_, .highEnergyPacer):
            return "Clean transition, let's roll! Quick turnover out of the chute, shoulders loose, right onto race pace."
        case (_, .minimalTelemetry):
            return "Run four. Target four minutes fifteen. Three seconds ahead of plan."
        case (_, .technicalForm):
            return "Chest tall, ribs stacked over hips, exhale on exertion. Clean reps every judge check."
        }
    }

    public static func stageStartPhrase(
        segment: RaceSegmentPlan,
        strategy: CompromisedRunSplitStrategy?,
        cumulativeDelta: TimeInterval,
        style: CoachVoiceStyle,
        languageCode: String,
        useMetric: Bool = true
    ) -> String {
        let lang = normalizedLangCode(languageCode)
        let targetWord = spokenDuration(segment.targetDuration, lang: lang)
        let deltaSec = Int(cumulativeDelta.rounded())
        let paceStatus = deltaPhrase(deltaSec: deltaSec, lang: lang)

        if style == .minimalTelemetry {
            return "\(segment.title). \(targetWord). \(paceStatus)"
        }

        if let strategy, segment.kind.isRun {
            let shockText = shockDirectiveText(strategy: strategy, lang: lang, style: style, useMetric: useMetric)
            return "\(segment.title). \(targetWord). \(shockText) \(paceStatus)"
        }

        switch (lang, style) {
        case ("es", .calmStrategist):
            return "\(segment.title). Objetivo \(targetWord). Ritmo controlado, respira con calma. \(paceStatus)"
        case ("es", .highEnergyPacer):
            return "¡Vamos a \(segment.title)! Meta \(targetWord). Mantén la energía constante. \(paceStatus)"
        case ("es", .technicalForm):
            return "\(segment.title), \(targetWord). Enfócate en postura limpia y respiración constante. \(paceStatus)"

        case ("de", .calmStrategist):
            return "\(segment.title). Ziel \(targetWord). Ruhig atmen und locker starten. \(paceStatus)"
        case ("de", .highEnergyPacer):
            return "Jetzt \(segment.title)! Ziel \(targetWord). Sauber durchziehen! \(paceStatus)"
        case ("de", .technicalForm):
            return "\(segment.title), \(targetWord). Saubere Technik und ruhiger Atemfokus. \(paceStatus)"

        case ("fr", .calmStrategist):
            return "\(segment.title). Objectif \(targetWord). Reste relâché et fluide. \(paceStatus)"
        case ("fr", .highEnergyPacer):
            return "C'est parti pour \(segment.title) ! Cible \(targetWord). Garde le tempo ! \(paceStatus)"
        case ("fr", .technicalForm):
            return "\(segment.title), \(targetWord). Posture propre et respiration maîtrisée. \(paceStatus)"

        case ("pt", .calmStrategist):
            return "\(segment.title). Meta \(targetWord). Mantenha o controle e respire fundo. \(paceStatus)"
        case ("pt", .highEnergyPacer):
            return "Bora para \(segment.title)! Meta \(targetWord). Ritmo firme agora! \(paceStatus)"
        case ("pt", .technicalForm):
            return "\(segment.title), \(targetWord). Foco em postura limpa e cadência constante. \(paceStatus)"

        case (_, .calmStrategist):
            return "\(segment.title). Target \(targetWord). Settle smoothly and protect your breathing. \(paceStatus)"
        case (_, .highEnergyPacer):
            return "On to \(segment.title)! \(targetWord) target. Crisp focus, let's work. \(paceStatus)"
        case (_, .technicalForm):
            return "\(segment.title), \(targetWord). Lock in mechanical posture and steady breath rhythm. \(paceStatus)"
        case (_, .minimalTelemetry):
            return "\(segment.title). \(targetWord). \(paceStatus)"
        }
    }

    public static func shockSettlePhrase(
        strategy: CompromisedRunSplitStrategy,
        style: CoachVoiceStyle,
        languageCode: String,
        useMetric: Bool = true
    ) -> String {
        let lang = normalizedLangCode(languageCode)
        let distText = useMetric ? "\(strategy.cruisePhaseMeters) metros" : "media milla"
        let distEn = useMetric ? "\(strategy.cruisePhaseMeters) meters" : "zero point four miles"

        if style == .minimalTelemetry {
            switch lang {
            case "es": return "Fase crucero."
            case "de": return "Tempophase."
            case "fr": return "Phase croisière."
            case "pt": return "Fase de cruzeiro."
            default: return "Cruise phase."
            }
        }

        switch (lang, style) {
        case ("es", .highEnergyPacer):
            return "¡Listo el ajuste! Quedan \(distText). Abre la zancada y toma tu ritmo crucero."
        case ("es", _):
            return "Piernas estabilizadas. Quedan \(distText): suelta los hombros y entra en ritmo crucero."
        case ("de", .highEnergyPacer):
            return "Übergangsphase geschafft! Noch \(strategy.cruisePhaseMeters) Meter — Schritt öffnen und Tempo halten!"
        case ("de", _):
            return "Beine haben sich gelöst. Jetzt ruhig für den Rest der Runde im Zieltempo rollen."
        case ("fr", .highEnergyPacer):
            return "Transition digérée ! Allonge la foulée maintenant et cale-toi sur ton allure course."
        case ("fr", _):
            return "Jambes stabilisées. Installe-toi proprement sur ton allure de croisière."
        case ("pt", .highEnergyPacer):
            return "Pernas ajustadas! Agora firme a passada no ritmo de prova até o final."
        case ("pt", _):
            return "Fase de choque concluída. Solte os ombros e entre no ritmo de cruzeiro."
        case (_, .highEnergyPacer):
            return "Legs cleared! Open your stride smoothly over the final \(distEn) and hold race pace."
        default:
            return "Shock phase cleared. Relax your shoulders and lock smoothly into cruise rhythm for the final \(distEn)."
        }
    }

    public static func midStationFormCue(
        segment: RaceSegmentPlan,
        fallbackCue: String,
        adaptedSwap: StationEquipmentSwap? = nil,
        style: CoachVoiceStyle,
        languageCode: String
    ) -> String? {
        guard style.speaksMidStationFormCues else { return nil }
        let lang = normalizedLangCode(languageCode)

        if let swap = adaptedSwap, (swap.equipment != .officialHyrox || swap.isJointModified) {
            if lang == "en" {
                let coreCue = "\(swap.substituteTitle): \(swap.coachingCue)"
                if style == .technicalForm {
                    return "Form check on \(coreCue) \(swap.breathingCue)."
                }
                return coreCue
            }
            return localizedPatternCue(for: swap.movementPattern, lang: lang)
        }

        if lang == "en" {
            return style == .technicalForm
                ? "Form check: \(fallbackCue)"
                : fallbackCue
        }

        switch (lang, segment.kind) {
        case ("es", .station(.wallBalls)):
            return "Cadera por debajo de rodillas en cada sentadilla y exhala al lanzar."
        case ("es", .station(.sledPush)):
            return "Brazos semibloqueados, empuje continuo con pasos cortos desde glúteos."
        case ("es", .station(.sledPull)):
            return "Usa el peso del cuerpo hacia atrás y mantén ambos pies dentro de la caja."
        case ("es", .station(.burpeeBroadJump)):
            return "Pecho al suelo, manos firmes y salto controlado sin pisar la línea."
        case ("es", .station(.sandbagLunges)):
            return "Torso erguido y toque suave de la rodilla trasera en cada zancada."
        case ("es", .station(.farmersCarry)):
            return "Hombros abajo, abdomen firme y pasos rápidos hasta el final del carril."
        case ("es", .station(.skiErg)), ("es", .station(.row)):
            return "Tracción larga y respiración constante. Mira el monitor antes de soltar."
        case ("de", .station):
            return "Saubere Technik halten, ruhig ausatmen bei jedem Zug oder Schritt."
        case ("fr", .station):
            return "Garde le dos droit, respire sur chaque répétition, sans précipitation."
        case ("pt", .station):
            return "Mantenha a postura firme, respire no esforço e evite pausas longas."
        default:
            return nil
        }
    }

    public static func variationWalkthroughPhrase(
        swap: StationEquipmentSwap,
        languageCode: String
    ) -> String {
        let lang = normalizedLangCode(languageCode)
        switch lang {
        case "es":
            return "\(swap.station.displayName), variante \(swap.equipment.displayName): \(localizedPatternCue(for: swap.movementPattern, lang: lang))"
        case "de":
            return "\(swap.station.displayName), Variante \(swap.equipment.displayName): \(localizedPatternCue(for: swap.movementPattern, lang: lang))"
        case "fr":
            return "\(swap.station.displayName), variante \(swap.equipment.displayName) : \(localizedPatternCue(for: swap.movementPattern, lang: lang))"
        case "pt":
            return "\(swap.station.displayName), variação \(swap.equipment.displayName): \(localizedPatternCue(for: swap.movementPattern, lang: lang))"
        default:
            return "\(swap.substituteTitle). \(swap.setupChecklist) \(swap.coachingCue) \(swap.breathingCue)."
        }
    }

    private static func localizedPatternCue(for pattern: MovementVisualArchetype, lang: String) -> String {
        switch (lang, pattern) {
        case ("es", .skiPull):
            return "Alcanza alto con abdomen firme y jala hacia los bolsillos sin encoger hombros."
        case ("es", .sledDrive):
            return "Mantén inclinación de cuarenta y cinco grados y pasos cortos y continuos."
        case ("es", .sledRopePull), ("es", .bentRowHinge):
            return "Espalda neutra y firme, lleva los codos atrás pegados a las costillas."
        case ("es", .burpeeJump):
            return "Baja con abdomen firme, sube con pies atrás de las manos y salta suave."
        case ("es", .stepBackBurpee), ("es", .inclineBurpeeStep):
            return "Da un paso atrás a plancha firme y vuelve al frente sin impacto en rodillas."
        case ("es", .ergRow):
            return "Primero empuja con piernas, luego cadera y brazos; exhala en cada tirón."
        case ("es", .farmersWalk):
            return "Hombros abajo lejos de las orejas, costillas firmes y pasos cortos rápidos."
        case ("es", .walkingLunge), ("es", .reverseLunge):
            return "Paso al ancho de cadera, torso erguido y empuja fuerte desde el talón delantero."
        case ("es", .splitSquatStepUp):
            return "Apoya todo el pie delantero y sube sin impulsarte con el pie trasero."
        case ("es", .wallBallThruster), ("es", .dumbbellThruster), ("es", .airSquatReach):
            return "Sentadilla controlada rompiendo el paralelo y empuje fluido al extender cadera."
        case ("es", .boxGobletSquat):
            return "Pecho alto, toca suavemente el banco con control y sube por los talones."
        case ("es", .wallSitCrawl), ("es", .bearCrawl):
            return "Espalda neutra y abdomen activo, respira lento sin contener el aire."
        case ("es", .plankCoreFlow), ("es", .gluteBridgePull):
            return "Aprieta glúteos y abdomen sin arquear la espalda baja, respiración continua."
        case ("es", .uprightBikeDrive), ("es", .cardioStepMarch):
            return "Mantén el torso erguido y cadencia constante en zona aeróbica sin tensión en hombros."

        case ("de", .dumbbellThruster), ("de", .wallBallThruster), ("de", .airSquatReach):
            return "Sauber tief beugen, beim Aufstehen ruhig ausatmen und flüssig nach oben drücken."
        case ("de", .boxGobletSquat), ("de", .splitSquatStepUp), ("de", .reverseLunge):
            return "Aufrechter Oberkörper, Knie stabil über dem Mittelfuß und kontrolliert hochdrücken."
        case ("de", .uprightBikeDrive), ("de", .cardioStepMarch):
            return "Aufrecht bleiben, locker treten oder gehen und gleichmäßig tief atmen."
        case ("de", _):
            return "Rumpf stabil, saubere Gelenkführung und ruhiges Ausatmen bei jeder Wiederholung."

        case ("fr", .dumbbellThruster), ("fr", .wallBallThruster), ("fr", .airSquatReach):
            return "Descends sous la parallèle, puis pousse avec les jambes en expirant calmement."
        case ("fr", .boxGobletSquat), ("fr", .splitSquatStepUp), ("fr", .reverseLunge):
            return "Buste droit, genou stable dans l'axe et poussée fluide par le talon avant."
        case ("fr", .uprightBikeDrive), ("fr", .cardioStepMarch):
            return "Reste grand, épaules relâchées et cadence régulière avec souffle fluide."
        case ("fr", _):
            return "Garde le dos neutre, gainage actif et respire régulièrement sans bloquer."

        case ("pt", .dumbbellThruster), ("pt", .wallBallThruster), ("pt", .airSquatReach):
            return "Agache abaixo do paralelo e use o impulso do quadril expirando na subida."
        case ("pt", .boxGobletSquat), ("pt", .splitSquatStepUp), ("pt", .reverseLunge):
            return "Tronco ereto, joelho alinhado e empurre firme pelo calcanhar da frente."
        case ("pt", .uprightBikeDrive), ("pt", .cardioStepMarch):
            return "Postura alta, ombros soltos e cadência constante sem impacto."
        case ("pt", _):
            return "Mantenha a coluna neutra, abdômen firme e respiração fluida em cada repetição."

        default:
            return "Maintain neutral spine, crisp alignment, and exhale smoothly on effort."
        }
    }

    public static func halfwayPhrase(
        segment: RaceSegmentPlan,
        cumulativeDelta: TimeInterval,
        style: CoachVoiceStyle,
        languageCode: String
    ) -> String {
        let lang = normalizedLangCode(languageCode)
        let delta = Int(cumulativeDelta.rounded())
        if style == .minimalTelemetry {
            switch lang {
            case "es": return "Mitad de \(segment.title)."
            case "de": return "Halbzeit bei \(segment.title)."
            case "fr": return "Mi-parcours, \(segment.title)."
            case "pt": return "Metade de \(segment.title)."
            default: return "Halfway through \(segment.title)."
            }
        }
        let status = deltaPhrase(deltaSec: delta, lang: lang)
        switch lang {
        case "es":
            return style == .highEnergyPacer
                ? "¡Mitad de \(segment.title)! Ritmo firme y respiración fluida. \(status)"
                : "Mitad de \(segment.title). Mantén el control y suelta tensión. \(status)"
        case "de":
            return "Hälfte von \(segment.title) geschafft. Ruhiger Atem, sauber weiter. \(status)"
        case "fr":
            return "Mi-parcours sur \(segment.title). Reste fluide et régulier. \(status)"
        case "pt":
            return "Metade de \(segment.title). Mantenha o ritmo fluido e controlado. \(status)"
        default:
            return style == .highEnergyPacer
                ? "Halfway through \(segment.title)! Keep turning over cleanly. \(status)"
                : "Halfway through \(segment.title). Stay relaxed and keep cadence steady. \(status)"
        }
    }

    public static func tenSecondWarningPhrase(
        nextSegment: RaceSegmentPlan?,
        style: CoachVoiceStyle,
        languageCode: String
    ) -> String {
        let lang = normalizedLangCode(languageCode)
        switch (lang, nextSegment) {
        case ("es", .some(let next)): return "Diez segundos. Siguiente: \(next.title)."
        case ("es", .none): return "Diez segundos para terminar."
        case ("de", .some(let next)): return "Noch zehn Sekunden. Als Nächstes: \(next.title)."
        case ("de", .none): return "Noch zehn Sekunden bis ins Ziel."
        case ("fr", .some(let next)): return "Dix secondes. Ensuite : \(next.title)."
        case ("fr", .none): return "Dix secondes avant la fin."
        case ("pt", .some(let next)): return "Dez segundos. A seguir: \(next.title)."
        case ("pt", .none): return "Dez segundos para terminar."
        case (_, .some(let next)): return "Ten seconds. Next up: \(next.title)."
        case (_, .none): return "Ten seconds to finish."
        }
    }

    public static func finishPhrase(
        totalSeconds: TimeInterval,
        style: CoachVoiceStyle,
        languageCode: String
    ) -> String {
        let lang = normalizedLangCode(languageCode)
        let dur = spokenDuration(totalSeconds, lang: lang)
        switch lang {
        case "es": return "Sesión completada en \(dur). Gran trabajo."
        case "de": return "Einheit beendet in \(dur). Starke Leistung."
        case "fr": return "Séance terminée en \(dur). Bravo."
        case "pt": return "Treino concluído em \(dur). Excelente trabalho."
        default: return "Session complete in \(dur). Strong execution."
        }
    }

    // MARK: - Private Helpers

    private static func deltaPhrase(deltaSec: Int, lang: String) -> String {
        if abs(deltaSec) < 3 {
            switch lang {
            case "es": return "En ritmo objetivo."
            case "de": return "Genau im Zieltempo."
            case "fr": return "Sur l'allure cible."
            case "pt": return "Exatamente no ritmo."
            default: return "Right on target pace."
            }
        }
        let absVal = abs(deltaSec)
        let ahead = deltaSec < 0
        switch lang {
        case "es":
            return ahead ? "\(absVal) segundos abajo del plan." : "\(absVal) segundos sobre el plan."
        case "de":
            return ahead ? "\(absVal) Sekunden vor dem Plan." : "\(absVal) Sekunden hinter dem Plan."
        case "fr":
            return ahead ? "\(absVal) secondes d'avance." : "\(absVal) secondes de retard."
        case "pt":
            return ahead ? "\(absVal) segundos à frente." : "\(absVal) segundos atrás."
        default:
            return ahead ? "\(absVal) seconds ahead." : "\(absVal) seconds behind."
        }
    }

    private static func shockDirectiveText(
        strategy: CompromisedRunSplitStrategy,
        lang: String,
        style: CoachVoiceStyle,
        useMetric: Bool
    ) -> String {
        let distEn = useMetric ? "three hundred meters" : "zero point two miles"
        let distEs = useMetric ? "trescientos metros" : "cero punto dos millas"
        let distDe = useMetric ? "dreihundert Meter" : "null komma zwei Meilen"
        let distFr = useMetric ? "trois cents mètres" : "zéro virgule deux miles"
        let distPt = useMetric ? "trezentos metros" : "zero vírgula dois milhas"
        if let prev = strategy.precedingStation {
            switch lang {
            case "es":
                return "Primeros \(distEs) de ajuste tras \(prev.shortName): pasos cortos y suelta piernas."
            case "de":
                return "Erste \(distDe) locker nach \(prev.shortName), Frequenz hoch halten."
            case "fr":
                return "\(distFr.capitalized) d'adaptation après \(prev.shortName), foulées courtes."
            case "pt":
                return "Primeiros \(distPt) leves após \(prev.shortName), solte as pernas."
            default:
                return style == .technicalForm
                    ? "First \(distEn) shock absorber after \(prev.shortName): quick cadence, upright ribs."
                    : "First \(distEn) after \(prev.shortName): keep steps quick and let legs clear."
            }
        } else {
            switch lang {
            case "es": return "Primeros \(distEs) controlados para cuidar el cierre."
            case "de": return "Erste \(distDe) kontrolliert anlaufen."
            case "fr": return "Contrôle les premiers \(distFr) sans partir trop vite."
            case "pt": return "Controle os primeiros \(distPt) para correr forte no final."
            default: return "Hold back slightly over the first \(distEn) for strong late splits."
            }
        }
    }
}
