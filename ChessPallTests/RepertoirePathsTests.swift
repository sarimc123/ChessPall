import Testing
import ChessKit
@testable import ChessPall

struct RepertoirePathsTests {

    private func key(after ucis: [String]) throws -> String {
        let steps = LineBuilder.play(ucis, from: .standard)
        try #require(steps.count == ucis.count)
        return Repertoire.key((steps.last?.position ?? .standard).fen)
    }

    /// White repertoire: 1. e4, and 2. Nf3 against both 1…e5 and 1…c5.
    private func choices() throws -> [String: String] {
        [Repertoire.key(Position.standard.fen): "e2e4",
         try key(after: ["e2e4", "e7e5"]): "g1f3",
         try key(after: ["e2e4", "c7c5"]): "g1f3"]
    }

    @Test func findsEveryChosenPosition() throws {
        let paths = RepertoirePaths.paths(choices: try choices(), asWhite: true)
        #expect(paths.count == 3)
        #expect(paths[Repertoire.key(Position.standard.fen)] == [])
        #expect(paths[try key(after: ["e2e4", "e7e5"])] == ["e2e4", "e7e5"])
        #expect(paths[try key(after: ["e2e4", "c7c5"])] == ["e2e4", "c7c5"])
    }

    @Test func opponentRepliesOnlyIntoTheRepertoire() throws {
        let afterE4 = try #require(LineBuilder.play(["e2e4"], from: .standard).last?.position)
        let replies = Set(RepertoirePaths.replies(in: afterE4, choices: try choices()).map(\.uci))
        #expect(replies == ["e7e5", "c7c5"])
    }

    @Test func allMovesFromStart() {
        #expect(BoardMoves.allMoves(in: .standard).count == 20)
    }

    @Test func sessionIncludesOpenings() {
        let steps = SessionBuilder.build(minutes: 20, dueCards: 0, focus: [], review: nil,
                                         puzzlesAvailable: true, dueOpenings: 9)
        #expect(steps.first == .openings(count: 4))
        #expect(steps.last == .puzzles(theme: nil, title: "Mixed", count: 16))
    }
}
