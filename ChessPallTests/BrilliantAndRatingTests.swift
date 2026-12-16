import Testing
import ChessKit
@testable import ChessPall

struct BrilliantAndRatingTests {

    private func play(_ fen: String, _ from: String, _ to: String) throws -> (Move, Position, Position) {
        let before = try #require(Position(fen: fen))
        let step = try #require(BoardMoves.play(from: Square(from), to: Square(to), in: before))
        return (step.move, before, step.position)
    }

    @Test func bishopTakesDefendedPawnIsASacrifice() throws {
        // Bxh7+: the bishop (3) takes a pawn (1) the king can recapture → 2 pawns given.
        let (move, before, after) = try play("6k1/5ppp/8/8/8/3B4/8/6K1 w - - 0 1", "d3", "h7")
        #expect(BrilliantDetector.sacrifice(move: move, before: before, after: after) == 2)
        #expect(BrilliantDetector.isBrilliant(label: .best, winBefore: 55, winAfter: 60,
                                              move: move, before: before, after: after))
    }

    @Test func notBrilliantWhenAlreadyWinningOrNotBest() throws {
        let (move, before, after) = try play("6k1/5ppp/8/8/8/3B4/8/6K1 w - - 0 1", "d3", "h7")
        #expect(!BrilliantDetector.isBrilliant(label: .best, winBefore: 95, winAfter: 96, move: move, before: before, after: after))
        #expect(!BrilliantDetector.isBrilliant(label: .good, winBefore: 55, winAfter: 54, move: move, before: before, after: after))
        #expect(!BrilliantDetector.isBrilliant(label: .best, winBefore: 55, winAfter: 40, move: move, before: before, after: after))
    }

    @Test func quietMoveIsNoSacrifice() throws {
        let (move, before, after) = try play("6k1/5ppp/8/8/8/3B4/8/6K1 w - - 0 1", "d3", "e4")
        #expect(BrilliantDetector.sacrifice(move: move, before: before, after: after) == 0)
    }

    @Test func ratingCurve() {
        #expect(PerformanceEstimate.rating(acpl: 0) == 3000)
        #expect(PerformanceEstimate.rating(acpl: 50) == 1875)
        #expect(PerformanceEstimate.rating(acpl: 100) == 1150)
        #expect(PerformanceEstimate.rating(acpl: 400) == 400)
    }
}
