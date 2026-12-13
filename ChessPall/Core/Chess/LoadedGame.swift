import ChessKit

/// A parsed game's main line, ready to step through.
nonisolated struct LoadedGame {
    let white: String
    let black: String
    let result: String
    /// positions[0] is the start; positions[i] is the position after ply i.
    let positions: [Position]
    /// moves[i - 1] is ply i.
    let moves: [Move]
    /// Move number + color for each ply (same order as `moves`).
    let indices: [MoveTree.Index]

    var plyCount: Int { moves.count }
    var sanMoves: [String] { moves.map(\.san) }
}
