import Foundation
import SwiftData

/// Your practice on one named line from the opening library.
@Model
final class OpeningStudy {
    @Attribute(.unique) var lineID: String      // OpeningLine.id
    var name: String
    var drills: Int
    var perfect: Int                            // drills with no wrong moves
    var lastPlayed: Date

    init(lineID: String, name: String) {
        self.lineID = lineID
        self.name = name
        self.drills = 0
        self.perfect = 0
        self.lastPlayed = .now
    }

    /// Three clean runs = you know it.
    var isLearned: Bool { perfect >= 3 }
}
