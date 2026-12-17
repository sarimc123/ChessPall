import ChessKit

/// Pins, both ways Lichess counts them:
/// 1. Making one: a slider lines up on an enemy piece with a more valuable piece (or the king) behind it.
/// 2. Using one: after the move, a piece pinned to its king can't take your more valuable or undefended
///    piece, can't take or block your check, or can't run from an attack. Only counted when the move
///    is part of it (the moved piece is the one it can't take, the checker, the attacker, or the pinner).
nonisolated enum PinDetector {
    /// `piece` value marking a finding as "using a pin" (changes the coach sentence).
    static let usesPin = "pin-use"

    static func find(_ c: TacticContext) -> [TacticFinding] {
        if let made = makes(c) { return [made] }
        if let used = uses(c) { return [used] }
        return []
    }

    // MARK: Making a pin

    private static func makes(_ c: TacticContext) -> TacticFinding? {
        guard let slider = c.moved, TacticContext.isSlider(slider.kind), c.movedPieceIsSafe else { return nil }
        let pins = c.after.lineups(from: c.move.end).filter { line in
            line.front.color == c.opponent && line.back.color == c.opponent
                && line.front.kind != .king && line.front.kind != .pawn
                && (line.back.kind == .king || SEE.value(line.back.kind) > SEE.value(line.front.kind))
        }
        // Prefer pins to the king (absolute pins).
        guard let best = pins.max(by: { SEE.value($0.back.kind) < SEE.value($1.back.kind) }) else { return nil }
        return TacticFinding(motif: .pin, moveSAN: c.move.san, piece: TacticFinding.name(slider.kind),
                             targets: [TacticFinding.name(best.front.kind), TacticFinding.name(best.back.kind)])
    }

    // MARK: Using a pin

    private static func uses(_ c: TacticContext) -> TacticFinding? {
        let map = c.after
        for pin in absolutePins(in: map, of: c.opponent) {
            let pinned = pin.pinned
            let pinnerMoved = pin.pinner.square == c.move.end
            // It can't take something of yours off the pin line.
            for square in map.attacks(from: pinned.square) where !pin.line.contains(square) {
                guard let target = map.piece(at: square), target.color == c.mover else { continue }
                let worthIt = SEE.value(target.kind) > SEE.value(pinned.kind)
                    || map.attackers(of: square, by: c.mover).isEmpty
                if worthIt, square == c.move.end || pinnerMoved { return finding(c, pinned) }
            }
            // It can't take or block your check.
            if c.givesCheck, let checker = c.moved, let king = map.pieces.first(where: { $0.color == c.opponent && $0.kind == .king }) {
                let reach = Set(map.attacks(from: pinned.square))
                if reach.contains(c.move.end) { return finding(c, pinned) }
                if TacticContext.isSlider(checker.kind),
                   !squares(from: c.move.end, to: king.square).subtracting([c.move.end]).intersection(reach)
                       .subtracting(pin.line).isEmpty {
                    return finding(c, pinned)
                }
            }
            // It can't run from the piece you just moved, which is worth less.
            if let mover = c.moved, map.attacks(from: c.move.end).contains(pinned.square),
               SEE.value(pinned.kind) > SEE.value(mover.kind) {
                return finding(c, pinned)
            }
            // It can't run from your attack along the pin line.
            for attacker in map.attackers(of: pinned.square, by: c.mover) where pin.line.contains(attacker.square) {
                // A pinned piece attacked by something cheaper is lost whatever you just played.
                if SEE.value(pinned.kind) > SEE.value(attacker.kind) { return finding(c, pinned) }
                let undefended = map.attackers(of: pinned.square, by: c.opponent).isEmpty
                if undefended, attacker.square == c.move.end || pinnerMoved { return finding(c, pinned) }
            }
        }
        return nil
    }

    private static func finding(_ c: TacticContext, _ pinned: Piece) -> TacticFinding {
        TacticFinding(motif: .pin, moveSAN: c.move.san, piece: usesPin,
                      targets: [TacticFinding.name(pinned.kind), "king"])
    }

    /// Pieces of `color` that can't move off the line between an enemy slider and their own king.
    /// `line` holds the pinner's square and every square up to (not including) the king.
    static func absolutePins(in map: AttackMap, of color: Piece.Color)
        -> [(pinned: Piece, pinner: Piece, line: Set<Square>)] {
        map.pieces.filter { $0.color != color && TacticContext.isSlider($0.kind) }.flatMap { slider in
            map.lineups(from: slider.square).compactMap { line -> (pinned: Piece, pinner: Piece, line: Set<Square>)? in
                guard line.front.color == color, line.front.kind != .king,
                      line.back.color == color, line.back.kind == .king else { return nil }
                return (line.front, slider, squares(from: slider.square, to: line.back.square))
            }
        }
    }

    private static func squares(from start: Square, to end: Square) -> Set<Square> {
        let sf = start.rawValue % 8, sr = start.rawValue / 8
        let df = (end.rawValue % 8 - sf).signum(), dr = (end.rawValue / 8 - sr).signum()
        var result: Set<Square> = [start]
        var f = sf + df, r = sr + dr
        while let square = AttackMap.square(f, r), square != end {
            result.insert(square)
            f += df
            r += dr
        }
        return result
    }
}
