import ChessKit

/// A slider attacks a valuable enemy piece (or the king) that must move and expose a piece behind it.
/// Counts when the front piece is the king or worth more than the one behind,
/// and the piece behind is worth at least the slider or loses its defence once the front piece leaves.
/// A check is fine even if the slider looks capturable, as long as no legal reply takes it.
nonisolated enum SkewerDetector {
    static func find(_ c: TacticContext) -> [TacticFinding] {
        guard let slider = c.moved, TacticContext.isSlider(slider.kind) else { return [] }
        let skewers = c.after.lineups(from: c.move.end).filter { line in
            guard line.front.color == c.opponent, line.back.color == c.opponent,
                  line.back.kind != .pawn, line.back.kind != .king,
                  line.front.kind == .king || SEE.value(line.front.kind) > SEE.value(line.back.kind)
            else { return false }
            let defenders = c.after.attackers(of: line.back.square, by: c.opponent)
                .filter { $0.square != line.front.square }
            let wins = SEE.value(line.back.kind) >= SEE.value(slider.kind) || defenders.isEmpty
            let safe = c.movedPieceIsSafe || (line.front.kind == .king && !c.replyCanTakeMovedPiece)
            return wins && safe
        }
        guard let best = skewers.max(by: { SEE.value($0.back.kind) < SEE.value($1.back.kind) }) else { return [] }
        return [TacticFinding(motif: .skewer, moveSAN: c.move.san,
                              piece: TacticFinding.name(slider.kind),
                              targets: [TacticFinding.name(best.front.kind), TacticFinding.name(best.back.kind)])]
    }
}
