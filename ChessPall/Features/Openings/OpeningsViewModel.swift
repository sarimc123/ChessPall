import Foundation
import Observation
import SwiftData
import ChessKit

/// Repertoire builder: walk any line (your games, theory or your own moves), see Stockfish's verdict
/// on every candidate, and pick the move you'll play. Choices are saved per color.
@MainActor
@Observable
final class OpeningsViewModel {
    var asWhite = true {
        didSet {
            reset()
            loadChoices()
        }
    }
    private(set) var white: Repertoire?
    private(set) var black: Repertoire?
    private(set) var isLoading = false
    private(set) var moves: [Move] = []
    private(set) var position: Position = .standard
    private(set) var selected: Square?
    private(set) var targets: [Square] = []
    private(set) var evaluation: PositionEvaluation?
    private(set) var isEvaluating = false
    private(set) var choices: [String: RepertoireChoice] = [:]   // position key → choice (current color)
    private(set) var highlighted: String?
    private(set) var buildProgress: (done: Int, total: Int)?

    let evaluator: PositionEvaluator
    private let context: ModelContext
    private var history: [Position] = [.standard]
    private var evalTask: Task<Void, Never>?
    private var buildTask: Task<Void, Never>?

    init(engine: UCIEngine, context: ModelContext) {
        self.evaluator = PositionEvaluator(engine: engine)
        self.context = context
    }

    // MARK: Current position

    var repertoire: Repertoire? { asWhite ? white : black }
    var key: String { Repertoire.key(position.fen) }
    var node: RepertoireNode? { repertoire?.nodes[key] }
    var myTurn: Bool { (position.sideToMove == .white) == asWhite }
    var lastMove: Move? { moves.last }
    var choice: RepertoireChoice? { choices[key] }
    var sanPath: [String] { moves.map(\.san) }

    var candidates: [OpeningCandidate] {
        let list = OpeningAdvisor.candidates(position: position, node: node,
                                             bookMoves: BookDetector.shared.moves(from: position),
                                             evaluation: evaluation, choice: choice?.uci)
        return myTurn
            ? OpeningAdvisor.sortedForMover(list, moverIsWhite: asWhite)
            : list.sorted { ($0.games, $0.isBook ? 1 : 0) > ($1.games, $1.isBook ? 1 : 0) }
    }

    var suggestion: (candidate: OpeningCandidate, source: OpeningAdvisor.Source)? {
        myTurn ? OpeningAdvisor.suggestion(candidates, forWhite: asWhite) : nil
    }

    /// Deepest named opening along the path.
    var openingName: String? {
        history.reversed().lazy.compactMap { BookDetector.shared.name(for: $0) }.first
    }

    // MARK: Loading

