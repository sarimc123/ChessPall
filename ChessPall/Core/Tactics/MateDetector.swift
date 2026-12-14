import ChessKit

/// Mate tags from stored evals + lines (no engine):
/// missed = the best line mated and the played move gave it up; allowed = the played move let the opponent mate.
nonisolated enum MateDetector {

    static func tags(plyIndex i: Int, analysis: GameAnalysis, game: LoadedGame) -> [MotifTag] {
        let ply = analysis.plies[i]
        let before = moverMate(ply.evalBefore, ply.moverIsWhite)
        let after = moverMate(ply.evalAfter, ply.moverIsWhite)
        var tags: [MotifTag] = []

        if let n = before, n > 0, (after ?? 0) <= 0,
           let finding = finding(ucis: ply.bestLineUCI, from: game.positions[i], mateIn: n) {
            tags.append(MotifTag(.missed, finding))
        }
        if let n = after, n < 0, (before ?? 0) >= 0, i + 1 < analysis.plies.count,
           let finding = finding(ucis: analysis.plies[i + 1].bestLineUCI, from: game.positions[i + 1], mateIn: -n) {
            tags.append(MotifTag(.allowed, finding))
        }
        return tags
    }

    /// The mating line's first move, labeled back-rank if the line ends in a back-rank mate.
    private static func finding(ucis: [String], from start: Position, mateIn n: Int) -> TacticFinding? {
        let steps = LineBuilder.play(ucis, from: start, limit: 2 * n - 1)
        guard let first = steps.first else { return nil }
        var motif = Motif.mate
        if let last = steps.last, steps.count == 2 * n - 1, last.move.checkState == .checkmate,
           isBackRankMate(last.position, lastMove: last.move) {
            motif = .backRankMate
        }
        return TacticFinding(motif: motif, moveSAN: first.move.san,
                             piece: TacticFinding.name(first.move.piece.kind),
                             targets: ["king"], mateIn: n)
    }

    /// Mated king on its back rank, checked along that rank, boxed in by at least two of its own pieces.
    static func isBackRankMate(_ position: Position, lastMove: Move) -> Bool {
        let map = AttackMap(position)
        guard let king = map.pieces.first(where: { $0.kind == .king && $0.color == position.sideToMove })
        else { return false }
        let backRank = king.color == .white ? 0 : 7
        let forward = king.color == .white ? 1 : 6
        let file = king.square.rawValue % 8
        guard king.square.rawValue / 8 == backRank, lastMove.end.rawValue / 8 == backRank else { return false }

        let escapes = (file - 1...file + 1).compactMap { AttackMap.square($0, forward) }
        let own = escapes.filter { map.piece(at: $0)?.color == king.color }.count
        let blocked = escapes.allSatisfy {
            map.piece(at: $0)?.color == king.color || map.isAttacked($0, by: SEE.opposite(king.color))
        }
        return own >= 2 && blocked
    }

    /// Mate distance from the mover's point of view (> 0 = mover mates).
    private static func moverMate(_ score: EngineScore, _ moverIsWhite: Bool) -> Int? {
        guard case .mate(let n) = score else { return nil }
        return moverIsWhite ? n : -n
    }
}
