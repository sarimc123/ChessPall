import ChessKit

/// Static exchange evaluation: who wins material if both sides keep
/// recapturing on one square, least valuable attacker first. In pawns.
nonisolated enum SEE {

    /// Like Material.value, but the king is huge so it always captures last.
    static func value(_ kind: Piece.Kind) -> Int {
        kind == .king ? 100 : Material.value(kind)
    }

    /// Material won (+) or lost (−) by the side moving `from` → `to` if it captures there
    /// and both sides then recapture as long as it pays.
    static func capture(from: Square, to: Square, in map: AttackMap) -> Int {
        guard let mover = map.piece(at: from) else { return 0 }
        var gains = [map.piece(at: to).map { value($0.kind) } ?? 0]
        var board = map.moving(from: from, to: to)
        var onSquare = mover
        var side = opposite(mover.color)

        while let attacker = board.attackers(of: to, by: side).first {
            // The king can only recapture if nothing defends the square afterwards.
            if attacker.kind == .king,
               board.moving(from: attacker.square, to: to).isAttacked(to, by: opposite(side)) { break }
            gains.append(value(onSquare.kind) - gains[gains.count - 1])
            board = board.moving(from: attacker.square, to: to)
            onSquare = attacker
            side = opposite(side)
        }

        // Either side may stop recapturing when continuing loses.
        for i in stride(from: gains.count - 1, to: 0, by: -1) {
            gains[i - 1] = -max(-gains[i - 1], gains[i])
        }
        return gains[0]
    }

    /// Best material `color` wins by capturing on `target` (0 if no capture pays).
    /// A positive result for the opponent means the piece on `target` is hanging.
    static func bestCapture(on target: Square, by color: Piece.Color, in map: AttackMap) -> Int {
        guard map.piece(at: target).map({ $0.color != color }) ?? false else { return 0 }
        let results = map.attackers(of: target, by: color).map { capture(from: $0.square, to: target, in: map) }
        return max(0, results.max() ?? 0)
    }

    static func opposite(_ color: Piece.Color) -> Piece.Color {
        color == .white ? .black : .white
    }
}
