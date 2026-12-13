import SwiftUI

@main
struct SplitlineWatchApp: App {
    @State private var controller = WatchSessionController()

    var body: some Scene {
        WindowGroup {
            Group {
                if controller.isRunning {
                    WatchActiveRaceView(controller: controller)
                } else {
                    WatchLauncherView(controller: controller)
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}
