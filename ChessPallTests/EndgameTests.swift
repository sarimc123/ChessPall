import Foundation
import Testing
import ChessKit
@testable import ChessPall

struct EndgameTests {

    @Test func bundledPositionsLoadAndMatchTheirSide() throws {
        let endgames = Endgame.loadAll()
        #expect(endgames.count >= 12, "Resources/endgames.json missing or incomplete")
        for endgame in endgames {
            let position = try #require(endgame.position, "\(endgame.id): bad FEN")
            #expect((position.sideToMove == .white) == endgame.playerIsWhite, "\(endgame.id)")
            #expect(position.pieces.filter { $0.kind == .king }.count == 2, "\(endgame.id): needs both kings")
            #expect(position.pieces.count <= 7, "\(endgame.id): tablebase covers 7 pieces at most")
        }
    }

    @Test func outcomeMapping() {
        #expect(EndgameOutcome(category: "win") == .win)
        #expect(EndgameOutcome(category: "cursed-win") == .draw)
        #expect(EndgameOutcome(category: "blessed-loss") == .draw)
        #expect(EndgameOutcome(category: "loss").flipped == .win)
        #expect(EndgameOutcome(score: .mate(3)) == .win)
        #expect(EndgameOutcome(score: .cp(40)) == .draw)
        #expect(EndgameOutcome.draw.keeps(.draw))
        #expect(!EndgameOutcome.draw.keeps(.win))
        #expect(!EndgameOutcome.loss.keeps(.draw))
    }

    @Test func decodesTablebaseAnswer() throws {
        let json = """
        {"checkmate":false,"stalemate":false,"dtz":1,"dtm":17,"category":"win",
         "moves":[{"uci":"h7h8q","san":"h8=Q+","category":"loss","dtz":-2,"dtm":-16,"zeroing":true}]}
        """
        let result = try JSONDecoder().decode(TablebaseResult.self, from: Data(json.utf8))
        #expect(result.category == "win")
        #expect(result.moves.first?.uci == "h7h8q")
        #expect(result.moves.first?.dtm == -16)
    }

    @Test func deadDraws() throws {
        #expect(EndgameViewModel.isDeadDraw(try #require(Position(fen: "8/8/4k3/8/8/4K3/8/8 w - - 0 1"))))
        #expect(EndgameViewModel.isDeadDraw(try #require(Position(fen: "8/8/4k3/8/8/4K3/5N2/8 w - - 0 1"))))
        #expect(!EndgameViewModel.isDeadDraw(try #require(Position(fen: "8/8/4k3/8/8/4K3/5R2/8 w - - 0 1"))))
    }
}
