import Foundation
import Observation
import SwiftData
import ChessKit

/// Reviews due MistakeCards one by one. Each card is a Retry (Stockfish judges other moves),
/// then gets scheduled with spaced repetition.
@MainActor
@Observable
final class MistakeDeckViewModel {
    let title: String
    private(set) var cards: [MistakeCard]
    private(set) var index = 0
    private(set) var retry: RetryViewModel?
    private(set) var explanation: MistakeExplainer.Explanation?
    private(set) var grades: [SpacedRepetition.Grade] = []

    private let engine: UCIEngine
    private let context: ModelContext
    private var startedAt = Date()

    init(title: String = "My mistakes", cards: [MistakeCard], engine: UCIEngine, context: ModelContext) {
        self.title = title
        self.cards = cards
        self.engine = engine
        self.context = context
        show(0)
    }

    var current: MistakeCard? { cards.indices.contains(index) ? cards[index] : nil }
    var isFinished: Bool { index >= cards.count }

    /// Grades the current card from how the retry went, schedules it, moves on.
    func next() {
        guard let card = current, let retry else { return }
        retry.cancel()
        let solved = if case .correct = retry.feedback { true } else { false }
        let grade = SpacedRepetition.grade(solved: solved, attempts: retry.attempts, usedHint: retry.showHint,
                                           seconds: Date.now.timeIntervalSince(startedAt))
        card.schedule(grade)
        try? context.save()
        grades.append(grade)
        show(index + 1)
    }

    func cancel() { retry?.cancel() }

    private func show(_ newIndex: Int) {
        index = newIndex
        explanation = current.flatMap { MistakeExplainer.explain($0, context: context) }
        guard let card = current, let start = Position(fen: card.fen) else {
            retry = nil
            return
        }
        retry = RetryViewModel(plyNumber: card.ply, gameSAN: card.playedSAN, gameUCI: card.playedUCI,
                               bestSAN: card.bestSAN, bestUCI: card.bestUCI, moverIsWhite: card.moverIsWhite,
                               winBest: card.winBest, start: start, engine: engine)
        startedAt = .now
    }
}
