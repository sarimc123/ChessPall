import Foundation
import SQLite3

/// Read-only access to puzzles.sqlite (built by Scripts/build_puzzle_db.py).
actor PuzzleStore {

    nonisolated enum StoreError: LocalizedError {
        case missing, failed(String)
        var errorDescription: String? {
            switch self {
            case .missing: "The puzzle database isn't installed yet. Run Scripts/build_puzzle_db.py."
            case .failed(let message): "Puzzle database error: \(message)"
            }
        }
    }

    nonisolated static let url = URL.applicationSupportDirectory
        .appending(path: "ChessPall", directoryHint: .isDirectory)
        .appending(path: "puzzles.sqlite")

    nonisolated static var isInstalled: Bool { FileManager.default.fileExists(atPath: url.path) }

    private var db: OpaquePointer?

    /// Random puzzles near `rating`, optionally of one Lichess theme. Skips `excluding`.
    /// Widens the rating window if there aren't enough.
    func puzzles(theme: String?, around rating: Int, excluding: Set<String>, count: Int) throws -> [Puzzle] {
        var found: [Puzzle] = []
        for spread in [100, 250, 500, 1_500] {
            let rows = try query(theme: theme, low: rating - spread, high: rating + spread,
                                 limit: count + excluding.count + 20)
            found = Array(rows.filter { !excluding.contains($0.id) }.prefix(count))
            if found.count == count { break }
        }
        return found
    }

    func totalCount() throws -> Int {
        let statement = try prepare("SELECT COUNT(*) FROM puzzles")
        defer { sqlite3_finalize(statement) }
        return sqlite3_step(statement) == SQLITE_ROW ? Int(sqlite3_column_int64(statement, 0)) : 0
    }

    // MARK: Private

    private func query(theme: String?, low: Int, high: Int, limit: Int) throws -> [Puzzle] {
        let sql = theme == nil
            ? "SELECT id, fen, moves, rating, themes FROM puzzles WHERE rating BETWEEN ?2 AND ?3 ORDER BY random() LIMIT ?4"
            : """
              SELECT p.id, p.fen, p.moves, p.rating, p.themes FROM puzzle_theme t
              JOIN puzzles p ON p.id = t.puzzle_id
              WHERE t.theme = ?1 AND t.rating BETWEEN ?2 AND ?3 ORDER BY random() LIMIT ?4
              """
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        if let theme { sqlite3_bind_text(statement, 1, theme, -1, Self.transient) }
        sqlite3_bind_int(statement, 2, Int32(low))
        sqlite3_bind_int(statement, 3, Int32(high))
        sqlite3_bind_int(statement, 4, Int32(limit))

        var result: [Puzzle] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            result.append(Puzzle(id: text(statement, 0), fen: text(statement, 1),
                                 moves: text(statement, 2).split(separator: " ").map(String.init),
                                 rating: Int(sqlite3_column_int(statement, 3)),
                                 themes: text(statement, 4).split(separator: " ").map(String.init)))
        }
        return result
    }

    private func prepare(_ sql: String) throws -> OpaquePointer? {
        try open()
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw StoreError.failed(String(cString: sqlite3_errmsg(db)))
        }
        return statement
    }

    private func open() throws {
        guard db == nil else { return }
        guard Self.isInstalled else { throw StoreError.missing }
        guard sqlite3_open_v2(Self.url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            let message = db.map { String(cString: sqlite3_errmsg($0)) } ?? "can't open"
            sqlite3_close(db)
            db = nil
            throw StoreError.failed(message)
        }
    }

    private func text(_ statement: OpaquePointer?, _ column: Int32) -> String {
        sqlite3_column_text(statement, column).map { String(cString: $0) } ?? ""
    }

    nonisolated(unsafe) private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
}
