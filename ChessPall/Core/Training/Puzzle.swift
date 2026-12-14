import ChessKit

/// A Lichess puzzle. `fen` is BEFORE the opponent's move: moves[0] is theirs,
/// then the solution moves[1...] alternate you and them.
nonisolated struct Puzzle: Sendable, Identifiable, Hashable {
    let id: String
    let fen: String
    let moves: [String]
    let rating: Int
    let themes: [String]

    var solution: [String] { Array(moves.dropFirst()) }

    /// The position you solve from, and the opponent move that led to it.
    func setup() -> (position: Position, lastMove: Move)? {
        guard let start = Position(fen: fen), let first = moves.first,
              let step = BoardMoves.play(uci: first, in: start) else { return nil }
        return (position: step.position, lastMove: step.move)
    }
}

/// Judges one move against the solution (Lichess rules).
nonisolated enum PuzzleChecker {
    /// Right if it's the solution move (promotion piece ignored if the squares match) or any move that mates.
    static func accepts(triedUCI: String, expected: String, givesMate: Bool) -> Bool {
        givesMate || triedUCI.prefix(4) == expected.prefix(4)
    }
}
