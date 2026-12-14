import Foundation
import ChessKit

/// Known opening positions from lichess-org/chess-openings (CC0), bundled as openings.tsv.
/// Also knows which theory moves lead on from each position.
nonisolated final class BookDetector: Sendable {
    static let shared = BookDetector()

    private let positions: Set<String>
    private let names: [String: String]
    private let next: [String: [String: Int]]     // position key → UCI move → how many named lines use it

    private init() {
        guard let url = Bundle.main.url(forResource: "openings", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            positions = []
            names = [:]
            next = [:]
            return
        }
        var positions = Set<String>()
        var names: [String: String] = [:]
        var next: [String: [String: Int]] = [:]
        for row in text.split(separator: "\n").dropFirst() {
            let columns = row.split(separator: "\t", omittingEmptySubsequences: false)
            guard columns.count >= 3, let game = try? Game(pgn: String(columns[2])),
                  var previous = game.positions[game.startingIndex] else { continue }
            let tree = game.moves
            let indices = tree.history(for: tree.endIndex)
            for index in indices {
                guard let position = game.positions[index] else { continue }
                if let move = tree[index] { next[Self.key(previous), default: [:]][move.lan, default: 0] += 1 }
                positions.insert(Self.key(position))
                previous = position
            }
            if let last = indices.last, let position = game.positions[last] {
                names[Self.key(position)] = String(columns[1])
            }
        }
        self.positions = positions
        self.names = names
        self.next = next
    }

    var isLoaded: Bool { !positions.isEmpty }

    func contains(_ position: Position) -> Bool {
        positions.contains(Self.key(position))
    }

    func name(for position: Position) -> String? {
        names[Self.key(position)]
    }

    /// Theory moves (UCI) from this position, most common in the book first.
    func moves(from position: Position) -> [String] {
        (next[Self.key(position)] ?? [:]).sorted { $0.value > $1.value }.map(\.key)
    }

    /// Board + side to move + castling + en passant (ignores move counters).
    private static func key(_ position: Position) -> String {
        position.fen.split(separator: " ").prefix(4).joined(separator: " ")
    }
}
