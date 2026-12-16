import Foundation
import SwiftData

/// One of your own Mistakes / Blunders / Misses, reviewed with spaced repetition.
@Model
final class MistakeCard {
    @Attribute(.unique) var key: String     // "gameID#ply"
    var gameID: String
    var ply: Int
    var fen: String                         // position before your move
    var playedUCI: String
    var playedSAN: String
    var bestUCI: String
    var bestSAN: String
    var winBest: Double                     // your Win% with the best move
    var moverIsWhite: Bool
    var label: String                       // MoveClass raw value
    var motifs: [String]                    // tag keys like "allowed.fork"
    var created: Date
    var due: Date
    var intervalDays: Int
    var ease: Double
    var reps: Int
    var lapses: Int

    init(gameID: String, ply: Int, analysis p: PlyAnalysis, bestUCI: String) {
        self.key = "\(gameID)#\(ply)"
        self.gameID = gameID
        self.ply = ply
        self.fen = p.fenBefore
        self.playedUCI = p.playedUCI
        self.playedSAN = p.playedSAN
        self.bestUCI = bestUCI
        self.bestSAN = p.bestSAN ?? bestUCI
        self.winBest = p.winBefore
        self.moverIsWhite = p.moverIsWhite
        self.label = p.classification.rawValue
        self.motifs = (p.motifs ?? []).map { "\($0.kind.rawValue).\($0.motif.rawValue)" }
        self.created = .now
        self.due = .now
        let start = SRSState()
        self.intervalDays = start.intervalDays
        self.ease = start.ease
        self.reps = start.reps
        self.lapses = start.lapses
    }

    /// Restore from a backup (BackupService).
    init(key: String, gameID: String, ply: Int, fen: String, playedUCI: String, playedSAN: String,
         bestUCI: String, bestSAN: String, winBest: Double, moverIsWhite: Bool, label: String,
         motifs: [String], created: Date, due: Date, intervalDays: Int, ease: Double, reps: Int, lapses: Int) {
        self.key = key
        self.gameID = gameID
        self.ply = ply
        self.fen = fen
        self.playedUCI = playedUCI
        self.playedSAN = playedSAN
        self.bestUCI = bestUCI
        self.bestSAN = bestSAN
        self.winBest = winBest
        self.moverIsWhite = moverIsWhite
        self.label = label
        self.motifs = motifs
        self.created = created
        self.due = due
        self.intervalDays = intervalDays
        self.ease = ease
        self.reps = reps
        self.lapses = lapses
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

    var moveClass: MoveClass { MoveClass(rawValue: label) ?? .mistake }

    /// Grades a review and sets the next due date.
    func schedule(_ grade: SpacedRepetition.Grade, now: Date = .now) {
        srs = SpacedRepetition.next(srs, grade: grade)
        due = SpacedRepetition.dueDate(after: intervalDays, from: now)
    }
}
