import ChessKit

/// Brilliant (§6.3): a best/excellent move that gives up material (by SEE), when you weren't
/// already winning and you aren't worse after it. Stockfish + SEE decide (hard rule 1).
nonisolated enum BrilliantDetector {

    static func isBrilliant(label: MoveClass, winBefore: Double, winAfter: Double,
                            move: Move, before: Position, after: Position) -> Bool {
        guard label == .best || label == .excellent, winBefore < 90, winAfter >= 50 else { return false }
        return sacrifice(move: move, before: before, after: after) >= 2
    }

    /// Pawns the mover newly leaves en prise with this move: the opponent's best SEE win on a
    /// mover's piece worth ≥ 3 after the move, minus what the move captured, minus what was
    /// already hanging before it.
    static func sacrifice(move: Move, before: Position, after: Position) -> Int {
        let mover = move.piece.color
        let opponent = SEE.opposite(mover)
        let afterMap = AttackMap(after), beforeMap = AttackMap(before)
        let captured = beforeMap.piece(at: move.end).map { $0.color == opponent ? Material.value($0.kind) : 0 } ?? 0
        func hanging(_ map: AttackMap) -> Int {
            map.pieces
                .filter { $0.color == mover && $0.kind != .king && $0.kind != .pawn }
                .map { SEE.bestCapture(on: $0.square, by: opponent, in: map) }
                .max() ?? 0
        }
        return max(0, hanging(afterMap) - captured - hanging(beforeMap))
    }
}
