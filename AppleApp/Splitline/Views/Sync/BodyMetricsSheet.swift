import Charts
import SwiftUI
import SplitlineCore

struct BodyMetricsSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var heightCm: Double = 176
    @State private var weightKg: Double = 75
    @State private var ageYears: Int = 32
    @State private var restingHR: Int = 49
    @State private var maxHR: Int = 188
    @State private var lthr: Int = 170
    @State private var baselineHRV: Double = 64
    @State private var vo2MaxValue: Double = 50
    @State private var hasVO2Max: Bool = false
    @State private var sleepHours: Double = 7.4
    @State private var sweatRate: SweatRateProfile = .moderate
    @State private var trainingMode: TrainingMode = .racePrep
    @State private var biologicalSex: BiologicalSexReference = .unspecified
    @State private var thresholdPaceSec: Double = 248
    @State private var checkInNote: String = ""
    @State private var isSyncingHealth: Bool = false

    private var previewProfile: AthleteProfile {
        var copy = appState.profile
        copy.heightCm = heightCm
        copy.weightKg = weightKg
        copy.ageYears = ageYears
        copy.restingHeartRate = restingHR
        copy.maxHeartRate = maxHR
        copy.lactateThresholdHR = lthr
        copy.baselineHRV = baselineHRV
        copy.vo2Max = hasVO2Max ? vo2MaxValue : nil
        copy.sleepHoursBaseline = sleepHours
        copy.sweatRate = sweatRate
        copy.trainingMode = trainingMode
        copy.biologicalSex = biologicalSex
        copy.threshold10kPaceSecPerKm = thresholdPaceSec
        return copy
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    healthSyncBanner
                    BodyReadinessDummyCard()
                    derivedPhysiologySummary
                    dimensionsAndAgeCard
                    cardioAndZonesCard
                    goalModeAndSweatCard
                    hrZonesTableCard
                    weightHistoryCard
                    saveCheckInCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle("Body & Heart Rate")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(SplitlineTheme.slate)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        applyAndSave(recordHistory: true)
                    }
                    .font(.body.weight(.bold))
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
            .onAppear {
                loadFromProfile()
            }
        }
    }

    private func loadFromProfile() {
        let p = appState.profile
        heightCm = p.heightCm
        weightKg = p.weightKg
        ageYears = p.ageYears
        restingHR = p.restingHeartRate
        maxHR = p.maxHeartRate
        lthr = p.lactateThresholdHR
        baselineHRV = p.baselineHRV
        if let v = p.vo2Max {
            vo2MaxValue = v
            hasVO2Max = true
        }
        sleepHours = p.sleepHoursBaseline
        sweatRate = p.sweatRate
        trainingMode = p.trainingMode
        biologicalSex = p.biologicalSex
        thresholdPaceSec = p.threshold10kPaceSecPerKm
    }

    private func applyAndSave(recordHistory: Bool) {
        appState.profile.heightCm = heightCm
        appState.profile.weightKg = weightKg
        appState.profile.ageYears = ageYears
        appState.profile.restingHeartRate = restingHR
        appState.profile.maxHeartRate = maxHR
        appState.profile.lactateThresholdHR = min(maxHR - 4, lthr)
        appState.profile.baselineHRV = baselineHRV
        appState.profile.vo2Max = hasVO2Max ? vo2MaxValue : nil
        appState.profile.sleepHoursBaseline = sleepHours
        appState.profile.sweatRate = sweatRate
        appState.profile.trainingMode = trainingMode
        appState.profile.biologicalSex = biologicalSex
        appState.profile.threshold10kPaceSecPerKm = thresholdPaceSec

        if recordHistory {
            appState.recordBodyMetricCheckIn(
                weightKg: weightKg,
                heightCm: heightCm,
                restingHR: restingHR,
                hrv: baselineHRV,
                vo2Max: hasVO2Max ? vo2MaxValue : nil,
                sleepHours: sleepHours,
                note: checkInNote.isEmpty ? "Manual profile calibration" : checkInNote
            )
        } else {
            appState.rebuildPlanAndLoad()
        }
        dismiss()
    }

    private var healthSyncBanner: some View {
        ChronoPanel(elevated: true) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    MicroLabel("APPLE HEALTH SYNC", color: SplitlineTheme.cyan)
                    Text(appState.healthKit.statusLabel)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                    Text("Pull height, weight, VO2max, sleep, and 30-day HRV / resting HR averages.")
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                }
                Spacer()
                Button {
                    Task {
                        isSyncingHealth = true
                        _ = await appState.importBodyMetricsFromHealthKitAsync()
                        loadFromProfile()
                        isSyncingHealth = false
                    }
                } label: {
                    Text(isSyncingHealth ? "Syncing..." : "Sync")
                        .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                        .foregroundStyle(SplitlineTheme.obsidian)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(SplitlineTheme.cyan)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(isSyncingHealth)
            }
        }
    }

    private var derivedPhysiologySummary: some View {
        let p = previewProfile
        let pb = RacePlaybookEngine.build(for: appState.activePlan, profile: p)
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                MicroLabel("YOUR CALCULATED TARGETS", color: SplitlineTheme.volt)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    MetricWell(label: "BMI", value: String(format: "%.1f", p.bmi), accent: SplitlineTheme.chalk)
                    MetricWell(label: "SLED / WEIGHT", value: String(format: "%.2f×", p.sledPushToBodyweightRatio), accent: SplitlineTheme.ember)
                    MetricWell(label: "24H CARBS", value: "\(pb.dayBeforeCarbGrams) g", accent: SplitlineTheme.cyan)
                    MetricWell(label: "CAFFEINE", value: pb.caffeineMgWindow.components(separatedBy: " · ").first ?? "--", accent: SplitlineTheme.mint)
                }
            }
        }
    }

    private var dimensionsAndAgeCard: some View {
        let metric = appState.profile.useMetricUnits
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("BODY DIMENSIONS & AGE")

                // Height
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Height")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text(previewProfile.formattedHeight)
                            .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)
                    }
                    Slider(value: $heightCm, in: 140...215, step: 1)
                        .tint(SplitlineTheme.volt)
                }

                HairlineDivider()

                // Weight
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(metric ? "Weight (kg)" : "Weight (lb)")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text(previewProfile.formattedWeight)
                            .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                    }
                    Slider(value: $weightKg, in: 42...135, step: 0.5)
                        .tint(SplitlineTheme.cyan)
                }

                HairlineDivider()

                Stepper(value: $ageYears, in: 16...80) {
                    HStack {
                        Text("Age")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text("\(ageYears) yrs (Tanaka max ~\(previewProfile.estimatedTanakaMaxHR) bpm)")
                            .font(SplitlineTheme.chronoDigits(12.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }

                HairlineDivider()

                VStack(alignment: .leading, spacing: 6) {
                    MicroLabel("BIOLOGICAL SEX (CARDIO AGE NORMS)")
                    Picker("Biological Sex", selection: $biologicalSex) {
                        Text("Male").tag(BiologicalSexReference.male)
                        Text("Female").tag(BiologicalSexReference.female)
                        Text("Auto").tag(BiologicalSexReference.unspecified)
                    }
                    .pickerStyle(.segmented)
                }
            }
        }
    }

    private var cardioAndZonesCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("HEART RATE & RECOVERY")
                    Spacer()
                    Button("Auto-Estimate") {
                        maxHR = previewProfile.estimatedTanakaMaxHR
                        lthr = Int((Double(maxHR) * 0.90).rounded())
                    }
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .foregroundStyle(SplitlineTheme.cyan)
                }

                Stepper(value: $restingHR, in: 34...95) {
                    HStack {
                        Text("Resting Heart Rate")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text("\(restingHR) bpm")
                            .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                            .foregroundStyle(SplitlineTheme.mint)
                    }
                }

                HairlineDivider()

                Stepper(value: $lthr, in: 130...205) {
                    HStack {
                        Text("Threshold Heart Rate")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text("\(lthr) bpm")
                            .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                            .foregroundStyle(SplitlineTheme.volt)
                    }
                }

                HairlineDivider()

                Stepper(value: $maxHR, in: 150...215) {
                    HStack {
                        Text("Max Heart Rate")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text("\(maxHR) bpm")
                            .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                            .foregroundStyle(SplitlineTheme.ember)
                    }
                }

                HairlineDivider()

                HStack {
                    Text("Typical HRV (Recovery)")
                        .font(.subheadline)
                        .foregroundStyle(SplitlineTheme.slate)
                    Spacer()
                    Stepper(value: $baselineHRV, in: 18...160, step: 1) {
                        Text("\(Int(baselineHRV.rounded())) ms")
                            .font(SplitlineTheme.chronoDigits(14, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }

                HairlineDivider()

                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Enter Cardio Fitness (VO2max)", isOn: $hasVO2Max)
                        .font(.subheadline)
                        .foregroundStyle(SplitlineTheme.chalk)
                        .tint(SplitlineTheme.volt)

                    if hasVO2Max {
                        HStack {
                            Text("VO2max")
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.slate)
                            Spacer()
                            Text(String(format: "%.1f mL/kg/min", vo2MaxValue))
                                .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                .foregroundStyle(SplitlineTheme.mint)
                        }
                        Slider(value: $vo2MaxValue, in: 25...78, step: 0.5)
                            .tint(SplitlineTheme.mint)
                    }
                }

                HairlineDivider()

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Target Sleep Baseline")
                            .font(.subheadline)
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text(String(format: "%.1f hrs", sleepHours))
                            .font(SplitlineTheme.chronoDigits(13.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Slider(value: $sleepHours, in: 5.0...10.0, step: 0.2)
                        .tint(SplitlineTheme.cyan)
                }
            }
        }
    }

    private var goalModeAndSweatCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                MicroLabel("COACHING MODE & SWEAT PROFILE", color: SplitlineTheme.amber)

                Picker("Mode", selection: $trainingMode) {
                    ForEach(TrainingMode.allCases) { mode in
                        Text(mode.shortBadge).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Text(trainingMode.subtitle)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)

                HairlineDivider()

                Text("Arena Sweat Rate (Calibrates Sodium & Fluid Pre-Load)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.slate)

                Picker("Sweat Rate", selection: $sweatRate) {
                    ForEach(SweatRateProfile.allCases) { s in
                        Text(s.displayName).tag(s)
                    }
                }
                .pickerStyle(.menu)
                .tint(SplitlineTheme.amber)
            }
        }
    }

    private var hrZonesTableCard: some View {
        let zones = previewProfile.heartRateZones
        return ChronoPanel(padding: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    MicroLabel("YOUR 5 HEART RATE ZONES")
                    Spacer()
                    Text("THRESHOLD \(lthr) BPM")
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                }
                .padding(14)

                HairlineDivider()

                ForEach(zones) { band in
                    HStack {
                        Text("Z\(band.zone)")
                            .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.zoneColor(for: band.zone))
                            .frame(width: 26, alignment: .leading)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(band.name)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Text(band.purpose)
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                        }
                        Spacer()
                        Text("\(band.lowerBPM)–\(band.upperBPM)")
                            .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    if band.zone < 5 { HairlineDivider() }
                }
            }
        }
    }

    @ViewBuilder
    private var weightHistoryCard: some View {
        let points = appState.bodyMetricHistory.compactMap { entry -> (Date, Double)? in
            guard let w = entry.weightKg else { return nil }
            return (entry.date, appState.profile.useMetricUnits ? w : w * 2.20462)
        }.reversed()
        if points.count >= 2 {
            let weights = points.map(\.1)
            let minW = max(25, (weights.min() ?? 60) - 1.5)
            let maxW = max(minW + 2, (weights.max() ?? 90) + 1.5)
            ChronoPanel {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        MicroLabel("WEIGHT CHECK-IN TREND")
                        Spacer()
                        Text(appState.profile.useMetricUnits ? "KG" : "LB")
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                    }
                    Chart(Array(points.enumerated()), id: \.offset) { item in
                        LineMark(
                            x: .value("Date", item.element.0),
                            y: .value("Weight", item.element.1)
                        )
                        .foregroundStyle(SplitlineTheme.cyan)
                        PointMark(
                            x: .value("Date", item.element.0),
                            y: .value("Weight", item.element.1)
                        )
                        .foregroundStyle(SplitlineTheme.volt)
                    }
                    .chartYScale(domain: minW...maxW)
                    .frame(height: 110)
                }
            }
        }
    }

    private var saveCheckInCard: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                MicroLabel("CHECK-IN NOTE (OPTIONAL)")
                TextField("e.g. Fasted morning weight, quads fresh", text: $checkInNote)
                    .font(.subheadline)
                    .foregroundStyle(SplitlineTheme.chalk)
                HardwareVoltButton(title: "Save Body & Heart Rate Check-In", systemImage: "checkmark.circle.fill") {
                    applyAndSave(recordHistory: true)
                }
            }
        }
    }
}
