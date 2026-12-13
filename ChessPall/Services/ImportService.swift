
import Foundation
import SwiftData
import CryptoKit

/// Fetch → parse → dedupe → save. Network work happens inside the client actors.
@MainActor
final class ImportService {
    private let context: ModelContext
    private let chessCom = ChessComClient()
    private let lichess = LichessClient()
    private let defaults = UserDefaults.standard

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: Chess.com

    /// Returns the number of new games saved.
    func syncChessCom(username: String, email: String, progress: (String) -> Void) async throws -> Int {
        let user = username.lowercased()
        let doneKey = "chesscom.doneArchives.\(user)"
        var done = Set(defaults.stringArray(forKey: doneKey) ?? [])
        var existing = try existingIDs()

        progress("Chess.com: finding your monthly archives…")
        let archives = try await chessCom.archives(for: user, email: email)
        let todo = archives.reversed().filter { !done.contains($0.absoluteString) }   // newest first
        var added = 0

        for (i, archive) in todo.enumerated() {
            progress("Chess.com: month \(i + 1) of \(todo.count)…")
            let games = try await chessCom.games(in: archive, email: email)

            for game in games where (game.rules ?? "chess") == "chess" {
                guard let pgn = game.pgn else { continue }
                let id = "chesscom:" + (game.url.split(separator: "/").last.map(String.init) ?? game.url)
                guard !existing.contains(id) else { continue }

                let iAmWhite = game.white.username.lowercased() == user
                let result = game.white.result == "win" ? "1-0" : game.black.result == "win" ? "0-1" : "1/2-1/2"
                context.insert(GameRecord(
                    id: id, source: "chesscom", pgn: pgn,
                    white: game.white.username, black: game.black.username,
                    myColor: iAmWhite ? "white" : "black", result: result,
                    timeControl: game.timeControl, timeClass: game.timeClass,
                    rated: game.rated ?? false,
                    playedAt: Date(timeIntervalSince1970: TimeInterval(game.endTime)),
                    openingName: Self.openingName(fromECOUrl: PGNLoader.tags(in: pgn)["ECOUrl"]),
                    myRating: iAmWhite ? game.white.rating : game.black.rating,
                    oppRating: iAmWhite ? game.black.rating : game.white.rating))
                existing.insert(id)
                added += 1
            }
            try context.save()

            // Past months never change. The newest month can still get new games.
            if archive != archives.last {
                done.insert(archive.absoluteString)
                defaults.set(Array(done), forKey: doneKey)
            }
        }
        return added
    }

    // MARK: Lichess

    func syncLichess(username: String, progress: (String) -> Void) async throws -> Int {
        let user = username.lowercased()
        var existing = try existingIDs()
        let since = try latestLichessGameDate()

        progress(since == nil ? "Lichess: downloading all games (may take a few minutes)…"
                              : "Lichess: downloading new games…")
        let games = try await lichess.games(for: user, since: since)
        var added = 0

        for game in games where !["aborted", "noStart"].contains(game.status) {
            guard let pgn = game.pgn else { continue }
            let id = "lichess:" + game.id
            guard !existing.contains(id) else { continue }

            let whiteName = game.players.white.user?.name ?? "Lichess AI"
            let blackName = game.players.black.user?.name ?? "Lichess AI"
            let iAmWhite = whiteName.lowercased() == user
            let result = game.winner == "white" ? "1-0" : game.winner == "black" ? "0-1" : "1/2-1/2"
            let timeClass = switch game.speed {
                case "correspondence": "daily"
                case "ultraBullet": "bullet"
                default: game.speed
            }

            context.insert(GameRecord(
                id: id, source: "lichess", pgn: pgn,
                white: whiteName, black: blackName,
                myColor: iAmWhite ? "white" : "black", result: result,
                timeControl: game.clock.map { "\($0.initial)+\($0.increment)" } ?? "-",
                timeClass: timeClass, rated: game.rated,
                playedAt: Date(timeIntervalSince1970: TimeInterval(game.createdAt) / 1000),
                openingName: game.opening?.name,
                myRating: iAmWhite ? game.players.white.rating : game.players.black.rating,
                oppRating: iAmWhite ? game.players.black.rating : game.players.white.rating))
            existing.insert(id)
            added += 1
        }
        try context.save()
        return added
    }

    // MARK: Pasted / dropped PGN

    func addPasted(_ text: String, myNames: [String]) throws -> GameRecord {
        let pgn = text.trimmingCharacters(in: .whitespacesAndNewlines)
        _ = try PGNLoader.load(pgn)   // throws if unreadable

        let digest = SHA256.hash(data: Data(pgn.utf8)).map { String(format: "%02x", $0) }.joined()
        let target = "pgn:" + digest.prefix(16)
        var lookup = FetchDescriptor<GameRecord>(predicate: #Predicate { $0.id == target })
        lookup.fetchLimit = 1
        if let found = try context.fetch(lookup).first { return found }   // dedupe

        let tags = PGNLoader.tags(in: pgn)
        let white = tags["White"] ?? "White"
        let black = tags["Black"] ?? "Black"
        let names = Set(myNames.map { $0.lowercased() }.filter { !$0.isEmpty })
        let timeControl = tags["TimeControl"] ?? "-"

        let record = GameRecord(
            id: target, source: "pgn", pgn: pgn, white: white, black: black,
            myColor: names.contains(black.lowercased()) ? "black" : "white",
            result: tags["Result"] ?? "*",
            timeControl: timeControl, timeClass: Self.timeClass(for: timeControl),
            rated: false, playedAt: Self.date(from: tags) ?? .now,
            openingName: tags["Opening"], myRating: nil, oppRating: nil)
        context.insert(record)
        try context.save()
        return record
    }

    // MARK: Helpers

    private func existingIDs() throws -> Set<String> {
        Set(try context.fetch(FetchDescriptor<GameRecord>()).map(\.id))
    }

    private func latestLichessGameDate() throws -> Date? {
        var descriptor = FetchDescriptor<GameRecord>(
            predicate: #Predicate { $0.source == "lichess" },
            sortBy: [SortDescriptor(\.playedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first?.playedAt
    }

    /// "https://www.chess.com/openings/Sicilian-Defense-Najdorf" → "Sicilian Defense Najdorf"
    private static func openingName(fromECOUrl url: String?) -> String? {
        guard let url, let slug = url.split(separator: "/").last else { return nil }
        return slug.replacingOccurrences(of: "-", with: " ")
    }

    /// Lichess-style estimate: base + 40 × increment (seconds).
    private static func timeClass(for timeControl: String) -> String {
        if timeControl.contains("/") { return "daily" }
        let parts = timeControl.split(separator: "+").compactMap { Double($0) }
        guard let base = parts.first else { return "unknown" }
        let estimate = base + 40 * (parts.count > 1 ? parts[1] : 0)
        switch estimate {
        case ..<180: return "bullet"
        case ..<480: return "blitz"
        case ..<1500: return "rapid"
        default: return "classical"
        }
    }

    private static func date(from tags: [String: String]) -> Date? {
        guard let raw = tags["UTCDate"] ?? tags["Date"] else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy.MM.dd"
        formatter.timeZone = .gmt
        return formatter.date(from: raw)
    }
}
