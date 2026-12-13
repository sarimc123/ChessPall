import SwiftUI
import SwiftData

@main
struct ChessPallApp: App {
    /// Database lives in ~/Library/Application Support/ChessPall/ (outside the git repo).
    let container: ModelContainer = {
        let folder = URL.applicationSupportDirectory.appending(path: "ChessPall", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let config = ModelConfiguration(url: folder.appending(path: "ChessPall.store"))
        do {
            return try ModelContainer(for: GameRecord.self, configurations: config)
        } catch {
            fatalError("Could not open the database: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
        .defaultSize(width: 1300, height: 800)
    }
}
