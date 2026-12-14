import Foundation

/// Labels a move from expected points lost (Chess.com's thresholds).
nonisolated enum MoveClassifier {

    static func classify(playedUCI: String, bestUCI: String?,
                         winBefore: Double, winAfter: Double,
                         legalMoveCount: Int) -> MoveClass {
        if legalMoveCount == 1 { return .forced }
        if playedUCI == bestUCI { return .best }

        let pointsLost = max(0, winBefore - winAfter) / 100
        let label: MoveClass = switch pointsLost {
        case ...0.02: .excellent
        case ...0.05: .good
        case ...0.10: .inaccuracy
        case ...0.20: .mistake
        default: .blunder
        }

        // Game already decided: don't call it an error unless the result changes.
        let stillWinning = winBefore > 97 && winAfter > 90
        let alreadyLost = winBefore < 3
        if (stillWinning || alreadyLost) && label.isError { return .good }
        return label
    }
}
