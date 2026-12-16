import Foundation

/// A rough "how strong did you play" number for one game, from average centipawn loss.
/// Heuristic, not Chess.com's model: rating ≈ 3100 × e^(−0.01 × ACPL), clamped 400…3000, rounded to 25.
nonisolated enum PerformanceEstimate {

    /// Average centipawn loss for one side, from stored evals (cp clamped ±1000, mates = ±1000).
    /// Book and forced moves are left out. nil if fewer than 8 counted moves.
    static func acpl(_ analysis: GameAnalysis, white: Bool) -> Double? {
        let losses = analysis.plies
            .filter { $0.moverIsWhite == white && $0.classification != .book && $0.classification != .forced }
            .map { ply -> Double in
                let before = cp(ply.evalBefore, white: white), after = cp(ply.evalAfter, white: white)
                return max(0, before - after)
            }
        guard losses.count >= 8 else { return nil }
        return losses.reduce(0, +) / Double(losses.count)
    }

    static func rating(acpl: Double) -> Int {
        let raw = 3100 * exp(-0.01 * acpl)
        let clamped = min(3000, max(400, raw))
        return Int((clamped / 25).rounded()) * 25
    }

    static func estimate(_ analysis: GameAnalysis, white: Bool) -> Int? {
        acpl(analysis, white: white).map(rating(acpl:))
    }

    /// Mover-POV centipawns, clamped.
    private static func cp(_ score: EngineScore, white: Bool) -> Double {
        let value: Double = switch score {
        case .cp(let c): Double(min(1000, max(-1000, c)))
        case .mate(let n): n > 0 ? 1000 : -1000
        }
        return white ? value : -value
    }
}
