import ChessKit

/// One move plus attack maps before and after it. Input for every detector.
nonisolated struct TacticContext {
    let move: Move
    let before: AttackMap
    let after: AttackMap

    init(move: Move, before: Position, after: Position) {
        self.move = move
        self.before = AttackMap(before)
        self.after = AttackMap(after)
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
