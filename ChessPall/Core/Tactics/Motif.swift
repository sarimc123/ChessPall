import ChessKit

/// Tactic patterns.
nonisolated enum Motif: String, Codable, Sendable, CaseIterable {
    case hangingPiece, fork, pin, skewer, discoveredAttack, mate, backRankMate
}

/// One detected tactic in a single move (or a mating line, for mates).
nonisolated struct TacticFinding: Codable, Sendable, Equatable {
    let motif: Motif
    let moveSAN: String
    let piece: String          // the piece doing it ("knight")
    let targets: [String]      // most valuable first ("king", "rook")
    var mateIn: Int? = nil     // mates only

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
        if motif == .hangingPiece {
            return kind == .missed ? "Missed winning a \(first): \(finding.moveSAN)"
                                   : "Hung a \(first): \(finding.moveSAN) wins it"
        }
        return "\(kind == .missed ? "Missed" : "Allowed") \(detail)"
    }

    /// Full sentence for the coach text. `actor` is "You" or "They".
    func sentence(actor: String) -> String {
        if motif == .hangingPiece {
            return kind == .missed ? "\(actor) missed winning a \(first) with \(finding.moveSAN)."
                                   : "It leaves a \(first) hanging: \(finding.moveSAN) wins it."
        }
        return kind == .missed ? "\(actor) missed \(detail)." : "It allows \(detail)."
    }

    private var first: String { finding.targets.first ?? "piece" }
    private var second: String { finding.targets.dropFirst().first ?? "piece" }

    /// Everything after the verb: "a fork: Nc7+ hits king and rook".
    private var detail: String {
        let f = finding
        switch f.motif {
        case .hangingPiece:
            return "a free \(first): \(f.moveSAN)"
        case .fork:
            return "a fork: \(f.moveSAN) hits \(f.targets.joined(separator: " and "))"
        case .pin:
            return f.piece == PinDetector.usesPin
                ? "a pin: the \(first) is pinned to the king, so \(f.moveSAN) works"
                : "a pin: \(f.moveSAN) pins the \(first) to the \(second)"
        case .skewer:
            return "a skewer: \(f.moveSAN) hits the \(first), then the \(second)"
        case .discoveredAttack:
            return first == "king" ? "a discovered check: \(f.moveSAN) uncovers the \(f.piece)"
                                   : "a discovered attack: \(f.moveSAN) uncovers the \(f.piece) on the \(first)"
        case .mate:
            return "mate in \(f.mateIn ?? 1): \(f.moveSAN)"
        case .backRankMate:
            return "a back-rank mate in \(f.mateIn ?? 1): \(f.moveSAN)"
        }
    }
}
