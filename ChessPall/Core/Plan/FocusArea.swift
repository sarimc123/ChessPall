import Foundation

/// One weakness. Rates are "per 100 of your moves" (phases: Win% lost per move). Lower is better.
nonisolated struct FocusArea: Codable, Sendable, Identifiable, Hashable {
    enum Kind: String, Codable, Sendable { case tactic, phase, time, opening, conversion }
    enum Trend: Sendable { case improving, steady, worse, unknown }

    let key: String              // "allowed.fork", "phase.endgame", "time", "opening.Sicilian Defense.white", "conversion"
    let kind: Kind
    let title: String
    let detail: String
    let impact: Double           // Win% lost per 100 of your moves (recent games count more)
    let rateBefore: Double?      // older half of the games
    let rateNow: Double?         // newer half
    let examples: [GameJump]     // newest first
    let theme: String?           // Lichess puzzle theme for M7

    var id: String { key }

    /// Lichess puzzle theme to train this area (plain "mate" → mateIn2). nil = no puzzles (time trouble).
    var puzzleTheme: String? { theme.map { $0 == "mate" ? "mateIn2" : $0 } }

    var trend: Trend {
        guard let before = rateBefore, let now = rateNow else { return .unknown }
        if now < before * 0.85 { return .improving }
        if now > before * 1.15 + 0.01 { return .worse }
        return .steady
    }

    /// Readable name for a tag key like "allowed.fork".
    static func tacticTitle(_ key: String) -> String {
        switch key {
        case "allowed.hangingPiece": "Hanging pieces"
        case "missed.hangingPiece": "Missing free material"
        case "allowed.fork": "Allowing forks"
        case "missed.fork": "Missing forks"
        case "allowed.pin": "Walking into pins"
        case "missed.pin": "Missing pins"
        case "allowed.skewer": "Allowing skewers"
        case "missed.skewer": "Missing skewers"
        case "allowed.discoveredAttack": "Allowing discovered attacks"
        case "missed.discoveredAttack": "Missing discovered attacks"
        case "allowed.mate": "Allowing mates"
        case "missed.mate": "Missing mates"
        case "allowed.backRankMate": "Back-rank weakness"
        case "missed.backRankMate": "Missing back-rank mates"
        default: key
        }
    }
}
