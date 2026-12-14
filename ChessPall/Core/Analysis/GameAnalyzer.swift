import Foundation
import ChessKit

/// Runs Stockfish over every position of a game and labels each move.
nonisolated struct GameAnalyzer: Sendable {
    let engine: UCIEngine
    var depth = 18
    var multiPV = 2
    var moveTimeMs = 250   // per-position cap; whichever limit hits first

    /// `progress(done, total)` is called after each position.
    @concurrent
    func analyze(_ game: LoadedGame,
                 progress: @Sendable (Int, Int) async -> Void) async throws -> GameAnalysis {
        try await engine.newGame()

        // 1. Evaluate every position (start + after each move).
        let total = game.positions.count
        var lines: [[EngineLine]] = []
        lines.reserveCapacity(total)
        for (i, position) in game.positions.enumerated() {
            try Task.checkCancellation()
            lines.append(try await engine.analyze(fen: position.fen, depth: depth, multiPV: multiPV, movetime: moveTimeMs))
            await progress(i + 1, total)
        }

        // 2. Turn the evaluations into per-move results.
        var plies: [PlyAnalysis] = []
        for ply in 1...game.plyCount {
            let before = game.positions[ply - 1]
            let move = game.moves[ply - 1]
            let moverIsWhite = move.piece.color == .white

            let evalBefore = score(at: ply - 1, lines: lines, game: game)
            let evalAfter = score(at: ply, lines: lines, game: game)
            let winBefore = WinProbability.percent(evalBefore, forWhite: moverIsWhite)
            let winAfter = WinProbability.percent(evalAfter, forWhite: moverIsWhite)

            let best = lines[ply - 1].first
            let bestUCI = best?.pv.first
            let bestSAN = bestUCI.flatMap {
                EngineLANParser.parse(move: $0, for: before.sideToMove, in: before)?.san
            } ?? bestUCI

            plies.append(PlyAnalysis(
                fenBefore: before.fen,
                moverIsWhite: moverIsWhite,
                playedUCI: move.lan,
                playedSAN: move.san,
                bestUCI: bestUCI,
                bestSAN: bestSAN,
                bestLineUCI: best?.pv ?? [],
                evalBefore: evalBefore,
                evalAfter: evalAfter,
                secondBestEval: lines[ply - 1].dropFirst().first?.score,
                winBefore: winBefore,
                winAfter: winAfter,
                accuracy: Accuracy.move(winBefore: winBefore, winAfter: winAfter),
                classification: MoveClassifier.classify(
                    playedUCI: move.lan, bestUCI: bestUCI,
                    winBefore: winBefore, winAfter: winAfter,
                    legalMoveCount: Self.legalMoveCount(in: before))))
        }
        return GameAnalysis(depth: depth, plies: plies)
    }

    /// Engine score for position `i`. No engine lines means the game is over there.
    private func score(at i: Int, lines: [[EngineLine]], game: LoadedGame) -> EngineScore {
        if let score = lines[i].first?.score { return score }
        guard i > 0, game.moves[i - 1].checkState == .checkmate else { return .cp(0) }   // stalemate etc.
        return game.moves[i - 1].piece.color == .white ? .cp(10_000) : .cp(-10_000)
    }

    private static func legalMoveCount(in position: Position) -> Int {
        let board = Board(position: position)
        return position.pieces
            .filter { $0.color == position.sideToMove }
            .reduce(0) { $0 + board.legalMoves(forPieceAt: $1.square).count }
    }
}
