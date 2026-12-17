import Charts
import SplitlineCore
import SwiftUI

struct LongevityHubSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    @State private var isSyncingHealth = false
    @State private var selectedZone: DummyMuscleZone = .armsGrip
    @State private var gripTestKind: GripTestKind = .deadHang
    @State private var timerRunning = false
    @State private var timerStart: Date = Date()
    @State private var capturedSeconds: Int = 45
    @State private var farmersLoadKg: Double = 24
    @State private var showExtraLiftInputs = false
    @State private var gripDynamometerKg: Double = 42
    @State private var hasDynamometerValue = false
    @State private var squatRatio: Double = 1.4
    @State private var hingeRatio: Double = 1.75
    @State private var hasLiftRatios = false
    @State private var lastMilestoneHapticSec = 0

    enum GripTestKind: String, CaseIterable, Identifiable {
        case deadHang = "Dead Hang"
        case farmersHold = "Farmers Hold"

        var id: String { rawValue }
    }

    private var cardioReport: CardioAgeReport {
        appState.cardioAgeReport
    }

    private var resilienceReport: StructuralResilienceReport {
        appState.structuralResilienceReport
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    cardioAgeHeroPanel
                    decadeOutCurveCard
                    structuralResilienceCard
                    HealthspanScoreboardCard(showHubButton: false)
                    restPassFooterCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationTitle(L10n.t("Longevity Hub", locale: locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("Done", locale: locale)) {
                        dismiss()
                    }
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if let hang = appState.structuralResilienceReport.latestDeadHangSeconds {
                capturedSeconds = hang
            }
            if let dyn = appState.structuralResilienceReport.latestGripKg {
                gripDynamometerKg = dyn
                hasDynamometerValue = true
            }
        }
    }

    // MARK: - 1. Cardio Age Hero Panel

    private var cardioAgeHeroPanel: some View {
        let report = cardioReport
        let dialTint = tint(for: report.tier.colorKind)
        let deltaText: String = {
            if report.ageDeltaYears < 0 { return "\(report.ageDeltaYears) YRS" }
            if report.ageDeltaYears > 0 { return "+\(report.ageDeltaYears) YRS" }
            return L10n.t("MATCHED", locale: locale)
        }()

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    MicroLabel("VO2MAX & CARDIO AGE", color: dialTint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 4)
                    StatusBadge(text: report.tier.badge, tint: dialTint, filled: true)
                }

                HStack(spacing: 14) {
                    ZStack {
                        let ageProgress = min(1.0, max(0.18, Double(report.percentileForAge) / 100.0))
                        AnimatedProgressRing(
                            progress: ageProgress,
                            tint: dialTint,
                            size: 82,
                            lineWidth: 7.5,
                            centerText: "\(report.cardioAge)",
                            centerSubtext: L10n.t("CARDIO AGE", locale: locale)
                        )
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            StatusBadge(
                                text: deltaText,
                                tint: report.ageDeltaYears <= 0 ? SplitlineTheme.mint : SplitlineTheme.amber,
                                filled: false
                            )
                            StatusBadge(text: "TOP \(report.topPercent)%", tint: SplitlineTheme.cyan)
                        }

                        HStack(spacing: 8) {
                            MetricWell(
                                label: "VO2MAX",
                                value: String(format: "%.1f", report.vo2Max),
                                detail: report.vo2SourceLabel,
                                accent: SplitlineTheme.chalk
                            )
                            MetricWell(
                                label: "AGE 80 PROJ",
                                value: String(format: "%.1f", report.projectedVO2At80),
                                detail: "vs \(String(format: "%.1f", report.sedentaryVO2At80)) avg",
                                accent: SplitlineTheme.mint
                            )
                        }
                    }
                }

                HairlineDivider()

                HStack(spacing: 8) {
                    HardwareGhostButton(
                        title: isSyncingHealth ? "Syncing..." : "Sync Health",
                        systemImage: "heart.text.square",
                        tint: SplitlineTheme.cyan
                    ) {
                        Task {
                            isSyncingHealth = true
                            _ = await appState.importBodyMetricsFromHealthKitAsync()
                            isSyncingHealth = false
                        }
                    }
                    .disabled(isSyncingHealth)

                    HardwareGhostButton(
                        title: "Edit Body & HR",
                        systemImage: "slider.horizontal.3",
                        tint: SplitlineTheme.volt
                    ) {
                        appState.enqueuePresentation(.bodyMetrics)
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - 2. Decade-Out Reserve Chart & Age 80 Milestones

    private var decadeOutCurveCard: some View {
        let report = cardioReport
        let pts = report.trajectoryPoints
        let maxVO2 = max(45.0, (pts.map(\.trainedVO2).max() ?? 50.0) + 4.0)

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel("DECADE-OUT RESERVE TRAJECTORY", color: SplitlineTheme.cyan)
                        Text(L10n.t("You at Age 75–85", locale: locale))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                    }
                    Spacer()
                    StatusBadge(text: "MIN 18 FLOOR", tint: SplitlineTheme.ember)
                }

                if !pts.isEmpty {
                    Chart {
                        RuleMark(y: .value("Independence", 18.0))
                            .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                            .foregroundStyle(SplitlineTheme.ember.opacity(0.75))

                        ForEach(pts) { pt in
                            AreaMark(
                                x: .value("Age", pt.age),
                                y: .value("Hybrid", pt.trainedVO2)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [SplitlineTheme.mint.opacity(0.28), .clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("Age", pt.age),
                                y: .value("Hybrid", pt.trainedVO2),
                                series: .value("Path", "Hybrid")
                            )
                            .foregroundStyle(SplitlineTheme.mint)
                            .lineStyle(StrokeStyle(lineWidth: 2.5))

                            LineMark(
                                x: .value("Age", pt.age),
                                y: .value("Sedentary", pt.sedentaryVO2),
                                series: .value("Path", "Unconditioned")
                            )
                            .foregroundStyle(SplitlineTheme.slate.opacity(0.60))
                            .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        }
                    }
                    .chartYScale(domain: 10...maxVO2)
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 5)) { val in
                            if let age = val.as(Int.self) {
                                AxisValueLabel("\(age)y")
                                    .font(.caption2)
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: [18, 30, 45, 60]) { val in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.4)).foregroundStyle(SplitlineTheme.hairline)
                            if let v = val.as(Double.self) {
                                AxisValueLabel("\(Int(v))")
                                    .font(.caption2)
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }
                    }
                    .frame(height: 162)

                    HStack(spacing: 12) {
                        chartLegend(color: SplitlineTheme.mint, label: L10n.t("Your Hybrid Path", locale: locale))
                        chartLegend(color: SplitlineTheme.slate, label: L10n.t("Unconditioned Avg", locale: locale))
                        chartLegend(color: SplitlineTheme.ember, label: L10n.t("18 Floor", locale: locale))
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible(minimum: 0), spacing: 8), GridItem(.flexible(minimum: 0), spacing: 8)], spacing: 8) {
                    ForEach(report.milestones) { ms in
                        HStack(alignment: .top, spacing: 7) {
                            Image(systemName: ms.isProtectedAt80 ? "checkmark.circle.fill" : "circle")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(ms.isProtectedAt80 ? SplitlineTheme.mint : SplitlineTheme.slateMuted)
                                .padding(.top, 2)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(ms.title)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(ms.isProtectedAt80 ? SplitlineTheme.chalk : SplitlineTheme.slate)
                                    .lineLimit(2)
                                Text(ms.detail)
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(ms.isProtectedAt80 ? SplitlineTheme.mint : SplitlineTheme.slateMuted)
                                    .lineLimit(1)
                            }
                        }
                        .padding(9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(SplitlineTheme.surfaceInset)
                        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                                .strokeBorder(ms.isProtectedAt80 ? SplitlineTheme.mint.opacity(0.35) : SplitlineTheme.hairline, lineWidth: 0.6)
                        )
                    }
                }

                Text(report.actionPrescription)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - 3. Grip & Structural Resilience + Built-In Hold Timer

    private var structuralResilienceCard: some View {
        let rep = resilienceReport
        let useMetric = appState.profile.useMetricUnits
        let bodyTint = rep.overallScore >= 75 ? SplitlineTheme.mint : SplitlineTheme.volt

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    MicroLabel("GRIP & STRUCTURAL RESILIENCE", color: SplitlineTheme.volt)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer()
                    StatusBadge(text: "\(rep.overallScore)/100 · \(rep.tierLabel)", tint: bodyTint, filled: true)
                }

                HStack(alignment: .center, spacing: 12) {
                    FrontBodyMapDummyView(
                        highlightMode: .targetMuscles(
                            primary: [.armsGrip, .upperBack, .quads],
                            secondary: [.core, .glutes],
                            accent: bodyTint
                        ),
                        selectedZone: $selectedZone,
                        isPosterior: .constant(false),
                        showLabels: false,
                        compact: false
                    )
                    .frame(width: 112, height: 180)
                    .padding(6)
                    .background(SplitlineTheme.surfaceInset)
                    .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous)
                            .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
                    )

                    VStack(alignment: .leading, spacing: 10) {
                        PrecisionLoadBar(
                            label: "GRIP POWER",
                            value: rep.gripScore,
                            tint: SplitlineTheme.volt,
                            detail: rep.latestDeadHangSeconds.map { "\($0)s hang" } ?? (rep.latestFarmersHoldSummary ?? "--")
                        )

                        PrecisionLoadBar(
                            label: "LOWER BODY NSI",
                            value: rep.lowerBodyNSI,
                            tint: SplitlineTheme.cyan,
                            detail: String(format: "%.2f× sled", rep.sledToBodyweightRatio)
                        )

                        PrecisionLoadBar(
                            label: "AXIAL BONE LOAD",
                            value: rep.axialBoneLoadScore,
                            tint: SplitlineTheme.mint
                        )
                    }
                }

                HairlineDivider()

                // Built-in 60s Grip Benchmark Timer
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        MicroLabel("LIVE 60S GRIP TEST BENCHMARK", color: SplitlineTheme.cyan)
                        Spacer()
                        Picker("Test Type", selection: $gripTestKind) {
                            ForEach(GripTestKind.allCases) { kind in
                                Text(L10n.t(kind.rawValue, locale: locale)).tag(kind)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 210)
                    }

                    TimelineView(.periodic(from: .now, by: 0.1)) { timeline in
                        let liveSeconds = timerRunning
                            ? max(0, timeline.date.timeIntervalSince(timerStart))
                            : TimeInterval(capturedSeconds)

                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(format: "%.1fs", liveSeconds))
                                    .font(SplitlineTheme.heroDigits(30))
                                    .monospacedDigit()
                                    .foregroundStyle(timerRunning ? SplitlineTheme.volt : SplitlineTheme.chalk)
                                Text(timerRunning ? L10n.t("HOLDING — TAP STOP ON RELEASE", locale: locale) : L10n.t("READY TO LOG", locale: locale))
                                    .font(.caption2)
                                    .foregroundStyle(timerRunning ? SplitlineTheme.volt : SplitlineTheme.slate)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.78)
                            }
                            Spacer()
                            Button {
                                if timerRunning {
                                    capturedSeconds = max(5, Int(timeline.date.timeIntervalSince(timerStart).rounded()))
                                    timerRunning = false
                                } else {
                                    timerStart = Date()
                                    lastMilestoneHapticSec = 0
                                    timerRunning = true
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: timerRunning ? "stop.fill" : "play.fill")
                                        .font(.caption.weight(.bold))
                                    Text(L10n.t(timerRunning ? "Stop" : "Start Timer", locale: locale))
                                        .font(.caption.weight(.bold))
                                }
                                .foregroundStyle(SplitlineTheme.obsidian)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(timerRunning ? SplitlineTheme.ember : SplitlineTheme.cyan)
                                .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                            }
                            .buttonStyle(ChronoPressStyle())
                        }
                        .onChange(of: Int(liveSeconds)) { _, wholeSec in
                            if timerRunning && wholeSec > 0 && wholeSec % 15 == 0 && wholeSec != lastMilestoneHapticSec {
                                lastMilestoneHapticSec = wholeSec
                            }
                        }
                    }
                    .sensoryFeedback(.impact(weight: .medium), trigger: lastMilestoneHapticSec)

                    if !timerRunning {
                        Stepper(value: $capturedSeconds, in: 5...180, step: 2) {
                            HStack {
                                Text(L10n.t("Hold Duration", locale: locale))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                Text("\(capturedSeconds)s")
                                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.volt)
                            }
                        }
                    }

                    if gripTestKind == .farmersHold {
                        Stepper(value: $farmersLoadKg, in: 8...60, step: 2) {
                            HStack {
                                Text(L10n.t("Load Per Hand", locale: locale))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.slate)
                                Spacer()
                                let displayLoad = useMetric
                                    ? "2×\(Int(farmersLoadKg.rounded())) kg"
                                    : "2×\(Int((farmersLoadKg * 2.20462).rounded())) lb"
                                Text(displayLoad)
                                    .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.amber)
                            }
                        }
                    }

                    DisclosureGroup(isExpanded: $showExtraLiftInputs) {
                        VStack(spacing: 10) {
                            Toggle(L10n.t("Log Grip Dynamometer", locale: locale), isOn: $hasDynamometerValue)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .tint(SplitlineTheme.volt)
                            if hasDynamometerValue {
                                Slider(value: $gripDynamometerKg, in: 15...85, step: 1)
                                    .tint(SplitlineTheme.cyan)
                                Text(
                                    useMetric
                                        ? "\(Int(gripDynamometerKg.rounded())) kg"
                                        : "\(Int((gripDynamometerKg * 2.20462).rounded())) lb"
                                )
                                .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                            }

                            Toggle(L10n.t("Log Squat & Hinge Ratios (×BW)", locale: locale), isOn: $hasLiftRatios)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .tint(SplitlineTheme.mint)
                            if hasLiftRatios {
                                HStack {
                                    Text(L10n.t("Squat ×BW", locale: locale))
                                        .font(.caption2)
                                        .foregroundStyle(SplitlineTheme.slate)
                                    Spacer()
                                    Text(String(format: "%.2f×", squatRatio))
                                        .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.volt)
                                }
                                Slider(value: $squatRatio, in: 0.5...2.8, step: 0.05)
                                    .tint(SplitlineTheme.volt)

                                HStack {
                                    Text(L10n.t("Deadlift / Hinge ×BW", locale: locale))
                                        .font(.caption2)
                                        .foregroundStyle(SplitlineTheme.slate)
                                    Spacer()
                                    Text(String(format: "%.2f×", hingeRatio))
                                        .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.mint)
                                }
                                Slider(value: $hingeRatio, in: 0.6...3.2, step: 0.05)
                                    .tint(SplitlineTheme.mint)
                            }
                        }
                        .padding(.top, 8)
                    } label: {
                        Text(L10n.t("Optional Dynamometer & Lift Ratios", locale: locale))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.cyan)
                    }
                    .tint(SplitlineTheme.cyan)

                    HardwareVoltButton(title: "Save Grip Benchmark", systemImage: "checkmark.circle.fill") {
                        let entry = StructuralResilienceEntry(
                            deadHangSeconds: gripTestKind == .deadHang ? capturedSeconds : nil,
                            farmersHoldSeconds: gripTestKind == .farmersHold ? capturedSeconds : nil,
                            farmersHoldLoadKgPerHand: gripTestKind == .farmersHold ? farmersLoadKg : nil,
                            gripDynamometerKg: hasDynamometerValue ? gripDynamometerKg : nil,
                            squatToBodyweightRatio: hasLiftRatios ? squatRatio : nil,
                            hingeToBodyweightRatio: hasLiftRatios ? hingeRatio : nil
                        )
                        appState.recordStructuralResilience(entry)
                    }
                }
                .padding(10)
                .background(SplitlineTheme.surfaceInset)
                .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    Text(rep.hyroxCarryoverNote)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.chalk.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(rep.longevityNote)
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var restPassFooterCard: some View {
        let health = appState.healthspanSnapshot
        return ChronoPanel {
            HStack(spacing: 12) {
                Image(systemName: health.hasUsedRestPassThisWeek ? "checkmark.shield.fill" : "pause.circle.fill")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(health.hasUsedRestPassThisWeek ? SplitlineTheme.mint : SplitlineTheme.amber)

                VStack(alignment: .leading, spacing: 2) {
                    Text(health.hasUsedRestPassThisWeek ? L10n.t("Recovery Pass Active This Week", locale: locale) : L10n.t("Forgiving Streak Protection", locale: locale))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                    Text("\(health.restPassesRemainingThisMonth) / 2 \(L10n.t("left this mo", locale: locale))")
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                }

                Spacer()

                if !health.hasUsedRestPassThisWeek && health.restPassesRemainingThisMonth > 0 {
                    Button(L10n.t("Use Pass", locale: locale)) {
                        appState.useWeeklyRestPass()
                    }
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .foregroundStyle(SplitlineTheme.obsidian)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(SplitlineTheme.amber)
                    .clipShape(Capsule())
                }
            }
        }
    }

    // MARK: - Helpers

    private func chartLegend(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(SplitlineTheme.slate)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }

    private func tint(for kind: String) -> Color {
        switch kind {
        case "volt": SplitlineTheme.volt
        case "mint": SplitlineTheme.mint
        case "cyan": SplitlineTheme.cyan
        case "amber": SplitlineTheme.amber
        default: SplitlineTheme.ember
        }
    }
}
