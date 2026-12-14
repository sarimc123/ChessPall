import Foundation
import Observation
import SwiftData

/// Analyzes games in the background, newest first (only the newest 100 games).
@MainActor
@Observable
final class AnalysisQueue {
    static let gameLimit = 100

    private(set) var isRunning = false
    private(set) var isPaused = false
    private(set) var remaining = 0

    private let context: ModelContext
    private let engine: UCIEngine
    private var task: Task<Void, Never>?

    init(context: ModelContext, engine: UCIEngine) {
        self.context = context
        self.engine = engine
        resetInterrupted()
    }

    func start() {
        guard task == nil, !isPaused else { return }
        task = Task { await run() }
    }

    func pause() {
        isPaused = true
        task?.cancel()
    }

    func resume() {
        isPaused = false
        start()
    }

    // MARK: Private

    private func run() async {
        isRunning = true
        defer {
            isRunning = false
            task = nil
        }
        while !Task.isCancelled, let record = nextGame() {
            await analyze(record)
        }
    }

    private func nextGame() -> GameRecord? {
        var descriptor = FetchDescriptor<GameRecord>(sortBy: [SortDescriptor(\.playedAt, order: .reverse)])
        descriptor.fetchLimit = Self.gameLimit
        let pending = ((try? context.fetch(descriptor)) ?? []).filter { $0.analysisStatus == "none" }
        remaining = pending.count
        return pending.first
    }

    private func analyze(_ record: GameRecord) async {
        guard let game = try? PGNLoader.load(record.pgn) else {
            record.analysisStatus = "failed"
            try? context.save()
            return
        }
        record.analysisStatus = "running"
        do {
            let result = try await GameAnalyzer(engine: engine).analyze(game) { _, _ in }
            try record.store(result)
        } catch is CancellationError {
            record.analysisStatus = "none"
        } catch {
            record.analysisStatus = "failed"
        }
        try? context.save()
    }

    /// If the app quit mid-analysis, put those games back in the queue.
    private func resetInterrupted() {
        let descriptor = FetchDescriptor<GameRecord>(predicate: #Predicate { $0.analysisStatus == "running" })
        for record in (try? context.fetch(descriptor)) ?? [] {
            record.analysisStatus = "none"
        }
        try? context.save()
    }
}
