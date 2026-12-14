import Foundation

/// An engine evaluation. Stored from White's point of view (hard rule 5).
nonisolated enum EngineScore: Codable, Sendable, Equatable {
    case cp(Int)      // centipawns
    case mate(Int)    // moves to mate: > 0 White mates, < 0 Black mates

    /// Same score from the other side's point of view.
    var flipped: EngineScore {
        switch self {
        case .cp(let value): .cp(-value)
        case .mate(let moves): .mate(-moves)
        }
    }

    /// "+0.34", "-1.20", "#3", "#-2"
    var text: String {
        switch self {
        case .cp(let value): String(format: "%+.2f", Double(value) / 100)
        case .mate(let moves): moves >= 0 ? "#\(moves)" : "#-\(abs(moves))"
        }
    }
}
