import Charts
import SwiftUI
import SplitlineCore
import UniformTypeIdentifiers

struct TodayView: View {
    @Environment(AppState.self) private var appState
    @State private var showingFITImporter = false
    @State private var selectedRecentSession: RaceSession?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    brandTopBar
                    commandHeader
                    morningBriefingCard
                    if let swap = appState.loadSnapshot.adaptiveSwap {
                        adaptiveSwapCard(swap)
                    }
                    if appState.profile.trainingMode == .hybridLongevity || appState.profile.experienceLevel == .startingFresh {
                        HealthspanScoreboardCard()
                    }
                    if appState.profile.trainingMode == .hybridLongevity {
                        hybridLongevityCard
                    }
                    predictedFinishTrendCard
                    if appState.profile.trainingMode == .racePrep && appState.profile.experienceLevel != .startingFresh {
                        HealthspanScoreboardCard()
                    }
                    if appState.guidedModeEnabled && !appState.dismissedStarterCard {
                        starterGuideCard
                    }
                    weeklyMomentumCard
                    racePrepStrip
                    concurrentLoadCard
                    prescribedWorkoutCard
                    quickLaunchStrip
                    stationBricksStrip
                    recentSessionCard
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
        }
    }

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
        }
    }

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

    private var commandHeader: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                MicroLabel("\(appState.profile.division.displayName) · \(appState.profile.archetype.displayName)")
                Text(appState.profile.targetRaceName)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                MicroLabel("RACE COUNTDOWN", color: SplitlineTheme.volt)
                Text("T-\(appState.profile.daysToRace)D")
                    .font(SplitlineTheme.chronoDigits(22, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(SplitlineTheme.chalk)
            }
        }
        .padding(.top, 2)
    }

    private var starterGuideCard: some View {
        let hasFoundation = !BeginnersLessonCheck.hasCompletedFoundation(appState.completedLessonIDs) ? false : true
        let tutorialsMastered = BeginnerAcademyEngine.stationTutorials(for: appState.profile.division, useMetric: appState.profile.useMetricUnits)
            .filter { appState.completedLessonIDs.contains($0.id) }.count
        let rulesPassed = appState.completedQuizIDs.count
        let hasRealSession = appState.sessions.contains { !$0.isDemoData }

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    MicroLabel("START HERE · YOUR FIRST HYROX", color: SplitlineTheme.volt)
                    Spacer()
                    Button("Hide") {
                        appState.dismissedStarterCard = true
                        appState.persist()
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.slate)
                }

                starterRow(
                    step: "01",
                    title: "Learn how HYROX works",
                    subtitle: "4 short reads · format, Roxzone & rules",
                    done: hasFoundation
                ) {
                    appState.openCoach(sectionIndex: 2)
                }

                starterRow(
                    step: "02",
                    title: "Study your first 3 stations",
                    subtitle: "\(tutorialsMastered)/8 stations mastered",
                    done: tutorialsMastered >= 3
                ) {
                    appState.openCoach(sectionIndex: 1)
                }

                starterRow(
                    step: "03",
                    title: "Pass the Race-Legal Quiz",
                    subtitle: "\(rulesPassed)/6 judge & penalty checks cleared",
                    done: rulesPassed >= 4
                ) {
                    appState.openCoach(sectionIndex: 2)
                }

                starterRow(
                    step: "04",
                    title: "Try a guided beginner drill",
                    subtitle: appState.profile.useMetricUnits ? "1,000 m SkiErg + steady 1 km with live cues" : "1,000 m SkiErg + steady 0.62 mi with live cues",
                    done: hasRealSession
                ) {
                    appState.launchStationDrill(station: .skiErg, includeCompromisedRun: true)
                }
            }
        }
    }

    private func starterRow(step: String, title: String, subtitle: String, done: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if done {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(SplitlineTheme.mint)
                        .frame(width: 26, height: 22)
                } else {
                    Text(step)
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .foregroundStyle(SplitlineTheme.obsidian)
                        .frame(width: 26, height: 22)
                        .background(SplitlineTheme.volt)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(done ? SplitlineTheme.slate : SplitlineTheme.chalk)
                        .strikethrough(done, color: SplitlineTheme.slate)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(SplitlineTheme.slate)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(SplitlineTheme.cyan)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(ChronoPressStyle())
    }

    private var weeklyMomentumCard: some View {
        let retention = appState.retentionSnapshot
        let health = appState.healthspanSnapshot
        return ChronoPanel(padding: 12) {
            VStack(alignment: .leading, spacing: 10) {
                Button {
                    appState.selectedTab = .coach
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                MicroLabel("WEEKLY MOMENTUM & ACADEMY", color: SplitlineTheme.cyan)
                                Text(retention.nextCoachActionTitle)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text("\(retention.activeWeekStreak)W STREAK")
                                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                .foregroundStyle(retention.activeWeekStreak > 0 ? SplitlineTheme.mint : SplitlineTheme.amber)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background((retention.activeWeekStreak > 0 ? SplitlineTheme.mint : SplitlineTheme.amber).opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .lineLimit(1)
                        }

                        HStack(spacing: 4) {
                            ForEach(0..<retention.weeklyTarget, id: \.self) { idx in
                                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                    .fill(idx < retention.currentWeekSessions ? SplitlineTheme.volt : Color.white.opacity(0.10))
                                    .frame(height: 5)
                            }
                        }

                        HStack(spacing: 12) {
                            Text("\(retention.currentWeekSessions)/\(retention.weeklyTarget) THIS WEEK")
                                .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                .foregroundStyle(SplitlineTheme.volt)
                                .lineLimit(1)
                            Text("·")
                                .foregroundStyle(SplitlineTheme.slate)
                            Text("ACADEMY \(retention.academyCompletedCount)/\(retention.academyTotalCount)")
                                .font(SplitlineTheme.chronoDigits(10, weight: .semibold))
                                .foregroundStyle(SplitlineTheme.slate)
                                .lineLimit(1)
                            Spacer()
                            HStack(spacing: 3) {
                                Text("Open Coach")
                                    .font(.caption2.weight(.bold))
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .foregroundStyle(SplitlineTheme.cyan)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                HairlineDivider()

                HStack(spacing: 8) {
                    Button {
                        appState.showingQuickWinSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "bolt.heart.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text("10-Min Quick Win")
                                .font(.caption2.weight(.bold))
                        }
                        .foregroundStyle(SplitlineTheme.volt)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                        .background(SplitlineTheme.volt.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(SplitlineTheme.volt.opacity(0.30), lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.useWeeklyRestPass()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: health.hasUsedRestPassThisWeek ? "checkmark.shield.fill" : "shield.lefthalf.filled")
                                .font(.system(size: 11, weight: .bold))
                            Text(health.hasUsedRestPassThisWeek ? "Recovery Pass Active" : "Recovery Pass (\(health.restPassesRemainingThisMonth))")
                                .font(.caption2.weight(.bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(health.hasUsedRestPassThisWeek ? SplitlineTheme.mint : SplitlineTheme.cyan)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                        .background((health.hasUsedRestPassThisWeek ? SplitlineTheme.mint : SplitlineTheme.cyan).opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder((health.hasUsedRestPassThisWeek ? SplitlineTheme.mint : SplitlineTheme.cyan).opacity(0.30), lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var racePrepStrip: some View {
        let playbook = RacePlaybookEngine.build(for: appState.activePlan, profile: appState.profile)
        let packed = playbook.gearChecklist.filter { appState.checklistCompletedIDs.contains($0.id) }.count
        let overview = StationBenchmarkEngine.evaluate(
            sessions: appState.sessions,
            activePlan: appState.activePlan,
            division: appState.profile.division,
            manualPRs: appState.manualStationPRs
        )

        return HStack(spacing: 10) {
            Button {
                appState.showingPlaybook = true
            } label: {
                ChronoPanel(padding: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                MicroLabel("RACE DAY PREP", color: SplitlineTheme.volt)
                                Spacer()
                                Text("\(packed)/\(playbook.gearChecklist.count)")
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .foregroundStyle(packed == playbook.gearChecklist.count ? SplitlineTheme.mint : SplitlineTheme.volt)
                            }
                            Text("Fueling & Gear Checklist")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(SplitlineTheme.chalk)
                                .lineLimit(1)
                        }
                    }
                }
                .buttonStyle(ChronoPressStyle())

                Button {
                    appState.showingBenchmarks = true
                } label: {
                    ChronoPanel(padding: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                MicroLabel("PERSONAL BESTS", color: SplitlineTheme.cyan)
                                Spacer()
                                Text(overview.overallTier.rawValue.components(separatedBy: " · ").first ?? "PR")
                                    .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                            }
                            Text("Station Times & Goals")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(SplitlineTheme.chalk)
                            .lineLimit(1)
                    }
                }
            }
            .buttonStyle(ChronoPressStyle())
        }
    }

    private var concurrentLoadCard: some View {
        let snap = appState.loadSnapshot
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            MicroLabel("WEEKLY TRAINING BALANCE")
                            Button {
                                appState.showingGlossary = true
                            } label: {
                                Image(systemName: "questionmark.circle")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(SplitlineTheme.cyan)
                            }
                            .buttonStyle(.plain)
                        }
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

                HairlineDivider()

                Text(snap.state.coachingDirective)
                    .font(.footnote)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)

                if let bioTip = snap.biomechanicalTip {
                    Text(bioTip)
                        .font(.caption)
                        .foregroundStyle(SplitlineTheme.cyan)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 8) {
                    metricChip(label: "LOAD RATIO", value: String(format: "%.2f", snap.acwr), tint: snap.acwr > 1.35 ? SplitlineTheme.ember : SplitlineTheme.mint)
                    metricChip(label: "LEG FRESHNESS", value: "\(snap.eccentricRecoveryScore)%", tint: snap.eccentricRecoveryScore < 55 ? SplitlineTheme.amber : SplitlineTheme.cyan)
                    metricChip(label: "EASY PACE", value: "\(snap.zoneLowPct)%", tint: snap.zoneLowPct >= 70 ? SplitlineTheme.volt : SplitlineTheme.amber)
                    Spacer()
                    Button("Body & HR") {
                        appState.showingBodyMetricsSheet = true
                    }
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .foregroundStyle(SplitlineTheme.volt)
                }
            }
        }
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

    private var morningBriefingCard: some View {
        let snap = appState.loadSnapshot
        let hrvStatus = snap.hrvZScore >= 0.5 ? "HRV Above Avg" : (snap.hrvZScore <= -0.8 ? "HRV Below Avg" : "HRV Normal")
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    MicroLabel(appState.onDeviceAI.engineBadge, color: SplitlineTheme.cyan)
                        .lineLimit(1)
                    Spacer()
                    StatusBadge(text: appState.profile.trainingMode.shortBadge, tint: SplitlineTheme.volt)
                }

                Text(appState.morningBriefingText.isEmpty ? snap.state.coachingDirective : appState.morningBriefingText)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .fixedSize(horizontal: false, vertical: true)

                // Easy / Moderate / Hard effort bar + quick biometrics
                GeometryReader { geo in
                    let total = max(1, snap.zoneLowPct + snap.zoneMidPct + snap.zoneHighPct)
                    let usable = max(12, geo.size.width - 4)
                    HStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(SplitlineTheme.mint)
                            .frame(width: max(4, usable * Double(snap.zoneLowPct) / Double(total)))
                        RoundedRectangle(cornerRadius: 2)
                            .fill(SplitlineTheme.amber)
                            .frame(width: max(4, usable * Double(snap.zoneMidPct) / Double(total)))
                        RoundedRectangle(cornerRadius: 2)
                            .fill(SplitlineTheme.ember)
                            .frame(width: max(4, usable * Double(snap.zoneHighPct) / Double(total)))
                    }
                }
                .frame(height: 5)

                HStack {
                    Text(hrvStatus)
                    Text("·")
                    Text("SLEEP \(snap.latestSleepHours.map { String(format: "%.1fh", $0) } ?? String(format: "%.1fh", appState.profile.sleepHoursBaseline))")
                    Spacer()
                    Text("Easy \(snap.zoneLowPct)% · Mod \(snap.zoneMidPct)% · Hard \(snap.zoneHighPct)%")
                }
                .font(SplitlineTheme.chronoDigits(10, weight: .semibold))
                .foregroundStyle(SplitlineTheme.slate)
            }
        }
    }

    private func adaptiveSwapCard(_ swap: AdaptiveWorkoutSwap) -> some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MicroLabel(swap.reasonBadge, color: SplitlineTheme.amber)
                    Spacer()
                    if appState.acceptedAdaptiveSwapToday {
                        Text("ACTIVE TODAY")
                            .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                            .foregroundStyle(SplitlineTheme.mint)
                    }
                }
                Text("Adapt Today: \(swap.adaptedWorkout.title)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text("\(swap.summary) \(swap.physiologicalWhy)")
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
                if appState.acceptedAdaptiveSwapToday {
                    HStack(spacing: 10) {
                        HardwareVoltButton(
                            title: appState.storeKit.effectiveProAccess ? "Re-Sync to Watch" : "Upgrade to Push Watch",
                            systemImage: "arrow.triangle.2.circlepath"
                        ) {
                            if appState.storeKit.effectiveProAccess {
                                appState.applyAdaptiveWorkoutSwap()
                            } else {
                                appState.showingPaywall = true
                            }
                        }
                        HardwareGhostButton(title: "Revert", systemImage: "arrow.uturn.backward") {
                            appState.revertAdaptiveWorkoutSwap()
                        }
                    }
                } else {
                    HardwareVoltButton(
                        title: appState.storeKit.effectiveProAccess ? "Adapt & Sync to Watch" : "Adapt Today's Workout",
                        systemImage: "arrow.triangle.2.circlepath"
                    ) {
                        appState.applyAdaptiveWorkoutSwap()
                    }
                }
            }
        }
    }

    private var hybridLongevityCard: some View {
        let long = appState.longevitySnapshot
        return ChronoPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MicroLabel("FITNESS & LONGEVITY", color: SplitlineTheme.mint)
                    Spacer()
                    Text(long.polarizedGrade)
                        .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                        .foregroundStyle(SplitlineTheme.cyan)
                }
                HStack(spacing: 12) {
                    metricChip(label: "CARDIO FITNESS", value: long.vo2TierLabel, tint: SplitlineTheme.mint)
                    metricChip(label: "EFFICIENCY", value: long.aerobicEfficiencyLabel, tint: SplitlineTheme.cyan)
                    metricChip(label: "SLED / WEIGHT", value: String(format: "%.2f×", long.sledToBodyweightRatio), tint: SplitlineTheme.ember)
                }
                Text(long.topRecommendation)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var prescribedWorkoutCard: some View {
        let workout = appState.activePrescribedWorkout
        let hasTags = appState.acceptedAdaptiveSwapToday
            || appState.profile.equipmentProfile != .officialHyrox
            || !appState.profile.activeJointFlags.isEmpty

        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    MicroLabel("TODAY'S WORKOUT", color: SplitlineTheme.volt)
                    Spacer()
                    Text("\(workout.estimatedMinutes) MIN")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(SplitlineTheme.chalk)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(SplitlineTheme.surfaceInset)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }

                if hasTags {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            if appState.acceptedAdaptiveSwapToday {
                                StatusBadge(text: "RECOVERY", tint: SplitlineTheme.mint, filled: true)
                            }
                            if appState.profile.equipmentProfile != .officialHyrox {
                                StatusBadge(text: "GYM · \(appState.profile.equipmentProfile.shortBadge)", tint: SplitlineTheme.cyan)
                            }
                            if !appState.profile.activeJointFlags.isEmpty {
                                StatusBadge(text: "JOINT-SAFE", tint: SplitlineTheme.amber)
                            }
                        }
                    }
                }

                Text(workout.title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(SplitlineTheme.chalk)

                Text(workout.subtitle)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)

                HairlineDivider()

                VStack(spacing: 10) {
                    ForEach(workout.blocks) { block in
                        HStack(alignment: .top, spacing: 10) {
                            Text(block.code)
                                .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                                .foregroundStyle(SplitlineTheme.volt)
                                .frame(width: 30, alignment: .leading)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(block.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                Text(block.prescription)
                                    .font(.caption)
                                    .foregroundStyle(SplitlineTheme.slate)
                            }
                            Spacer()
                            Text(block.targetZone)
                                .font(SplitlineTheme.chronoDigits(11, weight: .semibold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }
                    }
                }

                HStack(spacing: 10) {
                    HardwareVoltButton(title: "Start Live", systemImage: "play.fill") {
                        appState.launchPrescribedWorkout()
                    }
                    HardwareGhostButton(title: "Send to Watch", systemImage: "arrow.triangle.2.circlepath") {
                        appState.pushPrescribedWorkoutToWatches()
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private var quickLaunchStrip: some View {
        let runLabel = appState.profile.useMetricUnits ? "1 km" : "0.62 mi"
        return VStack(alignment: .leading, spacing: 8) {
            MicroLabel("QUICK START WORKOUTS")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                quickTile(title: "Full Race", sub: "8× \(runLabel) + 8 Stations", code: "FULL", tint: SplitlineTheme.volt) {
                    appState.launchLiveSession(format: .fullRace)
                }
                quickTile(title: "Half Sim", sub: "4× \(runLabel) + 4 Stations", code: "HALF", tint: SplitlineTheme.cyan) {
                    appState.launchLiveSession(format: .halfSim)
                }
                quickTile(title: "Voice Quick Log", sub: "Speak Splits & Effort", code: "MIC", tint: SplitlineTheme.cyan) {
                    if appState.canLogAdditionalSession {
                        appState.showingVoiceLog = true
                    } else {
                        appState.showingPaywall = true
                    }
                }
                quickTile(title: "Body & Heart Rate", sub: "\(appState.profile.formattedWeight) · \(appState.profile.formattedHeight)", code: "BODY", tint: SplitlineTheme.mint) {
                    appState.showingBodyMetricsSheet = true
                }
                quickTile(title: "Import Garmin .FIT", sub: "Load Watch Workout", code: ".FIT", tint: SplitlineTheme.amber) {
                    showingFITImporter = true
                }
                quickTile(title: "Station + Run 4×1", sub: "Station → \(runLabel) Repeat", code: "4×1", tint: SplitlineTheme.ember) {
                    appState.launchLiveSession(format: .compromisedIntervals)
                }
                quickTile(title: "10-Min Quick Win", sub: "Audio Run-Walk & Swaps", code: "10M", tint: SplitlineTheme.volt) {
                    appState.showingQuickWinSheet = true
                }
                quickTile(title: "Doubles Planner", sub: "Split Stations & Game Plan", code: "DBL", tint: SplitlineTheme.cyan) {
                    appState.showingDoublesStrategist = true
                }
            }
        }
    }

    private func quickTile(title: String, sub: String, code: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(code)
                        .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(tint.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(SplitlineTheme.slate)
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.chalk)
                    .lineLimit(1)
                Text(sub)
                    .font(.caption2)
                    .foregroundStyle(SplitlineTheme.slate)
                    .lineLimit(1)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
    }

    private var stationBricksStrip: some View {
        let brickStations: [HybridStation] = [.skiErg, .sledPush, .burpeeBroadJump, .sandbagLunges, .wallBalls]

        return VStack(alignment: .leading, spacing: 8) {
            MicroLabel("QUICK STATION + RUN DRILLS")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(brickStations) { station in
                        let hasRun = station != .wallBalls
                        Button {
                            appState.launchStationDrill(station: station, includeCompromisedRun: hasRun)
                        } label: {
                            HStack(spacing: 8) {
                                Text(station.compactCode)
                                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.ember)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(SplitlineTheme.ember.opacity(0.16))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                Text(hasRun ? (appState.profile.useMetricUnits ? "\(station.shortName) + 1 km" : "\(station.shortName) + 0.62 mi") : "Wall Balls Drill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SplitlineTheme.chalk)
                                Image(systemName: "play.fill")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(SplitlineTheme.volt)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(SplitlineTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(SplitlineTheme.hairline, lineWidth: 0.75)
                            )
                        }
                        .buttonStyle(ChronoPressStyle())
                    }
                }
            }
        }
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

private enum BeginnersLessonCheck {
    static func hasCompletedFoundation(_ ids: Set<String>) -> Bool {
        BeginnerAcademyEngine.foundationsLessons().contains { ids.contains($0.id) }
    }
}
