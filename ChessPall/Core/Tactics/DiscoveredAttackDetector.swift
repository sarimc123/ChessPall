import ChessKit

/// Moving one piece opens a line for a friendly slider onto the king or a valuable / undefended piece.
nonisolated enum DiscoveredAttackDetector {
    static func find(_ c: TacticContext) -> [TacticFinding] {
        var best: (slider: Piece, target: Piece)?
        for slider in c.after.pieces
        where slider.color == c.mover && slider.square != c.move.end && TacticContext.isSlider(slider.kind) {
            let before = c.before.attacks(from: slider.square)
            let newTargets = c.after.attacks(from: slider.square)
                .filter { !before.contains($0) }
                .compactMap { c.after.piece(at: $0) }
                .filter { $0.color == c.opponent && $0.kind != .pawn }
                .filter { $0.kind == .king || SEE.value($0.kind) > SEE.value(slider.kind) || !c.isDefended($0) }
            for target in newTargets where best.map({ SEE.value(target.kind) > SEE.value($0.target.kind) }) ?? true {
                best = (slider, target)
            }
        }
        guard let best else { return [] }
        return [TacticFinding(motif: .discoveredAttack, moveSAN: c.move.san,
                              piece: TacticFinding.name(best.slider.kind),
                              targets: [TacticFinding.name(best.target.kind)])]
    }
}
