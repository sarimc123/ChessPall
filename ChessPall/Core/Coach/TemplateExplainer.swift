import Foundation

/// Coach text from fixed templates. Only uses the facts it's given (hard rule 1).
nonisolated enum TemplateExplainer {

    static func text(for f: MoveFacts) -> String {
        let move = f.moveSAN
        let best = f.bestSAN ?? "the engine move"
        var sentences: [String]

        switch f.label {
        case .book:
            sentences = ["\(move) is a book move." + (f.openingName.map { " \($0)." } ?? "")]
        case .forced:
            sentences = ["\(move) was the only legal move."]
        case .best:
            sentences = [f.mateFor.map { "\(move) is best. Mate in \($0) is on the board." } ?? "\(move) is the best move."]
        case .brilliant:
            sentences = ["\(move) is brilliant: it gives up material, and Stockfish says it works."]
        case .great:
            sentences = ["\(move) is the only good move here."]
            if let gap = f.onlyMoveGap, gap >= 1 {
                sentences.append("Anything else gives up about \(Int(gap.rounded()))% winning chances.")
            }
        case .excellent:
            sentences = ["\(move) is excellent, almost as good as \(best)."]
        case .good:
            sentences = ["\(move) is fine. \(best) was a little more precise."]
        case .inaccuracy:
            sentences = ["\(move) is a bit loose.", f.motifs.first?.sentence(actor: f.actor) ?? "\(best) was better."]
        case .mistake, .miss, .blunder:
            sentences = [lead(f), reason(f, best: best)]
        }

        if let note = timeNote(f) { sentences.append(note) }
        return sentences.joined(separator: " ")
    }

    private static func lead(_ f: MoveFacts) -> String {
        switch f.label {
        case .blunder: "\(f.moveSAN) is a blunder."
        case .miss: f.actor == "You" ? "\(f.moveSAN) misses their mistake." : "\(f.moveSAN) lets your mistake slide."
        default: "\(f.moveSAN) is a mistake."
        }
    }

    private static func reason(_ f: MoveFacts, best: String) -> String {
        if let tag = f.motifs.first { return tag.sentence(actor: f.actor) }
        if let n = f.mateAgainst { return "It allows mate in \(n)." }
        if let n = f.mateFor { return "\(best) was mate in \(n)." }
        if let swing = f.materialSwing, swing >= 2 {
            return "\(best) was better: it ends up about \(materialPhrase(swing)) better off."
        }
        let whose = f.actor == "You" ? "Your" : "Their"
        return "\(best) was better. \(whose) winning chances dropped from \(Int(f.winBefore.rounded()))% to \(Int(f.winAfter.rounded()))%."
    }

    private static func materialPhrase(_ points: Int) -> String {
        switch points {
        case 1: "a pawn"
        case 2: "two pawns"
        case 3...4: "a piece"
        case 5...6: "a rook"
        default: "a queen"
        }
    }

    private static func timeNote(_ f: MoveFacts) -> String? {
        guard f.label.isError else { return nil }
        if let spent = f.secondsSpent, spent < 2 { return "Played in under 2 seconds." }
        if let left = f.secondsLeft, left < 30 { return "Played with \(Int(left))s on the clock." }
        return nil
    }
}
