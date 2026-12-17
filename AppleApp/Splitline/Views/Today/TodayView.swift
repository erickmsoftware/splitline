import Charts
import SplitlineCore
import SwiftUI
import UniformTypeIdentifiers

struct TodayView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    @State private var showingFITImporter = false
    @State private var selectedRecentSession: RaceSession?
    @State private var showDeepInsights = false
    @State private var showingBodyReadinessSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    brandTopBar

                    heroDashboardCard
                        .staggeredAppear(index: 0)

                    nextWorkoutHeroCard
                        .staggeredAppear(index: 1)

                    longevityTeaserCard
                        .staggeredAppear(index: 1)

                    if appState.guidedModeEnabled && !appState.dismissedStarterCard {
                        friendlyQuickStartBar
                            .staggeredAppear(index: 2)
                    }

                    stationGalleryStrip
                        .staggeredAppear(index: 2)

                    visualQuickActionsGrid
                        .staggeredAppear(index: 3)

                    moreInsightsDrawer
                        .staggeredAppear(index: 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .fileImporter(
                isPresented: $showingFITImporter,
                allowedContentTypes: [UTType(filenameExtension: "fit") ?? .data],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let first = urls.first {
                    appState.importFITFile(url: first)
                }
            }
            .navigationDestination(item: $selectedRecentSession) { session in
                RaceDetailView(session: session)
            }
            .sheet(isPresented: $showingBodyReadinessSheet) {
                NavigationStack {
                    ScrollView {
                        BodyReadinessDummyCard()
                            .padding(16)
                    }
                    .background(SplitlineTheme.obsidian.ignoresSafeArea())
                    .navigationTitle(L10n.t("Body Readiness", locale: locale))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(L10n.t("Done", locale: locale)) { showingBodyReadinessSheet = false }
                                .foregroundStyle(SplitlineTheme.volt)
                        }
                    }
                }
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
            }
        }
    }

    // MARK: - Top Brand Bar

    private var brandTopBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 7) {
                Rectangle()
                    .fill(SplitlineTheme.volt)
                    .frame(width: 3, height: 15)
                Text("SPLITLINE")
                    .font(.system(size: 14.5, weight: .heavy))
                    .tracking(2.0)
                    .foregroundStyle(SplitlineTheme.chalk)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Button {
                appState.showingVoiceStudio = true
            } label: {
                let packReady = appState.voiceCoach.neuralService.isAnyNeuralPackReady(
                    for: appState.appLanguage.speechLanguageCode,
                    preference: appState.neuralVoiceBackend
                )
                HStack(spacing: 4) {
                    Circle()
                        .fill(packReady ? SplitlineTheme.cyan : SplitlineTheme.slateMuted)
                        .frame(width: 6, height: 6)
                    Image(systemName: "waveform")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(packReady ? SplitlineTheme.cyan : SplitlineTheme.slate)
                }
                .padding(.horizontal, 8)
                .frame(height: 26)
                .background(SplitlineTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                        .strokeBorder((packReady ? SplitlineTheme.cyan.opacity(0.45) : SplitlineTheme.hairline), lineWidth: 0.75)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("Voice Studio", locale: locale))

            Button {
                appState.showingEquipmentSheet = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: appState.profile.equipmentProfile.systemImage)
                        .font(.system(size: 10, weight: .bold))
                    Text(appState.profile.equipmentProfile.shortBadge)
                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .foregroundStyle(appState.profile.activeJointFlags.isEmpty ? SplitlineTheme.slate : SplitlineTheme.mint)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(SplitlineTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                        .strokeBorder((appState.profile.activeJointFlags.isEmpty ? SplitlineTheme.hairline : SplitlineTheme.mint.opacity(0.45)), lineWidth: 0.75)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Gym Equipment & Joint Shield")

            Button {
                appState.showingGlossary = true
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(SplitlineTheme.cyan)
                    .frame(width: 28, height: 26)
                    .background(SplitlineTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                            .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("HYROX Guide & Glossary")

            Button {
                if !appState.storeKit.effectiveProAccess {
                    appState.showingPaywall = true
                } else {
                    appState.selectedTab = .settings
                }
            } label: {
                Text(appState.storeKit.effectiveProAccess ? "PRO" : "GO PRO")
                    .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                    .lineLimit(1)
                    .foregroundStyle(appState.storeKit.effectiveProAccess ? SplitlineTheme.obsidian : SplitlineTheme.volt)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(appState.storeKit.effectiveProAccess ? SplitlineTheme.volt : SplitlineTheme.volt.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                            .strokeBorder(SplitlineTheme.volt.opacity(0.35), lineWidth: 0.75)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(appState.storeKit.effectiveProAccess ? "Splitline Pro Active" : "Upgrade to Splitline Pro")
        }
    }

    // MARK: - Zone 1: Unified Visual Dashboard

    private var heroDashboardCard: some View {
        let snap = appState.loadSnapshot
        let health = appState.healthspanSnapshot
        let retention = appState.retentionSnapshot
        let cueText = conciseCueText(
            appState.morningBriefingText.isEmpty ? snap.state.coachingDirective : appState.morningBriefingText
        )

        return ChronoPanel(elevated: true, padding: 15) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        MicroLabel(appState.profile.division.displayName)
                        Text(appState.profile.targetRaceName)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    Spacer(minLength: 4)
                    HStack(spacing: 6) {
                        StatusBadge(
                            text: "T-\(appState.profile.daysToRace)D",
                            tint: SplitlineTheme.volt,
                            filled: false
                        )
                        if retention.activeWeekStreak > 0 {
                            StatusBadge(
                                text: "\(retention.activeWeekStreak)W",
                                tint: SplitlineTheme.mint,
                                filled: false
                            )
                        }
                    }
                }

                HStack(spacing: 8) {
                    Button {
                        showingBodyReadinessSheet = true
                    } label: {
                        AnimatedProgressRing(
                            progress: Double(snap.readinessScore) / 100.0,
                            tint: SplitlineTheme.readinessColor(for: snap.readinessScore),
                            size: 58,
                            lineWidth: 6,
                            centerText: "\(snap.readinessScore)",
                            centerSubtext: "RDY",
                            caption: L10n.t("READINESS ↗", locale: locale)
                        )
                        .padding(.horizontal, 4)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(SplitlineTheme.surfaceInset)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.6)
                        )
                    }
                    .buttonStyle(ChronoPressStyle())

                    Button {
                        appState.showingLongevityHub = true
                    } label: {
                        AnimatedProgressRing(
                            progress: Double(health.weeklyAerobicMinutes) / Double(max(1, health.aerobicGoalMinutes)),
                            tint: SplitlineTheme.mint,
                            size: 58,
                            lineWidth: 6,
                            centerText: "\(health.weeklyAerobicMinutes)",
                            centerSubtext: "/ \(health.aerobicGoalMinutes)m",
                            caption: L10n.t("CARDIO", locale: locale)
                        )
                        .padding(.horizontal, 4)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(SplitlineTheme.surfaceInset)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.6)
                        )
                    }
                    .buttonStyle(ChronoPressStyle())

                    Button {
                        appState.showingLongevityHub = true
                    } label: {
                        AnimatedProgressRing(
                            progress: Double(health.weeklyStrengthSessions) / Double(max(1, health.strengthGoalSessions)),
                            tint: SplitlineTheme.ember,
                            size: 58,
                            lineWidth: 6,
                            centerText: "\(health.weeklyStrengthSessions)",
                            centerSubtext: "/ \(health.strengthGoalSessions)",
                            caption: L10n.t("STRENGTH", locale: locale)
                        )
                        .padding(.horizontal, 4)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(SplitlineTheme.surfaceInset)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.6)
                        )
                    }
                    .buttonStyle(ChronoPressStyle())
                }

                HairlineDivider()

                HStack(spacing: 10) {
                    Text(cueText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(SplitlineTheme.slate)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 4)

                    Button {
                        appState.showingQuickWinSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "bolt.heart.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text(L10n.t("10-Min Win", locale: locale))
                                .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(SplitlineTheme.obsidian)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(SplitlineTheme.volt)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(ChronoPressStyle())
                }
            }
        }
    }

    private func conciseCueText(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let dotIndex = trimmed.firstIndex(of: ".") {
            let firstSentence = String(trimmed[...dotIndex])
            if firstSentence.count >= 24 {
                return firstSentence
            }
        }
        return trimmed
    }

    // MARK: - Zone 2: "Up Next" Visual Workout Hero

    private var nextWorkoutHeroCard: some View {
        let workout = appState.activePrescribedWorkout
        let featuredStation = workout.blocks.compactMap { $0.kind?.stationValue }.first ?? .skiErg
        let guide = StationVisualGuideEngine.guide(
            for: featuredStation,
            division: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )
        let adaptiveSwap = appState.loadSnapshot.adaptiveSwap
        let displayBlocks = Array(workout.blocks.prefix(4))

        return ChronoPanel(elevated: true, padding: 0) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    Color.clear
                        .frame(height: 132)
                        .frame(maxWidth: .infinity)
                        .overlay {
                            Image(guide.assetName)
                                .resizable()
                                .scaledToFill()
                        }
                        .clipped()

                    LinearGradient(
                        colors: [
                            SplitlineTheme.obsidian.opacity(0.20),
                            SplitlineTheme.obsidian.opacity(0.65),
                            SplitlineTheme.surfaceElevated
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            HStack(spacing: 5) {
                                PulsingBeacon(
                                    tint: appState.acceptedAdaptiveSwapToday ? SplitlineTheme.mint : SplitlineTheme.volt,
                                    size: 7
                                )
                                Text(L10n.t(appState.acceptedAdaptiveSwapToday ? "RECOVERY" : "UP NEXT", locale: locale))
                                    .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                    .foregroundStyle(appState.acceptedAdaptiveSwapToday ? SplitlineTheme.mint : SplitlineTheme.volt)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(SplitlineTheme.obsidian.opacity(0.84))
                            .clipShape(Capsule())

                            Spacer(minLength: 4)

                            Text("\(workout.estimatedMinutes) MIN")
                                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .lineLimit(1)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(SplitlineTheme.obsidian.opacity(0.84))
                                .clipShape(Capsule())
                        }

                        Spacer()

                        VStack(alignment: .leading, spacing: 2) {
                            Text(workout.title)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.80)
                            Text(workout.subtitle)
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.chalk.opacity(0.78))
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                        }
                    }
                    .padding(14)
                }
                .frame(height: 132)
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 12) {
                    VStack(spacing: 8) {
                        ForEach(displayBlocks) { block in
                            let tint = block.kind.map { SplitlineTheme.accent(for: $0) } ?? SplitlineTheme.volt
                            let station = block.kind?.stationValue
                            let rowContent = HStack(spacing: 9) {
                                Text(block.code)
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .foregroundStyle(tint)
                                    .frame(width: 34, height: 24)
                                    .background(tint.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                                Text(block.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)

                                Spacer(minLength: 4)

                                Text(block.targetZone)
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                                    .lineLimit(1)

                                if station != nil {
                                    Image(systemName: "chevron.right")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(SplitlineTheme.slateMuted)
                                }
                            }

                            if let station {
                                Button {
                                    appState.selectedTutorialEquipment = appState.profile.equipmentProfile
                                    appState.selectedTutorial = BeginnerAcademyEngine.stationTutorials(
                                        for: appState.profile.division,
                                        useMetric: appState.profile.useMetricUnits
                                    ).first(where: { $0.station == station })
                                } label: {
                                    rowContent
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            } else {
                                rowContent
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        HardwareVoltButton(title: "Start Workout", systemImage: "play.fill") {
                            appState.launchPrescribedWorkout()
                        }

                        Button {
                            appState.pushPrescribedWorkoutToWatches()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "applewatch.radiowaves.left.and.right")
                                    .font(.system(size: 13, weight: .semibold))
                                Text("WATCH")
                                    .font(.system(size: 11.5, weight: .bold))
                                    .tracking(0.6)
                            }
                            .foregroundStyle(SplitlineTheme.cyan)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(SplitlineTheme.surfaceInset)
                            .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: SplitlineTheme.Radius.md, style: .continuous)
                                    .strokeBorder(SplitlineTheme.cyan.opacity(0.35), lineWidth: 0.75)
                            )
                        }
                        .buttonStyle(ChronoPressStyle())
                    }

                    if adaptiveSwap != nil {
                        Button {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
                                if appState.acceptedAdaptiveSwapToday {
                                    appState.revertAdaptiveWorkoutSwap()
                                } else {
                                    appState.applyAdaptiveWorkoutSwap()
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: appState.acceptedAdaptiveSwapToday ? "arrow.uturn.backward" : "leaf.fill")
                                    .font(.system(size: 10.5, weight: .bold))
                                Text(L10n.t(appState.acceptedAdaptiveSwapToday ? "Revert to Planned Session" : "Swap to Low-Fatigue Recovery", locale: locale))
                                    .font(.caption.weight(.semibold))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption2.weight(.semibold))
                            }
                            .foregroundStyle(appState.acceptedAdaptiveSwapToday ? SplitlineTheme.amber : SplitlineTheme.mint)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background((appState.acceptedAdaptiveSwapToday ? SplitlineTheme.amber : SplitlineTheme.mint).opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
            }
        }
    }

    // MARK: - Zone 2B: Longevity & Cardio Age Teaser

    private var longevityTeaserCard: some View {
        let cardio = appState.cardioAgeReport
        let resilience = appState.structuralResilienceReport
        let deltaBadge: String = {
            if cardio.ageDeltaYears < 0 { return "\(cardio.ageDeltaYears)Y" }
            if cardio.ageDeltaYears > 0 { return "+\(cardio.ageDeltaYears)Y" }
            return "EVEN"
        }()

        return Button {
            appState.showingLongevityHub = true
        } label: {
            ChronoPanel(elevated: true, padding: 13) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        MicroLabel("LONGEVITY & STRUCTURAL RESERVE", color: SplitlineTheme.mint)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 4)
                        StatusBadge(text: "TOP \(cardio.topPercent)%", tint: SplitlineTheme.cyan)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(SplitlineTheme.slate)
                    }

                    HStack(spacing: 8) {
                        MetricWell(
                            label: "CARDIO AGE",
                            value: "\(cardio.cardioAge) yrs",
                            detail: "\(deltaBadge) · VO2 \(String(format: "%.1f", cardio.vo2Max))",
                            accent: cardio.ageDeltaYears <= 0 ? SplitlineTheme.mint : SplitlineTheme.amber
                        )
                        MetricWell(
                            label: "GRIP & RESILIENCE",
                            value: "\(resilience.overallScore)/100",
                            detail: resilience.tierLabel,
                            accent: SplitlineTheme.volt
                        )
                    }
                }
            }
        }
        .buttonStyle(ChronoPressStyle())
    }

    // MARK: - Zone 3: Friendly Quick Start & 8-Station Visual Carousel

    private var friendlyQuickStartBar: some View {
        ChronoPanel(padding: 12) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MicroLabel("NEW HERE? PICK ONE TO START", color: SplitlineTheme.mint)
                    Spacer()
                    Button("Hide") {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
                            appState.dismissedStarterCard = true
                            appState.persist()
                        }
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.slate)
                }

                HStack(spacing: 8) {
                    quickTourPill(title: "Stations", icon: "photo.stack.fill", tint: SplitlineTheme.cyan) {
                        appState.openCoach(sectionIndex: 1)
                    }
                    quickTourPill(title: "10-Min Win", icon: "headphones", tint: SplitlineTheme.volt) {
                        appState.showingQuickWinSheet = true
                    }
                    quickTourPill(title: "Try 1st Drill", icon: "play.circle.fill", tint: SplitlineTheme.mint) {
                        appState.launchStationDrill(station: .skiErg, includeCompromisedRun: true)
                    }
                }
            }
        }
    }

    private func quickTourPill(title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(tint.opacity(0.11))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(tint.opacity(0.32), lineWidth: 0.75)
            )
        }
        .buttonStyle(ChronoPressStyle())
    }

    private var stationGalleryStrip: some View {
        let tutorials = BeginnerAcademyEngine.stationTutorials(
            for: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )
        let hasSwap = appState.profile.equipmentProfile != .officialHyrox || !appState.profile.activeJointFlags.isEmpty

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                MicroLabel("EXPLORE THE 8 STATIONS", color: SplitlineTheme.cyan)
                Spacer()
                Button("See All") {
                    appState.openCoach(sectionIndex: 1)
                }
                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                .foregroundStyle(SplitlineTheme.volt)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(tutorials) { tutorial in
                        let guide = StationVisualGuideEngine.guide(
                            for: tutorial.station,
                            division: appState.profile.division,
                            useMetric: appState.profile.useMetricUnits
                        )
                        let swap = hasSwap
                            ? EquipmentSwapEngine.swap(
                                for: tutorial.station,
                                equipment: appState.profile.equipmentProfile,
                                division: appState.profile.division,
                                useMetric: appState.profile.useMetricUnits,
                                activeJoints: appState.profile.activeJointFlags
                            )
                            : nil
                        let isMastered = appState.completedLessonIDs.contains(tutorial.id)

                        Button {
                            appState.selectedTutorial = tutorial
                        } label: {
                            StationHeroBannerCard(
                                tutorial: tutorial,
                                guide: guide,
                                swap: swap,
                                isMastered: isMastered,
                                compactCarousel: true
                            )
                        }
                        .buttonStyle(ChronoPressStyle())
                    }
                }
            }
        }
    }

    // MARK: - Zone 4: Visual Quick Actions & Collapsible Deep Insights

    private var visualQuickActionsGrid: some View {
        let runLabel = appState.profile.useMetricUnits ? "1 km" : "0.62 mi"
        return VStack(alignment: .leading, spacing: 8) {
            MicroLabel("QUICK ACTIONS")
            LazyVGrid(columns: [GridItem(.flexible(minimum: 0), spacing: 10), GridItem(.flexible(minimum: 0), spacing: 10)], spacing: 10) {
                iconActionTile(title: "Eyes-Up Audio", sub: "\(appState.coachVoiceStyle.badge) Coach", icon: "headphones", tint: SplitlineTheme.volt) {
                    appState.launchEyesUpAudioSession()
                }
                iconActionTile(title: "Voice Log", sub: "Speak Workout", icon: "mic.fill", tint: SplitlineTheme.cyan) {
                    if appState.canLogAdditionalSession {
                        appState.showingVoiceLog = true
                    } else {
                        appState.showingPaywall = true
                    }
                }
                iconActionTile(title: "Station Drill", sub: "4× Station + \(runLabel)", icon: "flame.fill", tint: SplitlineTheme.ember) {
                    appState.launchLiveSession(format: .compromisedIntervals)
                }
                iconActionTile(title: "Longevity Hub", sub: "Cardio Age & Grip", icon: "heart.text.clipboard.fill", tint: SplitlineTheme.mint) {
                    appState.showingLongevityHub = true
                }
            }
        }
    }

    private func iconActionTile(title: String, sub: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 36, height: 36)
                    .background(tint.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t(title, locale: locale))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                    Text(L10n.t(sub, locale: locale))
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                Spacer(minLength: 0)
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
            )
        }
        .buttonStyle(ChronoPressStyle())
    }

    private var moreInsightsDrawer: some View {
        let trend = appState.performanceTrend
        let health = appState.healthspanSnapshot

        return VStack(alignment: .leading, spacing: 14) {
            Button {
                withAnimation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86)) {
                    showDeepInsights.toggle()
                }
            } label: {
                ChronoPanel(padding: 13) {
                    HStack(spacing: 10) {
                        Image(systemName: "chart.bar.xaxis")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                            .frame(width: 32, height: 32)
                            .background(SplitlineTheme.cyan.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("More Insights & Tools")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            Text("Projected \(SplitlineFormatters.formatClock(trend.currentPredictedFullSeconds, alwaysIncludeHours: true)) · Healthspan · Garmin .FIT")
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: showDeepInsights ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(SplitlineTheme.volt)
                    }
                }
            }
            .buttonStyle(ChronoPressStyle())

            if showDeepInsights {
                VStack(alignment: .leading, spacing: 14) {
                    BodyReadinessDummyCard()
                    predictedFinishTrendCard
                    concurrentLoadCard
                    HealthspanScoreboardCard()

                    if appState.profile.trainingMode == .hybridLongevity {
                        hybridLongevityCard
                    }

                    HStack(spacing: 10) {
                        Button {
                            appState.useWeeklyRestPass()
                        } label: {
                            ChronoPanel(padding: 12) {
                                HStack(spacing: 8) {
                                    Image(systemName: health.hasUsedRestPassThisWeek ? "checkmark.shield.fill" : "shield.lefthalf.filled")
                                        .foregroundStyle(health.hasUsedRestPassThisWeek ? SplitlineTheme.mint : SplitlineTheme.cyan)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(L10n.t(health.hasUsedRestPassThisWeek ? "Pass Active" : "Recovery Pass", locale: locale))
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(SplitlineTheme.chalk)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.78)
                                        Text("\(health.restPassesRemainingThisMonth) left this mo")
                                            .font(.caption2)
                                            .foregroundStyle(SplitlineTheme.slate)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.78)
                                    }
                                }
                            }
                            .frame(maxHeight: .infinity, alignment: .top)
                        }
                        .buttonStyle(ChronoPressStyle())

                        Button {
                            appState.showingBenchmarks = true
                        } label: {
                            ChronoPanel(padding: 12) {
                                HStack(spacing: 8) {
                                    Image(systemName: "trophy.fill")
                                        .foregroundStyle(SplitlineTheme.volt)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(L10n.t("Station PRs", locale: locale))
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(SplitlineTheme.chalk)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.78)
                                        Text(L10n.t("Goals & Tiers", locale: locale))
                                            .font(.caption2)
                                            .foregroundStyle(SplitlineTheme.slate)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.78)
                                    }
                                }
                            }
                            .frame(maxHeight: .infinity, alignment: .top)
                        }
                        .buttonStyle(ChronoPressStyle())
                    }
                    .fixedSize(horizontal: false, vertical: true)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        iconActionTile(title: "Full Race", sub: "24-Stage Live HUD", icon: "stopwatch.fill", tint: SplitlineTheme.volt) {
                            appState.launchLiveSession(format: .fullRace)
                        }
                        iconActionTile(title: "Half Sim", sub: "12-Stage Live HUD", icon: "timer", tint: SplitlineTheme.cyan) {
                            appState.launchLiveSession(format: .halfSim)
                        }
                        iconActionTile(title: "Doubles Planner", sub: "Partner Splits", icon: "person.2.fill", tint: SplitlineTheme.mint) {
                            appState.showingDoublesStrategist = true
                        }
                        iconActionTile(title: "Import .FIT", sub: "Garmin Activity", icon: "square.and.arrow.down.fill", tint: SplitlineTheme.amber) {
                            showingFITImporter = true
                        }
                    }

                    recentSessionCard
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    // MARK: - Deep Insights Cards

    private var predictedFinishTrendCard: some View {
        let trend = appState.performanceTrend
        let recentPoints = Array(trend.historyPoints.suffix(6))
        let mins = recentPoints.map { $0.predictedFullSeconds / 60.0 }
        let maxMin = (mins.max() ?? 90) + 1.0
        let span = max(2.0, maxMin - ((mins.min() ?? 60) - 1.0))

        return Button {
            appState.showingBenchmarks = true
        } label: {
            ChronoPanel(elevated: true) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        MicroLabel("PREDICTED FINISH & PERCENTILE", color: SplitlineTheme.cyan)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer()
                        StatusBadge(text: "TOP \(trend.overallTopPercentile)% · \(appState.profile.division.shortCode)", tint: SplitlineTheme.cyan)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(SplitlineFormatters.formatClock(trend.currentPredictedFullSeconds, alwaysIncludeHours: true))
                            .font(SplitlineTheme.heroDigits(32))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .foregroundStyle(trend.deltaVsGoalSeconds <= 0 ? SplitlineTheme.mint : SplitlineTheme.volt)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(SplitlineFormatters.formatDelta(trend.deltaVsGoalSeconds)) vs goal")
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(trend.deltaVsGoalSeconds <= 0 ? SplitlineTheme.mint : SplitlineTheme.amber)
                                .lineLimit(1)
                            if let baseDelta = trend.deltaVsBaselineSeconds, baseDelta != 0 {
                                Text("\(SplitlineFormatters.formatDelta(baseDelta)) trend")
                                    .font(SplitlineTheme.chronoDigits(10, weight: .semibold))
                                    .foregroundStyle(baseDelta < 0 ? SplitlineTheme.mint : SplitlineTheme.ember)
                                    .lineLimit(1)
                            }
                        }

                        Spacer(minLength: 4)

                        if recentPoints.count >= 2 {
                            VStack(alignment: .trailing, spacing: 2) {
                                Chart(recentPoints) { pt in
                                    let speedGain = maxMin - (pt.predictedFullSeconds / 60.0)
                                    LineMark(
                                        x: .value("Date", pt.date),
                                        y: .value("Faster", speedGain)
                                    )
                                    .foregroundStyle(SplitlineTheme.volt)
                                    .lineStyle(StrokeStyle(lineWidth: 2))

                                    PointMark(
                                        x: .value("Date", pt.date),
                                        y: .value("Faster", speedGain)
                                    )
                                    .foregroundStyle(SplitlineTheme.cyan)
                                    .symbolSize(16)
                                }
                                .chartYScale(domain: 0...span)
                                .chartXAxis(.hidden)
                                .chartYAxis(.hidden)
                                .frame(width: 78, height: 30)

                                Text("FASTER ↑")
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .foregroundStyle(SplitlineTheme.slateMuted)
                            }
                        }
                    }

                    Text(trend.biggestGainSummary)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(SplitlineTheme.slate)
                        .lineLimit(2)
                }
            }
        }
        .buttonStyle(ChronoPressStyle())
    }

    private var concurrentLoadCard: some View {
        let snap = appState.loadSnapshot
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        MicroLabel("WEEKLY TRAINING BALANCE")
                        Text(snap.state.badgeTitle)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                        HStack(spacing: 10) {
                            Text("HRV \(Int((snap.latestHRV ?? 64).rounded())) ms")
                            Text("·")
                            Text("RHR \(snap.latestRHR ?? 49) bpm")
                        }
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .semibold))
                        .foregroundStyle(SplitlineTheme.slate)
                    }
                    Spacer()
                    ChronoReadinessDial(score: snap.readinessScore)
                }

                PrecisionLoadBar(
                    label: "RUNNING WORKLOAD",
                    value: snap.runLoad7d,
                    tint: SplitlineTheme.cyan
                )

                PrecisionLoadBar(
                    label: "STRENGTH & STATION WORKLOAD",
                    value: snap.strengthLoad7d,
                    tint: SplitlineTheme.ember
                )

                HStack(spacing: 8) {
                    metricChip(label: "LOAD RATIO", value: String(format: "%.2f", snap.acwr), tint: snap.acwr > 1.35 ? SplitlineTheme.ember : SplitlineTheme.mint)
                        .frame(maxWidth: .infinity)
                    metricChip(label: "LEG FRESH", value: "\(snap.eccentricRecoveryScore)%", tint: snap.eccentricRecoveryScore < 55 ? SplitlineTheme.amber : SplitlineTheme.cyan)
                        .frame(maxWidth: .infinity)
                    metricChip(label: "EASY PACE", value: "\(snap.zoneLowPct)%", tint: snap.zoneLowPct >= 70 ? SplitlineTheme.volt : SplitlineTheme.amber)
                        .frame(maxWidth: .infinity)
                }

                HStack {
                    Spacer()
                    Button("Edit Body & HR →") {
                        appState.showingBodyMetricsSheet = true
                    }
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
        }
    }

    private var hybridLongevityCard: some View {
        let long = appState.longevitySnapshot
        return Button {
            appState.showingLongevityHub = true
        } label: {
            ChronoPanel {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        MicroLabel("FITNESS & LONGEVITY", color: SplitlineTheme.mint)
                        Spacer()
                        Text(long.polarizedGrade)
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(minimum: 0), spacing: 8), GridItem(.flexible(minimum: 0), spacing: 8)], spacing: 8) {
                        metricChip(label: "CARDIO FITNESS", value: long.vo2TierLabel, tint: SplitlineTheme.mint)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        metricChip(label: "EFFICIENCY", value: long.aerobicEfficiencyLabel, tint: SplitlineTheme.cyan)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text(long.topRecommendation)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .buttonStyle(ChronoPressStyle())
    }

    private func metricChip(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(SplitlineTheme.microHeader(8.5))
                .foregroundStyle(SplitlineTheme.slate)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
            Text(value)
                .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                .foregroundStyle(tint)
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(SplitlineTheme.surfaceInset)
        .clipShape(RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SplitlineTheme.Radius.sm, style: .continuous)
                .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.6)
        )
    }

    @ViewBuilder
    private var recentSessionCard: some View {
        if let latest = appState.sessions.first {
            let drift = PacingEngine.analyzeDrift(session: latest)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    MicroLabel("RECENT WORKOUT")
                    Spacer()
                    Button("ALL SPLITS") {
                        appState.selectedTab = .splits
                    }
                    .font(SplitlineTheme.microHeader(10.5))
                    .tracking(1.2)
                    .foregroundStyle(SplitlineTheme.volt)
                }

                Button {
                    selectedRecentSession = latest
                } label: {
                    ChronoPanel {
                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text(latest.source.badgeText)
                                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.cyan)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(SplitlineTheme.cyan.opacity(0.14))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                    Text(latest.format.displayName)
                                        .font(.caption)
                                        .foregroundStyle(SplitlineTheme.slate)
                                }
                                Text(latest.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                Text("Pace Drop: +\(appState.profile.useMetricUnits ? Int(drift.averageDriftSecPerKm.rounded()) : Int((drift.averageDriftSecPerKm * 1.60934).rounded()))s/\(appState.profile.useMetricUnits ? "km" : "mi") · Transitions \(SplitlineFormatters.formatClock(drift.totalRoxzoneSeconds))")
                                    .font(.caption)
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text(SplitlineFormatters.formatClock(latest.totalDuration))
                                    .font(SplitlineTheme.chronoDigits(20, weight: .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(SplitlineTheme.chalk)
                                DeltaPill(seconds: latest.totalDelta)
                            }
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}
