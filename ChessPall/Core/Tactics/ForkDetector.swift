import ChessKit

/// The moved piece attacks two or more targets that are the king, worth more than it, or undefended.
/// Pawns don't count as targets, and the forking piece must not just be lost.
nonisolated enum ForkDetector {
    static func find(_ c: TacticContext) -> [TacticFinding] {
        guard let forker = c.moved, forker.kind != .king, c.movedPieceIsSafe else { return [] }
        let targets = c.after.attacks(from: c.move.end)
            .compactMap { c.after.piece(at: $0) }
            .filter { $0.color == c.opponent && $0.kind != .pawn }
            .filter { $0.kind == .king || SEE.value($0.kind) > SEE.value(forker.kind) || !c.isDefended($0) }
        guard targets.count >= 2 else { return [] }
        return [TacticFinding(motif: .fork, moveSAN: c.move.san,
                              piece: TacticFinding.name(forker.kind),
                              targets: TacticFinding.names(targets))]
    }
}
