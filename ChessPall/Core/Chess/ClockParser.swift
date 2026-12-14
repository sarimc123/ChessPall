import Foundation

/// Reads clock comments and time controls from PGNs.
nonisolated enum ClockParser {

    /// "[%clk 0:04:58.3]" → 298.3 seconds.
    static func seconds(in comment: String) -> Double? {
        guard let match = comment.firstMatch(of: #/\[%clk\s+(\d+):(\d+):(\d+(?:\.\d+)?)\]/#),
              let hours = Double(match.1), let minutes = Double(match.2), let seconds = Double(match.3)
        else { return nil }
        return hours * 3600 + minutes * 60 + seconds
    }

    /// "300+2" → (300, 2). Daily ("1/86400") or "-" → nil.
    static func timeControl(_ text: String) -> (base: Double, increment: Double)? {
        guard !text.contains("/") else { return nil }
        let parts = text.split(separator: "+").compactMap { Double($0) }
        guard let base = parts.first else { return nil }
        return (base, parts.count > 1 ? parts[1] : 0)
    }
}
