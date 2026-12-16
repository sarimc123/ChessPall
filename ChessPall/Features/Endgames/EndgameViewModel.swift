import Foundation
import Observation
import SwiftData
import ChessKit

/// Play a curated endgame against perfect defence. After each of your moves the tablebase
/// (Stockfish if offline or > 7 pieces) checks you still have the goal; a move that throws it away is taken back.
@MainActor
@Observable
final class EndgameViewModel {

    enum Feedback: Equatable {
        case loading, yourMove, thinking, mistake(String), success(String), failed(String)
    }

    static let drawMovesNeeded = 12       // hold the draw this many moves
    static let winMoveLimit = 60          // too slow after this

    let endgame: Endgame
    private(set) var position: Position = .standard
    private(set) var lastMove: Move?
    private(set) var selected: Square?
    private(set) var targets: [Square] = []
    private(set) var feedback: Feedback = .loading
    private(set) var status: String?             // "Tablebase: win, mate in 9"
    private(set) var hintArrow: (from: Square, to: Square)?
    private(set) var myMoves = 0
    private(set) var mistakes = 0
    private(set) var usedEngine = false          // tablebase was unavailable at some point

    private let tablebase: TablebaseClient
    private let engine: UCIEngine
    private let context: ModelContext
    private var bestMove: String?                // for Hint
    private var task: Task<Void, Never>?
    private var reverting = false
    private var recorded = false

    init(endgame: Endgame, tablebase: TablebaseClient, engine: UCIEngine, context: ModelContext) {
        self.endgame = endgame
        self.tablebase = tablebase
        self.engine = engine
        self.context = context
    }

    var playerIsWhite: Bool { endgame.playerIsWhite }
    var isOver: Bool {
        switch feedback {
        case .success, .failed: true
        default: false
        }
    }
    private var canMove: Bool {
        guard !reverting else { return false }
        if case .mistake = feedback { return true }
        return feedback == .yourMove
    }

    // MARK: Flow

    func start() {
        task?.cancel()
        guard let start = endgame.position else {
            feedback = .failed("This position couldn't be loaded.")
            return
        }
        position = start
        lastMove = nil
        myMoves = 0
        mistakes = 0
        hintArrow = nil
        recorded = false
        feedback = .thinking
        task = Task { [weak self] in await self?.prepareMyTurn() }
    }

    func hint() {
        guard let uci = bestMove, uci.count >= 4 else { return }
        hintArrow = (Square(String(uci.prefix(2))), Square(String(uci.dropFirst(2).prefix(2))))
        mistakes += 1          // a hint counts like a mistake for mastery
    }

    func cancel() { task?.cancel() }

    func tap(_ square: Square) {
        guard canMove else { return }
        if let selected, targets.contains(square) {
            let promotion = position.pieces.first { $0.square == selected }?.kind == .pawn
                && (square.rank.value == 1 || square.rank.value == 8) ? "q" : ""
            clearSelection()
            attempt(selected.notation + square.notation + promotion)
        } else if square == selected {
            clearSelection()
        } else {
            let moves = BoardMoves.targets(from: square, in: position)
            selected = moves.isEmpty ? nil : square
            targets = moves
        }
    }

    // MARK: Your move

