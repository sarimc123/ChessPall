import Foundation
import Observation
import SwiftData
import ChessKit

@MainActor
@Observable
final class ReviewViewModel {

    /// An engine line being stepped through on the board ("Show Line").
    struct LinePreview {
        let title: String
        let positions: [Position]     // [0] = starting position
        let moves: [Move]
        var index: Int                // which position is shown
    }

    enum ArrowKind { case missedBest, nextBest, line }

    private(set) var game: LoadedGame?
    private(set) var analysis: GameAnalysis?
    private(set) var analysisProgress: (done: Int, total: Int)?
    private(set) var lastDuration: Double?
    private(set) var ply = 0
    private(set) var line: LinePreview?
    private(set) var retry: RetryViewModel?
    private(set) var clock: ClockData?
    private(set) var myColorIsWhite = true
    var isFlipped = false
    var showNextBest = false
    var errorMessage: String?

    // MARK: Board state

    var position: Position {
        if let retry { return retry.position }
        if let line { return line.positions[line.index] }
        return game?.positions[ply] ?? .standard
    }

    var lastMove: Move? {
        if let retry { return retry.lastMove }
        if let line { return line.index > 0 ? line.moves[line.index - 1] : nil }
        guard let game, ply > 0 else { return nil }
        return game.moves[ply - 1]
    }

    var plyCount: Int { game?.plyCount ?? 0 }
    var isAnalyzing: Bool { analysisProgress != nil }
    /// Showing something other than the game (engine line or Retry).
    var isPreviewing: Bool { line != nil || retry != nil }
    var canGoBack: Bool { line.map { $0.index > 0 } ?? (ply > 0) }
    var canGoForward: Bool { line.map { $0.index < $0.positions.count - 1 } ?? (ply < plyCount) }

    /// Analysis of the move that led to the current position.
    var currentPly: PlyAnalysis? {
        guard let analysis, ply > 0, ply <= analysis.plies.count else { return nil }
        return analysis.plies[ply - 1]
    }

    /// White-POV eval of the game position on the board.
    var currentEval: EngineScore? {
        guard let analysis, let first = analysis.plies.first else { return nil }
        guard ply > 0 else { return first.evalBefore }
        return analysis.plies[min(ply, analysis.plies.count) - 1].evalAfter
    }

    /// White's win % for every position (for the graph).
    var whiteWinSeries: [Double] {
        guard let analysis, let first = analysis.plies.first else { return [] }
        return [WinProbability.percent(first.evalBefore, forWhite: true)]
            + analysis.plies.map { WinProbability.percent($0.evalAfter, forWhite: true) }
    }

    /// One arrow at a time: engine-line move, the move that should have been played, or the next best move.
    var arrows: [(from: Square, to: Square, kind: ArrowKind, label: String)] {
        if let retry {
            guard let answer = retry.answerArrow else { return [] }
            return [(from: answer.from, to: answer.to, kind: ArrowKind.missedBest, label: "Best: \(retry.bestSAN)")]
        }
        if let line {
            guard line.index < line.moves.count else { return [] }
            let move = line.moves[line.index]
            return [(from: move.start, to: move.end, kind: ArrowKind.line, label: move.san)]
        }
        if let ply = currentPly, ply.classification.isError,
           let uci = ply.bestUCI, let squares = Self.squares(uci) {
            return [(from: squares.from, to: squares.to, kind: ArrowKind.missedBest,
                     label: "Better: \(ply.bestSAN ?? uci)")]
        }
        if showNextBest, let analysis, ply < analysis.plies.count,
           let uci = analysis.plies[ply].bestUCI, let squares = Self.squares(uci) {
            return [(from: squares.from, to: squares.to, kind: ArrowKind.nextBest,
                     label: "Best: \(analysis.plies[ply].bestSAN ?? uci)")]
        }
        return []
    }

    /// Engine line as text, with the last shown move in [brackets].
    var lineText: String {
        guard let line else { return "" }
        return line.moves.enumerated()
            .map { i, move in i == line.index - 1 ? "[\(move.san)]" : move.san }
            .joined(separator: " ")
    }

    // MARK: Coach, summary, clock

    var classes: [MoveClass] { analysis?.plies.map(\.classification) ?? [] }

    var moverIsWhite: [Bool] { game?.moves.map { $0.piece.color == .white } ?? [] }

    var timeSpent: [Double?] { clock?.spent ?? [] }

    /// Template coach text for the move that led to the current position.
    var coachText: String? {
        guard let analysis, let game, ply > 0, ply <= analysis.plies.count else { return nil }
        let facts = MoveFacts.make(plyIndex: ply - 1, analysis: analysis, game: game,
                                   myColorIsWhite: myColorIsWhite, clock: clock)
        return TemplateExplainer.text(for: facts)
    }

    var summary: (white: PlayerSummary, black: PlayerSummary)? {
        analysis.map { GameSummary.make($0, clock: clock) }
    }

    // MARK: Key moments

    var keyMoments: [Int] { analysis.map(KeyMoments.plies(in:)) ?? [] }

