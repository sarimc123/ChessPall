import SwiftUI
import ChessKit

/// Repertoire builder: board you can play on + what you play, what theory says and what Stockfish says.
struct OpeningsView: View {
    let viewModel: OpeningsViewModel
    let onDone: () -> Void
    var onDrill: ((Bool) -> Void)? = nil      // asWhite

    var body: some View {
        @Bindable var model = viewModel
        HStack(spacing: 0) {
            BoardView(position: viewModel.position, lastMove: viewModel.lastMove,
                      isFlipped: !viewModel.asWhite, arrows: arrows,
                      selectedSquare: viewModel.selected, targets: viewModel.targets,
                      onTap: { viewModel.tap($0) })
                .clipShape(.rect(cornerRadius: 6))
                .padding(16)
                .frame(minWidth: 400, minHeight: 400)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Button("Back to Train", systemImage: "chevron.left") {
                            viewModel.cancel()
                            onDone()
                        }
                        .labelStyle(.iconOnly)
                        .keyboardShortcut(.cancelAction)
                        Text("Openings").font(.title3.weight(.heavy))
                        Spacer()
                        Picker("Color", selection: $model.asWhite) {
                            Text("As White").tag(true)
                            Text("As Black").tag(false)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                    }
                    pathRow
                    turnCard
                    candidateTable
                    Divider()
                    repertoireSection
                }
                .padding(14)
            }
            .frame(width: 390).background(AppStyle.cardBackground)
        }
        .task { await viewModel.load() }
        .onDisappear { viewModel.cancel() }
    }

    // MARK: Path

    private var pathRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Button("Start", systemImage: "backward.end") { viewModel.reset() }
                Button("Back", systemImage: "chevron.left") { viewModel.back() }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                    .disabled(viewModel.moves.isEmpty)
                Text(viewModel.moves.isEmpty ? "Start position" : line(viewModel.sanPath))
                    .font(.system(.callout, design: .monospaced))
                    .lineLimit(3)
            }
            .labelStyle(.iconOnly)
            if let name = viewModel.openingName {
                Text(name).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Your move / their move

    @ViewBuilder
    private var turnCard: some View {
        if viewModel.myTurn {
            VStack(alignment: .leading, spacing: 8) {
                if let choice = viewModel.choice {
                    Label("You play \(choice.san) here", systemImage: "star.fill").font(.headline)
                    Text("In your repertoire (\(sourceText(choice.source))).").font(.caption).foregroundStyle(.secondary)
                    Button("Remove from repertoire") { viewModel.removeChoice() }.controlSize(.small)
                } else if let pick = viewModel.suggestion {
                    Text("Suggested: \(pick.candidate.san)").font(.headline)
                    Text(reason(pick.source)).font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Add \(pick.candidate.san) to my repertoire") {
                        viewModel.choose(pick.candidate, source: pick.source.rawValue)
                    }
                    .appPrimaryButton()
                } else {
                    Text("Your move").font(.headline)
                    Text("Stockfish is checking the candidates…").font(.callout).foregroundStyle(.secondary)
                }
                if let warning = habitWarning {
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout).foregroundStyle(MoveClass.mistake.color)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .appCard(tint: AppStyle.accent)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text("Opponent to move").font(.headline)
                Text("Most faced replies first. Click one to prepare your answer.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Candidates

    private var candidateTable: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Move").frame(width: 70, alignment: .leading)
                Text("Eval").frame(width: 58, alignment: .trailing)
                Text("Your games").frame(width: 96, alignment: .trailing)
                Spacer()
                if viewModel.isEvaluating { ProgressView().controlSize(.mini) }
            }
            .font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(viewModel.candidates) { c in
                HStack(spacing: 6) {
                    Button { viewModel.play(c.uci) } label: { row(c) }
                        .buttonStyle(.plain)
                    if viewModel.myTurn, !c.isChoice {
                        Button("Pick", systemImage: "star") { viewModel.choose(c, source: "manual") }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                            .help("Play \(c.san) in my repertoire")
                    }
                }
            }
            Text("Eval is from your side (+ = good for you). Drag a piece to explore any other move.")
                .font(.caption2).foregroundStyle(.tertiary)
        }
    }

    private func row(_ c: OpeningCandidate) -> some View {
        HStack(spacing: 6) {
            HStack(spacing: 3) {
                Text(c.san).font(.system(.body, design: .monospaced).bold())
                if c.isChoice { Image(systemName: "star.fill").foregroundStyle(.yellow) }
                if c.isBook { Image(systemName: "book.closed.fill").foregroundStyle(MoveClass.book.color).help(c.bookName ?? "Theory") }
                if c.engineRank == 1 { Image(systemName: "cpu").foregroundStyle(MoveClass.best.color).help("Stockfish's top move") }
            }
            .font(.caption)
            .frame(width: 70, alignment: .leading)
            Text(evalText(c)).font(.callout.monospacedDigit()).frame(width: 58, alignment: .trailing)
            Text(gamesText(c)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                .frame(width: 96, alignment: .trailing)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 6)
        .background(c.uci == viewModel.highlighted ? MoveClass.mistake.color.opacity(0.25) : .clear,
                    in: .rect(cornerRadius: 6))
        .contentShape(Rectangle())
    }

    // MARK: Repertoire summary

    @ViewBuilder
    private var repertoireSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Your \(viewModel.asWhite ? "White" : "Black") repertoire").font(.headline)
            Text("\(viewModel.choices.count) positions with a chosen move · \(viewModel.choices.values.filter(\.isDue).count) due to drill.").font(.callout)
            if let onDrill, !viewModel.choices.isEmpty {
                Button("Drill my \(viewModel.asWhite ? "White" : "Black") lines") {
                    viewModel.cancel()
                    onDrill(viewModel.asWhite)
                }
                .appPrimaryButton()
            }
            if let progress = viewModel.buildProgress {
                ProgressView(value: Double(progress.done), total: Double(max(1, progress.total)))
                Text("Checking position \(progress.done) of \(progress.total) with Stockfish…")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Button("Fill from my games") { viewModel.autoBuild() }
                    .disabled(viewModel.repertoire == nil)
                Text("Goes through the positions you reach most, keeps your usual move where Stockfish says it's fine and fixes the rest.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if let r = viewModel.repertoire, let exit = r.averageBookExitMove, let you = r.youLeftBookFirst {
                Text(String(format: "Your games leave theory around move %.0f; you leave first %.0f%% of the time.", exit, you * 100))
                    .font(.caption).foregroundStyle(.secondary)
            }
            let problems = Array(viewModel.repertoire?.problems.prefix(5) ?? [])
            if !problems.isEmpty {
                Text("Habits to fix").font(.subheadline.bold()).padding(.top, 4)
                ForEach(problems) { problem in
                    Button { viewModel.jump(to: problem) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(line(problem.path)) \(problem.move.san)?").font(.system(.callout, design: .monospaced))
                            Text("\(problem.move.games) games · \(Int((problem.move.errorRate * 100).rounded()))% errors")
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
        if let uci = viewModel.highlighted, let a = squares(uci) {
            return [BoardArrow(from: a.0, to: a.1, color: MoveClass.mistake.color, label: "Your usual move")]
        }
        guard viewModel.myTurn else { return [] }
        if let choice = viewModel.choice, let a = squares(choice.uci) {
            return [BoardArrow(from: a.0, to: a.1, color: .yellow, label: choice.san)]
        }
        if let pick = viewModel.suggestion, let a = squares(pick.candidate.uci) {
            return [BoardArrow(from: a.0, to: a.1, color: MoveClass.best.color, label: pick.candidate.san)]
        }
        return []
    }

    /// "Your usual Nf3 gives up 8% compared with d4."
    private var habitWarning: String? {
        let list = viewModel.candidates
        guard let habit = list.first(where: \.isHabit), habit.games >= 2,
              let loss = OpeningAdvisor.loss(of: habit, in: list, forWhite: viewModel.asWhite),
              loss > OpeningAdvisor.tolerance,
              let best = list.max(by: { ($0.win(forWhite: viewModel.asWhite) ?? -1) < ($1.win(forWhite: viewModel.asWhite) ?? -1) })
        else { return nil }
        return "Your usual \(habit.san) (\(habit.games) games) gives up about \(Int(loss.rounded()))% winning chances compared with \(best.san)."
    }

    private func evalText(_ c: OpeningCandidate) -> String {
        guard let score = c.score else { return "…" }
        return (viewModel.asWhite ? score : score.flipped).text
    }

    private func gamesText(_ c: OpeningCandidate) -> String {
        guard c.games > 0 else { return "–" }
        let score = c.gameScore.map { " · \(Int(($0 * 100).rounded()))%" } ?? ""
        return "\(c.games)×\(score)"
    }

    private func reason(_ source: OpeningAdvisor.Source) -> String {
        switch source {
        case .habit: "It's what you already play, and Stockfish rates it within 3% of the best move."
        case .book: "Opening theory, and Stockfish rates it within 3% of the best move."
        case .engine: "Stockfish's choice: nothing you play or known theory comes close here."
        }
    }

    private func sourceText(_ source: String) -> String {
        switch source {
        case "habit": "your usual move"
        case "book": "theory"
        case "engine": "engine move"
        default: "picked by you"
        }
    }

    private func squares(_ uci: String) -> (Square, Square)? {
        guard uci.count >= 4 else { return nil }
        return (Square(String(uci.prefix(2))), Square(String(uci.dropFirst(2).prefix(2))))
    }

    private func line(_ sans: [String]) -> String {
        sans.enumerated().map { i, san in i % 2 == 0 ? "\(i / 2 + 1). \(san)" : san }.joined(separator: " ")
    }
}
