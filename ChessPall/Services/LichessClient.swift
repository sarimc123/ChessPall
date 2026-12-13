import Foundation

/// Lichess games export (NDJSON stream, one game per line).
actor LichessClient {

    nonisolated struct Game: Decodable, Sendable {
        let id: String
        let rated: Bool
        let speed: String
        let createdAt: Int64          // ms since 1970
        let status: String
        let players: Players
        let winner: String?
        let opening: Opening?
        let clock: Clock?
        let pgn: String?
    }
    nonisolated struct Players: Decodable, Sendable { let white: Side; let black: Side }
    nonisolated struct Side: Decodable, Sendable { let user: User?; let rating: Int? }
    nonisolated struct User: Decodable, Sendable { let name: String }
    nonisolated struct Opening: Decodable, Sendable { let name: String }
    nonisolated struct Clock: Decodable, Sendable { let initial: Int; let increment: Int }

    nonisolated enum ClientError: LocalizedError {
        case userNotFound(String), rateLimited, http(Int)

        var errorDescription: String? {
            switch self {
            case .userNotFound(let name): "Lichess user \"\(name)\" not found."
            case .rateLimited: "Lichess rate limit hit. Wait a minute and sync again."
            case .http(let code): "Lichess returned error \(code)."
            }
        }
    }

    /// All standard-chess games since `since` (exclusive), newest first.
    func games(for username: String, since: Date?) async throws -> [Game] {
        var components = URLComponents(string: "https://lichess.org/api/games/user/\(username.lowercased())")!
        var items: [URLQueryItem] = [
            .init(name: "clocks", value: "true"),
            .init(name: "evals", value: "true"),
            .init(name: "opening", value: "true"),
            .init(name: "accuracy", value: "true"),
            .init(name: "division", value: "true"),
            .init(name: "pgnInJson", value: "true"),
            .init(name: "perfType", value: "bullet,blitz,rapid,classical,correspondence")
        ]
        if let since {
            items.append(.init(name: "since", value: String(Int64(since.timeIntervalSince1970 * 1000) + 1)))
        }
        components.queryItems = items

        var request = URLRequest(url: components.url!)
        request.setValue("application/x-ndjson", forHTTPHeaderField: "Accept")

        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        switch (response as? HTTPURLResponse)?.statusCode ?? 0 {
        case 200: break
        case 404: throw ClientError.userNotFound(username)
        case 429: throw ClientError.rateLimited
        case let code: throw ClientError.http(code)
        }

        let decoder = JSONDecoder()
        var games: [Game] = []
        for try await line in bytes.lines {
            guard !line.isEmpty, let data = line.data(using: .utf8),
                  let game = try? decoder.decode(Game.self, from: data) else { continue }
            games.append(game)
        }
        return games
    }
}
