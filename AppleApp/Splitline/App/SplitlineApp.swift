import SwiftUI

@main
struct SplitlineApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(appState)
                .environment(\.locale, appState.effectiveLocale)
                .preferredColorScheme(.dark)
                .tint(SplitlineTheme.volt)
                .onOpenURL { url in
                    if url.pathExtension.lowercased() == "fit" {
                        appState.importFITFile(url: url)
                    } else if appState.garminBridge.handleOpenURL(url) {
                        appState.showToast("Garmin watch paired: \(appState.garminBridge.pairedDeviceName ?? "Connected")")
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .background {
                        appState.flushCloudSyncIfNeeded()
                    }
                }
        }
    }
}
