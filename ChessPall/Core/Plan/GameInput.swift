import Foundation

/// What insights need from a GameRecord, copied out so it can be processed off the main thread.
nonisolated struct GameInput: Sendable {
    let id: String
    let pgn: String
    let analysisData: Data
    let myColorIsWhite: Bool
    let score: Double            // 1 win, 0.5 draw, 0 loss
    let opponent: String
    let timeControl: String
    let playedAt: Date
    let openingName: String?
}

/// "Open this game at this ply."
nonisolated struct GameJump: Codable, Sendable, Hashable {
    let gameID: String
    let ply: Int
}
