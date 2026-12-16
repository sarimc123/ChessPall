import Foundation

/// Lichess tablebase answer (≤ 7 pieces). `category` is for the side to move;
/// each move's category is for the side to move AFTER that move. Moves come best first.
nonisolated struct TablebaseResult: Decodable, Sendable {
    struct Move: Decodable, Sendable {
        let uci: String
        let san: String
        let category: String
        let dtm: Int?
        let dtz: Int?
    }

    let category: String
    let dtm: Int?
    let dtz: Int?
    let checkmate: Bool?
    let stalemate: Bool?
    let moves: [Move]
}

/// GET https://tablebase.lichess.ovh/standard?fen=… with a small cache.
actor TablebaseClient {
    nonisolated enum TablebaseError: Error { case tooManyPieces, badResponse }

    private var cache: [String: TablebaseResult] = [:]

    func probe(fen: String) async throws -> TablebaseResult {
        if let hit = cache[fen] { return hit }
        let board = fen.split(separator: " ").first ?? ""
        guard board.filter(\.isLetter).count <= 7 else { throw TablebaseError.tooManyPieces }
        var components = URLComponents(string: "https://tablebase.lichess.ovh/standard")!
        components.queryItems = [URLQueryItem(name: "fen", value: fen)]
        var request = URLRequest(url: components.url!)
        request.timeoutInterval = 8
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw TablebaseError.badResponse }
        let result = try JSONDecoder().decode(TablebaseResult.self, from: data)
        cache[fen] = result
        return result
    }
}
