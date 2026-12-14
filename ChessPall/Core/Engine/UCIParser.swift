import Foundation

/// Parses Stockfish's UCI output lines.
nonisolated enum UCIParser {

    nonisolated struct Info: Sendable {
        var depth: Int?
        var multipv = 1
        var score: EngineScore?      // side-to-move POV (as Stockfish reports it)
        var isBound = false          // lowerbound/upperbound = not a final score
        var pv: [String] = []
    }

    /// Parses an "info …" line. Returns nil for non-info lines and "info string" messages.
    static func info(_ line: String) -> Info? {
        let t = line.split(separator: " ").map(String.init)
        guard t.first == "info" else { return nil }

        func int(at i: Int) -> Int? { i < t.count ? Int(t[i]) : nil }

        var info = Info()
        var i = 1
        while i < t.count {
            switch t[i] {
            case "string":
                return nil
            case "depth":
                info.depth = int(at: i + 1)
                i += 2
            case "multipv":
                info.multipv = int(at: i + 1) ?? 1
                i += 2
            case "score":
                if i + 2 < t.count, let value = Int(t[i + 2]) {
                    info.score = t[i + 1] == "mate" ? .mate(value) : .cp(value)
                }
                i += 3
                if i < t.count, t[i] == "lowerbound" || t[i] == "upperbound" {
                    info.isBound = true
                    i += 1
                }
            case "pv":
                info.pv = Array(t[(i + 1)...])
                i = t.count
            default:
                i += 1
            }
        }
        return info
    }

    /// "bestmove e2e4 ponder e7e5" → "e2e4". Returns nil for "(none)".
    static func bestMove(_ line: String) -> String? {
        let t = line.split(separator: " ").map(String.init)
        guard t.first == "bestmove", t.count > 1, t[1] != "(none)" else { return nil }
        return t[1]
    }
}
