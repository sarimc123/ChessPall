import ChessKit

/// One move plus attack maps before and after it. Input for every detector.
nonisolated struct TacticContext {
    let move: Move
    let before: AttackMap
    let after: AttackMap
    let afterPosition: Position

    init(move: Move, before: Position, after: Position) {
        self.move = move
        self.before = AttackMap(before)
        self.after = AttackMap(after)
        self.afterPosition = after
    }

    var givesCheck: Bool { move.checkState != .none }
    var isCapture: Bool { before.piece(at: move.end).map { $0.color == opponent } ?? false }

    /// Some legal reply captures the moved piece (legal moves, so pins and checks count).
    var replyCanTakeMovedPiece: Bool {
        BoardMoves.allMoves(in: afterPosition).contains { String($0.dropFirst(2).prefix(2)) == move.end.notation }
    }

    var mover: Piece.Color { move.piece.color }
    var opponent: Piece.Color { SEE.opposite(mover) }

    /// The piece that moved, where it stands now (promotions included).
    var moved: Piece? { after.piece(at: move.end) }

    /// The opponent can't win material by taking the moved piece.
    var movedPieceIsSafe: Bool { SEE.bestCapture(on: move.end, by: opponent, in: after) == 0 }

    func isDefended(_ piece: Piece) -> Bool {
        !after.attackers(of: piece.square, by: piece.color).isEmpty
    }

    static func isSlider(_ kind: Piece.Kind) -> Bool {
        kind == .bishop || kind == .rook || kind == .queen
    }
}
