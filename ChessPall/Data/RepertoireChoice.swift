import Foundation
import SwiftData

/// The move you've chosen to play in one position of your repertoire.
@Model
final class RepertoireChoice {
    @Attribute(.unique) var key: String     // "w|<position key>" / "b|…"
    var asWhite: Bool
    var positionKey: String                 // FEN without move counters
    var fen: String
    var uci: String
    var san: String
    var source: String                      // habit | book | engine | manual
    var created: Date
    // Drill scheduling (M9b). Defaults keep older rows valid.
    var due: Date = Date(timeIntervalSince1970: 0)
    var intervalDays: Int = 0
    var ease: Double = 2.5
    var reps: Int = 0
    var lapses: Int = 0

    init(asWhite: Bool, fen: String, uci: String, san: String, source: String) {
        let positionKey = Repertoire.key(fen)
        self.key = "\(asWhite ? "w" : "b")|\(positionKey)"
        self.asWhite = asWhite
        self.positionKey = positionKey
        self.fen = fen
        self.uci = uci
        self.san = san
        self.source = source
        self.created = .now
    }

    var srs: SRSState {
        get { SRSState(intervalDays: intervalDays, ease: ease, reps: reps, lapses: lapses) }
        set {
            intervalDays = newValue.intervalDays
            ease = newValue.ease
            reps = newValue.reps
            lapses = newValue.lapses
        }
    }

    var isDue: Bool { due <= .now }

    func schedule(_ grade: SpacedRepetition.Grade, now: Date = .now) {
        srs = SpacedRepetition.next(srs, grade: grade)
        due = SpacedRepetition.dueDate(after: intervalDays, from: now)
    }
}
