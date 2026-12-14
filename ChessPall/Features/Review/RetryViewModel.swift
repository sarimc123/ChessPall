import Foundation
import Observation
import ChessKit

/// Retry mode: back to the position before an error, find a better move.
/// Stockfish judges every attempt that isn't the best move or the game move (hard rule 1).
@MainActor
@Observable
final class RetryViewModel {

    enum Feedback: Equatable {
        case yourTurn
        case checking
        case correct(String)
        case wrong(String)
        case revealed(String)
        case failed(String)
    }

    let plyNumber: Int
    let gameSAN: String
    let bestSAN: String
    let moverIsWhite: Bool
    private let start: Position
    private let bestUCI: String
    private let gameUCI: String
    private let winBest: Double
    private let engine: UCIEngine

    private(set) var position: Position
    private(set) var lastMove: Move?
    private(set) var selected: Square?
    private(set) var targets: [Square] = []
    private(set) var feedback: Feedback = .yourTurn
    private(set) var attempts = 0
    private(set) var showHint = false
    private var isResetting = false
    private var task: Task<Void, Never>?

    init(plyNumber: Int, gameSAN: String, gameUCI: String, bestSAN: String, bestUCI: String,
         moverIsWhite: Bool, winBest: Double, start: Position, engine: UCIEngine) {
        self.plyNumber = plyNumber
        self.gameSAN = gameSAN
        self.bestSAN = bestSAN
        self.moverIsWhite = moverIsWhite
        self.start = start
        self.bestUCI = bestUCI
        self.gameUCI = gameUCI
        self.winBest = winBest
        self.engine = engine
        self.position = start
    }

    /// Retry from the review screen.
    convenience init?(ply: PlyAnalysis, plyNumber: Int, start: Position, engine: UCIEngine) {
        guard let bestUCI = ply.bestUCI else { return nil }
        self.init(plyNumber: plyNumber, gameSAN: ply.playedSAN, gameUCI: ply.playedUCI,
                  bestSAN: ply.bestSAN ?? bestUCI, bestUCI: bestUCI, moverIsWhite: ply.moverIsWhite,
                  winBest: ply.winBefore, start: start, engine: engine)
    }

    // MARK: State for the UI

    var isFinished: Bool {
        switch feedback {
        case .correct, .revealed: true
        default: false
        }
    }

    var isLocked: Bool { isFinished || isResetting || feedback == .checking }

    /// "12." for White, "12…" for Black.
    var moveNumberText: String { "\((plyNumber + 1) / 2)\(moverIsWhite ? "." : "…")" }

    /// Square of the piece that should move (after Hint).
    var hintSquare: Square? { showHint && !isFinished ? Self.squares(bestUCI)?.from : nil }

    /// Best-move arrow once solved or revealed.
    var answerArrow: (from: Square, to: Square)? { isFinished ? Self.squares(bestUCI) : nil }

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

    func hint() { showHint = true }

    func reveal() {
        backToStart()
        feedback = .revealed("The best move was \(bestSAN).")
    }

    func reset() {
        backToStart()
        attempts = 0
        showHint = false
        feedback = .yourTurn
    }

    func cancel() { task?.cancel() }

    // MARK: Attempts

    private func attempt(from: Square, to: Square) {
        clearSelection()
        guard let result = BoardMoves.play(from: from, to: to, in: start) else { return }
        position = result.position
        lastMove = result.move
        attempts += 1
        let tried = result.move.lan
        let san = result.move.san

        guard RetryJudge.needsEngine(triedUCI: tried, bestUCI: bestUCI, gameUCI: gameUCI) else {
            show(RetryJudge.verdict(triedUCI: tried, bestUCI: bestUCI, gameUCI: gameUCI,
                                    winBest: winBest, winAfter: 0), san: san)
            return
        }

        feedback = .checking
        let fen = result.position.fen
        let fallback = Self.terminalScore(after: result.move)
        task = Task { [weak self] in
            guard let self else { return }
            do {
                let lines = try await engine.analyze(fen: fen, depth: 16, multiPV: 2, movetime: 400)
                guard !Task.isCancelled else { return }
                let win = WinProbability.percent(lines.first?.score ?? fallback, forWhite: moverIsWhite)
                show(RetryJudge.verdict(triedUCI: tried, bestUCI: bestUCI, gameUCI: gameUCI,
                                        winBest: winBest, winAfter: win), san: san)
            } catch {
                guard !Task.isCancelled else { return }
                feedback = .failed(error.localizedDescription)
                resetBoardSoon()
            }
        }
    }

    private func show(_ verdict: RetryVerdict, san: String) {
        switch verdict {
        case .best, .alsoGood: SoundPlayer.shared.play(.success)
        case .sameAsGame, .wrong: SoundPlayer.shared.play(.error)
        }
        switch verdict {
        case .best:
            feedback = .correct("\(san) is the best move.")
        case .alsoGood(let label):
            feedback = .correct("\(san) works too (\(label.title.lowercased())). Engine's top move: \(bestSAN).")
        case .sameAsGame:
            feedback = .wrong("\(san) is the move from the game. Try something else.")
            resetBoardSoon()
        case .wrong(let label):
            let article = label == .inaccuracy ? "an" : "a"
            feedback = .wrong("\(san) is \(article) \(label.title.lowercased()) too. Try again.")
            resetBoardSoon()
        }
    }

    // MARK: Helpers

    private func resetBoardSoon() {
        isResetting = true
        task = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(900))
            guard let self, !Task.isCancelled else { return }
            position = start
            lastMove = nil
            isResetting = false
        }
    }

    private func backToStart() {
        task?.cancel()
        clearSelection()
        position = start
        lastMove = nil
        isResetting = false
    }

    private func clearSelection() {
        selected = nil
        targets = []
    }

    /// No engine lines means the game ended: mate for the mover, otherwise a draw.
    private static func terminalScore(after move: Move) -> EngineScore {
        guard move.checkState == .checkmate else { return .cp(0) }
        return move.piece.color == .white ? .cp(10_000) : .cp(-10_000)
    }

    private static func squares(_ uci: String) -> (from: Square, to: Square)? {
        guard uci.count >= 4 else { return nil }
        return (from: Square(String(uci.prefix(2))), to: Square(String(uci.dropFirst(2).prefix(2))))
    }
}
