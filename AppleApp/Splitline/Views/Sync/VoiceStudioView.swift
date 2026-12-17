import SwiftUI
import SplitlineCore

struct VoiceStudioView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss

    var isModal: Bool = false
    @State private var showAppleFallbackPicker = false
    @State private var packPendingDelete: NeuralPackKind?

    private var neuralService: OnDeviceNeuralVoiceService {
        appState.voiceCoach.neuralService
    }

    private var activeLanguageCode: String {
        appState.appLanguage.speechLanguageCode
    }

    private var recommendedPack: NeuralPackKind? {
        neuralService.recommendedPack(
            for: activeLanguageCode,
            preference: appState.neuralVoiceBackend
        )
    }

    private var orderedPacks: [NeuralPackKind] {
        let langPack = NeuralPackKind.kokoroPack(for: activeLanguageCode)
        var list: [NeuralPackKind] = []
        if OnDeviceNeuralVoiceService.isKokoroBnnsRiskOS {
            list.append(.supertonicMultilingual)
            if let langPack { list.append(langPack) }
        } else {
            if let langPack { list.append(langPack) }
            list.append(.supertonicMultilingual)
        }
        for pack in NeuralPackKind.allCases where !list.contains(pack) {
            list.append(pack)
        }
        return list
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                activeVoiceHeroCard
                personaGallerySection
                offlinePacksSection
                deliveryAndStyleCard
                appleFallbackSection
                storageFooterCard
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(SplitlineTheme.obsidian.ignoresSafeArea())
        .navigationTitle(L10n.t("Voice Studio", locale: locale))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isModal {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("Done", locale: locale)) {
                        dismiss()
                    }
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
        }
        .onAppear {
            neuralService.refreshPackStates()
            neuralService.refreshStorageMetrics()
        }
        .confirmationDialog(
            L10n.t("Delete Offline Voice Pack?", locale: locale),
            isPresented: Binding(
                get: { packPendingDelete != nil },
                set: { if !$0 { packPendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let pack = packPendingDelete {
                Button(L10n.t("Delete Pack", locale: locale), role: .destructive) {
                    packPendingDelete = nil
                    Task { await neuralService.deletePack(pack) }
                }
            }
            Button(L10n.t("Cancel", locale: locale), role: .cancel) {
                packPendingDelete = nil
            }
        } message: {
            if let pack = packPendingDelete {
                Text("\(pack.displayName) (\(pack.estimatedSizeLabel))")
            }
        }
    }

    // MARK: - Active Neural Voice Hero

    private var activeVoiceHeroCard: some View {
        let persona = appState.activeNeuralPersona
        let packReady = neuralService.isAnyNeuralPackReady(
            for: activeLanguageCode,
            preference: appState.neuralVoiceBackend
        )
        let activeBadge: String = {
            if appState.voiceCoach.isSpeaking {
                return appState.voiceCoach.activeEngineUsed.rawValue
            }
            if packReady, let rec = recommendedPack {
                return rec.shortBadge
            }
            return appState.neuralVoiceBackend == .appleSystemOnly ? "APPLE" : "FALLBACK READY"
        }()

        return ChronoPanel(accentBorder: appState.voiceCoach.isSpeaking ? SplitlineTheme.cyan : nil) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill((packReady ? SplitlineTheme.cyan : SplitlineTheme.volt).opacity(0.16))
                            .frame(width: 48, height: 48)
                        Image(systemName: appState.voiceCoach.isSpeaking ? "waveform" : "waveform.circle.fill")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(packReady ? SplitlineTheme.cyan : SplitlineTheme.volt)
                            .symbolEffect(.variableColor.iterative, isActive: appState.voiceCoach.isSpeaking)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        MicroLabel("ACTIVE COACH VOICE", color: packReady ? SplitlineTheme.cyan : SplitlineTheme.volt)
                        HStack(spacing: 6) {
                            Text(persona.displayName)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                            Text("·")
                                .foregroundStyle(SplitlineTheme.slate)
                            Text(persona.roleTag)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(SplitlineTheme.slate)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }

                    Spacer(minLength: 4)

                    Text(L10n.t(activeBadge, locale: locale))
                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(packReady ? SplitlineTheme.mint : SplitlineTheme.amber)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill((packReady ? SplitlineTheme.mint : SplitlineTheme.amber).opacity(0.14))
                        )
                }

                Text(persona.description)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        HardwareVoltButton(
                            title: appState.voiceCoach.isSpeaking
                                ? L10n.t("Stop Preview", locale: locale)
                                : L10n.t("Preview Coach Voice", locale: locale),
                            systemImage: appState.voiceCoach.isSpeaking ? "stop.fill" : "play.fill"
                        ) {
                            if appState.voiceCoach.isSpeaking {
                                appState.voiceCoach.stopSpeaking()
                            } else {
                                appState.previewCoachVoice()
                            }
                        }

                        if !packReady, let rec = recommendedPack {
                            HardwareGhostButton(
                                title: L10n.t("Get Neural Pack", locale: locale),
                                systemImage: "arrow.down.circle",
                                tint: SplitlineTheme.cyan
                            ) {
                                Task { await neuralService.downloadPack(rec) }
                            }
                        }
                    }

                    VStack(spacing: 8) {
                        HardwareVoltButton(
                            title: appState.voiceCoach.isSpeaking
                                ? L10n.t("Stop Preview", locale: locale)
                                : L10n.t("Preview Coach Voice", locale: locale),
                            systemImage: appState.voiceCoach.isSpeaking ? "stop.fill" : "play.fill"
                        ) {
                            if appState.voiceCoach.isSpeaking {
                                appState.voiceCoach.stopSpeaking()
                            } else {
                                appState.previewCoachVoice()
                            }
                        }

                        if !packReady, let rec = recommendedPack {
                            HardwareGhostButton(
                                title: L10n.t("Get Neural Pack", locale: locale),
                                systemImage: "arrow.down.circle",
                                tint: SplitlineTheme.cyan
                            ) {
                                Task { await neuralService.downloadPack(rec) }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 6-Persona Gallery

    private var personaGallerySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                MicroLabel("STUDIO PERSONAS", color: SplitlineTheme.chalk)
                Spacer()
                Text(appState.appLanguage.displayName)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.slate)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(NeuralVoicePersona.allPersonas) { persona in
                    let isSelected = appState.selectedNeuralPersonaID == persona.id
                    personaCard(persona, isSelected: isSelected)
                }
            }
        }
    }

    private func personaCard(_ persona: NeuralVoicePersona, isSelected: Bool) -> some View {
        ChronoPanel(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(persona.displayName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                            Text(persona.accentLabel)
                                .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(SplitlineTheme.cyan.opacity(0.14)))
                        }
                        Text(persona.roleTag)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(isSelected ? SplitlineTheme.volt : SplitlineTheme.slate)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    Spacer(minLength: 4)
                    Button {
                        appState.selectedNeuralPersonaID = persona.id
                        appState.coachVoiceTimbre = persona.timbreHint
                        appState.persist()
                        appState.previewNeuralPersona(persona, style: appState.coachVoiceStyle)
                    } label: {
                        Image(systemName: "play.circle.fill")
                            .font(.title3)
                            .foregroundStyle(isSelected ? SplitlineTheme.volt : SplitlineTheme.cyan)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Preview \(persona.displayName)")
                }

                Text(persona.description)
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack {
                    Text(persona.recommendedStyle.badge)
                        .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                        .foregroundStyle(SplitlineTheme.slate)
                    Spacer()
                    if isSelected {
                        Label("Selected", systemImage: "checkmark.circle.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.volt)
                            .labelStyle(.iconOnly)
                    }
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .frame(maxHeight: .infinity)
        .overlay(
            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.lg, style: .continuous)
                .stroke(isSelected ? SplitlineTheme.volt : Color.clear, lineWidth: 1.5)
        )
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(persona.displayName), \(persona.roleTag)")
        .accessibilityValue(isSelected ? L10n.t("Selected", locale: locale) : "")
        .accessibilityAddTraits(.isButton)
        .onTapGesture {
            appState.selectedNeuralPersonaID = persona.id
            appState.coachVoiceTimbre = persona.timbreHint
            appState.persist()
        }
    }

    // MARK: - Offline Neural Packs

    private var offlinePacksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            MicroLabel("OFFLINE NEURAL VOICE PACKS", color: SplitlineTheme.cyan)

            if OnDeviceNeuralVoiceService.isKokoroBnnsRiskOS {
                ChronoPanel(padding: 12) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "shield.checkmark.fill")
                            .foregroundStyle(SplitlineTheme.mint)
                        Text("On this iOS version, Supertonic-3 (44.1 kHz) is automatically prioritized for maximum Neural Engine stability across all 5 languages.")
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                    }
                }
            }

            ChronoPanel {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(orderedPacks.enumerated()), id: \.element.id) { idx, pack in
                        if idx > 0 {
                            HairlineDivider()
                        }
                        packRow(pack, isRecommended: pack == recommendedPack)
                    }
                }
            }
        }
    }

    private func packRow(_ pack: NeuralPackKind, isRecommended: Bool) -> some View {
        let packState = neuralService.state(for: pack)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(pack.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.chalk)
                        if isRecommended {
                            Text("RECOMMENDED")
                                .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                                .foregroundStyle(SplitlineTheme.volt)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(SplitlineTheme.volt.opacity(0.14)))
                        }
                    }
                    Text("\(pack.supportedLanguagesSummary) · \(pack.estimatedSizeLabel)")
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                }

                Spacer()

                switch packState {
                case .notDownloaded:
                    if pack.kokoroVariant != nil && OnDeviceNeuralVoiceService.isKokoroBnnsRiskOS {
                        Text(L10n.t("USE SUPERTONIC", locale: locale))
                            .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                            .foregroundStyle(SplitlineTheme.slate)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(SplitlineTheme.surfaceElevated))
                    } else {
                        Button {
                            Task { await neuralService.downloadPack(pack) }
                        } label: {
                            Label(L10n.t("Download", locale: locale), systemImage: "arrow.down.circle.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.obsidian)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(SplitlineTheme.cyan))
                        }
                        .buttonStyle(.plain)
                    }

                case .downloading:
                    ProgressView()
                        .tint(SplitlineTheme.cyan)

                case .ready:
                    HStack(spacing: 8) {
                        Text(L10n.t("READY", locale: locale))
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            .foregroundStyle(SplitlineTheme.mint)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(SplitlineTheme.mint.opacity(0.14)))

                        Button(role: .destructive) {
                            packPendingDelete = pack
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.ember)
                                .frame(width: 34, height: 34)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Delete \(pack.displayName)")
                    }

                case .failed:
                    Button {
                        Task { await neuralService.downloadPack(pack) }
                    } label: {
                        Text(L10n.t("Retry", locale: locale))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.obsidian)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(SplitlineTheme.amber))
                    }
                    .buttonStyle(.plain)
                }
            }

            if case .downloading(let progress, let label) = packState {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: progress)
                        .tint(SplitlineTheme.cyan)
                    HStack {
                        Text(label)
                        Spacer()
                        Text("\(Int((progress * 100).rounded()))%")
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                    }
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)
                }
            } else if case .failed(let message) = packState {
                Text(message)
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.ember)
            }
        }
    }

    // MARK: - Delivery & Engine Routing

    private var deliveryAndStyleCard: some View {
        @Bindable var state = appState

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("DELIVERY & ENGINE", color: SplitlineTheme.volt)

                Menu {
                    ForEach(NeuralVoiceBackendPreference.allCases) { pref in
                        Button {
                            appState.neuralVoiceBackend = pref
                            appState.persist()
                        } label: {
                            Label(
                                pref.displayName,
                                systemImage: appState.neuralVoiceBackend == pref ? "checkmark" : "waveform"
                            )
                        }
                    }
                } label: {
                    HStack {
                        Text("Synthesis Engine")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text(appState.neuralVoiceBackend.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.cyan)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(SplitlineTheme.slate)
                    }
                }

                Text(appState.neuralVoiceBackend.summary)
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)

                HairlineDivider()

                Menu {
                    ForEach(CoachVoiceStyle.allCases) { style in
                        Button {
                            appState.coachVoiceStyle = style
                            appState.persist()
                        } label: {
                            Label(
                                style.displayName,
                                systemImage: appState.coachVoiceStyle == style ? "checkmark" : style.systemImage
                            )
                        }
                    }
                } label: {
                    HStack {
                        Text("Coaching Style")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text(appState.coachVoiceStyle.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.volt)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(SplitlineTheme.slate)
                    }
                }

                HairlineDivider()

                Toggle("Hands-Free Voice Default", isOn: $state.voiceCoachEnabledDefault)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
                    .tint(SplitlineTheme.volt)
                    .onChange(of: appState.voiceCoachEnabledDefault) { _, _ in appState.persist() }

                Toggle("Station Cadence Metronome", isOn: $state.cadenceMetronomeEnabled)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
                    .tint(SplitlineTheme.cyan)
                    .onChange(of: appState.cadenceMetronomeEnabled) { _, _ in appState.persist() }

                Toggle("Compromised 300m Reset Cues", isOn: $state.compromised300mCuesEnabled)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
                    .tint(SplitlineTheme.mint)
                    .onChange(of: appState.compromised300mCuesEnabled) { _, _ in appState.persist() }
            }
        }
    }

    // MARK: - Apple System Fallback Picker

    private var appleFallbackSection: some View {
        let appleVoices = appState.voiceCoach.availableVoices(for: activeLanguageCode)
        let currentFallbackLabel = appleVoices.first(where: { $0.id == appState.selectedVoiceIdentifier })?.displayLabel
            ?? "Auto Best iOS Voice"

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                DisclosureGroup(isExpanded: $showAppleFallbackPicker) {
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            appState.selectedVoiceIdentifier = nil
                            appState.persist()
                        } label: {
                            HStack {
                                Text("Auto Best iOS Voice")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                Spacer()
                                if appState.selectedVoiceIdentifier == nil {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(SplitlineTheme.volt)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)

                        ForEach(appleVoices.prefix(12)) { option in
                            HairlineDivider()
                            Button {
                                appState.selectedVoiceIdentifier = option.id
                                appState.persist()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(option.name)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(SplitlineTheme.chalk)
                                        Text("\(option.qualityTier.badge) · \(option.genderLabel)")
                                            .font(.caption2)
                                            .foregroundStyle(SplitlineTheme.slate)
                                    }
                                    Spacer()
                                    if appState.selectedVoiceIdentifier == option.id {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(SplitlineTheme.volt)
                                    }
                                }
                                .padding(.vertical, 3)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 8)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Apple Fallback Voice")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Text(currentFallbackLabel)
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                        }
                        Spacer()
                    }
                }
                .tint(SplitlineTheme.cyan)
            }
        }
    }

    // MARK: - Storage Footer

    private var storageFooterCard: some View {
        let packsMB = Double(neuralService.installedModelsByteCount) / (1024.0 * 1024.0)
        let cacheMB = Double(neuralService.cachedClipsByteCount) / (1024.0 * 1024.0)

        return ChronoPanel(padding: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    MicroLabel("ON-DEVICE STORAGE", color: SplitlineTheme.slate)
                    Text(String(format: "Packs: %.1f MB · Audio Cache: %.1f MB", packsMB, cacheMB))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(SplitlineTheme.chalk)
                }
                Spacer()
                if neuralService.cachedClipsByteCount > 0 {
                    Button("Clear Cache") {
                        neuralService.clearAudioCache()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.cyan)
                }
            }
        }
    }
}
