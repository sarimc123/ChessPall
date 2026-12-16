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
        @Bindable var navigator = environment.navigator
        NavigationSplitView {
            List(SidebarItem.allCases, selection: $navigator.sidebar) { item in
                Label(item.title, systemImage: item.systemImage).tag(item)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 190)
            .safeAreaInset(edge: .bottom) { queueStatus }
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

    /// Background analysis status at the bottom of the sidebar.
    @ViewBuilder
    private var queueStatus: some View {
        if environment.sync.isSyncing {
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Getting new games…").font(.caption).foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)
        }
        let queue = environment.analysisQueue
        if queue.isRunning || queue.isPaused {
            HStack(spacing: 6) {
                if queue.isRunning { ProgressView().controlSize(.small) }
                Text(queue.isPaused ? "Analysis paused" : "Analyzing · \(queue.remaining) left")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(queue.isPaused ? "Resume" : "Pause",
                       systemImage: queue.isPaused ? "play.fill" : "pause.fill") {
                    queue.isPaused ? queue.resume() : queue.pause()
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
            }
            .padding(10)
        }
    }
}
