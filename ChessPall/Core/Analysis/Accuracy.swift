import Foundation

/// Lichess accuracy formulas.
nonisolated enum Accuracy {

    /// Accuracy of one move from the mover's win % before and after (0–100 each).
    static func move(winBefore: Double, winAfter: Double) -> Double {
        let loss = max(0, winBefore - winAfter)
        return min(100, max(0, 103.1668 * exp(-0.04354 * loss) - 3.1669))
    }

    /// v1: plain average of move accuracies.
    static func game(_ moveAccuracies: [Double]) -> Double? {
        guard !moveAccuracies.isEmpty else { return nil }
        return moveAccuracies.reduce(0, +) / Double(moveAccuracies.count)
    }
}
