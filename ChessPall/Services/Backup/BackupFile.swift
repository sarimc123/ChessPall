import Foundation

/// The JSON backup format. Plain copies of the SwiftData models; bump `version` if fields change.
nonisolated struct BackupFile: Codable, Sendable {
    static let currentVersion = 1

    var version = BackupFile.currentVersion
    var created = Date.now
    var games: [Game] = []
    var puzzleAttempts: [Attempt] = []
    var mistakeCards: [Card] = []
    var repertoire: [Choice] = []
    var sessions: [Session] = []
    var endgames: [EndgameRow] = []
    var plans: [Plan] = []
    var openingStudies: [Study]? = []      // added after format 1 shipped; optional so old files still load

    struct Game: Codable, Sendable {
        var id, source, pgn, white, black, myColor, result, timeControl, timeClass: String
        var rated: Bool
        var playedAt: Date
        var openingName: String?
        var myRating, oppRating: Int?
        var analysisStatus: String
        var analysisData: Data?
        var myAccuracy, oppAccuracy: Double?
    }

    struct Attempt: Codable, Sendable {
        var puzzleID: String
        var themes: [String]
        var solved: Bool
        var seconds: Double
        var date: Date
        var puzzleRating: Int
        var ratingAfter: Double
    }

    struct Card: Codable, Sendable {
        var key, gameID: String
        var ply: Int
        var fen, playedUCI, playedSAN, bestUCI, bestSAN: String
        var winBest: Double
        var moverIsWhite: Bool
        var label: String
        var motifs: [String]
        var created, due: Date
        var intervalDays: Int
        var ease: Double
        var reps, lapses: Int
    }

    struct Choice: Codable, Sendable {
        var asWhite: Bool
        var fen, uci, san, source: String
        var created, due: Date
        var intervalDays: Int
        var ease: Double
        var reps, lapses: Int
    }

    struct Session: Codable, Sendable {
        var date: Date
        var minutes: Int
        var stepsData: Data
        var stepIndex: Int
        var completed: Bool
        var seconds: Double
    }

    struct EndgameRow: Codable, Sendable {
        var endgameID: String
        var attempts, solved: Int
        var bestMistakes: Int?
        var lastPlayed: Date
    }

    struct Study: Codable, Sendable {
        var lineID, name: String
        var drills, perfect: Int
        var lastPlayed: Date
    }

    struct Plan: Codable, Sendable {
        var weekStart, createdAt: Date
        var analyzedAtCreation: Int
        var focusData: Data
    }
}
