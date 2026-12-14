import Foundation

/// Per-game analysis, stored as JSON in GameRecord.analysisData.
nonisolated struct GameAnalysis: Codable, Sendable {
    /// Bump when labeling logic changes. Older versions are relabeled from stored evals (no engine).
    static let currentVersion = 5

    var version = GameAnalysis.currentVersion
    var depth: Int
    var plies: [PlyAnalysis]
    var phaseStartPlies: [Int] = []     // [middlegameStart, endgameStart]; plyCount + 1 = never
    var openingName: String? = nil
    var bookPlies: Int? = nil           // last ply still in the opening book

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
    var bestLineUCI: [String]
    var evalBefore: EngineScore         // White POV
    var evalAfter: EngineScore          // White POV
    var secondBestEval: EngineScore?    // MultiPV 2, for Great
    var winBefore: Double               // mover POV, 0–100
    var winAfter: Double                // mover POV, 0–100
    var accuracy: Double
    var classification: MoveClass
    var motifs: [MotifTag]? = nil      // errors only: tactics missed / allowed (v4; mates v5)
}
