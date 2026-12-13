import SwiftUI

@main
struct SplitlineApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(appState)
                .preferredColorScheme(.dark)
                .tint(SplitlineTheme.volt)
                .onOpenURL { url in
                    if url.pathExtension.lowercased() == "fit" {
                        appState.importFITFile(url: url)
                    } else if appState.garminBridge.handleOpenURL(url) {
                        appState.showToast("Garmin watch paired: \(appState.garminBridge.pairedDeviceName ?? "Connected")")
                    }
                }
        }
    }
}
