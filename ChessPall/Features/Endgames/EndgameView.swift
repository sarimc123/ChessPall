import SwiftUI

/// Board + panel for one endgame.
struct EndgameView: View {
    let viewModel: EndgameViewModel
    let onNext: (() -> Void)?
    let onDone: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            BoardView(position: viewModel.position, lastMove: viewModel.lastMove,
                      isFlipped: !viewModel.playerIsWhite,
                      arrows: viewModel.hintArrow.map { [BoardArrow(from: $0.from, to: $0.to, color: MoveClass.best.color)] } ?? [],
                      selectedSquare: viewModel.selected, targets: viewModel.targets,
                      onTap: { viewModel.tap($0) })
                .clipShape(.rect(cornerRadius: 6))
                .padding(16)
                .frame(minWidth: 400, minHeight: 400)
            panel.frame(width: 310).background(AppStyle.cardBackground)
        }
        .task { viewModel.start() }
        .onDisappear { viewModel.cancel() }
    }

    private var panel: some View {
        let endgame = viewModel.endgame
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Button("Back", systemImage: "chevron.left") { onDone() }
                        .labelStyle(.iconOnly)
                        .keyboardShortcut(.cancelAction)
                    Text(endgame.category).font(.caption).foregroundStyle(.secondary)
                }
                Text(endgame.title).font(.title2.weight(.black))
                Label(goalText, systemImage: endgame.goal == .win ? "flag.checkered" : "shield.lefthalf.filled")
                    .font(.headline)
                Text(endgame.idea).font(.callout).fixedSize(horizontal: false, vertical: true)
                if let status = viewModel.status {
                    Text(status).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
                Divider()
                feedbackRow
                HStack {
                    if !viewModel.isOver {
                        Button("Hint") { viewModel.hint() }
                            .disabled(viewModel.feedback != .yourMove)
                            .help(endgame.hint)
                    }
                    Button("Restart") { viewModel.start() }
                    Spacer()
                    if viewModel.isOver, let onNext {
                        Button("Next") { onNext() }
                            .appPrimaryButton()
                            .keyboardShortcut(.defaultAction)
                    }
                }
                Text("Tip: \(endgame.hint)").font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Your moves: \(viewModel.myMoves) · mistakes or hints: \(viewModel.mistakes)")
                    .font(.caption2).foregroundStyle(.tertiary)
            }
            .padding(14)
        }
    }

    private var goalText: String {
        let side = viewModel.playerIsWhite ? "White" : "Black"
        return viewModel.endgame.goal == .win ? "\(side) to play and win" : "\(side) to play and draw"
    }

    @ViewBuilder
    private var feedbackRow: some View {
        switch viewModel.feedback {
        case .loading, .thinking:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Checking…").foregroundStyle(.secondary)
            }
        case .yourMove:
            Text("Your move.").font(.headline)
        case .mistake(let text):
            Label(text, systemImage: "xmark.circle.fill").foregroundStyle(MoveClass.mistake.color)
                .fixedSize(horizontal: false, vertical: true)
        case .success(let text):
            Label(text, systemImage: "checkmark.seal.fill").font(.headline).foregroundStyle(MoveClass.best.color)
        case .failed(let text):
            Label(text, systemImage: "flag.slash").font(.headline).foregroundStyle(MoveClass.mistake.color)
        }
    }
}
