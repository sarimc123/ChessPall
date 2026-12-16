import Foundation

/// One player's review summary.
nonisolated struct PlayerSummary: Sendable {
    var accuracy: Double?
    var counts: [MoveClass: Int] = [:]
    var phaseAccuracy: [GamePhase: Double] = [:]
    var time: TimeStats?
    var estimatedRating: Int?       // PerformanceEstimate, rough
}

nonisolated enum GameSummary {

    static func make(_ analysis: GameAnalysis, clock: ClockData?) -> (white: PlayerSummary, black: PlayerSummary) {
        (player(white: true, analysis, clock), player(white: false, analysis, clock))
    }

    private static func player(white: Bool, _ analysis: GameAnalysis, _ clock: ClockData?) -> PlayerSummary {
        let moves = analysis.plies.enumerated().filter { $0.element.moverIsWhite == white }
        var summary = PlayerSummary()
        summary.accuracy = Accuracy.game(moves.map(\.element.accuracy))
        for (_, ply) in moves {
            summary.counts[ply.classification, default: 0] += 1
        }
        for phase in GamePhase.allCases {
            let accuracies = moves
                .filter { PhaseDetector.phase(ofPly: $0.offset + 1, starts: analysis.phaseStartPlies) == phase }
                .map(\.element.accuracy)
            if let value = Accuracy.game(accuracies) { summary.phaseAccuracy[phase] = value }
        }
        summary.estimatedRating = PerformanceEstimate.estimate(analysis, white: white)
        summary.time = clock.map { ClockAnalyzer.stats($0, plies: analysis.plies, white: white) }
        return summary
    }
}
