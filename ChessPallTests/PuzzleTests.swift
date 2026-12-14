import Testing
import ChessKit
@testable import ChessPall

struct PuzzleTests {

    /// Lichess puzzle 00008: the FEN is before Black's Bxg3; White then plays Re7.
    private let puzzle = Puzzle(id: "00008", fen: "r6k/pp2r2p/4Rp1Q/3p4/8/1N1P2R1/PqP2bPP/7K b - - 0 24",
                                moves: ["f2g3", "e6e7", "b2b1", "b3c1", "b1c1", "h6c1"],
                                rating: 1913, themes: ["crushing", "hangingPiece"])

    @Test func setupPlaysOpponentsMoveFirst() throws {
        let setup = try #require(puzzle.setup())
        #expect(setup.lastMove.san == "Bxg3")
        #expect(setup.position.sideToMove == .white)
        #expect(puzzle.solution.first == "e6e7")
        #expect(puzzle.solution.count == 5)
    }

    @Test func solutionLinePlaysThrough() throws {
        let setup = try #require(puzzle.setup())
        #expect(LineBuilder.play(puzzle.solution, from: setup.position).count == 5)
    }

    @Test func checker() {
        #expect(PuzzleChecker.accepts(triedUCI: "e6e7", expected: "e6e7", givesMate: false))
        #expect(PuzzleChecker.accepts(triedUCI: "a7a8q", expected: "a7a8n", givesMate: false))
        #expect(PuzzleChecker.accepts(triedUCI: "h6h7", expected: "e6e7", givesMate: true))
        #expect(!PuzzleChecker.accepts(triedUCI: "h6h7", expected: "e6e7", givesMate: false))
    }

    @Test func underPromotionAndLinePromotion() throws {
        let start = try #require(Position(fen: "8/P7/8/8/8/8/8/k6K w - - 0 1"))
        let knight = try #require(BoardMoves.play(uci: "a7a8n", in: start))
        #expect(knight.position.pieces.contains { $0.square == Square("a8") && $0.kind == .knight })
        #expect(LineBuilder.play(["a7a8q", "a1b2"], from: start).count == 2)   // used to stop at promotions
    }

    @Test func ratingMoves() {
        #expect(PuzzleRating.update(1500, puzzle: 1500, solved: true, attempts: 0) == 1520)
        #expect(PuzzleRating.update(1500, puzzle: 1500, solved: false, attempts: 0) == 1480)
        #expect(PuzzleRating.update(1500, puzzle: 1500, solved: true, attempts: 200) == 1508)
        #expect(PuzzleRating.update(1500, puzzle: 1900, solved: true, attempts: 0) > 1530)   // beating a hard one pays more
    }
}
