import ChessKit

/// A slider lines up on an enemy piece with a more valuable enemy piece (or the king) behind it.
nonisolated enum PinDetector {
    static func find(_ c: TacticContext) -> [TacticFinding] {
        guard let slider = c.moved, TacticContext.isSlider(slider.kind), c.movedPieceIsSafe else { return [] }
        let pins = c.after.lineups(from: c.move.end).filter { line in
            line.front.color == c.opponent && line.back.color == c.opponent
                && line.front.kind != .king && line.front.kind != .pawn
                && (line.back.kind == .king || SEE.value(line.back.kind) > SEE.value(line.front.kind))
        }
        // Prefer pins to the king (absolute pins).
        guard let best = pins.max(by: { SEE.value($0.back.kind) < SEE.value($1.back.kind) }) else { return [] }
        return [TacticFinding(motif: .pin, moveSAN: c.move.san,
                              piece: TacticFinding.name(slider.kind),
                              targets: [TacticFinding.name(best.front.kind), TacticFinding.name(best.back.kind)])]
    }
}
