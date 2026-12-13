import SwiftUI

struct ReviewView: View {
    let pgn: String
    var startFlipped = false
    @State private var viewModel = ReviewViewModel()

    var body: some View {
        HStack(spacing: 0) {
            BoardView(position: viewModel.position,
                      lastMove: viewModel.lastMove,
                      isFlipped: viewModel.isFlipped)
                .padding(16)
                .frame(minWidth: 360, minHeight: 360)
            Divider()
            sidePanel.frame(width: 260)
        }
        .toolbar { navigationButtons }
        .task {
            viewModel.load(pgn: pgn)
            if viewModel.isFlipped != startFlipped { viewModel.flip() }
        }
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
            }
            if let message = viewModel.errorMessage {
                Text(message).foregroundStyle(.red).font(.callout).padding(12)
            }
            Spacer(minLength: 0)
        }
    }

    @ToolbarContentBuilder
    private var navigationButtons: some ToolbarContent {
        ToolbarItemGroup {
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
