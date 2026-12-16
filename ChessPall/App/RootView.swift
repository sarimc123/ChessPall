import SwiftUI
import AppKit
import Combine

enum SidebarItem: String, CaseIterable, Identifiable, Hashable {
    case today, games, train, progress, settings

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var systemImage: String {
        switch self {
        case .today: "sun.max"
        case .games: "list.bullet.rectangle"
        case .train: "target"
        case .progress: "chart.line.uptrend.xyaxis"
        case .settings: "gearshape"
        }
    }
}

struct RootView: View {
    @Environment(AppEnvironment.self) private var environment
    var body: some View {
        let navigator = environment.navigator
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 200, ideal: 230)
        } detail: {
            Group {
                switch navigator.sidebar {
                case .today:
                    TodayView()
                case .progress:
                    ProgressPageView()
                case .train:
                    TrainHomeView()
                case .games:
                    GamesListView()
                case .settings:
                    SettingsView()
                case nil:
                    Text("Select an item")
                }
            }
            .appPage()
        }
        .appStyleRoot()
        .task {
            environment.analysisQueue.start()
            environment.sync.startAutomatic()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            environment.sync.syncIfStale()
        }
    }
}
