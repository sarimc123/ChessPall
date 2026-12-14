import Foundation
import ChessKit

/// Piece values: P1 N3 B3 R5 Q9.
nonisolated enum Material {

    static func value(_ kind: Piece.Kind) -> Int {
        switch kind {
        case .pawn: 1
        case .knight, .bishop: 3
        case .rook: 5
        case .queen: 9
        case .king: 0
        }
    }

    /// Own material minus the opponent's, for `color`.
    static func balance(_ position: Position, for color: Piece.Color) -> Int {
        position.pieces.reduce(0) { total, piece in
            total + (piece.color == color ? 1 : -1) * value(piece.kind)
        }
    }
}
