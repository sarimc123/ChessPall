import Foundation
import SwiftData

/// The Review screen's coach text for a mistake card, rebuilt from the game's saved analysis.
@MainActor
enum MistakeExplainer {

    struct Explanation {
        let source: String          // "vs mike63678 · Dec 16"
        let text: String            // coach text (why it was bad + what was better)
        let bestLine: [String]      // best line in SAN, up to 4 moves
    }

    static func explain(_ card: MistakeCard, context: ModelContext) -> Explanation? {
        let id = card.gameID
        var descriptor = FetchDescriptor<GameRecord>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        guard let record = try? context.fetch(descriptor).first,
              let game = try? PGNLoader.load(record.pgn),
              var analysis = record.savedAnalysis,
              analysis.plies.count == game.plyCount,
              card.ply >= 1, card.ply <= analysis.plies.count else { return nil }
        if analysis.version < GameAnalysis.currentVersion {
            analysis = MoveLabeler.relabel(analysis, game: game)
        }
        let facts = MoveFacts.make(plyIndex: card.ply - 1, analysis: analysis, game: game,
                                   myColorIsWhite: record.myColor == "white", clock: nil)
        let source = "vs \(record.opponent) · \(record.playedAt.formatted(.dateTime.month(.abbreviated).day()))"
        return Explanation(source: source, text: TemplateExplainer.text(for: facts), bestLine: facts.bestLineSAN)
    }
}
