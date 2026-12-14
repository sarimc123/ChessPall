import Foundation
import ChessKit

/// Plays a list of UCI moves (an engine line) from a position. Promotions included.
nonisolated enum LineBuilder {

    /// Stops at the first move that can't be played.
    static func play(_ ucis: [String], from start: Position, limit: Int = 12) -> [(position: Position, move: Move)] {
        var position = start
        var result: [(position: Position, move: Move)] = []
        for uci in ucis.prefix(limit) {
            guard let step = BoardMoves.play(uci: uci, in: position) else { break }
            result.append(step)
            position = step.position
        }
        return result
    }
}
