import SwiftUI
import SwiftData

struct GamesListView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppEnvironment.self) private var environment
    @Query(sort: \GameRecord.playedAt, order: .reverse) private var games: [GameRecord]
    @AppStorage(SettingsKeys.chessComUsername) private var chessComUser = ""
    @AppStorage(SettingsKeys.lichessUsername) private var lichessUser = ""
    @AppStorage(SettingsKeys.contactEmail) private var email = ""
    @State private var viewModel = GamesListViewModel()
    @State private var selectedID: String?
    @State private var showingImport = false

    private var myNames: [String] { [chessComUser, lichessUser] }

    var body: some View {
        let visible = viewModel.filtered(games)
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                List(visible, selection: $selectedID) { game in
                    GameRow(game: game).tag(game.id)
                }
                Divider()
                statusBar(count: visible.count)
            }
            .frame(width: 300)
            .dropDestination(for: URL.self) { urls, _ in
                for url in urls {
                    if let game = viewModel.addFile(url, context: context, myNames: myNames) {
                        selectedID = game.id
                    }
                }
                return true
            }
            Divider()
            detail
        }
        .navigationTitle("Games")
        .toolbar { toolbarContent }
        .onChange(of: environment.navigator.pendingJump, initial: true) { _, jump in
            if let jump { selectedID = jump.gameID }
        }
        .sheet(isPresented: $showingImport) {
            ImportSheet { text in
                if let game = viewModel.addPasted(text, context: context, myNames: myNames) {
                    selectedID = game.id
                    return nil
                }
                return viewModel.pasteError ?? "Couldn't read that PGN."
            }
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let game = games.first(where: { $0.id == selectedID }) {
            ReviewView(record: game)
                .id(game.id)
        } else {
            ContentUnavailableView(
                games.isEmpty ? "No games yet" : "Select a game",
                systemImage: "checkerboard.rectangle",
                description: Text(games.isEmpty
                    ? "Add your usernames in Settings, then press Sync (⌘R)."
                    : "Pick a game from the list."))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func statusBar(count: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if viewModel.isSyncing { ProgressView().controlSize(.small) }
                Text("\(count) games").font(.caption.bold())
            }
            if let status = viewModel.status {
                Text(status).font(.caption).foregroundStyle(.secondary).lineLimit(3)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            Button("Sync", systemImage: "arrow.triangle.2.circlepath") {
                Task {
                    await viewModel.sync(context: context, chessComUser: chessComUser,
                                         lichessUser: lichessUser, email: email)
                    environment.analysisQueue.start()
                }
            }
            .keyboardShortcut("r", modifiers: .command)
            .disabled(viewModel.isSyncing)

            Button("Add PGN", systemImage: "doc.badge.plus") { showingImport = true }
                .keyboardShortcut("v", modifiers: [.command, .shift])

            Menu("Filter", systemImage: "line.3.horizontal.decrease.circle") {
                Picker("Time control", selection: $viewModel.timeFilter) {
                    ForEach(GamesListViewModel.TimeFilter.allCases) { Text($0.title).tag($0) }
                }
                Picker("Date", selection: $viewModel.dateFilter) {
                    ForEach(GamesListViewModel.DateFilter.allCases) { Text($0.title).tag($0) }
                }
                Toggle("Rated only", isOn: $viewModel.ratedOnly)
            }
        }
    }
}

/// One row: W/L/D badge, opponent, time class, date, opening.
private struct GameRow: View {
    let game: GameRecord

    var body: some View {
        HStack(spacing: 8) {
            Text(badge.text)
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(badge.color, in: .rect(cornerRadius: 4))
            VStack(alignment: .leading, spacing: 2) {
                Text("vs \(game.opponent)\(game.oppRating.map { " (\($0))" } ?? "")")
                    .lineLimit(1)
                Text("\(game.timeClass.capitalized) · \(game.playedAt.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let opening = game.openingName {
                    Text(opening).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private var badge: (text: String, color: Color) {
        switch game.outcome {
        case .win: ("W", .green)
        case .loss: ("L", .red)
        case .draw: ("D", .gray)
        }
    }
}
