import Testing
@testable import ChessPall

struct UCIParserTests {

    @Test func parsesInfoLine() throws {
        let line = "info depth 18 seldepth 25 multipv 2 score cp -34 nodes 123456 nps 1000000 hashfull 10 time 120 pv e7e5 g1f3 b8c6"
        let info = try #require(UCIParser.info(line))
        #expect(info.depth == 18)
        #expect(info.multipv == 2)
        #expect(info.score == .cp(-34))
        #expect(info.pv == ["e7e5", "g1f3", "b8c6"])
        #expect(!info.isBound)
    }

    @Test func parsesMateAndBound() throws {
        let info = try #require(UCIParser.info("info depth 20 multipv 1 score mate -3 lowerbound nodes 5 pv h7h6"))
        #expect(info.score == .mate(-3))
        #expect(info.isBound)
    }

    @Test func ignoresInfoString() {
        #expect(UCIParser.info("info string NNUE evaluation using nn-abc.nnue") == nil)
    }

    @Test func parsesBestMove() {
        #expect(UCIParser.bestMove("bestmove e2e4 ponder e7e5") == "e2e4")
        #expect(UCIParser.bestMove("bestmove (none)") == nil)
    }

    @Test func flipsScore() {
        #expect(EngineScore.cp(50).flipped == .cp(-50))
        #expect(EngineScore.mate(3).flipped == .mate(-3))
        #expect(EngineScore.cp(34).text == "+0.34")
    }
}
