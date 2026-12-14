import ChessKit

/// A slider attacks a valuable enemy piece (or the king) that must move and expose a piece behind it.
/// The piece behind must be worth more than the slider or be undefended.
nonisolated enum SkewerDetector {
    static func find(_ c: TacticContext) -> [TacticFinding] {
        guard let slider = c.moved, TacticContext.isSlider(slider.kind), c.movedPieceIsSafe else { return [] }
        let skewers = c.after.lineups(from: c.move.end).filter { line in
            line.front.color == c.opponent && line.back.color == c.opponent
                && line.back.kind != .pawn && line.back.kind != .king
                && (line.front.kind == .king || SEE.value(line.front.kind) > SEE.value(line.back.kind))
                && (SEE.value(line.back.kind) > SEE.value(slider.kind) || !c.isDefended(line.back))
        }
        guard let best = skewers.max(by: { SEE.value($0.back.kind) < SEE.value($1.back.kind) }) else { return [] }
        return [TacticFinding(motif: .skewer, moveSAN: c.move.san,
                              piece: TacticFinding.name(slider.kind),
                              targets: [TacticFinding.name(best.front.kind), TacticFinding.name(best.back.kind)])]
    }
}
