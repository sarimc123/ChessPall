import Foundation
import SwiftData

/// Turns your analyzed games into MistakeCards and answers "what's due?".
@MainActor
enum MistakeDeck {
    static let gameWindow = 100

    /// Adds cards for new Mistakes / Blunders / Misses you made. Returns how many were added.
    @discardableResult
    static func sync(_ context: ModelContext) -> Int {
        var games = FetchDescriptor<GameRecord>(predicate: #Predicate { $0.analysisStatus == "done" },
                                                sortBy: [SortDescriptor(\.playedAt, order: .reverse)])
        games.fetchLimit = gameWindow
        let existing = Set(((try? context.fetch(FetchDescriptor<MistakeCard>())) ?? []).map(\.key))
        var added = 0
        for record in (try? context.fetch(games)) ?? [] {
            guard let analysis = record.savedAnalysis else { continue }
            let mine = record.myColor == "white"
            for (i, ply) in analysis.plies.enumerated()
            where ply.moverIsWhite == mine && [.mistake, .blunder, .miss].contains(ply.classification) {
                guard let best = ply.bestUCI, !ply.fenBefore.isEmpty,
                      !existing.contains("\(record.id)#\(i + 1)") else { continue }
                context.insert(MistakeCard(gameID: record.id, ply: i + 1, analysis: ply, bestUCI: best))
                added += 1
            }
        }
        if added > 0 { try? context.save() }
        return added
    }

    /// Due cards, oldest due first. `tag` filters by motif key ("allowed.fork").
    static func due(_ context: ModelContext, tag: String? = nil, limit: Int = 50, now: Date = .now) -> [MistakeCard] {
        let descriptor = FetchDescriptor<MistakeCard>(predicate: #Predicate { $0.due <= now },
                                                      sortBy: [SortDescriptor(\.due)])
        let cards = (try? context.fetch(descriptor)) ?? []
        return Array(cards.filter { tag == nil || $0.motifs.contains(tag!) }.prefix(limit))
    }

    static func counts(_ context: ModelContext, now: Date = .now) -> (total: Int, due: Int) {
        let total = (try? context.fetchCount(FetchDescriptor<MistakeCard>())) ?? 0
        let due = (try? context.fetchCount(FetchDescriptor<MistakeCard>(predicate: #Predicate { $0.due <= now }))) ?? 0
        return (total, due)
    }
}
