import Foundation
import Observation
import SwiftData
import ChessKit

/// A run of puzzles (default 10): click to move, opponent replies automatically, rating updates per puzzle.
@MainActor
@Observable
final class PuzzleViewModel {

    enum Feedback: Equatable {
        case loading
        case yourMove
        case good                   // right move, more to come
        case wrong(String)
        case solved(firstTry: Bool)
        case finished
        case error(String)
    }

    let title: String
    private let theme: String?
    private let count: Int
    private let ratingOffset: Int
    private let store: PuzzleStore
    private let context: ModelContext

    private(set) var puzzles: [Puzzle] = []
    private(set) var index = 0
    private(set) var position: Position = .standard
    private(set) var lastMove: Move?
    private(set) var selected: Square?
    private(set) var targets: [Square] = []
    private(set) var feedback: Feedback = .loading
    private(set) var playerIsWhite = true
    private(set) var showHint = false
    private(set) var revealed = false
    private(set) var results: [Bool] = []
    private(set) var rating = PuzzleRating.start
    private(set) var startRating = PuzzleRating.start
    private(set) var lastChange: Double?

    private var step = 0                // index into the current solution
    private var failed = false          // wrong move, hint or reveal on this puzzle
    private var recorded = false
    private var reverting = false        // undoing a wrong move
    private var startedAt = Date()
    private var task: Task<Void, Never>?

    init(title: String, theme: String?, count: Int = 10, ratingOffset: Int = 0,
         store: PuzzleStore, context: ModelContext) {
        self.title = title
        self.ratingOffset = ratingOffset
        self.theme = theme
        self.count = count
        self.store = store
        self.context = context
    }

    var current: Puzzle? { puzzles.indices.contains(index) ? puzzles[index] : nil }
    var isPuzzleDone: Bool { if case .solved = feedback { true } else { false } }
    private var expected: String? { current.flatMap { step < $0.solution.count ? $0.solution[step] : nil } }
    private var isLocked: Bool { reverting || (feedback != .yourMove && !isWrong) }
    private var isWrong: Bool { if case .wrong = feedback { true } else { false } }

    /// Piece to move (after Hint).
    var hintSquare: Square? { showHint && !revealed ? expected.map { Square(String($0.prefix(2))) } : nil }

    /// Solution arrow (after Show Solution).
    var solutionArrow: (from: Square, to: Square)? {
        guard revealed, !isPuzzleDone, let move = expected else { return nil }
        return (Square(String(move.prefix(2))), Square(String(move.dropFirst(2).prefix(2))))
    }

    // MARK: Loading

    func load() async {
        loadRating()
        startRating = rating
        let seen = Set(((try? context.fetch(FetchDescriptor<PuzzleAttempt>())) ?? []).map(\.puzzleID))
        do {
            puzzles = try await store.puzzles(theme: theme, around: max(400, Int(rating) + ratingOffset), excluding: seen, count: count)
            guard !puzzles.isEmpty else {
                feedback = .error("No puzzles found for this theme.")
                return
            }
            show(0)
        } catch {
            feedback = .error(error.localizedDescription)
        }
    }

    // MARK: Actions

    func tap(_ square: Square) {
        guard !isLocked else { return }
        if let selected, targets.contains(square) {
            attempt(from: selected, to: square)
        } else if square == selected {
            clearSelection()
        } else {
            let moves = BoardMoves.targets(from: square, in: position)
            selected = moves.isEmpty ? nil : square
            targets = moves
        }
    }

    func hint() {
        showHint = true
        failed = true
    }

    func reveal() {
        revealed = true
        failed = true
        if isWrong { feedback = .yourMove }
    }

    /// Next puzzle. Skipping an unsolved one counts as a miss.
    func next() {
        if !recorded, current != nil { record(solved: false) }
        if index + 1 < puzzles.count {
            show(index + 1)
        } else {
            feedback = .finished
        }
    }

    func cancel() { task?.cancel() }

    // MARK: Solving

    private func attempt(from: Square, to: Square) {
        clearSelection()
        guard let expected, let tried = BoardMoves.play(from: from, to: to, in: position) else { return }
        let mates = tried.move.checkState == .checkmate
        guard PuzzleChecker.accepts(triedUCI: tried.move.lan, expected: expected, givesMate: mates) else {
            failed = true
            let before = position
            position = tried.position
            lastMove = tried.move
            feedback = .wrong("\(tried.move.san) isn't it. Try again.")
            SoundPlayer.shared.play(.error)
            reverting = true
            task = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(700))
                guard let self, !Task.isCancelled else { return }
                position = before
                lastMove = nil
                reverting = false
            }
            return
        }
        // Play the solution's own move (right promotion piece) unless a different mate was found.
        let played = mates ? tried : (BoardMoves.play(uci: expected, in: position) ?? tried)
        position = played.position
        lastMove = played.move
        step += 1
        showHint = false
        guard let length = current?.solution.count, step < length, !mates else {
            SoundPlayer.shared.play(.success)
            record(solved: !failed)
            feedback = .solved(firstTry: !failed)
            return
        }
        feedback = .good
        task = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            guard let self, !Task.isCancelled else { return }
            replyFromOpponent()
        }
    }

    private func replyFromOpponent() {
        guard let reply = expected, let played = BoardMoves.play(uci: reply, in: position) else {
            record(solved: !failed)
            feedback = .solved(firstTry: !failed)
            return
        }
        position = played.position
        lastMove = played.move
        step += 1
        feedback = .yourMove
    }

    private func show(_ newIndex: Int) {
        task?.cancel()
        reverting = false
        index = newIndex
        step = 0
        failed = false
        recorded = false
        showHint = false
        revealed = false
        lastChange = nil
        clearSelection()
        guard let setup = puzzles[newIndex].setup() else {
            feedback = .error("Couldn't load this puzzle. Press Next.")
            recorded = true
            return
        }
        position = setup.position
        lastMove = setup.lastMove
        playerIsWhite = setup.position.sideToMove == .white
        startedAt = .now
        feedback = .yourMove
    }

    // MARK: Rating

    private func record(solved: Bool) {
        guard let puzzle = current, !recorded else { return }
        recorded = true
        let attempts = (try? context.fetchCount(FetchDescriptor<PuzzleAttempt>())) ?? 0
        let newRating = PuzzleRating.update(rating, puzzle: puzzle.rating, solved: solved, attempts: attempts)
        lastChange = newRating - rating
        rating = newRating
        results.append(solved)
        context.insert(PuzzleAttempt(puzzleID: puzzle.id, themes: puzzle.themes, solved: solved,
                                     seconds: Date.now.timeIntervalSince(startedAt),
                                     puzzleRating: puzzle.rating, ratingAfter: newRating))
        try? context.save()
    }

    private func loadRating() {
        var descriptor = FetchDescriptor<PuzzleAttempt>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        descriptor.fetchLimit = 1
        rating = (try? context.fetch(descriptor))?.first?.ratingAfter ?? PuzzleRating.start
    }

    private func clearSelection() {
        selected = nil
        targets = []
    }
}
