import ChessKit

/// The move captures something and wins material by SEE.
nonisolated enum HangingPieceDetector {
    static func find(_ c: TacticContext) -> [TacticFinding] {
        guard let victim = c.before.piece(at: c.move.end), victim.color == c.opponent,
              SEE.capture(from: c.move.start, to: c.move.end, in: c.before) > 0 else { return [] }
        return [TacticFinding(motif: .hangingPiece, moveSAN: c.move.san,
                              piece: TacticFinding.name(c.move.piece.kind),
                              targets: [TacticFinding.name(victim.kind)])]
    }
}
