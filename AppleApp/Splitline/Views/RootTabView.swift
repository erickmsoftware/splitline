import SwiftUI
import SplitlineCore

struct RootTabView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var state = appState

        ZStack(alignment: .top) {
            TabView(selection: $state.selectedTab) {
                TodayView()
                    .tabItem {
                        Label(MainTab.today.title, systemImage: MainTab.today.systemImage)
                    }
                    .tag(MainTab.today)

                CoachHubView()
                    .tabItem {
                        Label(MainTab.coach.title, systemImage: MainTab.coach.systemImage)
                    }
                    .tag(MainTab.coach)

                RacePlanView()
                    .tabItem {
                        Label(MainTab.plan.title, systemImage: MainTab.plan.systemImage)
                    }
                    .tag(MainTab.plan)

                LogsView()
                    .tabItem {
                        Label(MainTab.splits.title, systemImage: MainTab.splits.systemImage)
                    }
                    .tag(MainTab.splits)

                SyncAndSettingsView()
                    .tabItem {
                        Label(MainTab.settings.title, systemImage: MainTab.settings.systemImage)
                    }
                    .tag(MainTab.settings)
            }
            .toolbarBackground(SplitlineTheme.obsidian, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)

            if let toast = appState.toastBanner {
                HStack(spacing: 8) {
                    Circle()
                        .fill(SplitlineTheme.volt)
                        .frame(width: 7, height: 7)
                    Text(toast)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SplitlineTheme.chalk)
                        .lineLimit(2)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(SplitlineTheme.surfaceElevated)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(SplitlineTheme.volt.opacity(0.45), lineWidth: 0.75))
                .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.25), value: appState.toastBanner)
        .fullScreenCover(item: $state.activeLivePlan) { plan in
            LiveRaceSessionView(plan: plan, autoAdvanceIntervals: appState.activeLiveAutoAdvance)
                .environment(appState)
        }
        .sheet(item: $state.newlyCompletedSession) { session in
            NavigationStack {
                RaceDetailView(session: session)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") {
                                appState.newlyCompletedSession = nil
                            }
                            .foregroundStyle(SplitlineTheme.volt)
                        }
                    }
            }
            .environment(appState)
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingPaywall) {
            PaywallView()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingComparison) {
            RaceComparisonView()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingPlaybook) {
            RacePlaybookView()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingBenchmarks) {
            StationBenchmarksView()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingLogRace) {
            LogRaceSheet()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(item: $state.selectedDetailSession) { session in
            NavigationStack {
                RaceDetailView(session: session)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") {
                                appState.selectedDetailSession = nil
                            }
                            .foregroundStyle(SplitlineTheme.volt)
                        }
                    }
            }
            .environment(appState)
            .preferredColorScheme(.dark)
        }
        .sheet(item: $state.selectedTutorial) { tutorial in
            StationTutorialSheet(tutorial: tutorial)
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingGlossary) {
            HyroxGlossarySheet()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingVoiceLog) {
            VoiceQuickLogSheet()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingBodyMetricsSheet) {
            BodyMetricsSheet()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingDoublesStrategist) {
            DoublesStrategistSheet()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingQuickWinSheet) {
            QuickWinWorkoutSheet()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingEquipmentSheet) {
            EquipmentSetupSheet()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: $state.showingOnboarding) {
            OnboardingFlowView()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
    }
}
