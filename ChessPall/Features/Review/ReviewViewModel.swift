import Foundation
import Observation
import ChessKit

@MainActor
@Observable
final class ReviewViewModel {
    private(set) var game: LoadedGame?
    private(set) var ply = 0
    var isFlipped = false
    var errorMessage: String?

    var position: Position { game?.positions[ply] ?? .standard }
    var lastMove: Move? {
        guard let game, ply > 0 else { return nil }
        return game.moves[ply - 1]
    }
    var plyCount: Int { game?.plyCount ?? 0 }
    var canGoBack: Bool { ply > 0 }
    var canGoForward: Bool { ply < plyCount }

    @discardableResult
    func load(pgn text: String) -> Bool {
        do {
            game = try PGNLoader.load(text)
            ply = 0
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func load(fileURL url: URL) {
        do {
            load(pgn: try String(contentsOf: url, encoding: .utf8))
        } catch {
            errorMessage = "Couldn't open \(url.lastPathComponent)."
        }
    }

    func next() { go(to: ply + 1) }
    func previous() { go(to: ply - 1) }
    func first() { go(to: 0) }
    func last() { go(to: plyCount) }
    func go(to newPly: Int) { ply = min(max(newPly, 0), plyCount) }
    func flip() { isFlipped.toggle() }
}
