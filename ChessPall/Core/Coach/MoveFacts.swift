import Foundation
import ChessKit

/// Everything the coach is allowed to say about one move. All of it comes from Stockfish + code.
nonisolated struct MoveFacts: Codable, Sendable {
    let actor: String               // "You" or "They"
    let moveSAN: String
    let label: MoveClass
    let bestSAN: String?
    let bestLineSAN: [String]       // up to 4 plies
    let winBefore: Double           // mover POV
    let winAfter: Double            // mover POV
    let onlyMoveGap: Double?        // best − second-best Win%
    let materialSwing: Int?         // best line vs played line, mover POV (positive = best keeps more)
    let mateFor: Int?               // the best line mates in n
    let mateAgainst: Int?           // after the played move, the opponent mates in n
    let phase: GamePhase
    let secondsLeft: Double?
    let secondsSpent: Double?
    let openingName: String?
    var motifs: [MotifTag] = []     // tactics missed / allowed, most important first
}

extension MoveFacts {

    static func make(plyIndex i: Int, analysis: GameAnalysis, game: LoadedGame,
                     myColorIsWhite: Bool, clock: ClockData?) -> MoveFacts {
        let ply = analysis.plies[i]
        let mover: Piece.Color = ply.moverIsWhite ? .white : .black

        // Material after the best line vs after the played move + the opponent's best reply line.
        let bestLine = LineBuilder.play(ply.bestLineUCI, from: game.positions[i], limit: 6)
        let replyUCIs = i + 1 < analysis.plies.count ? analysis.plies[i + 1].bestLineUCI : []
        let reply = LineBuilder.play(replyUCIs, from: game.positions[i + 1], limit: 5)
        let playedEnd = reply.last?.position ?? game.positions[i + 1]
        var swing: Int?
        if bestLine.count >= 4, let bestEnd = bestLine.last?.position {
            swing = Material.balance(bestEnd, for: mover) - Material.balance(playedEnd, for: mover)
        }

        let mateBefore = moverMate(ply.evalBefore, moverIsWhite: ply.moverIsWhite)
        let mateAfter = moverMate(ply.evalAfter, moverIsWhite: ply.moverIsWhite)
        let gap = ply.secondBestEval.map { ply.winBefore - WinProbability.percent($0, forWhite: ply.moverIsWhite) }

        return MoveFacts(
            actor: ply.moverIsWhite == myColorIsWhite ? "You" : "They",
            moveSAN: ply.playedSAN,
            label: ply.classification,
            bestSAN: ply.bestSAN,
            bestLineSAN: bestLine.prefix(4).map { $0.move.san },
            winBefore: ply.winBefore,
            winAfter: ply.winAfter,
            onlyMoveGap: gap,
            materialSwing: swing,
            mateFor: mateBefore.flatMap { $0 > 0 ? $0 : nil },
            mateAgainst: mateAfter.flatMap { $0 < 0 ? -$0 : nil },
            phase: PhaseDetector.phase(ofPly: i + 1, starts: analysis.phaseStartPlies),
            secondsLeft: clock.flatMap { i < $0.clockAfter.count ? $0.clockAfter[i] : nil },
            secondsSpent: clock.flatMap { i < $0.spent.count ? $0.spent[i] : nil },
            openingName: analysis.openingName,
            motifs: ply.motifs ?? [])
    }

    /// Mate distance from the mover's point of view (> 0 = mover mates).
    private static func moverMate(_ score: EngineScore, moverIsWhite: Bool) -> Int? {
        guard case .mate(let n) = score else { return nil }
        return moverIsWhite ? n : -n
    }
}
