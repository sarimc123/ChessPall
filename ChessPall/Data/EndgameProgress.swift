import Foundation
import SwiftData

/// Your record on one curated endgame.
@Model
final class EndgameProgress {
    @Attribute(.unique) var endgameID: String
    var attempts: Int
    var solved: Int
    var bestMistakes: Int?          // fewest mistakes in a solved attempt
    var lastPlayed: Date

    init(endgameID: String) {
        self.endgameID = endgameID
        self.attempts = 0
        self.solved = 0
        self.lastPlayed = .now
    }

    /// Solved at least once without a single mistake.
    var isMastered: Bool { bestMistakes == 0 }
}
