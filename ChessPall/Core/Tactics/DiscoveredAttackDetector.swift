import ChessKit

/// Moving one piece opens a line for a friendly slider onto:
/// - the king, a more valuable piece, or an undefended piece; or
/// - an equal piece (or an undefended pawn) when the moving piece checks or captures, so there's no time to cover both; or
/// - a pawn next to the enemy king (the usual start of a mating attack); or
/// - with check or capture, a piece that shields something bigger behind it on the same line (x-ray):
///   the king, a piece worth at least the slider, or an undefended piece.
nonisolated enum DiscoveredAttackDetector {
    static func find(_ c: TacticContext) -> [TacticFinding] {
        let tempo = c.givesCheck || c.isCapture
        let king = c.after.pieces.first { $0.color == c.opponent && $0.kind == .king }
        var best: (slider: Piece, target: Piece)?
        for slider in c.after.pieces
        where slider.color == c.mover && slider.square != c.move.end && TacticContext.isSlider(slider.kind) {
            let before = c.before.attacks(from: slider.square)
            let newTargets = c.after.attacks(from: slider.square)
                .filter { !before.contains($0) }
                .compactMap { c.after.piece(at: $0) }
                .filter { $0.color == c.opponent }
                .filter { target in
                    if target.kind == .king { return true }
                    if tempo, let prize = xRay(c, from: slider.square, through: target.square),
                       prize.kind == .king || SEE.value(prize.kind) >= SEE.value(slider.kind) || !c.isDefended(prize) {
                        return true
                    }
                    let defended = c.isDefended(target)
                    if target.kind == .pawn {
                        return (tempo && !defended) || king.map { isNextTo(target.square, $0.square) } ?? false
                    }
                    return SEE.value(target.kind) > SEE.value(slider.kind) || !defended
                        || (tempo && SEE.value(target.kind) >= SEE.value(slider.kind))
                }
            for target in newTargets where best.map({ SEE.value(target.kind) > SEE.value($0.target.kind) }) ?? true {
                best = (slider, target)
            }
        }
        guard let best else { return [] }
        return [TacticFinding(motif: .discoveredAttack, moveSAN: c.move.san,
                              piece: TacticFinding.name(best.slider.kind),
                              targets: [TacticFinding.name(best.target.kind)])]
    }

    /// The next piece behind `target` on the line from `from`, if it's the opponent's and not a pawn.
    private static func xRay(_ c: TacticContext, from: Square, through target: Square) -> Piece? {
        let df = (target.rawValue % 8 - from.rawValue % 8).signum()
        let dr = (target.rawValue / 8 - from.rawValue / 8).signum()
        var f = target.rawValue % 8 + df, r = target.rawValue / 8 + dr
        while let square = AttackMap.square(f, r) {
            if let piece = c.after.piece(at: square) {
                return piece.color == c.opponent && piece.kind != .pawn ? piece : nil
            }
            f += df
            r += dr
        }
        return nil
    }

    private static func isNextTo(_ a: Square, _ b: Square) -> Bool {
        abs(a.rawValue % 8 - b.rawValue % 8) <= 1 && abs(a.rawValue / 8 - b.rawValue / 8) <= 1
    }
}
