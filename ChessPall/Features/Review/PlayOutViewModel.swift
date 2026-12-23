import Foundation
import Observation
import ChessKit

/// Play a position out against Stockfish at a chosen strength (e.g. convert a winning position you didn't win).
@MainActor
@Observable
final class PlayOutViewModel: Identifiable {

    enum Status: Equatable {
        case yourMove, thinking, over(String)
    }

    let start: Position
    let playerIsWhite: Bool
    var elo: Int
    private(set) var position: Position
    private(set) var lastMove: Move?
    private(set) var selected: Square?
    private(set) var targets: [Square] = []
    private(set) var status: Status = .yourMove
    private(set) var sans: [String] = []

    private let engine: UCIEngine
    private var task: Task<Void, Never>?

    /// `playerIsWhite` nil = you play the side to move. If it's Stockfish's turn, call `begin()`.
    init(start: Position, engine: UCIEngine, elo: Int, playerIsWhite: Bool? = nil) {
        self.start = start
        self.position = start
        self.playerIsWhite = playerIsWhite ?? (start.sideToMove == .white)
        self.engine = engine
        self.elo = elo
    }

    var isOver: Bool { if case .over = status { true } else { false } }

    func tap(_ square: Square) {
        guard status == .yourMove else { return }
        if let selected, targets.contains(square) {
            let promotes = position.pieces.first { $0.square == selected }?.kind == .pawn
                && (square.rank.value == 1 || square.rank.value == 8)
            clearSelection()
            play(selected.notation + square.notation + (promotes ? "q" : ""), engineReplies: true)
        } else if square == selected {
            clearSelection()
        } else {
            let moves = BoardMoves.targets(from: square, in: position)
            selected = moves.isEmpty ? nil : square
            targets = moves
        }
    }

    func restart() {
        task?.cancel()
        position = start
        lastMove = nil
        sans = []
        clearSelection()
        status = .yourMove
        begin()
    }

    /// Lets Stockfish make the first move when the start position is its turn.
    func begin() {
        guard status == .yourMove, (position.sideToMove == .white) != playerIsWhite else { return }
        engineMove()
    }

    func resign() {
        task?.cancel()
        status = .over("You resigned.")
    }

    func cancel() { task?.cancel() }

    // MARK: Moves

    private func play(_ uci: String, engineReplies: Bool) {
        guard let step = BoardMoves.play(uci: uci, in: position) else { return }
        position = step.position
        lastMove = step.move
        sans.append(step.move.san)
        if let result = gameOver(after: step.move) {
            status = .over(result)
            SoundPlayer.shared.play(.success)
            return
        }
        guard engineReplies else {
            status = .yourMove
            return
        }
        engineMove()
    }

    private func engineMove() {
        status = .thinking
        let fen = position.fen, strength = elo
        task = Task { [weak self] in
            guard let self else { return }
            let reply = try? await engine.bestMove(fen: fen, elo: strength)
            guard !Task.isCancelled else { return }
            if let reply {
                try? await Task.sleep(for: .milliseconds(150))
                play(reply, engineReplies: false)
            } else {
                status = .over("Stockfish couldn't move.")
            }
        }
    }

    /// Mate, stalemate, or nobody can win.
    private func gameOver(after move: Move) -> String? {
        let moverIsPlayer = (move.piece.color == .white) == playerIsWhite
        if move.checkState == .checkmate { return moverIsPlayer ? "Checkmate: you won!" : "Checkmated." }
        if move.checkState == .stalemate { return "Stalemate: draw." }
        if EndgameViewModel.isDeadDraw(position) { return "Draw: not enough material to win." }
        if BoardMoves.allMoves(in: position).isEmpty { return "No legal moves." }
        return nil
    }

    private func clearSelection() {
        selected = nil
        targets = []
    }
}
