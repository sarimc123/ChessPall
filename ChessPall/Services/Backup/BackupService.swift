import Foundation
import SwiftData

/// Export everything to one JSON file and merge a file back in.
/// Import never deletes or overwrites: rows already present (same key) are kept, new ones are added.
/// The one exception: a game you have without analysis takes the analysis from the backup.
@MainActor
enum BackupService {

    struct ImportReport {
        var added = 0
        var skipped = 0
        var summary: String { "Added \(added) item\(added == 1 ? "" : "s"), \(skipped) already here." }
    }

    enum BackupError: LocalizedError {
        case newerVersion(Int)
        var errorDescription: String? {
            switch self {
            case .newerVersion(let v): "This backup (format \(v)) is from a newer ChessPall. Update the app first."
            }
        }
    }

    static func export(_ context: ModelContext) throws -> Data {
        var file = BackupFile()
        file.games = try context.fetch(FetchDescriptor<GameRecord>()).map {
            .init(id: $0.id, source: $0.source, pgn: $0.pgn, white: $0.white, black: $0.black, myColor: $0.myColor,
                  result: $0.result, timeControl: $0.timeControl, timeClass: $0.timeClass, rated: $0.rated,
                  playedAt: $0.playedAt, openingName: $0.openingName, myRating: $0.myRating, oppRating: $0.oppRating,
                  analysisStatus: $0.analysisStatus, analysisData: $0.analysisData,
                  myAccuracy: $0.myAccuracy, oppAccuracy: $0.oppAccuracy)
        }
        file.puzzleAttempts = try context.fetch(FetchDescriptor<PuzzleAttempt>()).map {
            .init(puzzleID: $0.puzzleID, themes: $0.themes, solved: $0.solved, seconds: $0.seconds, date: $0.date,
                  puzzleRating: $0.puzzleRating, ratingAfter: $0.ratingAfter)
        }
        file.mistakeCards = try context.fetch(FetchDescriptor<MistakeCard>()).map {
            .init(key: $0.key, gameID: $0.gameID, ply: $0.ply, fen: $0.fen, playedUCI: $0.playedUCI,
                  playedSAN: $0.playedSAN, bestUCI: $0.bestUCI, bestSAN: $0.bestSAN, winBest: $0.winBest,
                  moverIsWhite: $0.moverIsWhite, label: $0.label, motifs: $0.motifs, created: $0.created, due: $0.due,
                  intervalDays: $0.intervalDays, ease: $0.ease, reps: $0.reps, lapses: $0.lapses)
        }
        file.repertoire = try context.fetch(FetchDescriptor<RepertoireChoice>()).map {
            .init(asWhite: $0.asWhite, fen: $0.fen, uci: $0.uci, san: $0.san, source: $0.source, created: $0.created,
                  due: $0.due, intervalDays: $0.intervalDays, ease: $0.ease, reps: $0.reps, lapses: $0.lapses)
        }
        file.sessions = try context.fetch(FetchDescriptor<SessionLog>()).map {
            .init(date: $0.date, minutes: $0.minutes, stepsData: $0.stepsData, stepIndex: $0.stepIndex,
                  completed: $0.completed, seconds: $0.seconds)
        }
        file.endgames = try context.fetch(FetchDescriptor<EndgameProgress>()).map {
            .init(endgameID: $0.endgameID, attempts: $0.attempts, solved: $0.solved,
                  bestMistakes: $0.bestMistakes, lastPlayed: $0.lastPlayed)
        }
        file.plans = try context.fetch(FetchDescriptor<TrainingPlan>()).map {
            .init(weekStart: $0.weekStart, createdAt: $0.createdAt, analyzedAtCreation: $0.analyzedAtCreation,
                  focusData: $0.focusData)
        }
        file.openingStudies = try context.fetch(FetchDescriptor<OpeningStudy>()).map {
            .init(lineID: $0.lineID, name: $0.name, drills: $0.drills, perfect: $0.perfect, lastPlayed: $0.lastPlayed)
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(file)
    }

    static func decode(_ data: Data) throws -> BackupFile {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let file = try decoder.decode(BackupFile.self, from: data)
        if file.version > BackupFile.currentVersion { throw BackupError.newerVersion(file.version) }
        return file
    }

    static func restore(_ data: Data, into context: ModelContext) throws -> ImportReport {
        let file = try decode(data)
        var report = ImportReport()
        func count(_ isNew: Bool) { if isNew { report.added += 1 } else { report.skipped += 1 } }

        let games = Dictionary(try context.fetch(FetchDescriptor<GameRecord>()).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for g in file.games {
            if let existing = games[g.id] {
                if existing.analysisData == nil, g.analysisData != nil {
                    existing.analysisData = g.analysisData
                    existing.analysisStatus = g.analysisStatus
                    existing.myAccuracy = g.myAccuracy
                    existing.oppAccuracy = g.oppAccuracy
                }
                count(false)
                continue
            }
            let record = GameRecord(id: g.id, source: g.source, pgn: g.pgn, white: g.white, black: g.black,
                                    myColor: g.myColor, result: g.result, timeControl: g.timeControl,
                                    timeClass: g.timeClass, rated: g.rated, playedAt: g.playedAt,
                                    openingName: g.openingName, myRating: g.myRating, oppRating: g.oppRating)
            record.analysisStatus = g.analysisData == nil ? "none" : g.analysisStatus
            record.analysisData = g.analysisData
            record.myAccuracy = g.myAccuracy
            record.oppAccuracy = g.oppAccuracy
            context.insert(record)
            count(true)
        }

        let attempts = Set(try context.fetch(FetchDescriptor<PuzzleAttempt>()).map { "\($0.puzzleID)@\(seconds($0.date))" })
        for a in file.puzzleAttempts {
            let isNew = !attempts.contains("\(a.puzzleID)@\(seconds(a.date))")
            if isNew {
                let row = PuzzleAttempt(puzzleID: a.puzzleID, themes: a.themes, solved: a.solved, seconds: a.seconds,
                                        puzzleRating: a.puzzleRating, ratingAfter: a.ratingAfter)
                row.date = a.date
                context.insert(row)
            }
            count(isNew)
        }

        let cards = Set(try context.fetch(FetchDescriptor<MistakeCard>()).map(\.key))
        for c in file.mistakeCards {
            let isNew = !cards.contains(c.key)
            if isNew {
                context.insert(MistakeCard(key: c.key, gameID: c.gameID, ply: c.ply, fen: c.fen, playedUCI: c.playedUCI,
                                           playedSAN: c.playedSAN, bestUCI: c.bestUCI, bestSAN: c.bestSAN,
                                           winBest: c.winBest, moverIsWhite: c.moverIsWhite, label: c.label,
                                           motifs: c.motifs, created: c.created, due: c.due,
                                           intervalDays: c.intervalDays, ease: c.ease, reps: c.reps, lapses: c.lapses))
            }
            count(isNew)
        }

        let choices = Set(try context.fetch(FetchDescriptor<RepertoireChoice>()).map(\.key))
        for r in file.repertoire {
            let row = RepertoireChoice(asWhite: r.asWhite, fen: r.fen, uci: r.uci, san: r.san, source: r.source)
            let isNew = !choices.contains(row.key)
            if isNew {
                row.created = r.created
                row.due = r.due
                row.intervalDays = r.intervalDays
                row.ease = r.ease
                row.reps = r.reps
                row.lapses = r.lapses
                context.insert(row)
            }
            count(isNew)
        }

        let sessionDates = Set(try context.fetch(FetchDescriptor<SessionLog>()).map { seconds($0.date) })
        for s in file.sessions {
            let isNew = !sessionDates.contains(seconds(s.date))
            if isNew {
                let row = SessionLog(minutes: s.minutes, steps: [])
                row.date = s.date
                row.stepsData = s.stepsData
                row.stepIndex = s.stepIndex
                row.completed = s.completed
                row.seconds = s.seconds
                context.insert(row)
            }
            count(isNew)
        }

        let endgameIDs = Set(try context.fetch(FetchDescriptor<EndgameProgress>()).map(\.endgameID))
        for e in file.endgames {
            let isNew = !endgameIDs.contains(e.endgameID)
            if isNew {
                let row = EndgameProgress(endgameID: e.endgameID)
                row.attempts = e.attempts
                row.solved = e.solved
                row.bestMistakes = e.bestMistakes
                row.lastPlayed = e.lastPlayed
                context.insert(row)
            }
            count(isNew)
        }

        let weeks = Set(try context.fetch(FetchDescriptor<TrainingPlan>()).map { seconds($0.weekStart) })
        for p in file.plans {
            let isNew = !weeks.contains(seconds(p.weekStart))
            if isNew {
                let row = TrainingPlan(weekStart: p.weekStart, analyzedAtCreation: p.analyzedAtCreation, focus: [])
                row.createdAt = p.createdAt
                row.focusData = p.focusData
                context.insert(row)
            }
            count(isNew)
        }

        let studied = Set(try context.fetch(FetchDescriptor<OpeningStudy>()).map(\.lineID))
        for o in file.openingStudies ?? [] {
            let isNew = !studied.contains(o.lineID)
            if isNew {
                let row = OpeningStudy(lineID: o.lineID, name: o.name)
                row.drills = o.drills
                row.perfect = o.perfect
                row.lastPlayed = o.lastPlayed
                context.insert(row)
            }
            count(isNew)
        }

        try context.save()
        return report
    }

    /// Whole seconds: the JSON dates drop fractions, so keys compare at that precision.
    private static func seconds(_ date: Date) -> Int { Int(date.timeIntervalSince1970.rounded()) }
}
