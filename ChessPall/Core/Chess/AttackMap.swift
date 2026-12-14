import ChessKit

/// Which pieces attack which squares. Pseudo-legal: pins and checks are ignored,
/// which is the usual trade-off for tactic detection and SEE.
/// Squares are indexed a1 = 0 … h8 = 63.
nonisolated struct AttackMap {

    private var board: [Piece?]

    init(_ position: Position) {
        board = Array(repeating: nil, count: 64)
        for piece in position.pieces { board[piece.square.rawValue] = piece }
    }

    func piece(at square: Square) -> Piece? { board[square.rawValue] }

    var pieces: [Piece] { board.compactMap { $0 } }

    /// Squares the piece on `square` attacks (sliders stop at the first piece, which is included).
    func attacks(from square: Square) -> [Square] {
        guard let piece = board[square.rawValue] else { return [] }
        let file = square.rawValue % 8, rank = square.rawValue / 8
        switch piece.kind {
        case .pawn:
            let dr = piece.color == .white ? 1 : -1
            return [(-1, dr), (1, dr)].compactMap { Self.square(file + $0.0, rank + $0.1) }
        case .knight:
            return Self.knightSteps.compactMap { Self.square(file + $0.0, rank + $0.1) }
        case .king:
            return Self.kingSteps.compactMap { Self.square(file + $0.0, rank + $0.1) }
        case .bishop: return rays(file, rank, Self.diagonals)
        case .rook: return rays(file, rank, Self.straights)
        case .queen: return rays(file, rank, Self.diagonals + Self.straights)
        }
    }

    /// Pieces of `color` attacking `target`, least valuable first.
    func attackers(of target: Square, by color: Piece.Color) -> [Piece] {
        board.compactMap { $0 }
            .filter { $0.color == color && attacks(from: $0.square).contains(target) }
            .sorted { SEE.value($0.kind) < SEE.value($1.kind) }
    }

    func isAttacked(_ square: Square, by color: Piece.Color) -> Bool {
        !attackers(of: square, by: color).isEmpty
    }

    /// Moves a piece without legality checks (captures whatever is on `to`).
    func moving(from: Square, to: Square) -> AttackMap {
        var copy = self
        guard var piece = copy.board[from.rawValue] else { return copy }
        copy.board[from.rawValue] = nil
        piece.square = to
        copy.board[to.rawValue] = piece
        return copy
    }

    /// For a bishop/rook/queen on `square`: the first two pieces on each of its lines.
    func lineups(from square: Square) -> [(front: Piece, back: Piece)] {
        guard let piece = board[square.rawValue] else { return [] }
        let directions: [(Int, Int)] = switch piece.kind {
        case .bishop: Self.diagonals
        case .rook: Self.straights
        case .queen: Self.diagonals + Self.straights
        default: []
        }
        let file = square.rawValue % 8, rank = square.rawValue / 8
        var result: [(front: Piece, back: Piece)] = []
        for (df, dr) in directions {
            var found: [Piece] = []
            var f = file + df, r = rank + dr
            while found.count < 2, let next = Self.square(f, r) {
                if let hit = board[next.rawValue] { found.append(hit) }
                f += df
                r += dr
            }
            if found.count == 2 { result.append((front: found[0], back: found[1])) }
        }
        return result
    }

    // MARK: Geometry

    private static let knightSteps = [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]
    private static let kingSteps = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    private static let diagonals = [(1, 1), (1, -1), (-1, 1), (-1, -1)]
    private static let straights = [(1, 0), (-1, 0), (0, 1), (0, -1)]

    private func rays(_ file: Int, _ rank: Int, _ directions: [(Int, Int)]) -> [Square] {
        var result: [Square] = []
        for (df, dr) in directions {
            var f = file + df, r = rank + dr
            while let square = Self.square(f, r) {
                result.append(square)
                if board[square.rawValue] != nil { break }
                f += df
                r += dr
            }
        }
        return result
    }

    static func square(_ file: Int, _ rank: Int) -> Square? {
        guard (0..<8).contains(file), (0..<8).contains(rank) else { return nil }
        return Square(rawValue: rank * 8 + file)
    }
}
