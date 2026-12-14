import Foundation

/// Per-game analysis, stored as JSON in GameRecord.analysisData.
nonisolated struct GameAnalysis: Codable, Sendable {
    /// Bump when the analysis logic changes so old results get redone.
    static let currentVersion = 1

    var version = GameAnalysis.currentVersion
    var depth: Int
    var plies: [PlyAnalysis]
    var phaseStartPlies: [Int] = []     // [middlegameStart, endgameStart], filled in M4

    var whiteAccuracy: Double? { Accuracy.game(plies.filter { $0.moverIsWhite }.map(\.accuracy)) }
    var blackAccuracy: Double? { Accuracy.game(plies.filter { !$0.moverIsWhite }.map(\.accuracy)) }
}

/// One move's results.
nonisolated struct PlyAnalysis: Codable, Sendable {
    var fenBefore: String
    var moverIsWhite: Bool
    var playedUCI: String
    var playedSAN: String
    var bestUCI: String?
    var bestSAN: String?
    var bestLineUCI: [String]           // converted to SAN for display in M3c
    var evalBefore: EngineScore         // White POV
    var evalAfter: EngineScore          // White POV
    var secondBestEval: EngineScore?    // MultiPV 2, for Great/only-move in M4
    var winBefore: Double               // mover POV, 0–100
    var winAfter: Double                // mover POV, 0–100
    var accuracy: Double
    var classification: MoveClass
}
