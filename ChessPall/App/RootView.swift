import SwiftUI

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
    @State private var selection: SidebarItem? = .games

    var body: some View {
        NavigationSplitView {
            List(SidebarItem.allCases, selection: $selection) { item in
                Label(item.title, systemImage: item.systemImage).tag(item)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180)
        } detail: {
            switch selection {
            case .games:
                GamesListView()
            case .settings:
                SettingsView()
            case let item?:
                ContentUnavailableView(item.title, systemImage: item.systemImage,
                                       description: Text("Coming in a later milestone."))
            case nil:
                Text("Select an item")
            }
        }
    }
}
