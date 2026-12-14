import Foundation

/// Result of one Retry attempt.
nonisolated enum RetryVerdict: Equatable, Sendable {
    case best                   // the engine's top move
    case sameAsGame             // repeated the move from the game
    case alsoGood(MoveClass)    // Excellent / Good: counts as solved
    case wrong(MoveClass)       // Inaccuracy or worse
}

/// Grades a Retry attempt with the same EP thresholds as the review labels.
nonisolated enum RetryJudge {

    /// `winBest` = mover's Win% with best play (PlyAnalysis.winBefore).
    /// `winAfter` = mover's Win% after the tried move (from Stockfish). Ignored for best / game moves.
    static func verdict(triedUCI: String, bestUCI: String, gameUCI: String,
                        winBest: Double, winAfter: Double) -> RetryVerdict {
        if triedUCI == bestUCI { return .best }
        if triedUCI == gameUCI { return .sameAsGame }
        let label = MoveClassifier.classify(playedUCI: triedUCI, bestUCI: bestUCI,
                                            winBefore: winBest, winAfter: winAfter,
                                            legalMoveCount: 2)
        return label.isError ? .wrong(label) : .alsoGood(label)
    }

    /// True when Stockfish has to evaluate the tried move.
    static func needsEngine(triedUCI: String, bestUCI: String, gameUCI: String) -> Bool {
        triedUCI != bestUCI && triedUCI != gameUCI
    }
}
