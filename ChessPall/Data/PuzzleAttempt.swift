import Foundation
import SwiftData

/// One puzzle tried. Also holds the puzzle rating after it (the newest row = current rating).
@Model
final class PuzzleAttempt {
    var puzzleID: String
    var themes: [String]
    var solved: Bool            // right first time, no hint
    var seconds: Double
    var date: Date
    var puzzleRating: Int
    var ratingAfter: Double

    init(puzzleID: String, themes: [String], solved: Bool, seconds: Double, puzzleRating: Int, ratingAfter: Double) {
        self.puzzleID = puzzleID
        self.themes = themes
        self.solved = solved
        self.seconds = seconds
        self.date = .now
        self.puzzleRating = puzzleRating
        self.ratingAfter = ratingAfter
    }
}
