import Testing
@testable import ChessPall

struct PGNLoaderTests {

    @Test func loadsPlainMoves() throws {
        let game = try PGNLoader.load("1. e4 e5 2. Nf3 Nc6 3. Bb5 a6 1-0")
        #expect(game.plyCount == 6)
        #expect(game.sanMoves == ["e4", "e5", "Nf3", "Nc6", "Bb5", "a6"])
    }

    @Test func loadsChessComStylePGN() throws {
        let pgn = """
        [Event "Live Chess"]
        [Site "Chess.com"]
        [White "alice"]
        [Black "bob"]
        [Result "0-1"]
        [TimeControl "300+2"]


        1. f3 {[%clk 0:04:59.9]} 1... e5 {[%clk 0:04:58.1]} 2. g4 {[%clk 0:04:57.3]} 2... Qh4# {[%clk 0:04:55]} 0-1
        """
        let game = try PGNLoader.load(pgn)
        #expect(game.plyCount == 4)
        #expect(game.sanMoves.last == "Qh4#")
        #expect(game.white == "alice")
    }

    @Test func rejectsGarbage() {
        #expect(throws: PGNLoader.LoadError.self) {
            try PGNLoader.load("hello world")
        }
    }
}