    var keyMomentText: String {
        let moments = keyMoments
        if let i = moments.firstIndex(of: ply) { return "Key moment \(i + 1) of \(moments.count)" }
        return "\(moments.count) key moments · ↑ ↓"
    }

    func nextKeyMoment() {
        if let target = keyMoments.first(where: { $0 > ply }) { go(to: target) }
    }

    func previousKeyMoment() {
        if let target = keyMoments.last(where: { $0 < ply }) { go(to: target) }
    }

    // MARK: Loading

    func load(record: GameRecord) {
        load(pgn: record.pgn)
        myColorIsWhite = record.myColor == "white"
        clock = game.flatMap { ClockAnalyzer.analyze($0, timeControl: record.timeControl) }
        reloadAnalysis(from: record)
    }

    /// Loads saved analysis; older versions are relabeled from stored evals and re-saved.
    func reloadAnalysis(from record: GameRecord) {
        guard let game, var saved = record.savedAnalysis, saved.plies.count == plyCount else { return }
        if saved.version < GameAnalysis.currentVersion {
            saved = MoveLabeler.relabel(saved, game: game)
            try? record.store(saved)
            try? record.modelContext?.save()
        }
        analysis = saved
    }

    @discardableResult
    func load(pgn text: String) -> Bool {
        do {
            game = try PGNLoader.load(text)
            ply = 0
            line = nil
            exitRetry()
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: Analysis

    func analyze(record: GameRecord, engine: UCIEngine) async {
        guard let game, !isAnalyzing else { return }
        analysisProgress = (0, game.positions.count)
        defer { analysisProgress = nil }

        let clock = ContinuousClock()
        let began = clock.now
        do {
            let result = try await GameAnalyzer(engine: engine).analyze(game) { done, total in
                await self.updateProgress(done, total)
            }
            let elapsed = clock.now - began
            lastDuration = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
            analysis = result
            try record.store(result)
            try? record.modelContext?.save()
        } catch is CancellationError {
            // Left the game mid-analysis; nothing to save.
        } catch {
            record.analysisStatus = "failed"
            errorMessage = error.localizedDescription
        }
    }

    private func updateProgress(_ done: Int, _ total: Int) {
        analysisProgress = (done, total)
    }

    // MARK: Engine line

    /// On a bad move: shows what should have been played. Otherwise: the engine's continuation.
    func toggleLine() {
        guard retry == nil else { return }
        if line != nil {
            line = nil
            return
        }
        guard let game, let analysis else { return }
        if let current = currentPly, current.classification != .best, current.classification != .forced,
           current.classification != .book {
            line = makeLine(title: "Best instead of \(current.playedSAN)",
                            from: game.positions[ply - 1], ucis: current.bestLineUCI)
        } else if ply < analysis.plies.count {
            line = makeLine(title: "Engine line", from: game.positions[ply],
                            ucis: analysis.plies[ply].bestLineUCI)
        }
    }

    func exitLine() {
        line = nil
    }

    private func makeLine(title: String, from start: Position, ucis: [String]) -> LinePreview? {
        let steps = LineBuilder.play(ucis, from: start)
        guard !steps.isEmpty else { return nil }
        return LinePreview(title: title, positions: [start] + steps.map(\.position),
                           moves: steps.map(\.move), index: 0)
    }

    private static func squares(_ uci: String) -> (from: Square, to: Square)? {
        guard uci.count >= 4 else { return nil }
        return (from: Square(String(uci.prefix(2))), to: Square(String(uci.dropFirst(2).prefix(2))))
    }

    // MARK: Retry

    /// The move on the board is an error with a known better move.
    var canRetry: Bool {
        guard line == nil, let current = currentPly else { return false }
        return current.classification.isError && current.bestUCI != nil
    }

    /// R: retry the error that led to this position, or leave Retry.
    func toggleRetry(engine: UCIEngine) {
        if retry != nil { exitRetry(); return }
        guard canRetry, let game, let current = currentPly else { return }
        retry = RetryViewModel(ply: current, plyNumber: ply, start: game.positions[ply - 1], engine: engine)
    }

    func exitRetry() {
        retry?.cancel()
        retry = nil
    }

    // MARK: Navigation

    func next() {
        if retry != nil { exitRetry(); return }
        if var current = line {
            current.index = min(current.index + 1, current.positions.count - 1)
            line = current
        } else {
            go(to: ply + 1)
        }
    }

    func previous() {
        if retry != nil { exitRetry(); return }
        if var current = line {
            current.index = max(current.index - 1, 0)
            line = current
        } else {
            go(to: ply - 1)
        }
    }

    func first() {
        if var current = line {
            current.index = 0
            line = current
        } else {
            go(to: 0)
        }
    }

    func last() {
        if var current = line {
            current.index = current.positions.count - 1
            line = current
        } else {
            go(to: plyCount)
        }
    }

    func go(to newPly: Int) {
        exitRetry()
        line = nil
        ply = min(max(newPly, 0), plyCount)
    }

    func flip() {
        isFlipped.toggle()
    }
}
