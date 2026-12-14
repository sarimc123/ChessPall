import Foundation

/// One part of a training session.
nonisolated enum SessionStep: Codable, Sendable, Hashable {
    case mistakes(count: Int)
    case openings(count: Int)
    case puzzles(theme: String?, title: String, count: Int)
    case review(jump: GameJump, title: String)

    var title: String {
        switch self {
        case .mistakes(let count): "\(count) of your mistakes"
        case .openings(let count): "Openings · \(count) lines"
        case .puzzles(_, let title, let count): "\(count) puzzles · \(title)"
        case .review(_, let title): title
        }
    }
}

/// Builds a session (§8.3): warm-up due mistakes, due opening lines, focus puzzles, then one review from a recent loss.
nonisolated enum SessionBuilder {

    static let minuteOptions = [15, 20, 30, 45]

    /// About 1.5 min per mistake card, 1 min per opening line, 1 min per puzzle, 3 min for the review.
    static func build(minutes: Int, dueCards: Int, focus: [(title: String, theme: String)],
                      review: (jump: GameJump, opponent: String)?, puzzlesAvailable: Bool,
                      dueOpenings: Int = 0) -> [SessionStep] {
        var steps: [SessionStep] = []
        var budget = Double(minutes)

        let reviewMinutes = review == nil ? 0.0 : 3.0
        let maxCards = puzzlesAvailable ? 5 : Int(budget / 1.5)
        let cards = min(dueCards, maxCards)
        if cards > 0 {
            steps.append(.mistakes(count: cards))
            budget -= Double(cards) * 1.5
        }

        if dueOpenings > 0 {
            let lines = min(dueOpenings, 4)
            steps.append(.openings(count: lines))
            budget -= Double(lines)
        }

        let puzzles = puzzlesAvailable ? max(0, Int(budget - reviewMinutes)) : 0
        if puzzles > 0 {
            switch focus.count {
            case 0:
                steps.append(.puzzles(theme: nil, title: "Mixed", count: puzzles))
            case 1:
                steps.append(.puzzles(theme: focus[0].theme, title: focus[0].title, count: puzzles))
            default:
                let first = Int((Double(puzzles) * 0.6).rounded())
                steps.append(.puzzles(theme: focus[0].theme, title: focus[0].title, count: first))
                if puzzles - first > 0 {
                    steps.append(.puzzles(theme: focus[1].theme, title: focus[1].title, count: puzzles - first))
                }
            }
        }

        if let review {
            steps.append(.review(jump: review.jump, title: "Review your loss vs \(review.opponent)"))
        }
        return steps
    }
}
