import SwiftUI

struct ReviewView: View {
    @State private var viewModel = ReviewViewModel()
    @State private var showingImport = false

    var body: some View {
        HStack(spacing: 0) {
            BoardView(position: viewModel.position,
                      lastMove: viewModel.lastMove,
                      isFlipped: viewModel.isFlipped)
                .padding(16)
                .frame(minWidth: 420, minHeight: 420)
            Divider()
            sidePanel.frame(width: 280)
        }
        .navigationTitle(title)
        .toolbar { navigationButtons }
        .sheet(isPresented: $showingImport) { ImportSheet(viewModel: viewModel) }
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first else { return false }
            viewModel.load(fileURL: url)
            return true
        }
    }

    private var title: String {
        guard let game = viewModel.game else { return "Review" }
        return "\(name(game.white, "White")) vs \(name(game.black, "Black"))"
    }

    private var sidePanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let game = viewModel.game {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(name(game.white, "White")) – \(name(game.black, "Black"))").font(.headline)
                    Text(game.result).foregroundStyle(.secondary)
                }
                .padding(12)
                Divider()
                MoveListView(game: game, currentPly: viewModel.ply) { viewModel.go(to: $0) }
            } else {
                ContentUnavailableView("No game loaded", systemImage: "checkerboard.rectangle",
                                       description: Text("Paste a PGN (⇧⌘V) or drop a .pgn file here."))
            }
            if let message = viewModel.errorMessage, !showingImport {
                Text(message).foregroundStyle(.red).font(.callout).padding(12)
            }
        }
    }

    @ToolbarContentBuilder
    private var navigationButtons: some ToolbarContent {
        ToolbarItemGroup {
            Button("Paste PGN", systemImage: "doc.on.clipboard") { showingImport = true }
                .keyboardShortcut("v", modifiers: [.command, .shift])
            Button("Flip Board", systemImage: "arrow.up.arrow.down") { viewModel.flip() }
                .keyboardShortcut("f", modifiers: [])
            Button("First", systemImage: "backward.end") { viewModel.first() }
                .keyboardShortcut(.leftArrow, modifiers: .command)
                .disabled(!viewModel.canGoBack)
            Button("Previous", systemImage: "chevron.left") { viewModel.previous() }
                .keyboardShortcut(.leftArrow, modifiers: [])
                .disabled(!viewModel.canGoBack)
            Button("Next", systemImage: "chevron.right") { viewModel.next() }
                .keyboardShortcut(.rightArrow, modifiers: [])
                .disabled(!viewModel.canGoForward)
            Button("Last", systemImage: "forward.end") { viewModel.last() }
                .keyboardShortcut(.rightArrow, modifiers: .command)
                .disabled(!viewModel.canGoForward)
        }
    }

    private func name(_ value: String, _ fallback: String) -> String {
        value.isEmpty || value == "?" ? fallback : value
    }
}
