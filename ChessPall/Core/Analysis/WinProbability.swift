import Foundation

/// Lichess win-% curve.
nonisolated enum WinProbability {

    /// `cp` from the mover's point of view. Returns 0–100.
    static func percent(cp: Double) -> Double {
        let clamped = min(1000, max(-1000, cp))
        return 50 + 50 * (2 / (1 + exp(-0.00368208 * clamped)) - 1)
    }

    /// Win % for White (`forWhite: true`) or Black, from a White-POV score.
    static func percent(_ score: EngineScore, forWhite: Bool) -> Double {
        let whiteCP: Double = switch score {
        case .cp(let value): Double(value)
        case .mate(let moves): Double((21 - min(10, abs(moves))) * 100) * (moves > 0 ? 1 : -1)
        }
        return percent(cp: forWhite ? whiteCP : -whiteCP)
    }
}
