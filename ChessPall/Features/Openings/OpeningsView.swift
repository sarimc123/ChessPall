import SwiftUI
import SwiftData
import ChessKit

/// Your opening tree: what you play, how it scores, where it goes wrong.
struct OpeningsView: View {
    let viewModel: OpeningsViewModel
    let onDone: () -> Void
    @Environment(\.modelContext) private var context

    var body: some View {
        @Bindable var model = viewModel
        HStack(spacing: 0) {
            BoardView(position: viewModel.position, lastMove: viewModel.lastMove,
                      isFlipped: !viewModel.asWhite, arrows: arrows, playsSounds: true)
                .padding(16)
                .frame(minWidth: 400, minHeight: 400)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Button("Back to Train", systemImage: "chevron.left") { onDone() }
                            .labelStyle(.iconOnly)
                            .keyboardShortcut(.cancelAction)
                        Text("Openings").font(.title3.bold())
                        Spacer()
                        Picker("Color", selection: $model.asWhite) {
                            Text("As White").tag(true)
                            Text("As Black").tag(false)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                    }
                    if viewModel.isLoading {
                        ProgressView("Building your repertoire…")
                    } else if let repertoire = viewModel.repertoire, repertoire.gameCount > 0 {
                        stats(repertoire)
                        pathRow
                        movesTable
                        problems(repertoire)
                    } else {
                        Text("No analyzed games with this color yet.").foregroundStyle(.secondary)
                    }
                }
                .padding(14)
            }
            .frame(width: 360)
        }
        .task { await viewModel.load(context) }
    }

    // MARK: Sections

    private func stats(_ r: Repertoire) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(r.gameCount) analyzed games").font(.headline)
            if let exit = r.averageBookExitMove, let you = r.youLeftBookFirst {
                Text(String(format: "Games leave known theory around move %.0f. You're the one who leaves first %.0f%% of the time.",
                            exit, you * 100))
                    .font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var pathRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Button("Start", systemImage: "backward.end") { viewModel.reset() }
                Button("Back", systemImage: "chevron.left") { viewModel.back() }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                    .disabled(viewModel.path.isEmpty)
            }
            .labelStyle(.iconOnly)
            Text(pathText).font(.system(.callout, design: .monospaced)).fixedSize(horizontal: false, vertical: true)
            if let name = viewModel.openingName {
                Text(name).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var movesTable: some View {
        if let node = viewModel.node {
            VStack(alignment: .leading, spacing: 6) {
                Text(node.myTurn ? "Your moves here" : "What opponents play").font(.headline)
                ForEach(node.sortedMoves) { move in
                    Button { viewModel.choose(move) } label: { row(move) }
                        .buttonStyle(.plain)
                        .disabled(move.childKey == nil)
                }
                if node.moves.isEmpty {
                    Text("End of your games' openings (first 12 moves).").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func row(_ move: RepertoireMove) -> some View {
        let problem = move.mine && move.games >= 3 && (move.errorRate >= 0.4 || move.averageLoss >= 5)
        return HStack(spacing: 8) {
            Text(move.san).font(.system(.body, design: .monospaced).bold()).frame(width: 64, alignment: .leading)
            Text("\(move.games)×").monospacedDigit().frame(width: 40, alignment: .trailing)
            Text("\(Int((move.score * 100).rounded()))%").monospacedDigit()
                .foregroundStyle(move.score >= 0.5 ? MoveClass.best.color : MoveClass.mistake.color)
                .frame(width: 44, alignment: .trailing)
            if move.mine {
                if problem, let fix = move.engineFix {
                    Text("engine: \(fix)").font(.caption.bold()).foregroundStyle(MoveClass.mistake.color)
                } else if move.errors > 0 {
                    Text("\(move.errors) error\(move.errors == 1 ? "" : "s")").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 6)
        .background(move.uci == viewModel.highlighted ? MoveClass.mistake.color.opacity(0.25) : .clear,
                    in: .rect(cornerRadius: 6))
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func problems(_ r: Repertoire) -> some View {
        let list = Array(r.problems.prefix(6))
        if !list.isEmpty {
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                Text("Problem moves").font(.headline)
                Text("Moves you play often that the engine keeps marking as errors.")
                    .font(.caption).foregroundStyle(.secondary)
                ForEach(list) { problem in
                    Button { viewModel.jump(to: problem) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(line(problem.path)) \(problem.move.san)?")
                                .font(.system(.callout, design: .monospaced))
                            Text("\(problem.move.games) games · \(Int((problem.move.errorRate * 100).rounded()))% errors"
                                 + (problem.move.engineFix.map { " · engine plays \($0)" } ?? ""))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Helpers

    private var arrows: [BoardArrow] {
        guard let uci = viewModel.highlighted, uci.count >= 4 else { return [] }
        return [BoardArrow(from: Square(String(uci.prefix(2))), to: Square(String(uci.dropFirst(2).prefix(2))),
                           color: MoveClass.mistake.color, label: "You usually play this")]
    }

    private var pathText: String {
        viewModel.path.isEmpty ? "Start position" : line(viewModel.path.map(\.san))
    }

    /// "1. e4 e5 2. Nf3"
    private func line(_ sans: [String]) -> String {
        sans.enumerated().map { i, san in i % 2 == 0 ? "\(i / 2 + 1). \(san)" : san }.joined(separator: " ")
    }
}
