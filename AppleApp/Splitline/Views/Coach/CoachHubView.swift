import SplitlineCore
import SwiftUI

private enum CoachSection: String, CaseIterable, Identifiable {
    case plan = "Plan"
    case tutorials = "Stations"
    case foundations = "Play & Learn"

    var id: String { rawValue }
}

struct CoachHubView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @Namespace private var tabNamespace

    @State private var selectedSection: CoachSection = .plan
    @State private var starterSelectedWeek: Int = 1
    @State private var raceSelectedWeek: Int?
    @State private var useStarterTwelveWeekTrack: Bool = false
    @State private var hasInitializedTrack: Bool = false
    @State private var fiveKMinutes: Double = 24.0
    @State private var strengthBackground: StrengthBackground = .balancedGym
    @State private var selectedAnswers: [String: Int] = [:]
    @State private var activeCallIndex: Int = 0
    @State private var celebrationTrigger: Int = 0
    @State private var previewedSessionID: String? = nil
    @State private var galleryEquipment: GymEquipmentProfile? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        topHeaderBar
                        sectionPicker

                        Group {
                            switch selectedSection {
                            case .plan:
                                eightWeekPlanSection
                            case .tutorials:
                                stationTutorialsSection
                            case .foundations:
                                hyrox101Section
                            }
                        }
                        .id(selectedSection)
                        .transition(.opacity)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }

                CelebrationBurstView(trigger: celebrationTrigger)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sensoryFeedback(.success, trigger: celebrationTrigger)
            .onAppear {
                if !hasInitializedTrack {
                    useStarterTwelveWeekTrack = (appState.profile.experienceLevel == .startingFresh)
                    hasInitializedTrack = true
                }
                if raceSelectedWeek == nil {
                    raceSelectedWeek = appState.retentionSnapshot.recommendedWeekNumber
                }
                syncSectionFromAppState()
            }
            .onChange(of: appState.profile.experienceLevel) { _, newLevel in
                useStarterTwelveWeekTrack = (newLevel == .startingFresh)
            }
            .onChange(of: appState.coachSelectedSectionIndex) { _, _ in
                syncSectionFromAppState()
            }
            .onChange(of: selectedSection) { _, newSection in
                let idx = CoachSection.allCases.firstIndex(of: newSection) ?? 0
                if appState.coachSelectedSectionIndex != idx {
                    appState.coachSelectedSectionIndex = idx
                }
            }
        }
    }

    private func syncSectionFromAppState() {
        let all = CoachSection.allCases
        let clamped = max(0, min(all.count - 1, appState.coachSelectedSectionIndex))
        if selectedSection != all[clamped] {
            selectedSection = all[clamped]
        }
    }

    // MARK: - Top Header & Sliding Segmented Switch

    private var topHeaderBar: some View {
        let retention = appState.retentionSnapshot
        return HStack(alignment: .bottom, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                MicroLabel("COACHING & FORM VISUALS", color: SplitlineTheme.volt)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(L10n.t("Race Coaching", locale: locale))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }
            Spacer(minLength: 4)
            HStack(spacing: 6) {
                Button {
                    appState.showingGlossary = true
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                        .frame(width: 32, height: 34)
                        .background(SplitlineTheme.cyan.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("HYROX Guide & Glossary")

                HStack(spacing: 6) {
                    Text("\(retention.activeWeekStreak)W")
                        .foregroundStyle(retention.activeWeekStreak > 0 ? SplitlineTheme.mint : SplitlineTheme.slate)
                    Text("·")
                        .foregroundStyle(SplitlineTheme.slateMuted)
                    Text("\(retention.readinessCompletionPercent)% READY")
                        .foregroundStyle(SplitlineTheme.volt)
                }
                .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(SplitlineTheme.surface)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
                )
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private var sectionPicker: some View {
        HStack(spacing: 4) {
            ForEach(CoachSection.allCases) { sec in
                let active = selectedSection == sec
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.82)) {
                        selectedSection = sec
                    }
                } label: {
                    Text(L10n.t(sec.rawValue, locale: locale))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            if active {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(SplitlineTheme.volt)
                                    .matchedGeometryEffect(id: "coachTabPill", in: tabNamespace)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(SplitlineTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
        )
    }

    // MARK: - 1. Training Plan

    private var eightWeekPlanSection: some View {
        let weeks = useStarterTwelveWeekTrack ? appState.starterTwelveWeekPlan : appState.eightWeekPlan
        let starterRecommendedWeek = weeks.first(where: { week in
            week.sessions.contains(where: { !appState.completedPlanWorkoutIDs.contains($0.id) })
        })?.weekNumber ?? weeks.last?.weekNumber ?? 1
        let recommendedWeek = useStarterTwelveWeekTrack ? starterRecommendedWeek : appState.retentionSnapshot.recommendedWeekNumber
        let activeNum = useStarterTwelveWeekTrack ? starterSelectedWeek : (raceSelectedWeek ?? recommendedWeek)
        let activeWeek = weeks.first(where: { $0.weekNumber == activeNum }) ?? weeks.first
        let completedInWeek = activeWeek?.sessions.filter { appState.completedPlanWorkoutIDs.contains($0.id) }.count ?? 0

        return VStack(alignment: .leading, spacing: 14) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    trackSelectorPills
                    Spacer(minLength: 4)
                    equipmentSwapBadgeButton
                }
                VStack(alignment: .leading, spacing: 8) {
                    trackSelectorPills
                    equipmentSwapBadgeButton
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(weeks) { week in
                        let isSelected = week.weekNumber == (activeWeek?.weekNumber ?? 1)
                        let isRecommended = week.weekNumber == recommendedWeek
                        let doneCount = week.sessions.filter { appState.completedPlanWorkoutIDs.contains($0.id) }.count
                        let totalInWeek = max(1, week.sessions.count)
                        Button {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) {
                                if useStarterTwelveWeekTrack {
                                    starterSelectedWeek = week.weekNumber
                                } else {
                                    raceSelectedWeek = week.weekNumber
                                }
                            }
                        } label: {
                            VStack(spacing: 3) {
                                Text("WK \(String(format: "%02d", week.weekNumber))")
                                    .font(SplitlineTheme.chronoDigits(11.5, weight: .bold))
                                    .foregroundStyle(isSelected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                Text(isRecommended ? "NOW" : "\(doneCount)/\(totalInWeek)")
                                    .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                    .foregroundStyle(
                                        isSelected
                                        ? SplitlineTheme.obsidian.opacity(0.8)
                                        : (doneCount == totalInWeek ? SplitlineTheme.mint : SplitlineTheme.slate)
                                    )
                            }
                            .frame(width: 58, height: 48)
                            .background(isSelected ? SplitlineTheme.volt : SplitlineTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? SplitlineTheme.volt : (isRecommended ? SplitlineTheme.cyan.opacity(0.6) : SplitlineTheme.hairline),
                                        lineWidth: 0.75
                                    )
                            )
                        }
                        .buttonStyle(ChronoPressStyle())
                    }
                }
            }

            if let activeWeek {
            ChronoPanel(elevated: true) {
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(SplitlineTheme.cyan)
                        .frame(width: 3)
                        .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            MicroLabel(activeWeek.phase.title, color: SplitlineTheme.cyan)
                            Spacer()
                            Text("\(completedInWeek)/\(activeWeek.sessions.count) DONE")
                                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                .foregroundStyle(completedInWeek == activeWeek.sessions.count ? SplitlineTheme.mint : SplitlineTheme.volt)
                        }
                        Text(activeWeek.themeTitle)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                        Text(activeWeek.weeklyObjective)
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                            .lineLimit(2)
                    }
                }
            }
            }

            ForEach(activeWeek?.sessions ?? []) { item in
                let isDone = appState.completedPlanWorkoutIDs.contains(item.id)
                let sessionSwap: StationEquipmentSwap? = item.drillStation.map { station in
                    EquipmentSwapEngine.swap(
                        for: station,
                        equipment: appState.profile.equipmentProfile,
                        division: appState.profile.division,
                        useMetric: appState.profile.useMetricUnits,
                        activeJoints: appState.profile.activeJointFlags
                    )
                }
                let isDemoExpanded = previewedSessionID == item.id

                ChronoPanel {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 10) {
                            if let station = item.drillStation {
                                Button {
                                    appState.selectedTutorialEquipment = appState.profile.equipmentProfile
                                    appState.selectedTutorial = BeginnerAcademyEngine.stationTutorials(
                                        for: appState.profile.division,
                                        useMetric: appState.profile.useMetricUnits
                                    ).first(where: { $0.station == station })
                                } label: {
                                    sessionVisualEmblem(item: item)
                                }
                                .buttonStyle(ChronoPressStyle())
                                .accessibilityLabel("Open \(station.displayName) variation guide")
                            } else {
                                sessionVisualEmblem(item: item)
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(item.dayLabel)
                                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.volt)
                                    Text(item.focusTag)
                                        .font(SplitlineTheme.chronoDigits(9, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.cyan)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(SplitlineTheme.cyan.opacity(0.14))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                        .lineLimit(1)
                                    Spacer()
                                    Text("\(item.estimatedMinutes)M")
                                        .font(SplitlineTheme.chronoDigits(10.5, weight: .semibold))
                                        .foregroundStyle(SplitlineTheme.slate)
                                }

                                Text(item.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(isDone ? SplitlineTheme.slate : SplitlineTheme.chalk)
                                    .strikethrough(isDone, color: SplitlineTheme.slate)
                                    .lineLimit(1)

                                Text(item.prescription)
                                    .font(.caption)
                                    .foregroundStyle(SplitlineTheme.chalk.opacity(0.86))
                                    .lineLimit(2)
                            }

                            Button {
                                let wasDone = isDone
                                withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.72)) {
                                    appState.togglePlanWorkoutCompleted(item.id)
                                    if !wasDone {
                                        celebrationTrigger += 1
                                    }
                                }
                            } label: {
                                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 22, weight: .semibold))
                                    .foregroundStyle(isDone ? SplitlineTheme.mint : SplitlineTheme.slate)
                                    .scaleEffect(isDone ? 1.05 : 1.0)
                                    .frame(width: 34, height: 34)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(isDone ? "Mark \(item.title) incomplete" : "Mark \(item.title) complete")
                        }

                        HairlineDivider()

                        HStack(alignment: .center, spacing: 8) {
                            Text(item.coachingNote)
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                                .lineLimit(2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(SplitlineTheme.surfaceInset)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                            Spacer(minLength: 4)

                            if sessionSwap != nil {
                                Button {
                                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) {
                                        previewedSessionID = isDemoExpanded ? nil : item.id
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: isDemoExpanded ? "figure.stand.line.dotted.figure.stand" : "play.rectangle.fill")
                                            .font(.system(size: 10, weight: .bold))
                                        Text(L10n.t("Form Demo", locale: locale))
                                            .font(.caption2.weight(.bold))
                                            .lineLimit(1)
                                    }
                                    .foregroundStyle(isDemoExpanded ? SplitlineTheme.obsidian : SplitlineTheme.mint)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(isDemoExpanded ? SplitlineTheme.mint : SplitlineTheme.mint.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                }
                                .buttonStyle(ChronoPressStyle())
                            }

                            Button {
                                appState.pushCoachSessionToWatches(item)
                            } label: {
                                Image(systemName: "applewatch.radiowaves.left.and.right")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                                    .frame(width: 34, height: 30)
                                    .background(SplitlineTheme.cyan.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            }
                            .buttonStyle(ChronoPressStyle())
                            .accessibilityLabel("Send \(item.title) to Watch")

                            Button {
                                appState.launchCoachSession(item)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 9, weight: .bold))
                                    Text("Go")
                                        .font(.caption2.weight(.bold))
                                }
                                .foregroundStyle(SplitlineTheme.obsidian)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(SplitlineTheme.volt)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            }
                            .buttonStyle(ChronoPressStyle())
                        }

                        if isDemoExpanded, let sessionSwap {
                            VariationFormVisualCard(swap: sessionSwap, showCompactHeader: false) {
                                appState.speakVariationWalkthrough(sessionSwap)
                            }
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func sessionVisualEmblem(item: CoachSessionItem) -> some View {
        if let station = item.drillStation {
            let hasVariation = appState.profile.equipmentProfile != .officialHyrox || !appState.profile.activeJointFlags.isEmpty
            if hasVariation {
                let swap = EquipmentSwapEngine.swap(
                    for: station,
                    equipment: appState.profile.equipmentProfile,
                    division: appState.profile.division,
                    useMetric: appState.profile.useMetricUnits,
                    activeJoints: appState.profile.activeJointFlags
                )
                VariationMiniDiagramBadge(
                    pattern: swap.movementPattern,
                    propStyle: swap.propStyle,
                    isJointModified: swap.isJointModified
                )
            } else {
                let guide = StationVisualGuideEngine.guide(
                    for: station,
                    division: appState.profile.division,
                    useMetric: appState.profile.useMetricUnits
                )
                Color.clear
                    .frame(width: 48, height: 48)
                    .overlay {
                        Image(guide.assetName)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(SplitlineTheme.hairlineStrong, lineWidth: 0.75)
                    )
            }
        } else {
            let icon = item.focusTag.localizedCaseInsensitiveContains("RUN") ? "figure.run" : "flame.fill"
            let tint = item.focusTag.localizedCaseInsensitiveContains("RUN") ? SplitlineTheme.cyan : SplitlineTheme.amber
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 48, height: 48)
                .background(tint.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(tint.opacity(0.32), lineWidth: 0.75)
                )
        }
    }

    private var trackSelectorPills: some View {
        HStack(spacing: 4) {
            Button {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                    useStarterTwelveWeekTrack = true
                }
            } label: {
                Text("Starter 12-Wk")
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .foregroundStyle(useStarterTwelveWeekTrack ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(useStarterTwelveWeekTrack ? SplitlineTheme.mint : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                    useStarterTwelveWeekTrack = false
                }
            } label: {
                Text("Race 8-Wk")
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .foregroundStyle(!useStarterTwelveWeekTrack ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(!useStarterTwelveWeekTrack ? SplitlineTheme.volt : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(3)
        .background(SplitlineTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
        )
    }

    private var equipmentSwapBadgeButton: some View {
        Button {
            appState.showingEquipmentSheet = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: appState.profile.equipmentProfile.systemImage)
                    .font(.system(size: 10, weight: .bold))
                Text("\(appState.profile.equipmentProfile.shortBadge) · Swap")
                    .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .foregroundStyle(SplitlineTheme.cyan)
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(SplitlineTheme.cyan.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(SplitlineTheme.cyan.opacity(0.32), lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 2. Visual Station Gallery

    private var stationTutorialsSection: some View {
        let tutorials = BeginnerAcademyEngine.stationTutorials(
            for: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )
        let masteredCount = tutorials.filter { appState.completedLessonIDs.contains($0.id) }.count
        let activeGalleryEquipment = galleryEquipment ?? appState.profile.equipmentProfile
        let hasVariation = activeGalleryEquipment != .officialHyrox || !appState.profile.activeJointFlags.isEmpty

        return VStack(alignment: .leading, spacing: 14) {
            ChronoPanel(elevated: true) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        AnimatedProgressRing(
                            progress: Double(masteredCount) / Double(max(1, tutorials.count)),
                            tint: SplitlineTheme.mint,
                            size: 58,
                            lineWidth: 6,
                            centerText: "\(masteredCount)/\(tutorials.count)"
                        )

                        VStack(alignment: .leading, spacing: 4) {
                            MicroLabel("STATION FORM GALLERY", color: SplitlineTheme.volt)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            Text("\(appState.profile.division.displayName) · \(activeGalleryEquipment.shortBadge)")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                            Text("Tap any card for interactive pins, auto-playing form demos & gym swaps.")
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.slate)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(GymEquipmentProfile.allCases) { gym in
                                let isSelected = activeGalleryEquipment == gym
                                Button {
                                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                                        galleryEquipment = gym
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: gym.systemImage)
                                            .font(.caption2.weight(.bold))
                                        Text(gym.shortBadge)
                                            .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    }
                                    .foregroundStyle(isSelected ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(isSelected ? SplitlineTheme.volt : SplitlineTheme.surfaceInset)
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule()
                                            .strokeBorder(isSelected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: 0.75)
                                    )
                                }
                                .buttonStyle(ChronoPressStyle())
                            }
                        }
                    }
                }
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(minimum: 0), spacing: 10),
                    GridItem(.flexible(minimum: 0), spacing: 10)
                ],
                spacing: 10
            ) {
                ForEach(tutorials) { tutorial in
                    let isMastered = appState.completedLessonIDs.contains(tutorial.id)
                    let guide = StationVisualGuideEngine.guide(
                        for: tutorial.station,
                        division: appState.profile.division,
                        useMetric: appState.profile.useMetricUnits
                    )
                    let swap = hasVariation
                        ? EquipmentSwapEngine.swap(
                            for: tutorial.station,
                            equipment: activeGalleryEquipment,
                            division: appState.profile.division,
                            useMetric: appState.profile.useMetricUnits,
                            activeJoints: appState.profile.activeJointFlags
                        )
                        : nil

                    Button {
                        appState.selectedTutorialEquipment = activeGalleryEquipment
                        appState.selectedTutorial = tutorial
                    } label: {
                        StationHeroBannerCard(
                            tutorial: tutorial,
                            guide: guide,
                            swap: swap,
                            isMastered: isMastered,
                            compactCarousel: false
                        )
                    }
                    .buttonStyle(ChronoPressStyle())
                }
            }
        }
    }

    // MARK: - 3. Play & Learn (Interactive Map, Swipeable Cards & Judge Game)

    private var hyrox101Section: some View {
        VStack(alignment: .leading, spacing: 16) {
            HyroxCourseMapCard(
                division: appState.profile.division,
                useMetric: appState.profile.useMetricUnits
            ) { station in
                appState.selectedTutorial = BeginnerAcademyEngine
                    .stationTutorials(for: appState.profile.division, useMetric: appState.profile.useMetricUnits)
                    .first(where: { $0.station == station })
            }

            swipeableFoundationsDeck

            spotTheJudgeCallGame

            doublesPlannerCard

            firstRaceEstimatorCard

            milestonesCard
        }
    }

    private var swipeableFoundationsDeck: some View {
        let lessons = BeginnerAcademyEngine.foundationsLessons()
        let doneCount = lessons.filter { appState.completedLessonIDs.contains($0.id) }.count

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                MicroLabel("SWIPEABLE RACE GUIDES", color: SplitlineTheme.cyan)
                Spacer()
                Text("\(doneCount)/\(lessons.count) CHECKED")
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .foregroundStyle(doneCount == lessons.count ? SplitlineTheme.mint : SplitlineTheme.cyan)
            }

            TabView {
                ForEach(lessons) { lesson in
                    let isDone = appState.completedLessonIDs.contains(lesson.id)
                    let emblem = lessonEmblem(code: lesson.code)

                    ChronoPanel(elevated: true, padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                Image(systemName: emblem.icon)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.obsidian)
                                    .frame(width: 36, height: 36)
                                    .background(emblem.tint)
                                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lesson.title)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                        .lineLimit(1)
                                    Text("\(lesson.readMinutes) min · \(lesson.subtitle)")
                                        .font(.caption2)
                                        .foregroundStyle(SplitlineTheme.slate)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 4)

                                Button {
                                    let wasDone = isDone
                                    withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.72)) {
                                        appState.toggleLessonCompleted(lesson.id)
                                        if !wasDone {
                                            celebrationTrigger += 1
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: isDone ? "checkmark.circle.fill" : "checkmark")
                                            .font(.caption2.weight(.bold))
                                        Text(isDone ? "Done" : "Got It")
                                            .font(.caption2.weight(.bold))
                                    }
                                    .foregroundStyle(isDone ? SplitlineTheme.obsidian : SplitlineTheme.volt)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(isDone ? SplitlineTheme.mint : SplitlineTheme.volt.opacity(0.14))
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                ForEach(Array(lesson.bulletTakeaways.prefix(2)), id: \.self) { point in
                                    HStack(alignment: .top, spacing: 7) {
                                        Circle()
                                            .fill(emblem.tint)
                                            .frame(width: 5, height: 5)
                                            .padding(.top, 5)
                                        Text(point)
                                            .font(.caption)
                                            .foregroundStyle(SplitlineTheme.chalk.opacity(0.92))
                                            .lineLimit(2)
                                    }
                                }
                            }

                            Spacer(minLength: 0)

                            Text("TIP: \(lesson.proTip)")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.volt)
                                .lineLimit(2)
                                .padding(9)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(SplitlineTheme.volt.opacity(0.09))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding(.bottom, 30)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(minHeight: 268)
        }
    }

    private func lessonEmblem(code: String) -> (icon: String, tint: Color) {
        switch code {
        case "01": ("repeat", SplitlineTheme.cyan)
        case "02": ("arrow.triangle.turn.up.right.diamond.fill", SplitlineTheme.amber)
        case "03": ("gauge.with.dots.needle.67percent", SplitlineTheme.volt)
        default: ("checkmark.shield.fill", SplitlineTheme.mint)
        }
    }

    private var spotTheJudgeCallGame: some View {
        let questions = BeginnerAcademyEngine.rulesCheckQuestions()
        let safeIndex = questions.isEmpty ? 0 : max(0, min(questions.count - 1, activeCallIndex))
        let passed = appState.completedQuizIDs.count

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                MicroLabel("SPOT THE JUDGE CALL", color: SplitlineTheme.amber)
                Spacer()
                Text("\(passed)/\(questions.count) CLEARED")
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .foregroundStyle(passed == questions.count ? SplitlineTheme.mint : SplitlineTheme.amber)
            }

            if !questions.isEmpty {
                let q = questions[safeIndex]
                let chosen = selectedAnswers[q.id]
                let alreadyCleared = appState.completedQuizIDs.contains(q.id)

                ChronoPanel(elevated: true) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            StatusBadge(text: q.stationLabel, tint: SplitlineTheme.cyan)
                            Spacer()
                            HStack(spacing: 5) {
                                ForEach(0..<questions.count, id: \.self) { idx in
                                    let isCleared = appState.completedQuizIDs.contains(questions[idx].id)
                                    Button {
                                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                                            activeCallIndex = idx
                                        }
                                    } label: {
                                        Circle()
                                            .fill(idx == safeIndex ? SplitlineTheme.volt : (isCleared ? SplitlineTheme.mint : SplitlineTheme.hairlineStrong))
                                            .frame(width: idx == safeIndex ? 9 : 6, height: idx == safeIndex ? 9 : 6)
                                            .padding(5)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Question \(idx + 1)")
                                }
                            }
                        }

                        Text(q.question)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .fixedSize(horizontal: false, vertical: true)

                        VStack(spacing: 7) {
                            ForEach(Array(q.options.enumerated()), id: \.offset) { idx, option in
                                let isChosen = chosen == idx
                                let isCorrect = idx == q.correctIndex
                                let highlightColor: Color = {
                                    guard let chosen else { return SplitlineTheme.hairline }
                                    if isCorrect { return SplitlineTheme.mint }
                                    if chosen == idx { return SplitlineTheme.ember }
                                    return SplitlineTheme.hairline
                                }()

                                Button {
                                    withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.78)) {
                                        selectedAnswers[q.id] = idx
                                        if idx == q.correctIndex {
                                            let wasCleared = appState.completedQuizIDs.contains(q.id)
                                            appState.markQuizPassed(q.id)
                                            if !wasCleared {
                                                celebrationTrigger += 1
                                            }
                                        }
                                    }
                                } label: {
                                    HStack(alignment: .center, spacing: 8) {
                                        Image(systemName: isChosen ? (isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill") : "circle")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(isChosen ? highlightColor : SplitlineTheme.slate)
                                        Text(option)
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(SplitlineTheme.chalk)
                                            .multilineTextAlignment(.leading)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer()
                                    }
                                    .padding(10)
                                    .background(SplitlineTheme.surfaceInset)
                                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .strokeBorder(highlightColor, lineWidth: isChosen || (chosen != nil && isCorrect) ? 1.1 : 0.6)
                                    )
                                }
                                .buttonStyle(ChronoPressStyle())
                            }
                        }

                        if chosen != nil || alreadyCleared {
                            HStack(spacing: 10) {
                                Text(q.explanation)
                                    .font(.caption2)
                                    .foregroundStyle(SplitlineTheme.mint)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 4)
                                Button {
                                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) {
                                        activeCallIndex = (safeIndex + 1) % questions.count
                                    }
                                } label: {
                                    HStack(spacing: 3) {
                                        Text("Next")
                                            .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 9, weight: .bold))
                                    }
                                    .foregroundStyle(SplitlineTheme.obsidian)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(SplitlineTheme.volt)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(ChronoPressStyle())
                            }
                            .padding(10)
                            .background(SplitlineTheme.mint.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
                .id(q.id)
                .transition(.opacity)
            }
        }
    }

    private var doublesPlannerCard: some View {
        Button {
            appState.showingDoublesStrategist = true
        } label: {
            ChronoPanel(elevated: true) {
                HStack(spacing: 12) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(SplitlineTheme.obsidian)
                        .frame(width: 38, height: 38)
                        .background(SplitlineTheme.cyan)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                        MicroLabel("PARTNER RACE STRATEGY", color: SplitlineTheme.cyan)
                        Text("Doubles Partner Planner")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                        Text("Split all 8 stations & export your Game Plan card.")
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                            .lineLimit(2)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
        }
        .buttonStyle(ChronoPressStyle())
    }

    private var firstRaceEstimatorCard: some View {
        let estimate = BeginnerAcademyEngine.estimateFirstRace(
            fiveKSeconds: fiveKMinutes * 60.0,
            strength: strengthBackground,
            division: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("FIRST-RACE FINISH ESTIMATOR", color: SplitlineTheme.volt)
                    Spacer()
                    Text(appState.profile.division.shortCode)
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                }

                HStack(alignment: .firstTextBaseline) {
                    Text(SplitlineFormatters.formatClock(estimate.estimatedFinishSeconds, alwaysIncludeHours: true))
                        .font(SplitlineTheme.heroDigits(36))
                        .monospacedDigit()
                        .foregroundStyle(SplitlineTheme.volt)
                        .contentTransition(.numericText())
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(appState.profile.useMetricUnits ? "8×1KM RUN PACE" : "8×0.62MI RUN PACE")
                            .font(SplitlineTheme.microHeader(9.5))
                            .foregroundStyle(SplitlineTheme.slate)
                        Text(SplitlineFormatters.formatPace(estimate.projectedRun1kmSeconds, useMetric: appState.profile.useMetricUnits))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
                            .contentTransition(.numericText())
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Current 5K Run Time")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.slate)
                        Spacer()
                        Text(SplitlineFormatters.formatClock(fiveKMinutes * 60.0))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .contentTransition(.numericText())
                    }
                    Slider(value: $fiveKMinutes, in: 17...40, step: 0.5)
                        .tint(SplitlineTheme.volt)
                        .sensoryFeedback(.selection, trigger: Int(fiveKMinutes * 2))
                }

                HStack(spacing: 6) {
                    ForEach(StrengthBackground.allCases) { bg in
                        let selected = strengthBackground == bg
                        Button {
                            strengthBackground = bg
                        } label: {
                            Text(bg == .runningFirst ? "Runner" : (bg == .balancedGym ? "Balanced" : "Strength"))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(selected ? SplitlineTheme.obsidian : SplitlineTheme.chalk)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(selected ? SplitlineTheme.cyan : SplitlineTheme.obsidian)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HardwareVoltButton(title: "Apply Goal to My Race Plan", systemImage: "scope") {
                    appState.applyEstimatedGoal(estimate)
                }
            }
        }
    }

    private var milestonesCard: some View {
        let milestones = appState.retentionSnapshot.milestones
        return VStack(alignment: .leading, spacing: 10) {
            MicroLabel("HYBRID MILESTONES")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(milestones) { ms in
                    ChronoPanel(padding: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(ms.code)
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .foregroundStyle(ms.isUnlocked ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(ms.isUnlocked ? SplitlineTheme.mint : Color.white.opacity(0.08))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                Spacer()
                                Image(systemName: ms.isUnlocked ? "checkmark.seal.fill" : "lock.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(ms.isUnlocked ? SplitlineTheme.mint : SplitlineTheme.slateMuted)
                            }
                            Text(ms.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(ms.isUnlocked ? SplitlineTheme.chalk : SplitlineTheme.slate)
                                .lineLimit(1)
                            Text(ms.detail)
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxHeight: .infinity, alignment: .top)
                    }
                    .frame(maxHeight: .infinity)
                    .overlay(
                        RoundedRectangle(cornerRadius: SplitlineTheme.Radius.lg, style: .continuous)
                            .strokeBorder(ms.isUnlocked ? SplitlineTheme.mint.opacity(0.45) : Color.clear, lineWidth: 0.9)
                    )
                }
            }
        }
    }
}
