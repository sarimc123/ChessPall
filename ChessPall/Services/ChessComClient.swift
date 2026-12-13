import Foundation

/// Chess.com Published-Data API. Requests go one at a time (actor) with backoff on 429.
actor ChessComClient {

    nonisolated struct Game: Decodable, Sendable {
        let url: String
        let pgn: String?
        let timeControl: String
        let timeClass: String
        let rated: Bool?
        let endTime: Int
        let rules: String?
        let white: Player
        let black: Player
    }

    nonisolated struct Player: Decodable, Sendable {
        let username: String
        let rating: Int?
        let result: String
    }

    nonisolated enum ClientError: LocalizedError {
        case missingEmail, userNotFound(String), http(Int)

        var errorDescription: String? {
            switch self {
            case .missingEmail: "Add a contact email in Settings (Chess.com asks for one)."
            case .userNotFound(let name): "Chess.com user \"\(name)\" not found."
            case .http(let code): "Chess.com returned error \(code)."
            }
        }
    }

    private nonisolated struct ArchivesResponse: Decodable { let archives: [URL] }
    private nonisolated struct GamesResponse: Decodable { let games: [Game] }

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    /// Monthly archive URLs, oldest first.
    func archives(for username: String, email: String) async throws -> [URL] {
        let url = URL(string: "https://api.chess.com/pub/player/\(username.lowercased())/games/archives")!
        let data = try await get(url, email: email, username: username)
        return try decoder.decode(ArchivesResponse.self, from: data).archives
    }

    func games(in archive: URL, email: String) async throws -> [Game] {
        let data = try await get(archive, email: email, username: "")
        return try decoder.decode(GamesResponse.self, from: data).games
    }

    private func get(_ url: URL, email: String, username: String) async throws -> Data {
        guard !email.isEmpty else { throw ClientError.missingEmail }
        var request = URLRequest(url: url)
        request.setValue("ChessPall/0.1 (personal app; contact: \(email))", forHTTPHeaderField: "User-Agent")

        for attempt in 0..<4 {
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            switch status {
            case 200: return data
            case 404: throw ClientError.userNotFound(username)
            case 429: try await Task.sleep(for: .seconds(2 << attempt))   // 2, 4, 8, 16 s
            default: throw ClientError.http(status)
            }
        }
        throw ClientError.http(429)
    }
}
