import Foundation

/// One named line from openings.tsv (lichess-org/chess-openings, CC0).
nonisolated struct OpeningLine: Identifiable, Hashable, Sendable {
    let eco: String
    let name: String
    let pgn: String
    let sanMoves: [String]

    var id: String { name + "|" + pgn }
    var plyCount: Int { sanMoves.count }
    var family: String { String(name.split(separator: ":", maxSplits: 1).first ?? Substring(name)) }

    /// The part after the family name ("Najdorf Variation"), or nil for the family's main line.
    var variation: String? {
        let parts = name.split(separator: ":", maxSplits: 1)
        return parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespaces) : nil
    }

    /// "1. e4 c5 2. Nf3 d6" style, shortened to `plies`.
    func movesText(limit plies: Int = 99) -> String {
        sanMoves.prefix(plies).enumerated().map { i, san in i % 2 == 0 ? "\(i / 2 + 1). \(san)" : san }
            .joined(separator: " ") + (plies < plyCount ? " …" : "")
    }
}

/// A group of lines: a family from the file ("Sicilian Defense") or a curated guide.
nonisolated struct OpeningFamily: Identifiable, Hashable, Sendable {
    let name: String
    let asWhite: Bool
    let lines: [OpeningLine]          // shortest first
    let guide: OpeningGuide?

    var id: String { name }
    var mainLine: OpeningLine? { lines.first }
}

/// Every opening, loaded once from the bundle.
nonisolated enum OpeningLibrary {

    static let lines: [OpeningLine] = load()

    /// All families A–Z.
    static let families: [OpeningFamily] = {
        Dictionary(grouping: lines, by: \.family)
            .map { name, lines in
                OpeningFamily(name: name, asWhite: inferWhite(name), lines: sorted(lines), guide: nil)
            }
            .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }()

    /// The popular openings with a short guide, in guide order.
    static let featured: [OpeningFamily] = OpeningGuide.all.compactMap { guide in
        let matches = lines.filter { line in guide.match.contains { line.name.hasPrefix($0) } }
        guard !matches.isEmpty else { return nil }
        return OpeningFamily(name: guide.name, asWhite: guide.asWhite, lines: sorted(matches), guide: guide)
    }

    static func search(_ text: String, limit: Int = 120) -> [OpeningLine] {
        let query = text.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        return Array(lines.lazy.filter {
            $0.name.localizedCaseInsensitiveContains(query) || $0.eco.caseInsensitiveCompare(query) == .orderedSame
        }.prefix(limit))
    }

    // MARK: Loading

    /// Openings named "Defense" / "Countergambit" (or gambits accepted/declined) are Black's choice.
    static func inferWhite(_ family: String) -> Bool {
        let black = ["Defense", "Defence", "Countergambit", "Counter-Gambit", "Accepted", "Declined"]
        return !black.contains { family.contains($0) }
    }

    private static func sorted(_ lines: [OpeningLine]) -> [OpeningLine] {
        lines.sorted { ($0.plyCount, $0.name) < ($1.plyCount, $1.name) }
    }

    private static func load() -> [OpeningLine] {
        guard let url = Bundle.main.url(forResource: "openings", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").dropFirst().compactMap { row in
            let cols = row.split(separator: "\t", omittingEmptySubsequences: false)
            guard cols.count >= 3 else { return nil }
            let pgn = String(cols[2])
            let sans = pgn.split(separator: " ").filter { !$0.hasSuffix(".") }.map(String.init)
            guard !sans.isEmpty else { return nil }
            return OpeningLine(eco: String(cols[0]), name: String(cols[1]), pgn: pgn, sanMoves: sans)
        }
    }
}
