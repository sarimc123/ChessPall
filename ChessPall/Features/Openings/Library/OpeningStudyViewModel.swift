import Foundation
import Observation
import SwiftData
import ChessKit

/// One opening line: step through it (Learn), play your side from memory (Drill),
/// add it to your repertoire, or play on from the end against Stockfish.
@MainActor
@Observable
final class OpeningStudyViewModel: Identifiable {

    enum Mode { case learn, drill }

    enum DrillState: Equatable {
        case yourMove
        case opponent
        case wrong(String)
        case done(mistakes: Int)
    }

    let line: OpeningLine
    let family: OpeningFamily
    private(set) var positions: [Position] = [.standard]
    private(set) var moves: [Move] = []
    private(set) var mode: Mode = .learn
    private(set) var ply = 0
    var asWhite: Bool { didSet { if mode == .drill { startDrill() } } }

    // Drill
    private(set) var drillState: DrillState = .yourMove
    private(set) var mistakes = 0
    private(set) var selected: Square?
    private(set) var targets: [Square] = []
    private(set) var showHint = false
    private var wrongHere = 0
    private var task: Task<Void, Never>?

    private let context: ModelContext

    init(line: OpeningLine, family: OpeningFamily, context: ModelContext) {
        self.line = line
        self.family = family
        self.asWhite = family.asWhite
        self.context = context
        if let game = try? PGNLoader.load(line.pgn) {
            positions = game.positions
            moves = game.moves
        }
    }

    var position: Position { positions[min(ply, positions.count - 1)] }
    var lastMove: Move? { ply > 0 && ply <= moves.count ? moves[ply - 1] : nil }
    var finalPosition: Position { positions.last ?? .standard }
    var isMyTurn: Bool { (ply % 2 == 0) == asWhite }
    var currentName: String? { ply == 0 ? nil : BookDetector.shared.name(for: position) }

    /// Arrow for the expected move (hint in drills, always in Learn for the next move).
    var arrow: (from: Square, to: Square)? {
        guard ply < moves.count else { return nil }
        let next = moves[ply]
        switch mode {
        case .learn: return (next.start, next.end)
        case .drill: return showHint && isMyTurn ? (next.start, next.end) : nil
        }
    }

    // MARK: Learn

    func setMode(_ newMode: Mode) {
        guard newMode != mode else { return }
        task?.cancel()
        mode = newMode
        if newMode == .drill { startDrill() } else { clearSelection() }
    }

    func step(_ delta: Int) { ply = max(0, min(moves.count, ply + delta)) }
    func jump(to newPly: Int) { ply = max(0, min(moves.count, newPly)) }

    // MARK: Drill

    func startDrill() {
        task?.cancel()
        ply = 0
        mistakes = 0
        wrongHere = 0
        showHint = false
        clearSelection()
        drillState = .yourMove
        continueDrill()
    }

    func hint() {
        showHint = true
        if wrongHere == 0 { mistakes += 1 }
        wrongHere += 1
    }

    func tap(_ square: Square) {
        guard mode == .drill, isMyTurn, ply < moves.count else { return }
        switch drillState {
        case .yourMove, .wrong: break
        default: return
        }
        if let selected, targets.contains(square) {
            clearSelection()
            attempt(from: selected, to: square)
        } else if square == selected {
            clearSelection()
        } else {
            let moves = BoardMoves.targets(from: square, in: position)
            selected = moves.isEmpty ? nil : square
            targets = moves
        }
    }

    func cancel() { task?.cancel() }

    private func attempt(from: Square, to: Square) {
        let expected = moves[ply]
        if from == expected.start, to == expected.end {
            ply += 1
            wrongHere = 0
            showHint = false
            drillState = .yourMove
            continueDrill()
        } else {
            if wrongHere == 0 { mistakes += 1 }
            wrongHere += 1
            if wrongHere >= 2 { showHint = true }
            let tried = BoardMoves.play(from: from, to: to, in: position)?.move.san ?? "That"
            drillState = .wrong("\(tried) isn't the book move here. Try again\(showHint ? " (follow the arrow)" : "").")
            SoundPlayer.shared.play(.error)
        }
    }

    /// Plays the opponent's book moves until it's your turn or the line ends.
    private func continueDrill() {
        if ply >= moves.count {
            finishDrill()
            return
        }
        guard !isMyTurn else { return }
        drillState = .opponent
        task = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            guard let self, !Task.isCancelled else { return }
            ply += 1
            drillState = .yourMove
            continueDrill()
        }
    }

    private func finishDrill() {
        drillState = .done(mistakes: mistakes)
        SoundPlayer.shared.play(.success)
        let study = Self.progress(for: line, in: context) ?? {
            let new = OpeningStudy(lineID: line.id, name: line.name)
            context.insert(new)
            return new
        }()
        study.drills += 1
        if mistakes == 0 { study.perfect += 1 }
        study.lastPlayed = .now
        try? context.save()
    }

    private func clearSelection() {
        selected = nil
        targets = []
    }

    // MARK: Repertoire

    /// Adds your side's moves to the repertoire (the trainer's spaced-repetition drills).
    /// Positions where you already chose a move keep your choice.
    func addToRepertoire() -> (added: Int, kept: Int) {
        let existing = Set(((try? context.fetch(FetchDescriptor<RepertoireChoice>())) ?? []).map(\.key))
        var added = 0, kept = 0
        for (i, move) in moves.enumerated() where (i % 2 == 0) == asWhite {
            let choice = RepertoireChoice(asWhite: asWhite, fen: positions[i].fen,
                                          uci: move.start.notation + move.end.notation, san: move.san, source: "book")
            if existing.contains(choice.key) { kept += 1 } else { context.insert(choice); added += 1 }
        }
        try? context.save()
        return (added, kept)
    }

    static func progress(for line: OpeningLine, in context: ModelContext) -> OpeningStudy? {
        let id = line.id
        var descriptor = FetchDescriptor<OpeningStudy>(predicate: #Predicate { $0.lineID == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }
}
