import SwiftUI
import SplitlineCore
import UniformTypeIdentifiers

struct SyncAndSettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var showingFITImporter = false
    @State private var showingBackupImporter = false
    @State private var exportedShareURL: URL?
    @State private var showGeminiKeyField = false
    @State private var showGarminSyncHelp = false
    @FocusState private var isEditingRaceName: Bool

    private var appVersionLabel: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.1"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Splitline v\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    unitsAndWatchPrefsCard
                    bodyAndPhysiologyProfileCard
                    watchSyncCenterCard
                    trainingCadenceCard
                    athleteCalibrationCard
                    subscriptionCard
                    advancedAndDataCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Settings")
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
    }

    // MARK: - 1. Units & Watch Preferences

    private var unitsAndWatchPrefsCard: some View {
        @Bindable var state = appState

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("UNITS & WATCH PREFERENCES", color: SplitlineTheme.volt)
                    Spacer()
                    Text(appState.profile.useMetricUnits ? "KM · KG" : "MI · LB")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                }

                Picker(
                    "Units",
                    selection: Binding(
                        get: { appState.profile.useMetricUnits },
                        set: { appState.setUseMetricUnits($0) }
                    )
                ) {
                    Text("Metric (km · kg)").tag(true)
                    Text("Imperial (mi · lb)").tag(false)
                }
                .pickerStyle(.segmented)

                HStack(spacing: 8) {
                    Text("Pace & station preview:")
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                    Spacer()
                    Text("\(SplitlineFormatters.formatPace(appState.activePlan.averageRunPaceSecPerKm, useMetric: appState.profile.useMetricUnits)) · \(appState.profile.division.stationSpec(for: .sledPush, useMetric: appState.profile.useMetricUnits))")
                        .font(SplitlineTheme.chronoDigits(11.5, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.chalk)
                }

                HairlineDivider()

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Transition Alert Timer")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text("\(appState.roxAlertSeconds)s alert")
                            .font(SplitlineTheme.chronoDigits(12.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.amber)
                    }
                    Picker(
                        "Roxzone Alert",
                        selection: Binding(
                            get: { appState.roxAlertSeconds },
                            set: { newVal in
                                appState.roxAlertSeconds = newVal
                                appState.rebuildPlanAndLoad()
                            }
                        )
                    ) {
                        ForEach([15, 20, 25, 30, 45], id: \.self) { sec in
                            Text("\(sec)s").tag(sec)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                HairlineDivider()

                Toggle("On-Watch Coaching Alerts", isOn: $state.watchCoachEnabled)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.chalk)
                    .tint(SplitlineTheme.volt)
                    .onChange(of: appState.watchCoachEnabled) { _, _ in
                        appState.rebuildPlanAndLoad()
                    }

                HairlineDivider()

                Toggle("Auto-Sync Plan Changes", isOn: $state.autoSyncWatches)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.chalk)
                    .tint(SplitlineTheme.cyan)
                    .onChange(of: appState.autoSyncWatches) { _, _ in
                        appState.persist()
                    }

                HairlineDivider()

                Button {
                    appState.showingEquipmentSheet = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Train Anywhere Gym & Joints")
                                .font(.subheadline)
                                .foregroundStyle(SplitlineTheme.chalk)
                            Text(appState.profile.activeJointFlags.isEmpty ? "Standard movement swaps active" : "\(appState.profile.activeJointFlags.count) joint-safe override(s) active")
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.slate)
                        }
                        Spacer()
                        Text(appState.profile.equipmentProfile.shortBadge)
                            .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.mint)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(SplitlineTheme.slate)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 1B. Body & Physiology Profile

    private var bodyAndPhysiologyProfileCard: some View {
        @Bindable var state = appState
        let p = appState.profile

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("BODY, HEART RATE & GOAL", color: SplitlineTheme.mint)
                    Spacer()
                    Text("\(p.formattedHeight) · \(p.formattedWeight)")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("THRESHOLD / MAX HR")
                        Text("\(p.lactateThresholdHR) / \(p.maxHeartRate) bpm")
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("SLED / WEIGHT")
                        Text(String(format: "%.2f×", p.sledPushToBodyweightRatio))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.ember)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        MicroLabel("SWEAT")
                        Text(p.sweatRate.shortBadge)
                            .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                    }
                }

                Picker("Coaching Mode", selection: $state.profile.trainingMode) {
                    ForEach(TrainingMode.allCases) { mode in
                        Text(mode.shortBadge).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: appState.profile.trainingMode) { _, _ in
                    appState.rebuildPlanAndLoad()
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
                    HardwareVoltButton(title: "Edit Height, Weight & Heart Rate", systemImage: "figure.arms.open") {
                        appState.showingBodyMetricsSheet = true
                    }
                    HardwareGhostButton(title: "Sync Health", systemImage: "heart.fill", tint: SplitlineTheme.cyan) {
                        appState.importBodyMetricsFromHealthKit()
                    }
                }
            }
        }
    }

    // MARK: - 2. Watch Sync Center

    private var watchSyncCenterCard: some View {
        @Bindable var state = appState
        let plan = appState.activePlan

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("WATCH SYNC HUB", color: SplitlineTheme.cyan)
                    Spacer()
                    Text(appState.profile.watchEcosystem.shortLabel)
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                }

                Picker("Primary Watch", selection: $state.profile.watchEcosystem) {
                    ForEach(WatchEcosystemPreference.allCases) { eco in
                        Text(eco.displayName).tag(eco)
                    }
                }
                .pickerStyle(.menu)
                .tint(SplitlineTheme.volt)
                .onChange(of: appState.profile.watchEcosystem) { _, _ in
                    appState.persist()
                }

                // Active Plan Sync Strip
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

                // Garmin Connect IQ block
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

                    statusRow(label: "Status", value: appState.garminBridge.statusText)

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
                                for: appState.activePlan,
                                useMetric: appState.profile.useMetricUnits,
                                roxAlertSeconds: appState.roxAlertSeconds,
                                coachEnabled: appState.watchCoachEnabled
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

                // Apple Watch & HealthKit block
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

                    statusRow(label: "Apple Health", value: appState.healthKit.statusLabel)

                    HStack(spacing: 8) {
                        HardwareGhostButton(title: "Connect Health", systemImage: "heart.text.square") {
                            Task {
                                await appState.healthKit.requestAuthorizationAndRefresh()
                                appState.recomputeLoadSnapshot()
                            }
                        }
                        HardwareGhostButton(title: "Push Apple Watch", systemImage: "applewatch") {
                            if appState.watchConnectivity.pushPlan(
                                appState.activePlan,
                                useMetric: appState.profile.useMetricUnits,
                                roxAlertSeconds: appState.roxAlertSeconds,
                                coachEnabled: appState.watchCoachEnabled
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

    private var syncTimestampLabel: String {
        if let pushed = appState.garminBridge.lastPushSucceededAt {
            return pushed.formatted(date: .omitted, time: .shortened)
        }
        if let apple = appState.watchConnectivity.lastSyncDate {
            return apple.formatted(date: .omitted, time: .shortened)
        }
        return "Ready"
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
            .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.slate)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(active ? SplitlineTheme.mint : SplitlineTheme.surfaceElevated)
            .clipShape(Capsule())
    }

    // MARK: - 3. Coaching, Guided Mode & Reminders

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

                HairlineDivider()

                HardwareGhostButton(title: "Open Quick Guide & Glossary", systemImage: "questionmark.circle", tint: SplitlineTheme.cyan) {
                    appState.showingGlossary = true
                }
            }
        }
    }

    // MARK: - 4. Athlete Calibration

    private var athleteCalibrationCard: some View {
        @Bindable var state = appState

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("RACE PROFILE")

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

    // MARK: - 5. Membership

    private var subscriptionCard: some View {
        ChronoPanel {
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

    // MARK: - 6. Data, Backup & App Info

    private var advancedAndDataCard: some View {
        @Bindable var state = appState

        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("ICLOUD SYNC, BACKUP & GEMINI PASS", color: SplitlineTheme.mint)

                HStack {
                    statusRow(label: "iCloud Backup", value: appState.cloudSync.statusLabel)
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
                    HardwareGhostButton(title: "Clear Demo Data", tint: SplitlineTheme.ember) {
                        appState.clearDemoData()
                    }
                    HardwareGhostButton(title: "Restore Samples") {
                        appState.restoreDemoData()
                    }
                }

                HardwareGhostButton(title: "Re-run Setup Guide", systemImage: "slider.horizontal.3") {
                    appState.reopenOnboarding()
                }

                HStack {
                    Text(appVersionLabel)
                    Spacer()
                    Text("\(appState.sessions.count) logged sessions")
                }
                .font(.caption2.monospaced())
                .foregroundStyle(SplitlineTheme.slate)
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
