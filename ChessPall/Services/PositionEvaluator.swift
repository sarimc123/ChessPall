import Foundation
import ChessKit

/// Stockfish's view of a position: its top moves, plus a score for any other move asked about.
nonisolated struct PositionEvaluation: Sendable {
    var best: [(uci: String, score: EngineScore)] = []   // engine's top lines, best first
    var moves: [String: EngineScore] = [:]               // UCI → score after that move (White POV)
}

/// Evaluates positions for the opening trainer, cached by position (FEN without counters).
@MainActor
final class PositionEvaluator {
    private let engine: UCIEngine
    private var cache: [String: PositionEvaluation] = [:]

    init(engine: UCIEngine) {
        self.engine = engine
    }

    func cached(_ fen: String) -> PositionEvaluation? { cache[Repertoire.key(fen)] }

    /// Top 2 engine moves (depth 18), then each extra move searched on its own (depth 16).
    func evaluate(fen: String, extra: [String]) async throws -> PositionEvaluation {
        let key = Repertoire.key(fen)
        var result = cache[key] ?? PositionEvaluation()
        if result.best.isEmpty {
            for line in try await engine.analyze(fen: fen, depth: 18, multiPV: 2, movetime: 300) {
                guard let uci = line.pv.first else { continue }
                result.best.append((uci: uci, score: line.score))
                result.moves[uci] = line.score
            }
            cache[key] = result
        }
        guard let start = Position(fen: fen) else { return result }
        for uci in extra where result.moves[uci] == nil {
            try Task.checkCancellation()
            guard let step = BoardMoves.play(uci: uci, in: start) else { continue }
            let lines = try await engine.analyze(fen: step.position.fen, depth: 16, multiPV: 2, movetime: 200)
            result.moves[uci] = lines.first?.score ?? Self.terminal(after: step.move)
            cache[key] = result
        }
        return result
    }

    private static func terminal(after move: Move) -> EngineScore {
        guard move.checkState == .checkmate else { return .cp(0) }
        return move.piece.color == .white ? .cp(10_000) : .cp(-10_000)
    }
}
