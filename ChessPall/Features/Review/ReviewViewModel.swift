import Foundation
import Observation
import SwiftData
import ChessKit

@MainActor
@Observable
final class ReviewViewModel {
    private(set) var game: LoadedGame?
    private(set) var analysis: GameAnalysis?
    private(set) var analysisProgress: (done: Int, total: Int)?
    private(set) var lastDuration: Double?
    private(set) var ply = 0
    var isFlipped = false
    var errorMessage: String?

    var position: Position { game?.positions[ply] ?? .standard }
    var lastMove: Move? {
        guard let game, ply > 0 else { return nil }
        return game.moves[ply - 1]
    }
    var plyCount: Int { game?.plyCount ?? 0 }
    var canGoBack: Bool { ply > 0 }
    var canGoForward: Bool { ply < plyCount }
    var isAnalyzing: Bool { analysisProgress != nil }

    /// Analysis of the move that led to the current position.
    var currentPly: PlyAnalysis? {
        guard let analysis, ply > 0, ply <= analysis.plies.count else { return nil }
        return analysis.plies[ply - 1]
    }

    // MARK: Loading

    func load(record: GameRecord) {
        load(pgn: record.pgn)
        if let data = record.analysisData,
           let saved = try? JSONDecoder().decode(GameAnalysis.self, from: data),
           saved.version == GameAnalysis.currentVersion,
           saved.plies.count == plyCount {
            analysis = saved
        }
    }

    @discardableResult
    func load(pgn text: String) -> Bool {
        do {
            game = try PGNLoader.load(text)
            ply = 0
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: Analysis

    func analyze(record: GameRecord, engine: UCIEngine) async {
        guard let game, !isAnalyzing else { return }
        analysisProgress = (0, game.positions.count)
        defer { analysisProgress = nil }

        let clock = ContinuousClock()
        let began = clock.now
        do {
            let result = try await GameAnalyzer(engine: engine).analyze(game) { done, total in
                await self.updateProgress(done, total)
            }
            let elapsed = clock.now - began
            lastDuration = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18

            analysis = result
            record.analysisData = try JSONEncoder().encode(result)
            record.analysisStatus = "done"
            let iAmWhite = record.myColor == "white"
            record.myAccuracy = iAmWhite ? result.whiteAccuracy : result.blackAccuracy
            record.oppAccuracy = iAmWhite ? result.blackAccuracy : result.whiteAccuracy
            try? record.modelContext?.save()
        } catch is CancellationError {
            // Left the game mid-analysis; nothing to save.
        } catch {
            record.analysisStatus = "failed"
            errorMessage = error.localizedDescription
        }
    }

    private func updateProgress(_ done: Int, _ total: Int) {
        analysisProgress = (done, total)
    }

    // MARK: Navigation

    func next() { go(to: ply + 1) }
    func previous() { go(to: ply - 1) }
    func first() { go(to: 0) }
    func last() { go(to: plyCount) }
    func go(to newPly: Int) { ply = min(max(newPly, 0), plyCount) }
    func flip() { isFlipped.toggle() }
}
