import Foundation
import Observation
import SwiftData

/// Runs a SessionLog step by step: mistake deck → puzzle runs → one review. Saves progress after each step.
@MainActor
@Observable
final class SessionViewModel {
    enum Current {
        case mistakes(MistakeDeckViewModel)
        case puzzles(PuzzleViewModel)
        case openings(OpeningDrillViewModel)
        case review(GameJump, String)
        case done
    }

    let log: SessionLog
    let steps: [SessionStep]
    private(set) var current: Current = .done

    private let store: PuzzleStore
    private let engine: UCIEngine
    private let context: ModelContext
    private var stepStarted = Date()

    init(log: SessionLog, store: PuzzleStore, engine: UCIEngine, context: ModelContext) {
        self.log = log
        self.steps = log.steps
        self.store = store
        self.engine = engine
        self.context = context
        startStep()
    }

    var stepIndex: Int { log.stepIndex }

    /// Called when the current step's screen says it's done.
    func finishStep() {
        log.seconds += Date.now.timeIntervalSince(stepStarted)
        log.stepIndex += 1
        if log.stepIndex >= steps.count { log.completed = true }
        try? context.save()
        startStep()
    }

    /// Leaving mid-session: keep the time, keep the step (Continue picks up here).
    func pause() {
        log.seconds += Date.now.timeIntervalSince(stepStarted)
        stepStarted = .now          // safe to call twice
        try? context.save()
        if case .mistakes(let deck) = current { deck.cancel() }
        if case .puzzles(let run) = current { run.cancel() }
        if case .openings(let drill) = current { drill.cancel() }
    }

    private func startStep() {
        stepStarted = .now
        guard log.stepIndex < steps.count else {
            if !log.completed {
                log.completed = true
                try? context.save()
            }
            current = .done
            return
        }
        switch steps[log.stepIndex] {
        case .mistakes(let count):
            let cards = MistakeDeck.due(context, limit: count)
            if cards.isEmpty {
                finishStep()          // nothing due any more (done elsewhere today)
            } else {
                current = .mistakes(MistakeDeckViewModel(title: "Warm-up: your mistakes", cards: cards,
                                                         engine: engine, context: context))
            }
        case .openings(let count):
            current = .openings(OpeningDrillViewModel(title: "Openings", context: context, limit: count))
        case .puzzles(let theme, let title, let count):
            current = .puzzles(PuzzleViewModel(title: title, theme: theme, count: count, store: store, context: context))
        case .review(let jump, let title):
            current = .review(jump, title)
        }
    }
}
