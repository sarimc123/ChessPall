import Foundation
import Observation
import SwiftData
import ChessKit

/// Drills your chosen repertoire: plays a line from the start, you play your moves, it keeps going
/// while you have moves saved. Every move you play is graded with spaced repetition.
@MainActor
@Observable
final class OpeningDrillViewModel {

    enum Feedback: Equatable {
        case loading, watching, yourMove, wrong(String), lineDone, finished, empty
    }

    let title: String
    private(set) var position: Position = .standard
    private(set) var lastMove: Move?
    private(set) var selected: Square?
    private(set) var targets: [Square] = []
    private(set) var feedback: Feedback = .loading
    private(set) var asWhite = true
    private(set) var showAnswer = false
    private(set) var lineIndex = 0
    private(set) var lineCount = 0
    private(set) var isPractice = false           // nothing was due: random lines
    private(set) var grades: [SpacedRepetition.Grade] = []
    private(set) var sanLine: [String] = []

    static let maxMovesPerLine = 8

    private let context: ModelContext
    private let limit: Int
    private let onlyColor: Bool?
    private var choices: [Bool: [String: RepertoireChoice]] = [:]
    private var lines: [(asWhite: Bool, path: [String])] = []
    private var expected: RepertoireChoice?
    private var failedHere = false
    private var startedAt = Date()
    private var myMovesThisLine = 0
    private var reverting = false
    private var task: Task<Void, Never>?

    init(title: String = "Opening drill", context: ModelContext, limit: Int = 10, color: Bool? = nil) {
        self.title = title
        self.context = context
        self.limit = limit
        self.onlyColor = color
    }

    var expectedSAN: String? { showAnswer ? expected?.san : nil }

    var answerArrow: (from: Square, to: Square)? {
        guard showAnswer, let uci = expected?.uci, uci.count >= 4 else { return nil }
        return (Square(String(uci.prefix(2))), Square(String(uci.dropFirst(2).prefix(2))))
    }

    private var isLocked: Bool { reverting || !(feedback == .yourMove || isWrong) }
    private var isWrong: Bool { if case .wrong = feedback { true } else { false } }

    // MARK: Loading

    func load() async {
        let all = ((try? context.fetch(FetchDescriptor<RepertoireChoice>())) ?? [])
            .filter { onlyColor == nil || $0.asWhite == onlyColor }
        for color in [true, false] {
            choices[color] = Dictionary(all.filter { $0.asWhite == color }.map { ($0.positionKey, $0) },
                                        uniquingKeysWith: { first, _ in first })
        }
        let inputs = choices.mapValues { $0.mapValues(\.uci) }
        let paths = await Task.detached(priority: .userInitiated) {
            var result: [Bool: [String: [String]]] = [:]
            for (color, map) in inputs { result[color] = RepertoirePaths.paths(choices: map, asWhite: color) }
            return result
        }.value

        let reachable = all.filter { paths[$0.asWhite]?[$0.positionKey] != nil }
        var picked = reachable.filter(\.isDue).sorted { $0.due < $1.due }
        if picked.isEmpty {
            isPractice = true
            picked = reachable.shuffled()
        }
        lines = picked.prefix(limit).compactMap { c in paths[c.asWhite]?[c.positionKey].map { (asWhite: c.asWhite, path: $0) } }
        lineCount = lines.count
        if lines.isEmpty {
            feedback = .empty
        } else {
            startLine(0)
        }
    }

    // MARK: Lines

    func nextLine() {
        if lineIndex + 1 < lines.count {
            startLine(lineIndex + 1)
        } else {
            feedback = .finished
        }
    }

    private func startLine(_ index: Int) {
        task?.cancel()
        lineIndex = index
        let line = lines[index]
        asWhite = line.asWhite
        position = .standard
        lastMove = nil
        sanLine = []
        myMovesThisLine = 0
        feedback = .watching
        task = Task { [weak self] in
            for uci in line.path {
                try? await Task.sleep(for: .milliseconds(380))
                guard let self, !Task.isCancelled else { return }
                apply(uci)
            }
            self?.awaitMyMove()
        }
    }

    private func apply(_ uci: String) {
        guard let step = BoardMoves.play(uci: uci, in: position) else { return }
        position = step.position
        lastMove = step.move
        sanLine.append(step.move.san)
    }

    private func awaitMyMove() {
        expected = choices[asWhite]?[Repertoire.key(position.fen)]
        guard expected != nil, myMovesThisLine < Self.maxMovesPerLine else {
            endLine()
            return
        }
        failedHere = false
        showAnswer = false
        startedAt = .now
        feedback = .yourMove
    }

    private func endLine() {
        expected = nil
        feedback = .lineDone
        SoundPlayer.shared.play(.success)
    }

    // MARK: Input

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

    func reveal() {
        showAnswer = true
        failedHere = true
    }

    func cancel() { task?.cancel() }

    private func attempt(from: Square, to: Square) {
        clearSelection()
        guard let card = expected, let tried = BoardMoves.play(from: from, to: to, in: position) else { return }
        guard tried.move.lan.prefix(4) == card.uci.prefix(4) else {
            failedHere = true
            showAnswer = true
            SoundPlayer.shared.play(.error)
            let before = position
            position = tried.position
            lastMove = tried.move
            reverting = true
            feedback = .wrong("\(tried.move.san) isn't your move here. You play \(card.san).")
            task = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(700))
                guard let self, !Task.isCancelled else { return }
                position = before
                lastMove = nil
                reverting = false
            }
            return
        }
        grade(card)
        apply(card.uci)
        myMovesThisLine += 1
        feedback = .watching
        task = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            guard let self, !Task.isCancelled else { return }
            if let reply = pickReply() {
                apply(reply)
                awaitMyMove()
            } else {
                endLine()
            }
        }
    }

    /// Due cards and lapses are rescheduled; a correct answer on a card that isn't due changes nothing.
    private func grade(_ card: RepertoireChoice) {
        let grade: SpacedRepetition.Grade = failedHere ? .failed
            : Date.now.timeIntervalSince(startedAt) < 15 ? .fast : .slow
        if card.isDue || grade == .failed {
            card.schedule(grade)
            try? context.save()
        }
        grades.append(grade)
    }

    /// Opponent reply that stays in your repertoire: toward a due position first, then theory, then anything.
    private func pickReply() -> String? {
        let map = (choices[asWhite] ?? [:]).mapValues(\.uci)
        let replies = RepertoirePaths.replies(in: position, choices: map)
        guard !replies.isEmpty else { return nil }
        let due = replies.filter { choices[asWhite]?[$0.key]?.isDue == true }
        if let pick = due.randomElement() { return pick.uci }
        let book = Set(BookDetector.shared.moves(from: position))
        return (replies.filter { book.contains($0.uci) }.randomElement() ?? replies.randomElement())?.uci
    }

    private func clearSelection() {
        selected = nil
        targets = []
    }
}