    private func attempt(_ uci: String) {
        guard let step = BoardMoves.play(uci: uci, in: position) else { return }
        let before = position
        position = step.position
        lastMove = step.move
        hintArrow = nil
        feedback = .thinking
        task = Task { [weak self] in
            guard let self else { return }
            // Terminal positions first.
            if step.move.checkState == .checkmate {
                return finish(success: endgame.goal == .win, "Checkmate!")
            }
            if step.move.checkState == .stalemate {
                return endgame.goal == .draw ? finish(success: true, "Stalemate: draw held.")
                    : takeBack(to: before, "Stalemate! That's only a draw.")
            }
            let theirs = await outcome(of: step.position)
            guard !Task.isCancelled else { return }
            let mine = theirs.result.flipped
            guard mine.keeps(endgame.goal) else {
                return takeBack(to: before, endgame.goal == .win
                    ? "\(step.move.san) lets the win slip (now \(mine == .draw ? "a draw" : "lost")). Try again."
                    : "\(step.move.san) loses. Try again.")
            }
            myMoves += 1
            if endgame.goal == .win, step.move.promotedPiece != nil {
                return finish(success: true, "Promoted with the win in hand.")
            }
            if endgame.goal == .draw, myMoves >= Self.drawMovesNeeded || Self.isDeadDraw(step.position) {
                return finish(success: true, "Draw held.")
            }
            if endgame.goal == .win, myMoves >= Self.winMoveLimit {
                return finish(success: false, "Still winning, but too slow: try to mate faster.")
            }
            // Their reply: the tablebase's best defence, or Stockfish's move.
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled, let reply = theirs.best, let played = BoardMoves.play(uci: reply, in: position) else {
                return finish(success: endgame.goal == .draw, "No moves left.")
            }
            position = played.position
            lastMove = played.move
            if played.move.checkState == .checkmate { return finish(success: false, "Checkmated.") }
            if played.move.checkState == .stalemate {
                return finish(success: endgame.goal == .draw, endgame.goal == .draw ? "Stalemate: draw held." : "Stalemate.")
            }
            await prepareMyTurn()
        }
    }

    /// Looks up the position for Hint and the status line, then hands the move to you.
    private func prepareMyTurn() async {
        let mine = await outcome(of: position)
        guard !Task.isCancelled else { return }
        bestMove = mine.best
        status = mine.text
        feedback = .yourMove
    }

    private func takeBack(to before: Position, _ message: String) {
        mistakes += 1
        reverting = true
        feedback = .mistake(message)
        SoundPlayer.shared.play(.error)
        task = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(900))
            guard let self, !Task.isCancelled else { return }
            position = before
            lastMove = nil
            reverting = false
        }
    }

    private func finish(success: Bool, _ message: String) {
        feedback = success ? .success(message) : .failed(message)
        SoundPlayer.shared.play(success ? .success : .error)
        record(success: success)
    }

    // MARK: Facts (tablebase, else Stockfish)

    /// Result for the side to move in `position`, its best move, and a status line.
    private func outcome(of position: Position) async -> (result: EndgameOutcome, best: String?, text: String) {
        if let tb = try? await tablebase.probe(fen: position.fen) {
            let result = EndgameOutcome(category: tb.category)
            let mate = tb.dtm.map { " · mate in \((abs($0) + 1) / 2)" } ?? ""
            let side = position.sideToMove == .white ? "White" : "Black"
            let text = switch result {
            case .win: "Tablebase: \(side) wins\(mate)"
            case .loss: "Tablebase: \(side) loses\(mate)"
            case .draw: "Tablebase: draw"
            case .unknown: "Tablebase: unknown"
            }
            return (result, tb.moves.first?.uci, text)
        }
        usedEngine = true
        guard let lines = try? await engine.analyze(fen: position.fen, depth: 22, multiPV: 2, movetime: 600),
              let top = lines.first else { return (.unknown, nil, "No tablebase or engine answer") }
        let score = position.sideToMove == .white ? top.score : top.score.flipped
        return (EndgameOutcome(score: score), top.pv.first, "Stockfish: \(score.text) (tablebase offline)")
    }

    /// Only kings, or kings plus one minor piece: nobody can win.
    nonisolated static func isDeadDraw(_ position: Position) -> Bool {
        let others = position.pieces.filter { $0.kind != .king }
        return others.isEmpty || (others.count == 1 && (others[0].kind == .bishop || others[0].kind == .knight))
    }

    // MARK: Progress

    private func record(success: Bool) {
        guard !recorded else { return }
        recorded = true
        let id = endgame.id
        let existing = try? context.fetch(FetchDescriptor<EndgameProgress>(predicate: #Predicate { $0.endgameID == id })).first
        let progress = existing ?? EndgameProgress(endgameID: id)
        if existing == nil { context.insert(progress) }
        progress.attempts += 1
        progress.lastPlayed = .now
        if success {
            progress.solved += 1
            progress.bestMistakes = min(progress.bestMistakes ?? .max, mistakes)
        }
        try? context.save()
    }

    private func clearSelection() {
        selected = nil
        targets = []
    }
}
