import Foundation
import ChessKit

/// Final move labels from stored evals + game context (no engine needed).
/// Order: Book → Forced/EP table (MoveClassifier) → Brilliant → Great → Miss.
nonisolated enum MoveLabeler {

    static func relabel(_ analysis: GameAnalysis, game: LoadedGame,
                        book: BookDetector = .shared) -> GameAnalysis {
        var result = analysis
        var inBook = book.isLoaded
        var lastBookPly = 0
        var opening: String?

        for i in result.plies.indices where i < game.plyCount {
            var ply = result.plies[i]
            let after = game.positions[i + 1]

            if inBook, book.contains(after) {
                ply.classification = .book
                lastBookPly = i + 1
                opening = book.name(for: after) ?? opening
            } else {
                inBook = false
                var label = MoveClassifier.classify(
                    playedUCI: ply.playedUCI, bestUCI: ply.bestUCI,
                    winBefore: ply.winBefore, winAfter: ply.winAfter,
                    legalMoveCount: legalMoveCount(in: game.positions[i]))
                if BrilliantDetector.isBrilliant(label: label, winBefore: ply.winBefore, winAfter: ply.winAfter,
                                                 move: game.moves[i], before: game.positions[i], after: after) {
                    label = .brilliant
                } else if label == .best, isGreat(ply, move: game.moves[i], previous: i > 0 ? game.moves[i - 1] : nil) {
                    label = .great
                } else if label.isError, i > 0, isMiss(ply, previous: result.plies[i - 1]) {
                    label = .miss
                }
                ply.classification = label
            }
            result.plies[i] = ply
        }

        // Tactic tags need the final labels and the next ply's line, so they run second.
        for i in result.plies.indices where i < game.plyCount {
            let tags = TacticTagger.tags(plyIndex: i, analysis: result, game: game)
            result.plies[i].motifs = tags.isEmpty ? nil : tags
        }

        result.version = GameAnalysis.currentVersion
        result.openingName = opening
        result.bookPlies = lastBookPly
        result.phaseStartPlies = PhaseDetector.starts(in: game)
        return result
    }

    /// The only good move: best line is ≥10 Win% better than the second best, in an undecided game.
    private static func isGreat(_ ply: PlyAnalysis, move: Move, previous: Move?) -> Bool {
        guard let second = ply.secondBestEval else { return false }
        let bestWin = WinProbability.percent(ply.evalBefore, forWhite: ply.moverIsWhite)
        let secondWin = WinProbability.percent(second, forWhite: ply.moverIsWhite)
        guard bestWin > 10, bestWin < 90, bestWin - secondWin >= 10 else { return false }
        // Taking back a piece that was just captured is obvious, not great.
        if case .capture = move.result, let previous, previous.end == move.end { return false }
        return true
    }

    /// The opponent just erred (gave you ≥10 Win%) and this move gave most of it back.
    private static func isMiss(_ ply: PlyAnalysis, previous: PlyAnalysis) -> Bool {
        guard [.inaccuracy, .mistake, .blunder, .miss].contains(previous.classification) else { return false }
        let mineBeforeTheirMove = 100 - previous.winBefore
        let gift = ply.winBefore - mineBeforeTheirMove
        let lost = ply.winBefore - ply.winAfter
        return gift >= 10 && lost >= 10 && ply.winAfter < mineBeforeTheirMove + gift / 2
    }

    private static func legalMoveCount(in position: Position) -> Int {
        let board = Board(position: position)
        return position.pieces
            .filter { $0.color == position.sideToMove }
            .reduce(0) { $0 + board.legalMoves(forPieceAt: $1.square).count }
    }
}
