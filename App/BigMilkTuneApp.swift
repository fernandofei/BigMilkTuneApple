import BigMilkTuneCore
import SwiftUI
#if os(iOS)
import UIKit
#endif

@main
struct BigMilkTuneApp: App {
    @StateObject private var viewModel = BigMilkTuneViewModel()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        #if os(iOS)
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 0x14 / 255.0, green: 0x14 / 255.0, blue: 0x1B / 255.0, alpha: 1.0)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
        #endif
    }

    var body: some Scene {
        WindowGroup {
            MainTabView(viewModel: viewModel)
                .preferredColorScheme(.dark)
                .tint(BigMilkColors.candyAppleRed)
                .onChange(of: scenePhase) { newPhase in
                    if newPhase == .background {
                        viewModel.stopAllAudio()
                    }
                }
                .onChange(of: viewModel.shouldKeepScreenAwake) { keepAwake in
                    #if os(iOS)
                    UIApplication.shared.isIdleTimerDisabled = keepAwake
                    #endif
                }
        }
    }
}

private struct MainTabView: View {
    @ObservedObject var viewModel: BigMilkTuneViewModel
    @State private var selectedTab: Int

    init(viewModel: BigMilkTuneViewModel) {
        self.viewModel = viewModel
        let args = ProcessInfo.processInfo.arguments
        if let tabArg = args.first(where: { $0.hasPrefix("--tab=") }),
           let idx = Int(tabArg.replacingOccurrences(of: "--tab=", with: "")) {
            _selectedTab = State(initialValue: idx)
        } else {
            _selectedTab = State(initialValue: 0)
        }
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            TunerView(viewModel: viewModel, isActiveTab: selectedTab == 0)
                .tabItem {
                    Label("Tuner", systemImage: "waveform")
                }
                .tag(0)

            MetronomeView(viewModel: viewModel)
                .tabItem {
                    Label("Metronome", systemImage: "metronome")
                }
                .tag(1)

            AboutView()
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
                .tag(2)
        }
        .onChange(of: selectedTab) { tab in
            if tab != 0 {
                viewModel.stopTuner()
            }
        }
    }
}
