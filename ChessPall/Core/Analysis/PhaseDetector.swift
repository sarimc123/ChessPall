import Foundation
import ChessKit

nonisolated enum GamePhase: String, Codable, Sendable, CaseIterable {
    case opening, middlegame, endgame
    var title: String { rawValue.capitalized }
}

/// Approximates Lichess's phase split.
nonisolated enum PhaseDetector {

    /// [middlegameStart, endgameStart] in plies. plyCount + 1 means "never reached".
    /// Middlegame: ≤ 10 minor+major pieces, or a sparse back rank. Endgame: ≤ 6.
    static func starts(in game: LoadedGame) -> [Int] {
        let never = game.plyCount + 1
        var middle = never
        var end = never
        for ply in 1...game.plyCount {
            let position = game.positions[ply]
            let count = position.pieces.filter { $0.kind != .pawn && $0.kind != .king }.count
            if end == never, count <= 6 { end = ply }
            if middle == never, count <= 10 || backRankSparse(position) { middle = ply }
        }
        return [min(middle, end), end]
    }

    static func phase(ofPly ply: Int, starts: [Int]) -> GamePhase {
        guard starts.count == 2 else { return .middlegame }
        if ply >= starts[1] { return .endgame }
        if ply >= starts[0] { return .middlegame }
        return .opening
    }

    private static func backRankSparse(_ position: Position) -> Bool {
        let white = position.pieces.filter { $0.color == .white && $0.square.rank.value == 1 }.count
        let black = position.pieces.filter { $0.color == .black && $0.square.rank.value == 8 }.count
        return white < 4 || black < 4
    }
}
