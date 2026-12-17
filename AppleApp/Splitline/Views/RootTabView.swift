import SwiftUI
import SplitlineCore

struct RootTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.locale) private var locale

    var body: some View {
        @Bindable var state = appState

        ZStack(alignment: .top) {
            TabView(selection: $state.selectedTab) {
                TodayView()
                    .tabItem {
                        Label(MainTab.today.localizedTitle(locale: locale), systemImage: MainTab.today.systemImage)
                    }
                    .tag(MainTab.today)

                CoachHubView()
                    .tabItem {
                        Label(MainTab.coach.localizedTitle(locale: locale), systemImage: MainTab.coach.systemImage)
                    }
                    .tag(MainTab.coach)

                RacePlanView()
                    .tabItem {
                        Label(MainTab.plan.localizedTitle(locale: locale), systemImage: MainTab.plan.systemImage)
                    }
                    .tag(MainTab.plan)

                LogsView()
                    .tabItem {
                        Label(MainTab.splits.localizedTitle(locale: locale), systemImage: MainTab.splits.systemImage)
                    }
                    .tag(MainTab.splits)

                SyncAndSettingsView()
                    .tabItem {
                        Label(MainTab.settings.localizedTitle(locale: locale), systemImage: MainTab.settings.systemImage)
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
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.25), value: appState.toastBanner)
        .fullScreenCover(item: $state.activeLivePlan, onDismiss: {
            appState.flushPendingPresentation()
        }) { plan in
            LiveRaceSessionView(
                plan: plan,
                autoAdvanceIntervals: appState.activeLiveAutoAdvance,
                forceVoiceCoach: appState.activeLiveForceVoice
            )
            .environment(appState)
            .environment(\.locale, appState.effectiveLocale)
        }
        .sheet(item: $state.newlyCompletedSession, onDismiss: {
            appState.flushPendingPresentation()
        }) { session in
            NavigationStack {
                RaceDetailView(session: session)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(L10n.t("Done", locale: appState.effectiveLocale)) {
                                appState.newlyCompletedSession = nil
                            }
                            .foregroundStyle(SplitlineTheme.volt)
                        }
                    }
            }
            .environment(appState)
            .environment(\.locale, appState.effectiveLocale)
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingPaywall, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            PaywallView()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingComparison, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            RaceComparisonView()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingPlaybook, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            RacePlaybookView()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingBenchmarks, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            StationBenchmarksView()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingLogRace, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            LogRaceSheet()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(item: $state.selectedDetailSession, onDismiss: {
            appState.flushPendingPresentation()
        }) { session in
            NavigationStack {
                RaceDetailView(session: session)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(L10n.t("Done", locale: appState.effectiveLocale)) {
                                appState.selectedDetailSession = nil
                            }
                            .foregroundStyle(SplitlineTheme.volt)
                        }
                    }
            }
            .environment(appState)
            .environment(\.locale, appState.effectiveLocale)
            .preferredColorScheme(.dark)
        }
        .sheet(item: $state.selectedTutorial, onDismiss: {
            appState.selectedTutorialEquipment = nil
            appState.flushPendingPresentation()
        }) { tutorial in
            StationTutorialSheet(
                tutorial: tutorial,
                initialEquipment: appState.selectedTutorialEquipment
            )
            .environment(appState)
            .environment(\.locale, appState.effectiveLocale)
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingGlossary, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            HyroxGlossarySheet()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingVoiceLog, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            VoiceQuickLogSheet()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingBodyMetricsSheet, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            BodyMetricsSheet()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingDoublesStrategist, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            DoublesStrategistSheet()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingQuickWinSheet, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            QuickWinWorkoutSheet()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingEquipmentSheet, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            EquipmentSetupSheet()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingLongevityHub, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            LongevityHubSheet()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $state.showingVoiceStudio, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            NavigationStack {
                VoiceStudioView(isModal: true)
            }
            .environment(appState)
            .environment(\.locale, appState.effectiveLocale)
            .preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: $state.showingOnboarding, onDismiss: {
            appState.flushPendingPresentation()
        }) {
            OnboardingFlowView()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
        }
    }
}
