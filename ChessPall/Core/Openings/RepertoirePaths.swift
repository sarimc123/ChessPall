import ChessKit

/// How to reach each position of your repertoire from the start:
/// your chosen moves on your turns, any opponent reply that leads to another chosen position on theirs.
nonisolated enum RepertoirePaths {
    static let maxPlies = 30

    /// Position key → shortest UCI path from the start position. `choices`: position key → your UCI move.
    static func paths(choices: [String: String], asWhite: Bool) -> [String: [String]] {
        var result: [String: [String]] = [:]
        var seen: Set<String> = []
        var queue: [(position: Position, path: [String])] = [(.standard, [])]
        while !queue.isEmpty {
            let (position, path) = queue.removeFirst()
            let key = Repertoire.key(position.fen)
            guard path.count <= maxPlies, seen.insert(key).inserted else { continue }
            let myTurn = (position.sideToMove == .white) == asWhite
            if myTurn {
                guard let uci = choices[key], let step = BoardMoves.play(uci: uci, in: position) else { continue }
                result[key] = path
                queue.append((step.position, path + [uci]))
            } else {
                for reply in replies(in: position, choices: choices) {
                    queue.append((reply.position, path + [reply.uci]))
                }
            }
        }
        return result
    }

    /// Opponent moves that lead to a position where you have a chosen move.
    static func replies(in position: Position, choices: [String: String]) -> [(uci: String, position: Position, key: String)] {
        BoardMoves.allMoves(in: position).compactMap { uci in
            guard let step = BoardMoves.play(uci: uci, in: position) else { return nil }
            let key = Repertoire.key(step.position.fen)
            return choices[key] == nil ? nil : (uci: uci, position: step.position, key: key)
        }
    }
}
