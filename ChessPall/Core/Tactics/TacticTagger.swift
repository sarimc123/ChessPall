import ChessKit

/// Tags errors with the tactic the mover missed (first move of the best line)
/// and the tactic they allowed (the opponent's best reply). Uses stored engine lines only.
nonisolated enum TacticTagger {

    /// Every detector run on one move.
    static func findings(move: Move, before: Position, after: Position) -> [TacticFinding] {
        let c = TacticContext(move: move, before: before, after: after)
        return HangingPieceDetector.find(c) + ForkDetector.find(c) + PinDetector.find(c)
            + SkewerDetector.find(c) + DiscoveredAttackDetector.find(c)
    }

    static func tags(plyIndex i: Int, analysis: GameAnalysis, game: LoadedGame) -> [MotifTag] {
        guard i < analysis.plies.count, i < game.plyCount else { return [] }
        let ply = analysis.plies[i]
        guard ply.classification.isError else { return [] }

        // Mates first: they matter most and the coach sentence uses the first tag.
        var tags = MateDetector.tags(plyIndex: i, analysis: analysis, game: game)
        if let best = LineBuilder.play(Array(ply.bestLineUCI.prefix(1)), from: game.positions[i]).first {
            tags += findings(move: best.move, before: game.positions[i], after: best.position)
                .map { MotifTag(.missed, $0) }
        }
        if i + 1 < analysis.plies.count,
           let reply = LineBuilder.play(Array(analysis.plies[i + 1].bestLineUCI.prefix(1)),
                                        from: game.positions[i + 1]).first {
            tags += findings(move: reply.move, before: game.positions[i + 1], after: reply.position)
                .map { MotifTag(.allowed, $0) }
        }
        return tags
    }
}
