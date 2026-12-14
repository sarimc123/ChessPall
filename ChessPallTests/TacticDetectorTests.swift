import Testing
import ChessKit
@testable import ChessPall

struct TacticDetectorTests {

    /// Plays `from`→`to` in `fen` and runs every detector on that move.
    private func findings(_ fen: String, _ from: String, _ to: String) throws -> [TacticFinding] {
        let before = try #require(Position(fen: fen))
        let played = try #require(BoardMoves.play(from: Square(from), to: Square(to), in: before))
        return TacticTagger.findings(move: played.move, before: before, after: played.position)
    }

    private func motifs(_ found: [TacticFinding]) -> [Motif] { found.map(\.motif) }

    @Test func knightForksKingAndRook() throws {
        let found = try findings("r3k3/8/8/1N6/8/8/8/4K3 w - - 0 1", "b5", "c7")
        let fork = try #require(found.first { $0.motif == .fork })
        #expect(fork.targets == ["king", "rook"])
        #expect(fork.piece == "knight")
    }

    @Test func capturesFreePiece() throws {
        let found = try findings("4k3/8/8/4n3/8/8/8/4R1K1 w - - 0 1", "e1", "e5")
        #expect(found.first { $0.motif == .hangingPiece }?.targets == ["knight"])
    }

    @Test func noHangingWhenDefended() throws {
        let found = try findings("4k3/8/3p4/4n3/8/8/8/4R1K1 w - - 0 1", "e1", "e5")
        #expect(!motifs(found).contains(.hangingPiece))
    }

    @Test func bishopPinsKnightToKing() throws {
        let found = try findings("4k3/8/2n5/8/8/8/8/4KB2 w - - 0 1", "f1", "b5")
        let pin = try #require(found.first { $0.motif == .pin })
        #expect(pin.targets == ["knight", "king"])
        #expect(!motifs(found).contains(.skewer))
        #expect(!motifs(found).contains(.fork))
    }

    @Test func rookSkewersKingAndQueen() throws {
        let found = try findings("4q3/8/8/4k3/8/8/8/R5K1 w - - 0 1", "a1", "e1")
        let skewer = try #require(found.first { $0.motif == .skewer })
        #expect(skewer.targets == ["king", "queen"])
        #expect(!motifs(found).contains(.pin))
    }

    @Test func knightMoveDiscoversCheck() throws {
        let found = try findings("4k3/8/8/8/8/8/4N3/4R1K1 w - - 0 1", "e2", "c3")
        let discovered = try #require(found.first { $0.motif == .discoveredAttack })
        #expect(discovered.targets == ["king"])
        #expect(discovered.piece == "rook")
    }

    @Test func quietMoveHasNoTactics() throws {
        #expect(try findings(Position.standard.fen, "e2", "e4").isEmpty)
    }

    @Test func tagText() {
        let fork = TacticFinding(motif: .fork, moveSAN: "Nc7+", piece: "knight", targets: ["king", "rook"])
        #expect(MotifTag(.allowed, fork).text == "Allowed a fork: Nc7+ hits king and rook")
        let free = TacticFinding(motif: .hangingPiece, moveSAN: "Rxe5", piece: "rook", targets: ["knight"])
        #expect(MotifTag(.missed, free).text == "Missed winning a knight: Rxe5")
    }
}