    func load() async {
        loadChoices()
        positionChanged()
        guard white == nil, !isLoading else { return }
        isLoading = true
        let descriptor = FetchDescriptor<GameRecord>(predicate: #Predicate { $0.analysisStatus == "done" })
        let inputs = ((try? context.fetch(descriptor)) ?? []).compactMap { record -> (String, Data, Bool, Double)? in
            record.analysisData.map { (record.id, $0, record.myColor == "white", record.myScore) }
        }
        let built = await Task.detached(priority: .userInitiated) {
            let games = inputs.compactMap { input -> RepertoireGame? in
                let (id, data, white, score) = input
                guard let analysis = try? JSONDecoder().decode(GameAnalysis.self, from: data) else { return nil }
                return RepertoireGame(id: id, myColorIsWhite: white, score: score,
                                      plies: Array(analysis.plies.prefix(Repertoire.depth)),
                                      bookPlies: analysis.bookPlies ?? 0)
            }
            return (Repertoire.build(games, asWhite: true), Repertoire.build(games, asWhite: false))
        }.value
        white = built.0
        black = built.1
        isLoading = false
        positionChanged()
    }

    private func loadChoices() {
        let white = asWhite
        let all = (try? context.fetch(FetchDescriptor<RepertoireChoice>(predicate: #Predicate { $0.asWhite == white }))) ?? []
        choices = Dictionary(all.map { ($0.positionKey, $0) }, uniquingKeysWith: { first, _ in first })
    }

    // MARK: Moving around

    func play(_ uci: String) {
        guard let step = BoardMoves.play(uci: uci, in: position) else { return }
        moves.append(step.move)
        history.append(step.position)
        position = step.position
        highlighted = nil
        positionChanged()
    }

    /// Click-to-move / drag on the board: explore any legal move.
    func tap(_ square: Square) {
        if let selected, targets.contains(square) {
            let promotion = position.pieces.first { $0.square == selected }?.kind == .pawn
                && (square.rank.value == 1 || square.rank.value == 8) ? "q" : ""
            self.selected = nil
            targets = []
            play(selected.notation + square.notation + promotion)
        } else if square == selected {
            selected = nil
            targets = []
        } else {
            let moves = BoardMoves.targets(from: square, in: position)
            selected = moves.isEmpty ? nil : square
            targets = moves
        }
    }

    func back() {
        guard !moves.isEmpty else { return }
        moves.removeLast()
        history.removeLast()
        position = history.last ?? .standard
        highlighted = nil
        positionChanged()
    }

    func reset() {
        moves = []
        history = [.standard]
        position = .standard
        highlighted = nil
        positionChanged()
    }

    /// Plays the problem's moves from the start and points at your usual move.
    func jump(to problem: RepertoireProblem) {
        reset()
        for san in problem.path {
            guard let uci = node?.moves.values.first(where: { $0.san == san })?.uci else { break }
            play(uci)
        }
        highlighted = problem.move.uci
    }

    // MARK: Choosing

    func choose(_ candidate: OpeningCandidate, source: String) {
        guard myTurn else { return }
        if let existing = choices[key] {
            existing.uci = candidate.uci
            existing.san = candidate.san
            existing.source = source
        } else {
            let new = RepertoireChoice(asWhite: asWhite, fen: position.fen, uci: candidate.uci,
                                       san: candidate.san, source: source)
            context.insert(new)
            choices[key] = new
        }
        try? context.save()
    }

    func removeChoice() {
        guard let existing = choices[key] else { return }
        context.delete(existing)
        choices[key] = nil
        try? context.save()
    }

    // MARK: Engine

    private func positionChanged() {
        selected = nil
        targets = []
        evalTask?.cancel()
        evaluation = evaluator.cached(position.fen)
        let extra = Array((node?.sortedMoves.prefix(4).map(\.uci) ?? [])
                          + BookDetector.shared.moves(from: position).prefix(4)
                          + (choice.map { [$0.uci] } ?? []))
        let fen = position.fen
        isEvaluating = true
        evalTask = Task { [weak self] in
            guard let self else { return }
            let result = try? await evaluator.evaluate(fen: fen, extra: extra)
            guard !Task.isCancelled, fen == position.fen else { return }
            if let result { evaluation = result }
            isEvaluating = false
        }
    }

    // MARK: Auto-build

    /// For every position where it's your move and you've been there 2+ times: keep your usual move
    /// if Stockfish says it's fine, otherwise the best theory move that's fine, otherwise the engine's move.
    func autoBuild() {
        guard buildTask == nil, let repertoire else { return }
        let targets = AutoBuildPlan.positions(in: repertoire).filter { choices[$0.key] == nil }
        guard !targets.isEmpty else { return }
        buildProgress = (0, targets.count)
        let color = asWhite
        buildTask = Task { [weak self] in
            guard let self else { return }
            defer {
                buildTask = nil
                buildProgress = nil
            }
            for (i, node) in targets.enumerated() {
                guard !Task.isCancelled, asWhite == color, let start = Position(fen: node.fen) else { return }
                let book = BookDetector.shared.moves(from: start)
                let extra = Array(node.sortedMoves.prefix(3).map(\.uci) + book.prefix(3))
                guard let eval = try? await evaluator.evaluate(fen: node.fen, extra: extra) else { return }
                let list = OpeningAdvisor.candidates(position: start, node: node, bookMoves: book,
                                                     evaluation: eval, choice: nil)
                if let pick = OpeningAdvisor.suggestion(list, forWhite: color), choices[node.key] == nil {
                    let new = RepertoireChoice(asWhite: color, fen: node.fen, uci: pick.candidate.uci,
                                               san: pick.candidate.san, source: pick.source.rawValue)
                    context.insert(new)
                    choices[node.key] = new
                    try? context.save()
                }
                buildProgress = (i + 1, targets.count)
            }
            evaluation = evaluator.cached(position.fen) ?? evaluation
        }
    }

    func cancel() {
        evalTask?.cancel()
        buildTask?.cancel()
    }
}

/// Which positions "Fill from my games" covers.
enum AutoBuildPlan {
    nonisolated static let limit = 80

    /// Your-turn positions reached 2+ times, following lines played 2+ times, shallowest first.
    nonisolated static func positions(in repertoire: Repertoire) -> [RepertoireNode] {
        guard let root = repertoire.rootKey else { return [] }
        var queue = [root], seen: Set<String> = [root], result: [RepertoireNode] = []
        while !queue.isEmpty, result.count < limit {
            let key = queue.removeFirst()
            guard let node = repertoire.nodes[key] else { continue }
            if node.myTurn, node.games >= 2 { result.append(node) }
            for move in node.sortedMoves where move.games >= 2 {
                if let child = move.childKey, seen.insert(child).inserted { queue.append(child) }
            }
        }
        return result
    }
}
