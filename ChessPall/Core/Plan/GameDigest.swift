import Foundation
import ChessKit

/// Count + Win% lost for one kind of error, and where it happened.
nonisolated struct MotifStat: Sendable, Equatable {
    var count = 0
    var loss = 0.0          // Win% points lost on those moves
    var plies: [Int] = []

    mutating func add(ply: Int, loss lost: Double) {
        count += 1
        loss += lost
        plies.append(ply)
    }
}

/// One game boiled down to the numbers the weakness profile needs (my moves only).
nonisolated struct GameDigest: Sendable {
    let id: String
    let playedAt: Date
    let opponent: String
    let score: Double
    let myColorIsWhite: Bool
    let opening: String?
    var accuracy: Double? = nil
    var moves = 0
    var loss = 0.0                                  // Win% lost over all my moves
    var phaseMoves: [GamePhase: Int] = [:]
    var phaseLoss: [GamePhase: Double] = [:]
    var phaseWorstPly: [GamePhase: Int] = [:]      // my costliest error per phase
    var phaseWorstLoss: [GamePhase: Double] = [:]
    var motifs: [String: MotifStat] = [:]           // "allowed.fork" → stat
    var timeErrors = MotifStat()                    // errors with < 10% clock or under 2 s
    var openingLoss = 0.0                           // my first 12 moves
    var maxWin = 50.0                               // best Win% I reached
    var blunders = 0
    var worstPly: Int? = nil
    var worstLoss = 0.0

    var worstJump: GameJump? { worstPly.map { GameJump(gameID: id, ply: $0) } }

    /// nil if the analysis can't be read.
    static func make(_ input: GameInput) -> GameDigest? {
        guard var analysis = try? JSONDecoder().decode(GameAnalysis.self, from: input.analysisData) else { return nil }
        let game = try? PGNLoader.load(input.pgn)
        if let game, analysis.version < GameAnalysis.currentVersion, analysis.plies.count == game.plyCount {
            analysis = MoveLabeler.relabel(analysis, game: game)   // older analyses get tags in memory
        }
        let clock = game.flatMap { ClockAnalyzer.analyze($0, timeControl: input.timeControl) }

        var d = GameDigest(id: input.id, playedAt: input.playedAt, opponent: input.opponent,
                           score: input.score, myColorIsWhite: input.myColorIsWhite,
                           opening: input.openingName ?? analysis.openingName)
        d.accuracy = input.myColorIsWhite ? analysis.whiteAccuracy : analysis.blackAccuracy

        for (i, ply) in analysis.plies.enumerated() where ply.moverIsWhite == input.myColorIsWhite {
            let lost = max(0, ply.winBefore - ply.winAfter)
            let phase = PhaseDetector.phase(ofPly: i + 1, starts: analysis.phaseStartPlies)
            d.moves += 1
            d.loss += lost
            d.phaseMoves[phase, default: 0] += 1
            d.phaseLoss[phase, default: 0] += lost
            if d.moves <= 12 { d.openingLoss += lost }
            d.maxWin = max(d.maxWin, ply.winAfter)

            guard ply.classification.isError else { continue }
            if ply.classification == .blunder { d.blunders += 1 }
            if lost > d.phaseWorstLoss[phase, default: 0] {
                d.phaseWorstLoss[phase] = lost
                d.phaseWorstPly[phase] = i + 1
            }
            if lost > d.worstLoss {
                d.worstLoss = lost
                d.worstPly = i + 1
            }
            for tag in ply.motifs ?? [] {
                d.motifs["\(tag.kind.rawValue).\(tag.motif.rawValue)", default: MotifStat()].add(ply: i + 1, loss: lost)
            }
            if let clock, i < clock.spent.count, ply.classification != .inaccuracy {
                let lowClock = clock.clockAfter[i].map { $0 < clock.base * 0.1 } ?? false
                let fast = clock.spent[i].map { $0 < 2 } ?? false
                if lowClock || fast { d.timeErrors.add(ply: i + 1, loss: lost) }
            }
        }
        return d
    }
}
