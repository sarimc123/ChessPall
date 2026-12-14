import Testing
import ChessKit
@testable import ChessPall

struct RetryTests {

    private func judge(_ tried: String, winAfter: Double = 0) -> RetryVerdict {
        RetryJudge.verdict(triedUCI: tried, bestUCI: "d2d4", gameUCI: "b1c3",
                           winBest: 60, winAfter: winAfter)
    }

    @Test func bestAndGameMoves() {
        #expect(judge("d2d4") == .best)
        #expect(judge("b1c3") == .sameAsGame)
        #expect(!RetryJudge.needsEngine(triedUCI: "d2d4", bestUCI: "d2d4", gameUCI: "b1c3"))
        #expect(RetryJudge.needsEngine(triedUCI: "e2e4", bestUCI: "d2d4", gameUCI: "b1c3"))
    }

    @Test func otherMovesUseEPThresholds() {
        #expect(judge("e2e4", winAfter: 59) == .alsoGood(.excellent))
        #expect(judge("e2e4", winAfter: 56) == .alsoGood(.good))
        #expect(judge("e2e4", winAfter: 52) == .wrong(.inaccuracy))
        #expect(judge("e2e4", winAfter: 45) == .wrong(.mistake))
        #expect(judge("e2e4", winAfter: 20) == .wrong(.blunder))
    }

    @Test func legalTargetsFromStart() {
        let start = Position.standard
        #expect(Set(BoardMoves.targets(from: Square("e2"), in: start)) == [Square("e3"), Square("e4")])
        #expect(BoardMoves.targets(from: Square("e7"), in: start).isEmpty)   // not Black's turn
        #expect(BoardMoves.targets(from: Square("e4"), in: start).isEmpty)   // empty square
    }

    @Test func playMove() throws {
        let result = try #require(BoardMoves.play(from: Square("g1"), to: Square("f3"), in: .standard))
        #expect(result.move.lan == "g1f3")
        #expect(result.position.sideToMove == .black)
        #expect(BoardMoves.play(from: Square("e2"), to: Square("e5"), in: .standard) == nil)
    }

    @Test func promotionBecomesQueen() throws {
        let start = try #require(Position(fen: "8/P7/8/8/8/8/8/k6K w - - 0 1"))
        let result = try #require(BoardMoves.play(from: Square("a7"), to: Square("a8"), in: start))
        #expect(result.position.pieces.contains { $0.square == Square("a8") && $0.kind == .queen })
        #expect(result.move.lan.hasPrefix("a7a8"))
    }
}
