import Foundation
import Observation

@MainActor
@Observable
final class SettingsViewModel {
    private(set) var engineStatus: String?
    private(set) var isTesting = false

    /// Starts Stockfish and searches the starting position to depth 18.
    func testEngine(_ engine: UCIEngine) async {
        isTesting = true
        defer { isTesting = false }
        engineStatus = "Starting Stockfish…"

        do {
            let name = try await engine.start()
            let fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
            let clock = ContinuousClock()
            let began = clock.now
            let lines = try await engine.analyze(fen: fen, depth: 18, multiPV: 2)
            let elapsed = clock.now - began
            let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18

            guard let best = lines.first else {
                engineStatus = "\(name) started, but returned no lines."
                return
            }
            engineStatus = "\(name) ✓  Best: \(best.pv.first ?? "?") (\(best.score.text)), "
                + "\(lines.count) lines, depth 18 in \(String(format: "%.2f", seconds))s"
        } catch {
            engineStatus = error.localizedDescription
        }
    }
}
