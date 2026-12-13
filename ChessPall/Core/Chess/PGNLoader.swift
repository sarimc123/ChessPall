import Foundation
import ChessKit

/// Turns pasted PGN text into a LoadedGame (main line only).
nonisolated enum PGNLoader {

    nonisolated enum LoadError: LocalizedError {
        case empty
        case invalid(String)
        case noMoves

        var errorDescription: String? {
            switch self {
            case .empty: "Paste a PGN first."
            case .invalid(let detail): "Couldn't read that PGN (\(detail))."
            case .noMoves: "That PGN has no moves."
            }
        }
    }

    static func load(_ text: String) throws -> LoadedGame {
        let pgn = strippingResult(firstGame(in: normalized(text)))
        guard !pgn.isEmpty else { throw LoadError.empty }

        let game: Game
        do {
            game = try Game(pgn: pgn)
        } catch {
            throw LoadError.invalid(String(describing: error))
        }

        let tree = game.moves
        let indices = tree.history(for: tree.endIndex)   // main line only
        guard !indices.isEmpty else { throw LoadError.noMoves }
        guard let start = game.positions[game.startingIndex] else {
            throw LoadError.invalid("missing start position")
        }

        var positions = [start]
        var moves: [Move] = []
        for index in indices {
            guard let move = tree[index], let position = game.positions[index] else {
                throw LoadError.invalid("broken move \(index.number)")
            }
            moves.append(move)
            positions.append(position)
        }

        return LoadedGame(white: game.tags.white, black: game.tags.black,
                          result: game.tags.result, positions: positions,
                          moves: moves, indices: indices)
    }

    /// Reads `[Key "Value"]` header tags without parsing the moves.
    static func tags(in text: String) -> [String: String] {
        var tags: [String: String] = [:]
        for match in text.matches(of: #/\[(\w+)\s+"([^"]*)"\]/#) {
            let key = String(match.1)
            if tags[key] == nil { tags[key] = String(match.2) }
        }
        return tags
    }

    /// Unifies line endings and collapses repeated blank lines
    /// (ChessKit rejects more than one blank line between tags and moves).
    private static func normalized(_ text: String) -> String {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .replacingOccurrences(of: #"\n[ \t]*\n\s*"#, with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// If several games are pasted, keep only the first.
    private static func firstGame(in text: String) -> String {
        guard let first = text.range(of: "[Event "),
              let second = text.range(of: "[Event ", range: first.upperBound..<text.endIndex)
        else { return text }
        return String(text[..<second.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Removes the trailing "1-0" / "0-1" / "1/2-1/2" / "*" token.
    /// The Result tag already has it, and the parser can misread it as a move.
    private static func strippingResult(_ pgn: String) -> String {
        pgn.replacingOccurrences(of: #"(^|\s+)(1-0|0-1|1/2-1/2|\*)$"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
