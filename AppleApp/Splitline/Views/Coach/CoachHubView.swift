import SwiftUI
import SplitlineCore

private enum CoachSection: String, CaseIterable, Identifiable {
    case plan = "Training Plan"
    case tutorials = "Tutorials"
    case foundations = "Basics"

    var id: String { rawValue }
}

struct CoachHubView: View {
    @Environment(AppState.self) private var appState

    @State private var selectedSection: CoachSection = .plan
    @State private var starterSelectedWeek: Int = 1
    @State private var raceSelectedWeek: Int?
    @State private var useStarterTwelveWeekTrack: Bool = false
    @State private var hasInitializedTrack: Bool = false
    @State private var expandedLessonID: String? = "lesson-architecture"
    @State private var fiveKMinutes: Double = 24.0
    @State private var strengthBackground: StrengthBackground = .balancedGym
    @State private var selectedAnswers: [String: Int] = [:]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    topHeaderBar
                    sectionPicker

                    switch selectedSection {
                    case .plan:
                        eightWeekPlanSection
                    case .tutorials:
                        stationTutorialsSection
                    case .foundations:
                        hyrox101Section
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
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

    // MARK: - Top Header & Segmented Switch

    private var topHeaderBar: some View {
        let retention = appState.retentionSnapshot
        return HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                MicroLabel("TRAINING PLAN & GUIDES", color: SplitlineTheme.volt)
                Text("Race Coaching")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
            }
            Spacer()
            HStack(spacing: 8) {
                Button {
                    appState.showingGlossary = true
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                        .frame(width: 34, height: 34)
                        .background(SplitlineTheme.cyan.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)

                VStack(alignment: .trailing, spacing: 2) {
                    MicroLabel("STREAK")
                    Text("\(retention.activeWeekStreak)W")
                        .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                        .foregroundStyle(retention.activeWeekStreak > 0 ? SplitlineTheme.mint : SplitlineTheme.slate)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(SplitlineTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
                )

                VStack(alignment: .trailing, spacing: 2) {
                    MicroLabel("READY", color: SplitlineTheme.volt)
                    Text("\(retention.readinessCompletionPercent)%")
                        .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                        .foregroundStyle(SplitlineTheme.volt)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(SplitlineTheme.volt.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(SplitlineTheme.volt.opacity(0.35), lineWidth: 0.75)
                )
            }
        }
    }

    private var sectionPicker: some View {
        HStack(spacing: 6) {
            ForEach(CoachSection.allCases) { sec in
                let active = selectedSection == sec
                Button {
                    selectedSection = sec
                } label: {
                    Text(sec.rawValue)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(active ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(active ? SplitlineTheme.volt : SplitlineTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(active ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: 0.75)
                        )
                }
                .buttonStyle(ChronoPressStyle())
            }
        }
    }

    // MARK: - 1. 8-Week Coaching Plan

    private var eightWeekPlanSection: some View {
        let weeks = useStarterTwelveWeekTrack ? appState.starterTwelveWeekPlan : appState.eightWeekPlan
        let recommendedWeek = useStarterTwelveWeekTrack ? 1 : appState.retentionSnapshot.recommendedWeekNumber
        let activeNum = useStarterTwelveWeekTrack ? starterSelectedWeek : (raceSelectedWeek ?? recommendedWeek)
        let activeWeek = weeks.first(where: { $0.weekNumber == activeNum }) ?? weeks.first!
        let completedInWeek = activeWeek.sessions.filter { appState.completedPlanWorkoutIDs.contains($0.id) }.count

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Button {
                        useStarterTwelveWeekTrack = true
                    } label: {
                        Text("Starter 12-Wk")
                            .font(.caption.weight(.bold))
                            .lineLimit(1)
                            .foregroundStyle(useStarterTwelveWeekTrack ? SplitlineTheme.obsidian : SplitlineTheme.slate)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(useStarterTwelveWeekTrack ? SplitlineTheme.mint : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        useStarterTwelveWeekTrack = false
                    } label: {
                        Text("Race 8-Wk")
                            .font(.caption.weight(.bold))
                            .lineLimit(1)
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

                Spacer()

                Button {
                    appState.showingEquipmentSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: appState.profile.equipmentProfile.systemImage)
                            .font(.system(size: 10, weight: .bold))
                        Text("\(appState.profile.equipmentProfile.shortBadge) · Change")
                            .font(SplitlineTheme.chronoDigits(10, weight: .bold))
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

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(weeks) { week in
                        let isSelected = week.weekNumber == activeWeek.weekNumber
                        let isRecommended = week.weekNumber == recommendedWeek
                        let doneCount = week.sessions.filter { appState.completedPlanWorkoutIDs.contains($0.id) }.count
                        let totalInWeek = max(1, week.sessions.count)
                        Button {
                            if useStarterTwelveWeekTrack {
                                starterSelectedWeek = week.weekNumber
                            } else {
                                raceSelectedWeek = week.weekNumber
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

            ChronoPanel(elevated: true) {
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
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            ForEach(activeWeek.sessions) { item in
                let isDone = appState.completedPlanWorkoutIDs.contains(item.id)
                ChronoPanel {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 8) {
                            Button {
                                appState.togglePlanWorkoutCompleted(item.id)
                            } label: {
                                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(isDone ? SplitlineTheme.mint : SplitlineTheme.slate)
                            }
                            .buttonStyle(.plain)

                            Text(item.dayLabel)
                                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                .foregroundStyle(SplitlineTheme.volt)
                                .lineLimit(1)

                            Text(item.focusTag)
                                .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(SplitlineTheme.cyan.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                .lineLimit(1)

                            Spacer()

                            Text("\(item.estimatedMinutes) MIN")
                                .font(SplitlineTheme.chronoDigits(10.5, weight: .semibold))
                                .foregroundStyle(SplitlineTheme.slate)
                                .lineLimit(1)
                        }

                        Text(item.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(isDone ? SplitlineTheme.slate : SplitlineTheme.chalk)
                            .strikethrough(isDone, color: SplitlineTheme.slate)

                        Text(item.prescription)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(SplitlineTheme.chalk.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)

                        HairlineDivider()

                        HStack(alignment: .center, spacing: 10) {
                            Text(item.coachingNote)
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.slate)
                                .fixedSize(horizontal: false, vertical: true)

                            Spacer(minLength: 4)

                            Button {
                                appState.pushCoachSessionToWatches(item)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "applewatch.radiowaves.left.and.right")
                                        .font(.system(size: 9, weight: .bold))
                                    Text("Watch")
                                        .font(.caption2.weight(.bold))
                                }
                                .foregroundStyle(SplitlineTheme.cyan)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(SplitlineTheme.cyan.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                            .buttonStyle(ChronoPressStyle())

                            if useStarterTwelveWeekTrack || item.launchFormat != nil || item.drillStation != nil {
                                Button {
                                    appState.launchCoachSession(item)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "play.fill")
                                            .font(.system(size: 9, weight: .bold))
                                        Text("Launch")
                                            .font(.caption2.weight(.bold))
                                    }
                                    .foregroundStyle(SplitlineTheme.obsidian)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(SplitlineTheme.volt)
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                }
                                .buttonStyle(ChronoPressStyle())
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 2. Station Tutorials

    private var stationTutorialsSection: some View {
        let tutorials = BeginnerAcademyEngine.stationTutorials(
            for: appState.profile.division,
            useMetric: appState.profile.useMetricUnits
        )
        let masteredCount = tutorials.filter { appState.completedLessonIDs.contains($0.id) }.count

        return VStack(alignment: .leading, spacing: 12) {
            ChronoPanel(elevated: true) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        MicroLabel("OFFICIAL STATION FORM MASTERY", color: SplitlineTheme.volt)
                        Spacer()
                        Text("\(masteredCount)/\(tutorials.count) MASTERED")
                            .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                            .foregroundStyle(masteredCount == tutorials.count ? SplitlineTheme.mint : SplitlineTheme.volt)
                    }

                    GeometryReader { geo in
                        let frac = Double(masteredCount) / Double(max(1, tutorials.count))
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.08))
                            RoundedRectangle(cornerRadius: 3)
                                .fill(SplitlineTheme.volt)
                                .frame(width: max(6, geo.size.width * frac))
                        }
                    }
                    .frame(height: 6)

                    Text("Tap any station for division weights (\(appState.profile.division.displayName)), 3-step technique, judge no-rep rules, and a scaled drill.")
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.slate)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            ForEach(tutorials) { tutorial in
                let isMastered = appState.completedLessonIDs.contains(tutorial.id)
                let guide = StationVisualGuideEngine.guide(
                    for: tutorial.station,
                    division: appState.profile.division,
                    useMetric: appState.profile.useMetricUnits
                )
                Button {
                    appState.selectedTutorial = tutorial
                } label: {
                    ChronoPanel {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Text(tutorial.officialSpec)
                                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.ember)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(SplitlineTheme.ember.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 5))
                                    .lineLimit(1)

                                Spacer()

                                if isMastered {
                                    Label("MASTERED", systemImage: "checkmark.seal.fill")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(SplitlineTheme.mint)
                                        .lineLimit(1)
                                } else {
                                    Text(tutorial.difficultyBadge)
                                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                                        .foregroundStyle(SplitlineTheme.cyan)
                                        .lineLimit(1)
                                }
                            }

                            let hasVariation = appState.profile.equipmentProfile != .officialHyrox || !appState.profile.activeJointFlags.isEmpty
                            let swap = hasVariation
                                ? EquipmentSwapEngine.swap(
                                    for: tutorial.station,
                                    equipment: appState.profile.equipmentProfile,
                                    division: appState.profile.division,
                                    useMetric: appState.profile.useMetricUnits,
                                    activeJoints: appState.profile.activeJointFlags
                                )
                                : nil

                            HStack(spacing: 12) {
                                if let swap {
                                    VariationMiniDiagramBadge(
                                        pattern: swap.movementPattern,
                                        isJointModified: swap.isJointModified
                                    )
                                } else {
                                    StationThumbnailBadge(guide: guide, orderNumber: tutorial.orderNumber)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(tutorial.station.displayName)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                    Text(tutorial.beginnerPacingRule)
                                        .font(.caption)
                                        .foregroundStyle(SplitlineTheme.slate)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                    if let swap {
                                        Text("\(swap.isJointModified ? "Joint-Safe: " : "Gym Swap: ")\(swap.substituteTitle)")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(SplitlineTheme.mint)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }
                    }
                }
                .buttonStyle(ChronoPressStyle())
            }
        }
    }

    // MARK: - 3. HYROX 101, Estimator, Rules Self-Check & Milestones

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
            doublesPlannerCard
            firstRaceEstimatorCard
            foundationsLessonsCard
            rulesSelfCheckCard
            milestonesCard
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
                        Text("Split all 8 stations by strength, set transition handoffs & export your Game Plan card.")
                            .font(.caption)
                            .foregroundStyle(SplitlineTheme.slate)
                            .fixedSize(horizontal: false, vertical: true)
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
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("8×1KM RUN PACE")
                            .font(SplitlineTheme.microHeader(9.5))
                            .foregroundStyle(SplitlineTheme.slate)
                        Text(SplitlineFormatters.formatPace(estimate.projectedRun1kmSeconds, useMetric: appState.profile.useMetricUnits))
                            .font(SplitlineTheme.chronoDigits(13, weight: .bold))
                            .foregroundStyle(SplitlineTheme.cyan)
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
                    }
                    Slider(value: $fiveKMinutes, in: 17...40, step: 0.5)
                        .tint(SplitlineTheme.volt)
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

                Text(estimate.rationale)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)

                HardwareVoltButton(title: "Apply Goal to My Race Plan", systemImage: "scope") {
                    appState.applyEstimatedGoal(estimate)
                }
            }
        }
    }

    private var foundationsLessonsCard: some View {
        let lessons = BeginnerAcademyEngine.foundationsLessons()
        return VStack(alignment: .leading, spacing: 10) {
            MicroLabel("FOUNDATIONS BRIEFINGS (4 READS)")
            ForEach(lessons) { lesson in
                let isExpanded = expandedLessonID == lesson.id
                let isDone = appState.completedLessonIDs.contains(lesson.id)
                ChronoPanel {
                    VStack(alignment: .leading, spacing: 10) {
                        Button {
                            expandedLessonID = isExpanded ? nil : lesson.id
                        } label: {
                            HStack(spacing: 10) {
                                Text(lesson.code)
                                    .font(SplitlineTheme.chronoDigits(12, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.obsidian)
                                    .frame(width: 28, height: 24)
                                    .background(isDone ? SplitlineTheme.mint : SplitlineTheme.volt)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lesson.title)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(SplitlineTheme.chalk)
                                    Text("\(lesson.readMinutes) min read · \(lesson.subtitle)")
                                        .font(.caption2)
                                        .foregroundStyle(SplitlineTheme.slate)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                        }
                        .buttonStyle(.plain)

                        if isExpanded {
                            HairlineDivider()
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(lesson.bulletTakeaways, id: \.self) { point in
                                    HStack(alignment: .top, spacing: 8) {
                                        Circle()
                                            .fill(SplitlineTheme.cyan)
                                            .frame(width: 5, height: 5)
                                            .padding(.top, 6)
                                        Text(point)
                                            .font(.caption)
                                            .foregroundStyle(SplitlineTheme.chalk)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }

                                Text("PRO TIP: \(lesson.proTip)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.volt)
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(SplitlineTheme.volt.opacity(0.09))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))

                                HardwareGhostButton(
                                    title: isDone ? "Read & Completed" : "Mark Briefing Complete",
                                    systemImage: isDone ? "checkmark.circle.fill" : "checkmark",
                                    tint: isDone ? SplitlineTheme.mint : SplitlineTheme.volt
                                ) {
                                    appState.toggleLessonCompleted(lesson.id)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var rulesSelfCheckCard: some View {
        let questions = BeginnerAcademyEngine.rulesCheckQuestions()
        let passed = appState.completedQuizIDs.count

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                MicroLabel("RACE-LEGAL RULES CHECK")
                Spacer()
                Text("\(passed)/\(questions.count) CLEARED")
                    .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                    .foregroundStyle(passed == questions.count ? SplitlineTheme.mint : SplitlineTheme.amber)
            }

            ForEach(questions) { q in
                let chosen = selectedAnswers[q.id]
                let alreadyCleared = appState.completedQuizIDs.contains(q.id)
                ChronoPanel {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            MicroLabel(q.stationLabel, color: SplitlineTheme.cyan)
                            Spacer()
                            if alreadyCleared {
                                Label("PASSED", systemImage: "checkmark.shield.fill")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.mint)
                            }
                        }

                        Text(q.question)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .fixedSize(horizontal: false, vertical: true)

                        VStack(spacing: 6) {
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
                                    selectedAnswers[q.id] = idx
                                    if idx == q.correctIndex {
                                        appState.markQuizPassed(q.id)
                                    }
                                } label: {
                                    HStack(alignment: .top, spacing: 8) {
                                        Image(systemName: isChosen ? (isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill") : "circle")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(isChosen ? highlightColor : SplitlineTheme.slate)
                                            .padding(.top, 2)
                                        Text(option)
                                            .font(.caption)
                                            .foregroundStyle(SplitlineTheme.chalk)
                                            .multilineTextAlignment(.leading)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer()
                                    }
                                    .padding(10)
                                    .background(SplitlineTheme.obsidian)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(highlightColor, lineWidth: isChosen || (chosen != nil && isCorrect) ? 1.0 : 0.6)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if chosen != nil || alreadyCleared {
                            Text(q.explanation)
                                .font(.caption2)
                                .foregroundStyle(SplitlineTheme.mint)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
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
                    }
                }
            }
        }
    }
}
