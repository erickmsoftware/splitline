import SwiftUI
import SplitlineCore
import UniformTypeIdentifiers

struct SyncAndSettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var showingFITImporter = false
    @State private var exportedPacketURL: URL?
    @State private var showGeminiKeyField = false

    var body: some View {
        @Bindable var state = appState

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    subscriptionCard
                    appleWatchHealthCard
                    garminBridgeCard
                    trainingCadenceCard
                    athleteCalibrationCard
                    advancedAndDataCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Watches & Calibration")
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
                get: { exportedPacketURL.map { PacketShareItem(url: $0) } },
                set: { if $0 == nil { exportedPacketURL = nil } }
            )) { item in
                ActivityShareSheet(items: [item.url])
            }
        }
    }

    private var subscriptionCard: some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MicroLabel("MEMBERSHIP", color: SplitlineTheme.volt)
                    Spacer()
                    Text(appState.storeKit.effectiveProAccess ? "PRO ACTIVE" : "FREE TIER")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(appState.storeKit.effectiveProAccess ? SplitlineTheme.mint : SplitlineTheme.amber)
                }
                Text(appState.storeKit.effectiveProAccess
                     ? "Full Race-Day Pacing, Compromised Drift Analytics & Dual-Watch Sync Unlocked"
                     : "Unlock Unlimited Plans, Compromised Drift Diagnostics & Garmin/Apple Sync")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.chalk)

                HardwareVoltButton(title: appState.storeKit.effectiveProAccess ? "Manage Pro Tier" : "Upgrade to Splitline Pro") {
                    appState.showingPaywall = true
                }
            }
        }
    }

    private var appleWatchHealthCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("APPLE WATCH & HEALTHKIT")
                    Spacer()
                    Circle()
                        .fill(appState.watchConnectivity.isPaired ? SplitlineTheme.mint : SplitlineTheme.amber)
                        .frame(width: 8, height: 8)
                }

                statusRow(label: "WatchConnectivity", value: appState.watchConnectivity.statusMessage)
                statusRow(label: "Apple Health", value: appState.healthKit.statusLabel)

                HStack(spacing: 10) {
                    HardwareGhostButton(title: "Connect Health", systemImage: "heart.text.square") {
                        Task {
                            await appState.healthKit.requestAuthorizationAndRefresh()
                            appState.recomputeLoadSnapshot()
                        }
                    }
                    HardwareGhostButton(title: "Push to Watch", systemImage: "applewatch") {
                        appState.syncPlanToWatches()
                    }
                }
            }
        }
    }

    private var garminBridgeCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("GARMIN CONNECT IQ ECOSYSTEM")
                    Spacer()
                    Text("\(appState.garminBridge.lastSyncPacketSizeBytes) B")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                }

                statusRow(label: "Companion Bridge", value: appState.garminBridge.statusText)

                Text("Install Splitline from Connect IQ on Forerunner / Fenix / Venu, then transfer the compact plan packet or import your completed .FIT activity file.")
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)

                Text("Tip: On Forerunner 570/970 & Fenix 8, Connect IQ activity apps appear under Activities → + Add → Other (pin Splitline to Favorites).")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(SplitlineTheme.cyan)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    HardwareGhostButton(title: "Import .FIT", systemImage: "square.and.arrow.down") {
                        showingFITImporter = true
                    }
                    HardwareGhostButton(title: "Export Plan JSON", systemImage: "doc.badge.arrow.up") {
                        exportedPacketURL = appState.garminBridge.exportSyncPacketFile(for: appState.activePlan)
                    }
                }

                HardwareGhostButton(
                    title: appState.garminBridge.pairedDeviceName.map { "Garmin: \($0)" } ?? "Pair Garmin Watch",
                    systemImage: "antenna.radiowaves.left.and.right",
                    tint: appState.garminBridge.isConnectIQSDKLinked ? SplitlineTheme.volt : SplitlineTheme.cyan
                ) {
                    if !appState.garminBridge.showDeviceSelection() {
                        appState.showToast("Run scripts/fetch_garmin_ios_sdk.sh to link ConnectIQ.xcframework for direct BLE push")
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
            }
        }
    }

    private var trainingCadenceCard: some View {
        @Bindable var state = appState

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("GUIDED MODE, CADENCE & REMINDERS", color: SplitlineTheme.cyan)

                Toggle("Guided Beginner Mode", isOn: $state.guidedModeEnabled)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.chalk)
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
                        Button(level.displayName) {
                            appState.setExperienceLevel(level)
                        }
                    }
                } label: {
                    HStack {
                        Text("HYROX Experience")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text(appState.profile.experienceLevel.displayName)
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
                        Text("Weekly Session Target")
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
                    "Mon / Wed / Sat Nudges",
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

                HairlineDivider()

                HardwareGhostButton(title: "Open HYROX Quick Guide", systemImage: "questionmark.circle", tint: SplitlineTheme.cyan) {
                    appState.showingGlossary = true
                }
            }
        }
    }

    private var athleteCalibrationCard: some View {
        @Bindable var state = appState

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("ATHLETE CALIBRATION")

                HStack {
                    Text("Target Race")
                        .font(.subheadline)
                        .foregroundStyle(SplitlineTheme.slate)
                    Spacer()
                    TextField("Race Name", text: $state.profile.targetRaceName)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(SplitlineTheme.chalk)
                        .onSubmit { appState.rebuildPlanAndLoad() }
                }

                HairlineDivider()

                DatePicker("Race Date", selection: $state.profile.targetRaceDate, displayedComponents: .date)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
                    .onChange(of: appState.profile.targetRaceDate) { _, _ in
                        appState.rebuildPlanAndLoad()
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
                        Text("10k Threshold Pace")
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

                HairlineDivider()

                Toggle("Metric Units (kg / km)", isOn: $state.profile.useMetricUnits)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.slate)
                    .tint(SplitlineTheme.volt)
                    .onChange(of: appState.profile.useMetricUnits) { _, _ in
                        appState.rebuildPlanAndLoad()
                    }
            }
        }
    }

    private var advancedAndDataCard: some View {
        @Bindable var state = appState

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("DATA & OPTIONAL GEMINI DEEP PASS")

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
                    HardwareGhostButton(title: "Clear Demo Data", tint: SplitlineTheme.ember) {
                        appState.clearDemoData()
                    }
                    HardwareGhostButton(title: "Restore Samples") {
                        appState.restoreDemoData()
                    }
                }

                HardwareGhostButton(title: "Re-run Calibration Onboarding", systemImage: "slider.horizontal.3") {
                    appState.reopenOnboarding()
                }
            }
        }
    }

    private func statusRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(SplitlineTheme.slate)
            Spacer()
            Text(value)
                .font(.caption.weight(.semibold))
                .foregroundStyle(SplitlineTheme.chalk)
                .lineLimit(1)
        }
    }
}

private struct PacketShareItem: Identifiable {
    let id = UUID()
    let url: URL
}
