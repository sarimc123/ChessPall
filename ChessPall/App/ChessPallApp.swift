import SwiftUI
import SwiftData

@main
struct ChessPallApp: App {
    private let container: ModelContainer
    @State private var environment: AppEnvironment

    init() {
        // If Stockfish ever dies, writing to its pipe must not crash the app.
        signal(SIGPIPE, SIG_IGN)
        let container = Self.makeContainer()
        self.container = container
        _environment = State(initialValue: AppEnvironment(container: container))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(environment)
        }
        .modelContainer(container)
        .defaultSize(width: 1300, height: 850)
    }

    /// Database lives in ~/Library/Application Support/ChessPall/ (outside the git repo).
    private static func makeContainer() -> ModelContainer {
        let folder = URL.applicationSupportDirectory.appending(path: "ChessPall", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let config = ModelConfiguration(url: folder.appending(path: "ChessPall.store"))
        do {
            return try ModelContainer(for: GameRecord.self, TrainingPlan.self, PuzzleAttempt.self, MistakeCard.self, SessionLog.self, RepertoireChoice.self, EndgameProgress.self, OpeningStudy.self, configurations: config)
        } catch {
            fatalError("Could not open the database: \(error)")
        }
    }
}
