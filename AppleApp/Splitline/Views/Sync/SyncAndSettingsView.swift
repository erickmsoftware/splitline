import SwiftUI
import SplitlineCore
import UniformTypeIdentifiers

struct SyncAndSettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.locale) private var locale

    private var neuralService: OnDeviceNeuralVoiceService {
        appState.voiceCoach.neuralService
    }

    private var voiceStudioSubtitle: String {
        let langCode = appState.appLanguage.speechLanguageCode
        let packReady = neuralService.isAnyNeuralPackReady(
            for: langCode,
            preference: appState.neuralVoiceBackend
        )
        let rec = neuralService.recommendedPack(
            for: langCode,
            preference: appState.neuralVoiceBackend
        )
        let engineLabel = packReady ? (rec?.shortBadge ?? "NEURAL") : "APPLE FALLBACK"
        return "\(appState.activeNeuralPersona.displayName) · \(engineLabel)"
    }

    private var watchSyncSubtitle: String {
        if let garminName = appState.garminBridge.pairedDeviceName {
            return garminName
        }
        if appState.watchConnectivity.isPaired {
            return appState.watchConnectivity.isReachable ? "Apple Watch Ready" : "Apple Watch Paired"
        }
        return "Garmin · Apple Watch · Health"
    }

    private var raceProfileSubtitle: String {
        let p = appState.profile
        return "\(p.division.shortCode) · \(p.useMetricUnits ? "KM/KG" : "MI/LB")"
    }

    private var appVersionLabel: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.2"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Splitline v\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    membershipSummaryCard

                    settingsSection(title: "VOICE & COACHING") {
                        NavigationLink {
                            VoiceStudioView()
                        } label: {
                            settingsNavRow(
                                icon: "waveform.circle.fill",
                                tint: SplitlineTheme.cyan,
                                title: L10n.t("Voice Studio", locale: locale),
                                subtitle: voiceStudioSubtitle,
                                badge: neuralService.isAnyNeuralPackReady(
                                    for: appState.appLanguage.speechLanguageCode,
                                    preference: appState.neuralVoiceBackend
                                ) ? "NEURAL" : nil
                            )
                        }
                        .buttonStyle(.plain)

                        HairlineDivider()

                        NavigationLink {
                            SettingsCoachingPrefsView()
                        } label: {
                            settingsNavRow(
                                icon: "figure.strengthtraining.traditional",
                                tint: SplitlineTheme.volt,
                                title: L10n.t("Coaching & Language", locale: locale),
                                subtitle: "\(appState.appLanguage.shortBadge) · \(appState.profile.experienceLevel.localizedDisplayName(locale: locale)) · \(appState.weeklyWorkoutTarget)×/wk",
                                badge: nil
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    settingsSection(title: "DEVICES & HEALTH") {
                        NavigationLink {
                            SettingsWatchSyncView()
                        } label: {
                            settingsNavRow(
                                icon: "applewatch.and.arrow.forward",
                                tint: SplitlineTheme.mint,
                                title: L10n.t("Watches & Apple Health", locale: locale),
                                subtitle: watchSyncSubtitle,
                                badge: appState.profile.watchEcosystem.shortLabel
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    settingsSection(title: "RACE PROFILE & PHYSIOLOGY") {
                        NavigationLink {
                            SettingsRaceAndUnitsView()
                        } label: {
                            settingsNavRow(
                                icon: "stopwatch.fill",
                                tint: SplitlineTheme.amber,
                                title: L10n.t("Race Profile, Body & Units", locale: locale),
                                subtitle: raceProfileSubtitle,
                                badge: SplitlineFormatters.formatClock(
                                    appState.profile.goalFinishSeconds,
                                    alwaysIncludeHours: appState.profile.goalFinishSeconds >= 3600
                                )
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    settingsSection(title: "BACKUP & ADVANCED") {
                        NavigationLink {
                            SettingsDataAndBackupView()
                        } label: {
                            settingsNavRow(
                                icon: "icloud.fill",
                                tint: SplitlineTheme.slate,
                                title: L10n.t("iCloud, Backups & Gemini AI", locale: locale),
                                subtitle: "\(appState.cloudSync.statusLabel) · \(appState.sessions.count) sessions",
                                badge: nil
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    settingsSection(title: L10n.t("LEGAL & SUPPORT", locale: locale)) {
                        HStack(spacing: 14) {
                            if let termsURL = URL(string: "https://erickmsoftware.github.io/splitline/terms.html") {
                                Link(L10n.t("Terms of Use", locale: locale), destination: termsURL)
                            }
                            if let privacyURL = URL(string: "https://erickmsoftware.github.io/splitline/privacy.html") {
                                Link(L10n.t("Privacy Policy", locale: locale), destination: privacyURL)
                            }
                            if let supportURL = URL(string: "https://erickmsoftware.github.io/splitline/support.html") {
                                Link(L10n.t("Support", locale: locale), destination: supportURL)
                            }
                            Spacer()
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.cyan)
                    }

                    HStack {
                        Text(appVersionLabel)
                        Spacer()
                        Text("\(appState.sessions.count) logged sessions")
                    }
                    .font(.caption2.monospaced())
                    .foregroundStyle(SplitlineTheme.slate)
                    .padding(.horizontal, 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle(L10n.t("Settings", locale: locale))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var membershipSummaryCard: some View {
        ChronoPanel(padding: 14) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        MicroLabel("SPLITLINE PRO", color: SplitlineTheme.volt)
                        Text(appState.storeKit.effectiveProAccess ? "ACTIVE" : "FREE")
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            .foregroundStyle(appState.storeKit.effectiveProAccess ? SplitlineTheme.mint : SplitlineTheme.amber)
                    }
                    Text(appState.profile.targetRaceName)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .lineLimit(1)
                    Text(appState.storeKit.effectiveProAccess
                         ? "Neural audio coach, Drift analytics & watch sync unlocked"
                         : "Upgrade for full pacing & unlimited watch sync")
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                Button {
                    appState.showingPaywall = true
                } label: {
                    Text(appState.storeKit.effectiveProAccess ? "Manage" : "Upgrade")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SplitlineTheme.obsidian)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(SplitlineTheme.volt))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func settingsSection<Content: View>(
        title: String,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            MicroLabel(title, color: SplitlineTheme.slate)
                .padding(.horizontal, 4)
            ChronoPanel(padding: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    content()
                }
            }
        }
    }

    private func settingsNavRow(
        icon: String,
        tint: Color,
        title: String,
        subtitle: String,
        badge: String?
    ) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(tint.opacity(0.16))
                .frame(width: 34, height: 34)
                .overlay(
                    Image(systemName: icon)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(tint)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            if let badge {
                Text(badge)
                    .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(tint.opacity(0.14)))
            }

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(SplitlineTheme.slate)
        }
        .contentShape(Rectangle())
    }
}

// MARK: - 1. Coaching, Language & Equipment Prefs

private struct SettingsCoachingPrefsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.locale) private var locale

    var body: some View {
        @Bindable var state = appState

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ChronoPanel {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            MicroLabel("LANGUAGE & REGION", color: SplitlineTheme.cyan)
                            Spacer()
                            Text("\(appState.appLanguage.flag) \(appState.appLanguage.shortBadge)")
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.volt)
                        }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 8)], spacing: 8) {
                            ForEach(SplitlineLanguage.allCases) { lang in
                                let selected = appState.appLanguage == lang
                                Button {
                                    appState.setAppLanguage(lang)
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(lang.flag)
                                        Text(lang.displayName)
                                            .font(.caption.weight(.semibold))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 8)
                                    .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                    .background(selected ? SplitlineTheme.volt : SplitlineTheme.surfaceElevated)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                ChronoPanel {
                    VStack(alignment: .leading, spacing: 12) {
                        MicroLabel("TRAINING MODE & GUIDANCE", color: SplitlineTheme.volt)

                        Picker("Coaching Mode", selection: $state.profile.trainingMode) {
                            ForEach(TrainingMode.allCases) { mode in
                                Text(mode.shortBadge).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: appState.profile.trainingMode) { _, _ in
                            appState.rebuildPlanAndLoad()
                        }

                        HairlineDivider()

                        Toggle("Guided Beginner Mode", isOn: $state.guidedModeEnabled)
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                            .tint(SplitlineTheme.volt)
                            .onChange(of: appState.guidedModeEnabled) { _, enabled in
                                if enabled {
                                    appState.dismissedStarterCard = false
                                }
                                appState.persist()
                            }

                        HairlineDivider()

                        Menu {
                            ForEach(AthleteExperienceLevel.allCases) { level in
                                Button(level.localizedDisplayName(locale: locale)) {
                                    appState.setExperienceLevel(level)
                                }
                            }
                        } label: {
                            HStack {
                                Text("Experience Tier")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text(appState.profile.experienceLevel.localizedDisplayName(locale: locale))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.volt)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }

                        HairlineDivider()

                        Stepper(
                            value: Binding(
                                get: { appState.weeklyWorkoutTarget },
                                set: { appState.setWeeklyWorkoutTarget($0) }
                            ),
                            in: 2...7
                        ) {
                            HStack {
                                Text("Weekly Training Goal")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text("\(appState.weeklyWorkoutTarget) / WK")
                                    .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.volt)
                            }
                        }

                        HairlineDivider()

                        Toggle(
                            "Training Reminders (\(appState.weeklyWorkoutTarget)×/wk)",
                            isOn: Binding(
                                get: { appState.trainingReminderEnabled },
                                set: { enabled in
                                    appState.updateTrainingReminder(enabled: enabled, hour: appState.trainingReminderHour)
                                }
                            )
                        )
                        .font(.subheadline)
                        .foregroundStyle(SplitlineTheme.slate)
                        .tint(SplitlineTheme.volt)

                        if appState.trainingReminderEnabled {
                            HairlineDivider()
                            Stepper(
                                value: Binding(
                                    get: { appState.trainingReminderHour },
                                    set: { hour in
                                        appState.updateTrainingReminder(enabled: true, hour: hour)
                                    }
                                ),
                                in: 5...21
                            ) {
                                HStack {
                                    Text("Reminder Time")
                                        .font(.subheadline)
                                        .foregroundStyle(SplitlineTheme.slate)
                                    Spacer()
                                    Text(String(format: "%02d:00", appState.trainingReminderHour))
                                        .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                }
                            }
                        }
                    }
                }

                ChronoPanel {
                    VStack(alignment: .leading, spacing: 12) {
                        MicroLabel("EQUIPMENT & GLOSSARY", color: SplitlineTheme.mint)

                        Button {
                            appState.showingEquipmentSheet = true
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Gym Equipment & Joint Swaps")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                    Text(appState.profile.activeJointFlags.isEmpty
                                         ? "Standard movement swaps active"
                                         : "\(appState.profile.activeJointFlags.count) joint-safe override(s) active")
                                        .font(.caption2)
                                        .foregroundStyle(SplitlineTheme.slate)
                                }
                                Spacer()
                                Text(appState.profile.equipmentProfile.shortBadge)
                                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                                Image(systemName: "chevron.right")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }
                        .buttonStyle(.plain)

                        HairlineDivider()

                        HardwareGhostButton(title: "Open Quick Guide & Glossary", systemImage: "questionmark.circle", tint: SplitlineTheme.cyan) {
                            appState.showingGlossary = true
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(SplitlineTheme.obsidian.ignoresSafeArea())
        .navigationTitle(L10n.t("Coaching & Language", locale: locale))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 2. Watch Sync & Apple Health

private struct SettingsWatchSyncView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.locale) private var locale
    @State private var showingFITImporter = false
    @State private var exportedShareURL: URL?
    @State private var showGarminSyncHelp = false

    private var syncTimestampLabel: String {
        if let pushed = appState.garminBridge.lastPushSucceededAt {
            return pushed.formatted(date: .omitted, time: .shortened)
        }
        if let apple = appState.watchConnectivity.lastSyncDate {
            return apple.formatted(date: .omitted, time: .shortened)
        }
        return "Ready"
    }

    var body: some View {
        @Bindable var state = appState
        let plan = appState.activePlan

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ChronoPanel {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            MicroLabel("WATCH ALERTS & ECOSYSTEM", color: SplitlineTheme.volt)
                            Spacer()
                            Text(appState.profile.watchEcosystem.shortLabel)
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }

                        Picker("Primary Watch", selection: $state.profile.watchEcosystem) {
                            ForEach(WatchEcosystemPreference.allCases) { eco in
                                Text(eco.shortLabel).tag(eco)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: appState.profile.watchEcosystem) { _, _ in
                            appState.persist()
                        }

                        HairlineDivider()

                        HStack {
                            Text("Pre-Roxzone Alert")
                                .font(.subheadline)
                                .foregroundStyle(SplitlineTheme.slate)
                            Spacer()
                            Text("\(appState.roxAlertSeconds)s alert")
                                .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }

                        Stepper(
                            value: Binding(
                                get: { appState.roxAlertSeconds },
                                set: { newVal in
                                    appState.roxAlertSeconds = newVal
                                    appState.rebuildPlanAndLoad()
                                }
                            ),
                            in: 10...60,
                            step: 5
                        ) {
                            Text("Transition warning lead time")
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.slate)
                        }

                        HairlineDivider()

                        Toggle("On-Watch Coaching Alerts", isOn: $state.watchCoachEnabled)
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                            .tint(SplitlineTheme.volt)
                            .onChange(of: appState.watchCoachEnabled) { _, _ in
                                appState.rebuildPlanAndLoad()
                            }

                        Toggle("Auto-Sync Plan Changes", isOn: $state.autoSyncWatches)
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                            .tint(SplitlineTheme.volt)
                            .onChange(of: appState.autoSyncWatches) { _, _ in
                                appState.persist()
                            }
                    }
                }

                ChronoPanel {
                    VStack(alignment: .leading, spacing: 12) {
                        MicroLabel("ACTIVE PLAN SYNC", color: SplitlineTheme.mint)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("\(plan.format.shortLabel(useMetric: appState.profile.useMetricUnits)) · \(plan.division.shortCode)")
                                    .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.volt)
                                Spacer()
                                Text("\(SplitlineFormatters.formatClock(plan.goalSeconds, alwaysIncludeHours: plan.goalSeconds >= 3600)) · \(plan.segments.count) STG")
                                    .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                            }
                            HStack {
                                Text("Includes \(appState.profile.useMetricUnits ? "Metric" : "Imperial") · \(appState.roxAlertSeconds)s Rox · Coach \(appState.watchCoachEnabled ? "ON" : "OFF")")
                                    .font(.caption2)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text(syncTimestampLabel)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.mint)
                            }
                        }
                        .padding(10)
                        .background(SplitlineTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        HardwareVoltButton(
                            title: appState.garminBridge.isPushing ? "Syncing to Watches..." : "Sync Active Plan to Watch",
                            systemImage: "arrow.triangle.2.circlepath"
                        ) {
                            appState.syncPlanToWatches()
                        }

                        HairlineDivider()

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Circle()
                                    .fill(appState.garminBridge.isDeviceReadyForMessaging ? SplitlineTheme.mint : (appState.garminBridge.pairedDeviceName != nil ? SplitlineTheme.cyan : SplitlineTheme.amber))
                                    .frame(width: 8, height: 8)
                                Text("Garmin Connect IQ")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                if appState.profile.watchEcosystem == .garmin || appState.profile.watchEcosystem == .both {
                                    primaryWatchBadge
                                }
                                Spacer()
                                Text("\(appState.garminBridge.lastSyncPacketSizeBytes) B")
                                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                            }

                            HStack {
                                Text("Status")
                                    .font(.caption)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text(appState.garminBridge.statusText)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                            }

                            HStack(spacing: 8) {
                                HardwareGhostButton(
                                    title: appState.garminBridge.pairedDeviceName.map { "Switch: \($0)" } ?? "Pair Garmin",
                                    systemImage: "antenna.radiowaves.left.and.right",
                                    tint: appState.garminBridge.isConnectIQSDKLinked ? SplitlineTheme.volt : SplitlineTheme.cyan
                                ) {
                                    if !appState.garminBridge.showDeviceSelection() {
                                        appState.showToast("Garmin Connect IQ pairing not ready — use Export Packet or check Bluetooth")
                                    }
                                }

                                if appState.garminBridge.pairedDeviceName != nil {
                                    HardwareGhostButton(title: "Push CIQ", systemImage: "paperplane", tint: SplitlineTheme.mint) {
                                        appState.garminBridge.sendPlanWirelessly(
                                            for: appState.adaptedActivePlan,
                                            useMetric: appState.profile.useMetricUnits,
                                            roxAlertSeconds: appState.roxAlertSeconds,
                                            coachEnabled: appState.watchCoachEnabled,
                                            mode: "race",
                                            label: appState.adaptedActivePlan.format.shortLabel(useMetric: appState.profile.useMetricUnits),
                                            z5Bpm: appState.watchZ5ThresholdBPM
                                        )
                                    }
                                }
                            }

                            HStack(spacing: 8) {
                                HardwareGhostButton(title: "Import .FIT", systemImage: "square.and.arrow.down") {
                                    showingFITImporter = true
                                }
                                HardwareGhostButton(title: "Export Packet", systemImage: "doc.badge.arrow.up") {
                                    exportedShareURL = appState.garminBridge.exportSyncPacketFile(
                                        for: appState.adaptedActivePlan,
                                        useMetric: appState.profile.useMetricUnits,
                                        roxAlertSeconds: appState.roxAlertSeconds,
                                        coachEnabled: appState.watchCoachEnabled,
                                        z5Bpm: appState.watchZ5ThresholdBPM
                                    )
                                }
                            }

                            if appState.garminBridge.pairedDeviceName != nil {
                                HardwareGhostButton(
                                    title: "Unpair Garmin Watch",
                                    systemImage: "xmark.circle",
                                    tint: SplitlineTheme.ember
                                ) {
                                    appState.garminBridge.disconnectDevice()
                                    appState.showToast("Garmin watch unpaired")
                                }
                            }

                            Button {
                                withAnimation(.snappy(duration: 0.2)) {
                                    showGarminSyncHelp.toggle()
                                }
                            } label: {
                                HStack {
                                    Text("Troubleshooting Garmin BLE Sync?")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(SplitlineTheme.cyan)
                                    Spacer()
                                    Image(systemName: showGarminSyncHelp ? "chevron.up" : "chevron.down")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(SplitlineTheme.cyan)
                                }
                            }
                            .buttonStyle(.plain)

                            if showGarminSyncHelp {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("1. Open Garmin Connect app in the background with Bluetooth on.")
                                    Text("2. Launch Splitline on your watch (Activities → + Add → Other to pin).")
                                    Text("3. Tap Sync Active Plan above — watch confirms reception automatically.")
                                }
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(SplitlineTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                        }

                        HairlineDivider()

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Circle()
                                    .fill(appState.watchConnectivity.isReachable ? SplitlineTheme.mint : (appState.watchConnectivity.isPaired ? SplitlineTheme.cyan : SplitlineTheme.amber))
                                    .frame(width: 8, height: 8)
                                Text("Apple Watch & HealthKit")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                if appState.profile.watchEcosystem == .appleWatch || appState.profile.watchEcosystem == .both {
                                    primaryWatchBadge
                                }
                                Spacer()
                                Text(appState.watchConnectivity.lastSyncSummary)
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.mint)
                            }

                            HStack(spacing: 6) {
                                syncStatusPill("Paired", active: appState.watchConnectivity.isPaired)
                                syncStatusPill("App Installed", active: appState.watchConnectivity.isWatchAppInstalled)
                                syncStatusPill("Live Reachable", active: appState.watchConnectivity.isReachable)
                            }

                            HStack {
                                Text("Apple Health")
                                    .font(.caption)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text(appState.healthKit.statusLabel)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                            }

                            HStack(spacing: 8) {
                                HardwareGhostButton(title: "Connect Health", systemImage: "heart.text.square") {
                                    Task {
                                        await appState.healthKit.requestAuthorizationAndRefresh()
                                        appState.recomputeLoadSnapshot()
                                    }
                                }
                                HardwareGhostButton(title: "Push Apple Watch", systemImage: "applewatch") {
                                    if appState.watchConnectivity.pushPlan(
                                        appState.adaptedActivePlan,
                                        useMetric: appState.profile.useMetricUnits,
                                        roxAlertSeconds: appState.roxAlertSeconds,
                                        coachEnabled: appState.watchCoachEnabled,
                                        z5Bpm: appState.watchZ5ThresholdBPM
                                    ) {
                                        appState.showToast("Plan & units pushed to Apple Watch")
                                    } else {
                                        appState.showToast("Open Splitline on Apple Watch & retry")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(SplitlineTheme.obsidian.ignoresSafeArea())
        .navigationTitle(L10n.t("Watches & Apple Health", locale: locale))
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $showingFITImporter,
            allowedContentTypes: [UTType(filenameExtension: "fit") ?? .data],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let first = urls.first {
                appState.importFITFile(url: first)
            }
        }
        .sheet(item: Binding(
            get: { exportedShareURL.map { PacketShareItem(url: $0) } },
            set: { if $0 == nil { exportedShareURL = nil } }
        )) { item in
            ActivityShareSheet(items: [item.url])
        }
    }

    private var primaryWatchBadge: some View {
        Text("PRIMARY")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(SplitlineTheme.obsidian)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(SplitlineTheme.volt)
            .clipShape(Capsule())
    }

    private func syncStatusPill(_ title: String, active: Bool) -> some View {
        Text(title)
            .font(.system(size: 10, weight: .bold))
            .lineLimit(1)
            .minimumScaleFactor(0.78)
            .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.slate)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(active ? SplitlineTheme.mint : SplitlineTheme.surfaceElevated)
            .clipShape(Capsule())
    }
}

