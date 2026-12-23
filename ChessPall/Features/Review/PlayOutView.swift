import SwiftUI
import ChessKit

/// Sheet: play the position out against limited-strength Stockfish.
struct PlayOutView: View {
    @Bindable var viewModel: PlayOutViewModel
    let onDone: () -> Void
    @AppStorage("playout.elo") private var savedElo = 1600

    var body: some View {
        HStack(spacing: 0) {
            BoardView(position: viewModel.position, lastMove: viewModel.lastMove,
                      isFlipped: !viewModel.playerIsWhite,
                      selectedSquare: viewModel.selected, targets: viewModel.targets,
                      onTap: { viewModel.tap($0) })
                .clipShape(.rect(cornerRadius: 6))
                .padding(20)
                .frame(minWidth: 560, minHeight: 560)
            panel.frame(width: 320).background(AppStyle.cardBackground)
        }
        .background(AppStyle.pageBackground)
        .frame(minWidth: 900, minHeight: 620)
        .onAppear {
            viewModel.elo = savedElo
            viewModel.begin()
        }
        .onChange(of: viewModel.elo) { _, elo in savedElo = elo }
        .onDisappear { viewModel.cancel() }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Play it out").font(.title.weight(.black))
            Text("You have \(viewModel.playerIsWhite ? "White" : "Black"). Stockfish plays the other side.")
                .foregroundStyle(AppStyle.secondaryText)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Stockfish strength").font(.subheadline.weight(.bold))
                    Spacer()
                    Text("≈ \(viewModel.elo)").font(.subheadline.weight(.heavy).monospacedDigit()).foregroundStyle(AppStyle.accent)
                }
                Slider(value: Binding(get: { Double(viewModel.elo) }, set: { viewModel.elo = Int($0) }),
                       in: 1320...2800, step: 100)
                    .tint(AppStyle.accent)
            }
            .appCard()
            statusLine
            ScrollView {
                Text(movesText).font(.callout.monospacedDigit()).foregroundStyle(AppStyle.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 0)
            HStack {
                Button("Restart") { viewModel.restart() }.appSecondaryButton()
                if !viewModel.isOver {
                    Button("Resign") { viewModel.resign() }.appSecondaryButton()
                }
                Spacer()
                Button("Done") { onDone() }.appPrimaryButton().keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
    }

    @ViewBuilder
    private var statusLine: some View {
        switch viewModel.status {
        case .yourMove:
            Label("Your move", systemImage: "hand.point.up.left.fill").font(.headline).foregroundStyle(AppStyle.accent)
        case .thinking:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Stockfish is thinking…").foregroundStyle(AppStyle.secondaryText)
            }
        case .over(let text):
            Label(text, systemImage: "flag.checkered").font(.headline)
        }
    }

    private var movesText: String {
        guard !viewModel.sans.isEmpty else { return "Moves will appear here." }
        let startNumber = viewModel.start.fen.split(separator: " ").last.flatMap { Int($0) } ?? 1
        let whiteFirst = viewModel.playerIsWhite
        var parts: [String] = []
        for (i, san) in viewModel.sans.enumerated() {
            let half = whiteFirst ? i : i + 1
            let number = startNumber + half / 2
            if half % 2 == 0 { parts.append("\(number). \(san)") }
            else if i == 0 { parts.append("\(number)… \(san)") }
            else { parts.append(san) }
        }
        return parts.joined(separator: " ")
    }
}
