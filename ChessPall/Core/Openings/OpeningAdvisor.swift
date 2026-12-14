import ChessKit

/// One candidate move in a position, merged from your games, opening theory and Stockfish.
nonisolated struct OpeningCandidate: Sendable, Identifiable {
    let uci: String
    let san: String
    var isChoice = false              // in your repertoire
    var isBook = false                // opening theory
    var bookName: String?             // name of the position it leads to
    var engineRank: Int?              // 1 = Stockfish's top move
    var score: EngineScore?           // position after the move, White POV
    var games = 0                     // times played in your games (by whoever was to move)
    var gameScore: Double?            // your score in those games
    var isHabit = false               // the move you play most here

    var id: String { uci }

    func win(forWhite: Bool) -> Double? {
        score.map { WinProbability.percent($0, forWhite: forWhite) }
    }
}

/// Picks the move to put in your repertoire. Stockfish decides what's good (hard rule 1):
/// keep your usual move if it's close to the best, else the best theory move that's close, else the engine's move.
nonisolated enum OpeningAdvisor {
    static let tolerance = 3.0        // Win% points behind the best that still counts as "fine"

    enum Source: String, Sendable { case habit, book, engine }

    static func candidates(position: Position, node: RepertoireNode?, bookMoves: [String],
                           evaluation: PositionEvaluation?, choice: String?) -> [OpeningCandidate] {
        var order: [String] = []
        func add(_ uci: String) { if !order.contains(uci) { order.append(uci) } }
        evaluation?.best.forEach { add($0.uci) }
        node?.sortedMoves.forEach { add($0.uci) }
        bookMoves.prefix(6).forEach(add)
        if let choice { add(choice) }

        let habit = node?.myTurnHabit
        return order.compactMap { uci in
            guard let step = BoardMoves.play(uci: uci, in: position) else { return nil }
            var c = OpeningCandidate(uci: uci, san: step.move.san)
            c.isChoice = uci == choice
            c.isBook = bookMoves.contains(uci)
            c.bookName = c.isBook ? BookDetector.shared.name(for: step.position) : nil
            c.engineRank = evaluation?.best.firstIndex { $0.uci == uci }.map { $0 + 1 }
            c.score = evaluation?.moves[uci]
            if let played = node?.moves[uci] {
                c.games = played.games
                c.gameScore = played.score
            }
            c.isHabit = uci == habit
            return c
        }
    }

    /// Best first for the side to move; unknown scores last.
    static func sortedForMover(_ list: [OpeningCandidate], moverIsWhite: Bool) -> [OpeningCandidate] {
        list.sorted { ($0.win(forWhite: moverIsWhite) ?? -1, $0.games) > ($1.win(forWhite: moverIsWhite) ?? -1, $1.games) }
    }

    static func suggestion(_ list: [OpeningCandidate], forWhite: Bool) -> (candidate: OpeningCandidate, source: Source)? {
        let scored = list.filter { $0.score != nil }
        guard let best = scored.max(by: { $0.win(forWhite: forWhite)! < $1.win(forWhite: forWhite)! }),
              let top = best.win(forWhite: forWhite) else { return nil }
        func fine(_ c: OpeningCandidate) -> Bool { (c.win(forWhite: forWhite) ?? -1) >= top - tolerance }
        if let habit = scored.first(where: \.isHabit), fine(habit) { return (habit, .habit) }
        if let book = scored.filter({ $0.isBook && fine($0) }).max(by: { $0.win(forWhite: forWhite)! < $1.win(forWhite: forWhite)! }) {
            return (book, .book)
        }
        return (best, .engine)
    }

    /// Win% given up by `c` compared with the best scored candidate (mover's view).
    static func loss(of c: OpeningCandidate, in list: [OpeningCandidate], forWhite: Bool) -> Double? {
        guard let mine = c.win(forWhite: forWhite) else { return nil }
        let top = list.compactMap { $0.win(forWhite: forWhite) }.max() ?? mine
        return max(0, top - mine)
    }
}

extension RepertoireNode {
    /// Your most played move here (only on your turn).
    nonisolated var myTurnHabit: String? {
        myTurn ? sortedMoves.first?.uci : nil
    }
}
