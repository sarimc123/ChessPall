import Testing
import ChessKit
@testable import ChessPall

struct AttackMapTests {

    private func map(_ fen: String) throws -> AttackMap {
        AttackMap(try #require(Position(fen: fen)))
    }

    @Test func startPositionAttackers() {
        let map = AttackMap(.standard)
        #expect(map.attackers(of: Square("e3"), by: .white).count == 2)          // d2, f2 pawns
        #expect(map.attackers(of: Square("f3"), by: .white).count == 3)          // e2, g2, Ng1
        #expect(map.attackers(of: Square("f3"), by: .white).first?.kind == .pawn) // least valuable first
        #expect(!map.isAttacked(Square("e4"), by: .white))
    }

    @Test func slidersStopAtBlockers() throws {
        let map = try map("4k3/8/8/8/8/8/4P3/4R1K1 w - - 0 1")
        let rook = map.attacks(from: Square("e1"))
        #expect(rook.contains(Square("e2")))
        #expect(!rook.contains(Square("e3")))
    }

    @Test func freePiece() throws {
        let map = try map("4k3/8/8/4n3/8/8/8/4R1K1 w - - 0 1")
        #expect(SEE.capture(from: Square("e1"), to: Square("e5"), in: map) == 3)
        #expect(SEE.bestCapture(on: Square("e5"), by: .white, in: map) == 3)
    }

    @Test func defendedPieceLosesExchange() throws {
        let map = try map("4k3/8/3p4/4n3/8/8/8/4R1K1 w - - 0 1")
        #expect(SEE.capture(from: Square("e1"), to: Square("e5"), in: map) == -2)  // R for N
        #expect(SEE.bestCapture(on: Square("e5"), by: .white, in: map) == 0)
    }

    @Test func xRayBackup() throws {
        // Rxe5 Rxe5 Rxe5: the second white rook joins once the first one moves.
        let map = try map("4k3/4r3/8/4n3/8/8/4R3/4R1K1 w - - 0 1")
        #expect(SEE.capture(from: Square("e2"), to: Square("e5"), in: map) == 3)
    }

    @Test func kingCannotRecaptureIntoDefence() throws {
        // Qxf7+: the king can't take back because the bishop on c4 defends f7.
        let map = try map("4k3/5p2/8/8/2B5/8/8/4KQ2 w - - 0 1")
        #expect(SEE.capture(from: Square("f1"), to: Square("f7"), in: map) == 1)
    }
}
