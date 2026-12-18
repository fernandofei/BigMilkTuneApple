import BigMilkTuneCore
import SwiftUI

@main
struct BigMilkTuneWatchApp: App {
    @StateObject private var viewModel = BigMilkTuneViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                WatchHomeView(viewModel: viewModel)
            }
            .tint(BigMilkColors.candyAppleRed)
            .onChange(of: scenePhase) { newPhase in
                if newPhase == .background {
                    viewModel.stopAllAudio()
                }
            }
        }
    }
}
