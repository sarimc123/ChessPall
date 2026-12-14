import Foundation

/// Simple Elo for puzzles: fast at first, steadier later. Solved = right first time, no hint.
nonisolated enum PuzzleRating {
    static let start = 1500.0

    static func expected(_ rating: Double, vs puzzle: Int) -> Double {
        1 / (1 + pow(10, (Double(puzzle) - rating) / 400))
    }

    static func k(attempts: Int) -> Double {
        attempts < 20 ? 40 : attempts < 100 ? 24 : 16
    }

    /// `attempts` = puzzles rated before this one.
    static func update(_ rating: Double, puzzle: Int, solved: Bool, attempts: Int) -> Double {
        rating + k(attempts: attempts) * ((solved ? 1 : 0) - expected(rating, vs: puzzle))
    }
}
