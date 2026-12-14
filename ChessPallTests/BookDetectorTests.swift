import Testing
@testable import ChessPall

struct BookDetectorTests {

    @Test func knowsCommonOpenings() throws {
        let book = BookDetector.shared
        try #require(book.isLoaded, "openings.tsv missing: run Scripts/fetch_openings.sh")
        let game = try PGNLoader.load("1. e4 e5 2. Nf3 Nc6 3. Bb5")
        #expect(book.contains(game.positions[1]))
        #expect(book.contains(game.positions[5]))
        #expect(book.name(for: game.positions[5])?.contains("Ruy Lopez") == true)
    }

    @Test func oddMovesAreNotBook() throws {
        let game = try PGNLoader.load("1. a4 h5 2. Ra3 Rh6 3. Rg3")
        #expect(!BookDetector.shared.contains(game.positions[5]))
    }
}
