import Foundation
import ChessKit

/// Known opening positions from lichess-org/chess-openings (CC0), bundled as openings.tsv.
nonisolated final class BookDetector: Sendable {
    static let shared = BookDetector()

    private let positions: Set<String>
    private let names: [String: String]

    private init() {
        guard let url = Bundle.main.url(forResource: "openings", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            positions = []
            names = [:]
            return
        }
        var positions = Set<String>()
        var names: [String: String] = [:]
        for row in text.split(separator: "\n").dropFirst() {
            let columns = row.split(separator: "\t", omittingEmptySubsequences: false)
            guard columns.count >= 3, let game = try? Game(pgn: String(columns[2])) else { continue }
            let tree = game.moves
            let indices = tree.history(for: tree.endIndex)
            for index in indices {
                if let position = game.positions[index] { positions.insert(Self.key(position)) }
            }
            if let last = indices.last, let position = game.positions[last] {
                names[Self.key(position)] = String(columns[1])
            }
        }
        self.positions = positions
        self.names = names
    }

    var isLoaded: Bool { !positions.isEmpty }

    func contains(_ position: Position) -> Bool {
        positions.contains(Self.key(position))
    }

    func name(for position: Position) -> String? {
        names[Self.key(position)]
    }

    /// Board + side to move + castling + en passant (ignores move counters).
    private static func key(_ position: Position) -> String {
        position.fen.split(separator: " ").prefix(4).joined(separator: " ")
    }
}
