import ChessKit

/// Legal-move lookup and move making for the clickable board.
nonisolated enum BoardMoves {

    /// Squares the piece on `square` can move to. Empty if it isn't the side to move's piece.
    static func targets(from square: Square, in position: Position) -> [Square] {
        guard let piece = position.pieces.first(where: { $0.square == square }),
              piece.color == position.sideToMove else { return [] }
        return Board(position: position).legalMoves(forPieceAt: square)
    }

    /// Plays one move. Pawns reaching the last rank become queens.
    static func play(from: Square, to: Square, in position: Position) -> (position: Position, move: Move)? {
        var board = Board(position: position)
        guard var move = board.move(pieceAt: from, to: to) else { return nil }
        if move.piece.kind == .pawn, move.end.rank.value == 1 || move.end.rank.value == 8 {
            move = board.completePromotion(of: move, to: .queen)
        }
        return (position: board.position, move: move)
    }
}
