import Foundation
import SwiftData

/// One imported game. Analysis fields are filled in from M3 on.
@Model
final class GameRecord {
    @Attribute(.unique) var id: String      // "chesscom:123456" / "lichess:abcd1234" / "pgn:<hash>"
    var source: String                      // chesscom | lichess | pgn
    var pgn: String
    var white: String
    var black: String
    var myColor: String                     // white | black
    var result: String                      // 1-0, 0-1, 1/2-1/2
    var timeControl: String                 // "300+2"
    var timeClass: String                   // bullet/blitz/rapid/daily/classical
    var rated: Bool
    var playedAt: Date
    var openingName: String?
    var myRating: Int?
    var oppRating: Int?
    var analysisStatus: String              // none | queued | done | failed
    var analysisData: Data?                 // encoded GameAnalysis (M3)
    var myAccuracy: Double?
    var oppAccuracy: Double?

    init(id: String, source: String, pgn: String, white: String, black: String,
         myColor: String, result: String, timeControl: String, timeClass: String,
         rated: Bool, playedAt: Date, openingName: String?, myRating: Int?, oppRating: Int?) {
        self.id = id
        self.source = source
        self.pgn = pgn
        self.white = white
        self.black = black
        self.myColor = myColor
        self.result = result
        self.timeControl = timeControl
        self.timeClass = timeClass
        self.rated = rated
        self.playedAt = playedAt
        self.openingName = openingName
        self.myRating = myRating
        self.oppRating = oppRating
        self.analysisStatus = "none"
    }

    enum Outcome { case win, loss, draw }

    var opponent: String { myColor == "white" ? black : white }

    var outcome: Outcome {
        switch (result, myColor) {
        case ("1-0", "white"), ("0-1", "black"): .win
        case ("1-0", _), ("0-1", _): .loss
        default: .draw
        }
    }
}
