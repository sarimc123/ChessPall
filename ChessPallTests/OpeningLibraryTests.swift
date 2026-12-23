import Testing
import ChessKit
@testable import ChessPall

struct OpeningLibraryTests {

    @Test func loadsEveryLine() {
        #expect(OpeningLibrary.lines.count > 3000)
        #expect(OpeningLibrary.families.count > 100)
    }

    @Test func everyGuideFindsItsLines() {
        #expect(OpeningLibrary.featured.count == OpeningGuide.all.count)
        #expect(OpeningLibrary.featured.allSatisfy { !$0.lines.isEmpty })
    }

    @Test func mainLineIsShortest() throws {
        let sicilian = try #require(OpeningLibrary.featured.first { $0.name == "Sicilian Defense" })
        #expect(sicilian.mainLine?.sanMoves == ["e4", "c5"])
        #expect(!sicilian.asWhite)
    }

    @Test func sideFromName() {
        #expect(!OpeningLibrary.inferWhite("French Defense"))
        #expect(!OpeningLibrary.inferWhite("King's Gambit Accepted"))
        #expect(OpeningLibrary.inferWhite("Bird Opening"))
    }

    @Test func linesParseAsGames() throws {
        for line in OpeningLibrary.lines.prefix(300) {
            let game = try PGNLoader.load(line.pgn)
            #expect(game.plyCount == line.plyCount, "\(line.name)")
        }
    }

    @Test func search() {
        #expect(OpeningLibrary.search("najdorf").contains { $0.name.contains("Najdorf") })
        #expect(OpeningLibrary.search("B90").allSatisfy { $0.eco == "B90" || $0.name.contains("B90") })
    }
}
