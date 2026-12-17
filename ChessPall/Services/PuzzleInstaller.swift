import Foundation

/// Downloads the prebuilt puzzle database from the latest GitHub release and puts it where PuzzleStore
/// looks for it. Lets people who downloaded the app skip Terminal. (Developers can still run
/// Scripts/build_puzzle_db.py.)
nonisolated enum PuzzleInstaller {
    static let downloadURL = URL(string: "https://github.com/sarimc123/ChessPall/releases/latest/download/puzzles.sqlite.zip")!

    enum InstallError: LocalizedError {
        case badResponse(Int)
        case unzipFailed
        var errorDescription: String? {
            switch self {
            case .badResponse(let code): "Download failed (HTTP \(code)). Check your internet connection and try again."
            case .unzipFailed: "The download couldn't be unpacked. Try again."
            }
        }
    }

    static func install() async throws {
        let (zip, response) = try await URLSession.shared.download(from: downloadURL)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw InstallError.badResponse(http.statusCode)
        }
        let fm = FileManager.default
        let work = fm.temporaryDirectory.appending(path: "chesspall-puzzles-\(UUID().uuidString)")
        try fm.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: work) }

        // ditto ships with macOS and unzips archives made with `ditto -c -k`.
        let unzip = Process()
        unzip.executableURL = URL(filePath: "/usr/bin/ditto")
        unzip.arguments = ["-x", "-k", zip.path, work.path]
        try unzip.run()
        unzip.waitUntilExit()
        let unpacked = work.appending(path: "puzzles.sqlite")
        guard unzip.terminationStatus == 0, fm.fileExists(atPath: unpacked.path) else { throw InstallError.unzipFailed }

        try fm.createDirectory(at: PuzzleStore.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fm.fileExists(atPath: PuzzleStore.url.path) { try fm.removeItem(at: PuzzleStore.url) }
        try fm.moveItem(at: unpacked, to: PuzzleStore.url)
    }
}
