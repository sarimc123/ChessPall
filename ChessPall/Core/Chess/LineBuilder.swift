import Foundation
import ChessKit

/// Plays a list of UCI moves (an engine line) from a position.
nonisolated enum LineBuilder {

    /// Stops at the first move that can't be played, or at a promotion (handled later).
    static func play(_ ucis: [String], from start: Position, limit: Int = 12) -> [(position: Position, move: Move)] {
        var board = Board(position: start)
        var result: [(position: Position, move: Move)] = []

        for uci in ucis.prefix(limit) {
            guard let parsed = EngineLANParser.parse(move: uci, for: board.position.sideToMove, in: board.position),
                  parsed.promotedPiece == nil,
                  let made = board.move(pieceAt: parsed.start, to: parsed.end)
            else { break }
            result.append((position: board.position, move: made))
        }
        return result
    }
}
