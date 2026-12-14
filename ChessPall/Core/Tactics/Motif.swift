import ChessKit

/// Tactic patterns. Mate / back-rank come in M5c.
nonisolated enum Motif: String, Codable, Sendable, CaseIterable {
    case hangingPiece, fork, pin, skewer, discoveredAttack
}

/// One detected tactic in a single move.
nonisolated struct TacticFinding: Codable, Sendable, Equatable {
    let motif: Motif
    let moveSAN: String
    let piece: String          // the piece doing it ("knight")
    let targets: [String]      // most valuable first ("king", "rook")

    static func name(_ kind: Piece.Kind) -> String {
        switch kind {
        case .pawn: "pawn"
        case .knight: "knight"
        case .bishop: "bishop"
        case .rook: "rook"
        case .queen: "queen"
        case .king: "king"
        }
    }

    /// Targets sorted most valuable first, as names.
    static func names(_ pieces: [Piece]) -> [String] {
        pieces.sorted { SEE.value($0.kind) > SEE.value($1.kind) }.map { name($0.kind) }
    }
}

/// A tactic attached to an error: one the mover missed (best line) or allowed (opponent's best reply).
nonisolated struct MotifTag: Codable, Sendable, Equatable {
    enum Kind: String, Codable, Sendable { case missed, allowed }

    let kind: Kind
    let finding: TacticFinding

    init(_ kind: Kind, _ finding: TacticFinding) {
        self.kind = kind
        self.finding = finding
    }

    var motif: Motif { finding.motif }

    /// Short line for the coach bubble, e.g. "Allowed a fork: Nc7+ hits king and rook".
    var text: String {
        let f = finding
        let verb = kind == .missed ? "Missed" : "Allowed"
        let first = f.targets.first ?? "piece"
        let second = f.targets.dropFirst().first ?? "piece"
        switch f.motif {
        case .hangingPiece:
            return kind == .missed ? "Missed winning a \(first): \(f.moveSAN)" : "Hung a \(first): \(f.moveSAN) wins it"
        case .fork:
            return "\(verb) a fork: \(f.moveSAN) hits \(f.targets.joined(separator: " and "))"
        case .pin:
            return "\(verb) a pin: \(f.moveSAN) pins the \(first) to the \(second)"
        case .skewer:
            return "\(verb) a skewer: \(f.moveSAN) hits the \(first), then the \(second)"
        case .discoveredAttack:
            return first == "king"
                ? "\(verb) a discovered check: \(f.moveSAN) uncovers the \(f.piece)"
                : "\(verb) a discovered attack: \(f.moveSAN) uncovers the \(f.piece) on the \(first)"
        }
    }
}
