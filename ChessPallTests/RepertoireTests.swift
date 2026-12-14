import Testing
@testable import ChessPall

struct RepertoireTests {

    private func ply(_ fen: String, white: Bool, _ uci: String, _ san: String,
                     label: MoveClass = .good, best: String? = nil, lost: Double = 0) -> PlyAnalysis {
        PlyAnalysis(fenBefore: fen, moverIsWhite: white, playedUCI: uci, playedSAN: san,
                    bestUCI: nil, bestSAN: best, bestLineUCI: [], evalBefore: .cp(0), evalAfter: .cp(0),
                    secondBestEval: nil, winBefore: 50, winAfter: 50 - lost, accuracy: 90, classification: label)
    }

    /// 1. e4 e5 2. Nf3 as White; Nf3 marked a mistake each time (engine prefers d4).
    private func game(_ id: String, score: Double) -> RepertoireGame {
        RepertoireGame(id: id, myColorIsWhite: true, score: score, plies: [
            ply("start w KQkq - 0 1", white: true, "e2e4", "e4"),
            ply("e4 b KQkq e3 0 1", white: false, "e7e5", "e5"),
            ply("e5 w KQkq e6 0 2", white: true, "g1f3", "Nf3", label: .mistake, best: "d4", lost: 12),
            ply("nf3 b KQkq - 1 2", white: false, "b8c6", "Nc6"),
        ], bookPlies: 1)
    }

    @Test func buildsTreeWithScores() throws {
        let r = Repertoire.build([game("a", score: 1), game("b", score: 0), game("c", score: 0.5)], asWhite: true)
        let root = try #require(r.root)
        #expect(r.gameCount == 3)
        #expect(root.myTurn)
        let e4 = try #require(root.moves["e2e4"])
        #expect(e4.games == 3)
        #expect(e4.score == 0.5)
        #expect(e4.childKey == "e4 b KQkq e3")
        #expect(r.nodes["e4 b KQkq e3"]?.myTurn == false)
    }

    @Test func blackGamesAreIgnoredForWhite() {
        var black = game("x", score: 1)
        black = RepertoireGame(id: "x", myColorIsWhite: false, score: 1, plies: black.plies, bookPlies: 1)
        #expect(Repertoire.build([black], asWhite: true).gameCount == 0)
    }

    @Test func problemMoveWithEngineFix() throws {
        let r = Repertoire.build([game("a", score: 0), game("b", score: 0), game("c", score: 0)], asWhite: true)
        let problem = try #require(r.problems.first)
        #expect(problem.move.san == "Nf3")
        #expect(problem.move.engineFix == "d4")
        #expect(problem.path == ["e4", "e5"])
    }

    @Test func bookExitStats() {
        // Book until ply 1, so ply 2 (…e5, the opponent's move) leaves it at move 1.
        let r = Repertoire.build([game("a", score: 1), game("b", score: 1)], asWhite: true)
        #expect(r.averageBookExitMove == 1)
        #expect(r.youLeftBookFirst == 0)
    }
}
