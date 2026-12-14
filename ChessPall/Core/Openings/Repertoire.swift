import Foundation

/// One analyzed game's opening, copied out of SwiftData so the tree can be built off the main thread.
nonisolated struct RepertoireGame: Sendable {
    let id: String
    let myColorIsWhite: Bool
    let score: Double                 // 1 / 0.5 / 0
    let plies: [PlyAnalysis]          // first `Repertoire.depth` plies
    let bookPlies: Int                // last ply still in the opening book
}

/// A move played from a position in your games.
nonisolated struct RepertoireMove: Sendable, Identifiable {
    let uci: String
    let san: String
    let mine: Bool                    // you played it (vs your opponents)
    var games = 0
    var scoreSum = 0.0                // your score in those games
    var errors = 0                    // Inaccuracy or worse (your moves only)
    var lossSum = 0.0                 // Win% you lost with it (your moves only)
    var engineBest: [String: Int] = [:]   // engine's best SAN here → how often
    var childKey: String?
    var gameIDs: [String] = []        // newest first

    var id: String { uci }
    var score: Double { games == 0 ? 0 : scoreSum / Double(games) }
    var errorRate: Double { games == 0 ? 0 : Double(errors) / Double(games) }
    var averageLoss: Double { games == 0 ? 0 : lossSum / Double(games) }
    /// The engine's most common choice here, if it isn't this move.
    var engineFix: String? {
        guard let top = engineBest.max(by: { $0.value < $1.value })?.key, top != san else { return nil }
        return top
    }
}

/// A position reached in your games.
nonisolated struct RepertoireNode: Sendable {
    let key: String
    let fen: String
    let myTurn: Bool
    let ply: Int                      // plies from the start
    var games = 0
    var moves: [String: RepertoireMove] = [:]

    /// Most played first.
    var sortedMoves: [RepertoireMove] { moves.values.sorted { $0.games > $1.games } }
    var moveNumberText: String { "\(ply / 2 + 1)\(ply % 2 == 0 ? "." : "…")" }
}

/// Where a usual move of yours keeps going wrong.
nonisolated struct RepertoireProblem: Sendable, Identifiable {
    let nodeKey: String
    let path: [String]                // SAN moves from the start
    let move: RepertoireMove
    var id: String { nodeKey + move.uci }
}

/// Your opening tree for one color, built from analyzed games (first 12 moves).
nonisolated struct Repertoire: Sendable {
    static let depth = 24

    let asWhite: Bool
    var nodes: [String: RepertoireNode] = [:]
    var rootKey: String?
    var gameCount = 0
    var averageBookExitMove: Double?  // move number where the game left the book
    var youLeftBookFirst: Double?     // share of games where your move left the book

    var root: RepertoireNode? { rootKey.flatMap { nodes[$0] } }

    static func key(_ fen: String) -> String {
        fen.split(separator: " ").prefix(4).joined(separator: " ")
    }

    static func build(_ games: [RepertoireGame], asWhite: Bool) -> Repertoire {
        var r = Repertoire(asWhite: asWhite)
        var exits: [Double] = []
        var youLeft = 0
        for game in games where game.myColorIsWhite == asWhite && !game.plies.isEmpty {
            r.gameCount += 1
            let exitPly = game.bookPlies + 1
            if exitPly <= game.plies.count {
                exits.append(Double((exitPly + 1) / 2))
                if game.plies[exitPly - 1].moverIsWhite == asWhite { youLeft += 1 }
            }
            for (i, ply) in game.plies.prefix(depth).enumerated() {
                let key = Self.key(ply.fenBefore)
                if i == 0, r.rootKey == nil { r.rootKey = key }
                let mine = ply.moverIsWhite == asWhite
                var node = r.nodes[key] ?? RepertoireNode(key: key, fen: ply.fenBefore, myTurn: mine, ply: i)
                node.games += 1
                var move = node.moves[ply.playedUCI] ?? RepertoireMove(uci: ply.playedUCI, san: ply.playedSAN, mine: mine)
                move.games += 1
                move.scoreSum += game.score
                move.gameIDs.append(game.id)
                if i + 1 < game.plies.count { move.childKey = Self.key(game.plies[i + 1].fenBefore) }
                if mine {
                    if ply.classification.isError { move.errors += 1 }
                    move.lossSum += max(0, ply.winBefore - ply.winAfter)
                    if let best = ply.bestSAN { move.engineBest[best, default: 0] += 1 }
                }
                node.moves[ply.playedUCI] = move
                r.nodes[key] = node
            }
        }
        if !exits.isEmpty {
            r.averageBookExitMove = exits.reduce(0, +) / Double(exits.count)
            r.youLeftBookFirst = Double(youLeft) / Double(exits.count)
        }
        return r
    }

    /// Your moves played 3+ times that are an error at least 40% of the time or cost 5%+ on average.
    var problems: [RepertoireProblem] {
        var result: [RepertoireProblem] = []
        var seen = Set<String>()
        func walk(_ key: String, path: [String]) {
            guard let node = nodes[key], seen.insert(key).inserted else { return }
            for move in node.sortedMoves {
                if move.mine, move.games >= 3, move.errorRate >= 0.4 || move.averageLoss >= 5 {
                    result.append(RepertoireProblem(nodeKey: key, path: path, move: move))
                }
                if let child = move.childKey, move.games >= 2 { walk(child, path: path + [move.san]) }
            }
        }
        if let rootKey { walk(rootKey, path: []) }
        return result.sorted { $0.move.lossSum > $1.move.lossSum }
    }
}
