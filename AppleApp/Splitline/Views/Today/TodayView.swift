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
        HStack {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(SplitlineTheme.volt)
                    .frame(width: 3, height: 15)
                Text("SPLITLINE")
                    .font(.system(size: 15, weight: .heavy))
                    .tracking(2.4)
                    .foregroundStyle(SplitlineTheme.chalk)
            }
            Spacer()
            Button {
                if !appState.storeKit.effectiveProAccess {
                    appState.showingPaywall = true
                } else {
                    appState.selectedTab = .gear
                }
            } label: {
                Text(appState.storeKit.effectiveProAccess ? "PRO ACTIVE" : "UPGRADE PRO")
                    .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                    .foregroundStyle(appState.storeKit.effectiveProAccess ? SplitlineTheme.obsidian : SplitlineTheme.volt)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(appState.storeKit.effectiveProAccess ? SplitlineTheme.volt : SplitlineTheme.volt.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(SplitlineTheme.volt.opacity(0.35), lineWidth: 0.75)
                    )
            }
            .buttonStyle(.plain)
        }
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

    private var weeklyMomentumCard: some View {
        let retention = appState.retentionSnapshot
        return Button {
            appState.selectedTab = .coach
        } label: {
            ChronoPanel(padding: 12) {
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
            }
        }
        .buttonStyle(ChronoPressStyle())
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
                            MicroLabel("RACE PLAYBOOK", color: SplitlineTheme.volt)
                            Spacer()
                            Text("\(packed)/\(playbook.gearChecklist.count)")
                                .font(SplitlineTheme.chronoDigits(10.5, weight: .bold))
                                .foregroundStyle(packed == playbook.gearChecklist.count ? SplitlineTheme.mint : SplitlineTheme.volt)
                        }
                        Text("Fueling & Gear Brief")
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
                            MicroLabel("PR BOARD", color: SplitlineTheme.cyan)
                            Spacer()
                            Text(overview.overallTier.rawValue.components(separatedBy: " · ").first ?? "PR")
                                .font(SplitlineTheme.chronoDigits(10, weight: .bold))
                                .foregroundStyle(SplitlineTheme.cyan)
                        }
                        Text("Benchmarks & Splits")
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
                        MicroLabel("CONCURRENT LOAD · 7D")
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
                    label: "AEROBIC / RUN STRAIN",
                    value: snap.runLoad7d,
                    tint: SplitlineTheme.cyan
                )

                PrecisionLoadBar(
                    label: "MUSCULAR / STATION STRAIN",
                    value: snap.strengthLoad7d,
                    tint: SplitlineTheme.ember
                )

                HairlineDivider()

                Text(snap.state.coachingDirective)
                    .font(.footnote)
                    .foregroundStyle(SplitlineTheme.slate)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var prescribedWorkoutCard: some View {
        let workout = appState.loadSnapshot.prescribedWorkout
        return ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("TODAY'S PRESCRIPTION", color: SplitlineTheme.volt)
                    Spacer()
                    Text("\(workout.estimatedMinutes) MIN")
                        .font(SplitlineTheme.chronoDigits(11, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(SplitlineTheme.chalk)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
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
                        appState.launchLiveSession(format: workout.launchFormat)
                    }
                    HardwareGhostButton(title: "Send to Watch", systemImage: "arrow.triangle.2.circlepath") {
                        appState.syncPlanToWatches()
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private var quickLaunchStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            MicroLabel("QUICK EXECUTION MODES")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                quickTile(title: "Full Race", sub: "8×1km + 8 Stations", code: "FULL", tint: SplitlineTheme.volt) {
                    appState.launchLiveSession(format: .fullRace)
                }
                quickTile(title: "Half Sim", sub: "4×1km + 4 Stations", code: "HALF", tint: SplitlineTheme.cyan) {
                    appState.launchLiveSession(format: .halfSim)
                }
                quickTile(title: "Compromised 4×1", sub: "Station → 1km Brick", code: "BRICK", tint: SplitlineTheme.ember) {
                    appState.launchLiveSession(format: .compromisedIntervals)
                }
                quickTile(title: "Import Garmin .FIT", sub: "Parse Watch Splits", code: ".FIT", tint: SplitlineTheme.amber) {
                    showingFITImporter = true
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
            MicroLabel("1-TAP COMPROMISED STATION BRICKS")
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
                                Text(hasRun ? "\(station.shortName) + 1km" : "100 Wall Balls")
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
                    MicroLabel("LATEST TELEMETRY")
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
                                Text("Compromised Drift: +\(Int(drift.averageDriftSecPerKm.rounded()))s/km · Roxzone \(SplitlineFormatters.formatClock(drift.totalRoxzoneSeconds))")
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
