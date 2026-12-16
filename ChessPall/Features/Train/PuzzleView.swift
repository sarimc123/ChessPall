import SwiftUI

/// Board + side panel for a puzzle run.
struct PuzzleView: View {
    let viewModel: PuzzleViewModel
    let onDone: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            BoardView(position: viewModel.position,
                      lastMove: viewModel.lastMove,
                      isFlipped: !viewModel.playerIsWhite,
                      arrows: arrows,
                      selectedSquare: viewModel.selected,
                      targets: viewModel.targets,
                      hintSquare: viewModel.hintSquare,
                      onTap: { viewModel.tap($0) })
                .clipShape(.rect(cornerRadius: 6))
                .padding(16)
                .frame(minWidth: 400, minHeight: 400)
            panel.frame(width: 290).background(AppStyle.cardBackground)
        }
        .task { await viewModel.load() }
        .onDisappear { viewModel.cancel() }
    }

    private var arrows: [BoardArrow] {
        guard let arrow = viewModel.solutionArrow else { return [] }
        return [BoardArrow(from: arrow.from, to: arrow.to, color: MoveClass.best.color)]
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("Back", systemImage: "chevron.left") { onDone() }
                    .labelStyle(.iconOnly)
                    .keyboardShortcut(.cancelAction)
                Text(viewModel.title).font(.headline)
            }
            if viewModel.feedback == .finished {
                summary
            } else if let puzzle = viewModel.current {
                Text("Puzzle \(viewModel.index + 1) of \(viewModel.puzzles.count)")
                    .font(.caption).foregroundStyle(.secondary)
                Text("\(viewModel.playerIsWhite ? "White" : "Black") to move").font(.title3.weight(.heavy))
                feedbackRow
                if viewModel.isPuzzleDone {
                    Text("Puzzle rating \(puzzle.rating) · \(puzzle.themes.filter(Self.isShownTheme).joined(separator: ", "))")
                        .font(.caption).foregroundStyle(.secondary)
                }
                HStack {
                    if !viewModel.isPuzzleDone {
                        Button("Hint") { viewModel.hint() }.disabled(viewModel.showHint)
                        Button("Show Solution") { viewModel.reveal() }.disabled(viewModel.revealed)
                    }
                    Spacer()
                    Button(viewModel.isPuzzleDone ? "Next" : "Skip") { viewModel.next() }
                        .keyboardShortcut(viewModel.isPuzzleDone ? .defaultAction : .init("s", modifiers: []))
                }
            } else if case .error(let message) = viewModel.feedback {
                Text(message).foregroundStyle(.red)
            } else {
                ProgressView()
            }
            Divider()
            ratingRow
            Spacer()
        }
        .padding(14)
    }

    @ViewBuilder
    private var feedbackRow: some View {
        switch viewModel.feedback {
        case .yourMove:
            Text(viewModel.revealed ? "Play the arrow move." : "Find the best move.").foregroundStyle(.secondary)
        case .good:
            Label("Good. Keep going…", systemImage: "checkmark").foregroundStyle(MoveClass.best.color)
        case .wrong(let text):
            Label(text, systemImage: "xmark.circle.fill").foregroundStyle(MoveClass.mistake.color)
        case .solved(let firstTry):
            Label(firstTry ? "Solved!" : "Done (counted as missed)",
                  systemImage: firstTry ? "checkmark.seal.fill" : "checkmark.circle")
                .font(.headline)
                .foregroundStyle(firstTry ? MoveClass.best.color : .secondary)
        default:
            EmptyView()
        }
    }

    private var ratingRow: some View {
        HStack {
            Text("Your puzzle rating").foregroundStyle(.secondary)
            Spacer()
            Text("\(Int(viewModel.rating.rounded()))").font(.headline.monospacedDigit())
            if let change = viewModel.lastChange {
                Text(String(format: "%+.0f", change))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(change >= 0 ? .green : .red)
            }
        }
    }

    private var summary: some View {
        let solved = viewModel.results.filter { $0 }.count
        let change = viewModel.rating - viewModel.startRating
        return VStack(alignment: .leading, spacing: 10) {
            Text("Done").font(.title2.weight(.black))
            Text("\(solved) of \(viewModel.results.count) solved first try")
            Text(String(format: "Rating %.0f (%+.0f)", viewModel.rating, change))
                .foregroundStyle(change >= 0 ? .green : .red)
            Button("Finish") { onDone() }.appPrimaryButton()
        }
    }

    /// Hide Lichess bookkeeping tags like "short" / "long".
    nonisolated private static func isShownTheme(_ theme: String) -> Bool {
        !["short", "long", "veryLong", "oneMove", "master", "masterVsMaster", "superGM"].contains(theme)
    }
}