// MARK: - 3. Race Profile, Body & Units

private struct SettingsRaceAndUnitsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.locale) private var locale
    @FocusState private var isEditingRaceName: Bool

    var body: some View {
        @Bindable var state = appState
        let p = appState.profile

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ChronoPanel {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            MicroLabel("MEASUREMENT UNITS", color: SplitlineTheme.volt)
                            Spacer()
                            Text(p.useMetricUnits ? "KM · KG" : "MI · LB")
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.volt)
                        }

                        Picker(
                            "Units",
                            selection: Binding(
                                get: { appState.profile.useMetricUnits },
                                set: { appState.setUseMetricUnits($0) }
                            )
                        ) {
                            Text(L10n.t("Metric (km · kg)", locale: locale)).tag(true)
                            Text(L10n.t("Imperial (mi · lb)", locale: locale)).tag(false)
                        }
                        .pickerStyle(.segmented)

                        Text("\(SplitlineFormatters.formatPace(appState.activePlan.averageRunPaceSecPerKm, useMetric: p.useMetricUnits)) · \(p.division.stationSpec(for: .sledPush, useMetric: p.useMetricUnits))")
                            .font(.caption2)
                            .foregroundStyle(SplitlineTheme.slate)
                    }
                }

                ChronoPanel {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            MicroLabel("BODY & PHYSIOLOGY", color: SplitlineTheme.mint)
                            Spacer()
                            Text("\(p.formattedHeight) · \(p.formattedWeight)")
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.volt)
                        }

                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 2) {
                                MicroLabel("THRESHOLD / MAX HR")
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                                Text("\(p.lactateThresholdHR) / \(p.maxHeartRate) bpm")
                                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            Spacer(minLength: 4)
                            VStack(alignment: .leading, spacing: 2) {
                                MicroLabel("SLED / WEIGHT")
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                                Text(String(format: "%.2f×", p.sledPushToBodyweightRatio))
                                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.ember)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            VStack(alignment: .trailing, spacing: 2) {
                                MicroLabel("SWEAT")
                                    .lineLimit(1)
                                Text(p.sweatRate.shortBadge)
                                    .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                                    .lineLimit(1)
                            }
                        }

                        Picker("Sweat Rate", selection: $state.profile.sweatRate) {
                            ForEach(SweatRateProfile.allCases) { s in
                                Text(s.displayName).tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(SplitlineTheme.amber)
                        .onChange(of: appState.profile.sweatRate) { _, _ in
                            appState.persist()
                        }

                        HStack(spacing: 10) {
                            HardwareVoltButton(title: "Edit Body & HR", systemImage: "figure.arms.open") {
                                appState.showingBodyMetricsSheet = true
                            }
                            HardwareGhostButton(title: "Sync Health", systemImage: "heart.fill", tint: SplitlineTheme.cyan) {
                                appState.importBodyMetricsFromHealthKit()
                            }
                        }
                    }
                }

                ChronoPanel {
                    VStack(alignment: .leading, spacing: 12) {
                        MicroLabel("RACE PROFILE & ZONES", color: SplitlineTheme.amber)

                        HStack {
                            Text("Target Race")
                                .font(.subheadline)
                                .foregroundStyle(SplitlineTheme.slate)
                            Spacer()
                            TextField("Race Name", text: $state.profile.targetRaceName)
                                .multilineTextAlignment(.trailing)
                                .foregroundStyle(SplitlineTheme.chalk)
                                .focused($isEditingRaceName)
                                .onSubmit { appState.rebuildPlanAndLoad() }
                                .onChange(of: isEditingRaceName) { _, focused in
                                    if !focused {
                                        appState.rebuildPlanAndLoad()
                                    }
                                }
                        }

                        HairlineDivider()

                        DatePicker("Race Date", selection: $state.profile.targetRaceDate, displayedComponents: .date)
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                            .onChange(of: appState.profile.targetRaceDate) { _, _ in
                                appState.rebuildPlanAndLoad()
                            }

                        HairlineDivider()

                        Menu {
                            ForEach(RaceDivision.allCases) { division in
                                Button(division.displayName) {
                                    appState.profile.division = division
                                    appState.rebuildPlanAndLoad()
                                }
                            }
                        } label: {
                            HStack {
                                Text("Race Division")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text(appState.profile.division.displayName)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.volt)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }

                        HairlineDivider()

                        Menu {
                            ForEach(AthleteArchetype.allCases) { arch in
                                Button(arch.displayName) {
                                    appState.profile.archetype = arch
                                    appState.rebuildPlanAndLoad()
                                }
                            }
                        } label: {
                            HStack {
                                Text("Pacing Style")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text(appState.profile.archetype.displayName)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }

                        HairlineDivider()

                        Stepper(value: $state.profile.maxHeartRate, in: 145...215) {
                            HStack {
                                Text("Max Heart Rate")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text("\(appState.profile.maxHeartRate) bpm")
                                    .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                            }
                        }
                        .onChange(of: appState.profile.maxHeartRate) { _, _ in appState.persist() }

                        HairlineDivider()

                        Stepper(value: $state.profile.restingHeartRate, in: 35...85) {
                            HStack {
                                Text("Resting Heart Rate")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text("\(appState.profile.restingHeartRate) bpm")
                                    .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                            }
                        }
                        .onChange(of: appState.profile.restingHeartRate) { _, _ in
                            appState.recomputeLoadSnapshot()
                            appState.persist()
                        }

                        HairlineDivider()

                        Stepper(value: $state.profile.threshold10kPaceSecPerKm, in: 180...420, step: 2) {
                            HStack {
                                Text("10K Race Pace")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text(SplitlineFormatters.formatPace(appState.profile.threshold10kPaceSecPerKm, useMetric: appState.profile.useMetricUnits))
                                    .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                            }
                        }
                        .onChange(of: appState.profile.threshold10kPaceSecPerKm) { _, _ in
                            appState.rebuildPlanAndLoad()
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(SplitlineTheme.obsidian.ignoresSafeArea())
        .navigationTitle(L10n.t("Race Profile, Body & Units", locale: locale))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 4. Data, iCloud & Gemini Key

private struct SettingsDataAndBackupView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.locale) private var locale
    @State private var showingBackupImporter = false
    @State private var exportedShareURL: URL?
    @State private var showGeminiKeyField = false
    @State private var showClearDemoConfirm = false

    var body: some View {
        @Bindable var state = appState

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ChronoPanel {
                    VStack(alignment: .leading, spacing: 12) {
                        MicroLabel("ICLOUD SYNC, BACKUP & GEMINI PASS", color: SplitlineTheme.mint)

                        HStack {
                            Text("iCloud Backup")
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.slate)
                            Spacer()
                            Text(appState.cloudSync.statusLabel)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.chalk)
                        }

                        HardwareGhostButton(title: "Sync with iCloud Now", systemImage: "icloud.and.arrow.up", tint: SplitlineTheme.cyan) {
                            appState.syncWithICloudNow()
                        }

                        HStack(spacing: 10) {
                            HardwareGhostButton(title: "Export Backup", systemImage: "square.and.arrow.up", tint: SplitlineTheme.mint) {
                                if let backupURL = appState.exportAllDataJSON() {
                                    exportedShareURL = backupURL
                                } else {
                                    appState.showToast("Could not create backup file")
                                }
                            }

                            HardwareGhostButton(title: "Import Backup", systemImage: "square.and.arrow.down") {
                                showingBackupImporter = true
                            }
                        }
                        .fileImporter(
                            isPresented: $showingBackupImporter,
                            allowedContentTypes: [.json],
                            allowsMultipleSelection: false
                        ) { result in
                            if case .success(let urls) = result, let first = urls.first {
                                appState.importBackupJSON(url: first)
                            }
                        }

                        HairlineDivider()

                        Button {
                            showGeminiKeyField.toggle()
                        } label: {
                            HStack {
                                Text("Gemini API Key (Optional)")
                                    .font(.subheadline)
                                    .foregroundStyle(SplitlineTheme.chalk)
                                Spacer()
                                Text(appState.geminiApiKey.isEmpty ? "Offline Engine Active" : "Configured in Keychain")
                                    .font(.caption)
                                    .foregroundStyle(appState.geminiApiKey.isEmpty ? SplitlineTheme.slate : SplitlineTheme.mint)
                            }
                        }

                        if showGeminiKeyField {
                            SecureField("AIza... (saved locally in iOS Keychain)", text: $state.geminiApiKey)
                                .textFieldStyle(.roundedBorder)
                                .autocorrectionDisabled()
                        }

                        HairlineDivider()

                        HStack(spacing: 10) {
                            HardwareGhostButton(title: L10n.t("Clear Demo Data", locale: locale), tint: SplitlineTheme.ember) {
                                showClearDemoConfirm = true
                            }
                            HardwareGhostButton(title: L10n.t("Restore Samples", locale: locale)) {
                                appState.restoreDemoData()
                            }
                        }
                        .confirmationDialog(
                            L10n.t("Clear Demo Sessions?", locale: locale),
                            isPresented: $showClearDemoConfirm,
                            titleVisibility: .visible
                        ) {
                            Button(L10n.t("Clear Demo Data", locale: locale), role: .destructive) {
                                appState.clearDemoData()
                            }
                            Button(L10n.t("Cancel", locale: locale), role: .cancel) {}
                        }

                        HardwareGhostButton(title: "Re-run Setup Guide", systemImage: "slider.horizontal.3") {
                            appState.reopenOnboarding()
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(SplitlineTheme.obsidian.ignoresSafeArea())
        .navigationTitle(L10n.t("iCloud, Backups & Gemini AI", locale: locale))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: Binding(
            get: { exportedShareURL.map { PacketShareItem(url: $0) } },
            set: { if $0 == nil { exportedShareURL = nil } }
        )) { item in
            ActivityShareSheet(items: [item.url])
        }
    }
}

private struct PacketShareItem: Identifiable {
    let id = UUID()
    let url: URL
}
