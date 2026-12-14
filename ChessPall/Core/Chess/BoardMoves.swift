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

    /// Plays a UCI move like "e2e4" or "e7e8n" (promotion letter respected, queen if missing).
    static func play(uci: String, in position: Position) -> (position: Position, move: Move)? {
        guard uci.count >= 4 else { return nil }
        let from = Square(String(uci.prefix(2)))
        let to = Square(String(uci.dropFirst(2).prefix(2)))
        var board = Board(position: position)
        guard var move = board.move(pieceAt: from, to: to) else { return nil }
        if move.piece.kind == .pawn, to.rank.value == 1 || to.rank.value == 8 {
            move = board.completePromotion(of: move, to: promotion(uci.dropFirst(4).first))
        }
        return (position: board.position, move: move)
    }

    private static func promotion(_ letter: Character?) -> Piece.Kind {
        switch letter {
        case "r": .rook
        case "b": .bishop
        case "n": .knight
        default: .queen
        }
    }

    /// Every legal move for the side to move, as UCI (pawns promote to a queen).
    static func allMoves(in position: Position) -> [String] {
        let board = Board(position: position)
        return position.pieces.filter { $0.color == position.sideToMove }.flatMap { piece in
            board.legalMoves(forPieceAt: piece.square).map { to in
                let promotes = piece.kind == .pawn && (to.rank.value == 1 || to.rank.value == 8)
                return piece.square.notation + to.notation + (promotes ? "q" : "")
            }
        }
    }
}
