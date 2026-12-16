import Foundation
import ChessKit

/// A curated endgame position from Resources/endgames.json. You play the side to move.
nonisolated struct Endgame: Codable, Sendable, Identifiable, Hashable {
    enum Goal: String, Codable, Sendable { case win, draw }

    let id: String
    let category: String
    let title: String
    let fen: String
    let goal: Goal
    let level: Int           // 1 easy … 3 hard
    let idea: String         // the technique, in plain words
    let hint: String

    var position: Position? { Position(fen: fen) }
    var playerIsWhite: Bool { fen.split(separator: " ").dropFirst().first == "w" }

    /// All bundled positions, in file order.
    static func loadAll(bundle: Bundle = .main) -> [Endgame] {
        guard let url = bundle.url(forResource: "endgames", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Endgame].self, from: data)) ?? []
    }
}

/// Win / draw / loss for one side, from the tablebase (or Stockfish as a fallback).
nonisolated enum EndgameOutcome: Sendable, Equatable {
    case win, draw, loss, unknown

    /// Lichess tablebase category for the side to move.
    init(category: String) {
        switch category {
        case "win": self = .win
        case "loss": self = .loss
        case "draw", "cursed-win", "blessed-loss": self = .draw   // 50-move rule makes these draws
        default: self = .unknown
        }
    }

    /// Stockfish fallback, score from this side's point of view.
    init(score: EngineScore) {
        switch score {
        case .mate(let n): self = n > 0 ? .win : .loss
        case .cp(let cp): self = cp > 250 ? .win : cp < -250 ? .loss : .draw
        }
    }

    var flipped: EndgameOutcome {
        switch self {
        case .win: .loss
        case .loss: .win
        default: self
        }
    }

    /// Does this result still meet the goal?
    func keeps(_ goal: Endgame.Goal) -> Bool {
        switch goal {
        case .win: self == .win || self == .unknown
        case .draw: self != .loss
        }
    }
}
