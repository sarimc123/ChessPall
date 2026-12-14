import Foundation
import ChessKit

/// Per-move clock readings for one game.
nonisolated struct ClockData: Sendable {
    let base: Double
    let increment: Double
    let clockAfter: [Double?]   // per ply
    let spent: [Double?]        // per ply
}

/// Time-management numbers for one player.
nonisolated struct TimeStats: Sendable {
    let averageSeconds: Double?
    let lowTimeMoves: Int        // played with < 10% of the starting time left
    let errorsInLowTime: Int
    let fastErrors: Int          // mistake / blunder / miss in under 2 s
}

nonisolated enum ClockAnalyzer {

    /// Reads [%clk] comments. Returns nil for daily games or PGNs without clocks.
    static func analyze(_ game: LoadedGame, timeControl: String) -> ClockData? {
        guard let control = ClockParser.timeControl(timeControl) else { return nil }
        let clocks = game.moves.map { ClockParser.seconds(in: $0.comment) }
        guard clocks.contains(where: { $0 != nil }) else { return nil }

        var spent: [Double?] = []
        var lastWhite = control.base
        var lastBlack = control.base
        for (i, move) in game.moves.enumerated() {
            guard let now = clocks[i] else {
                spent.append(nil)
                continue
            }
            if move.piece.color == .white {
                spent.append(max(0, lastWhite - now + control.increment))
                lastWhite = now
            } else {
                spent.append(max(0, lastBlack - now + control.increment))
                lastBlack = now
            }
        }
        return ClockData(base: control.base, increment: control.increment, clockAfter: clocks, spent: spent)
    }

    static func stats(_ clock: ClockData, plies: [PlyAnalysis], white: Bool) -> TimeStats {
        var times: [Double] = []
        var lowTime = 0
        var lowTimeErrors = 0
        var fast = 0
        for (i, ply) in plies.enumerated() where ply.moverIsWhite == white && i < clock.spent.count {
            let isError = [.mistake, .blunder, .miss].contains(ply.classification)
            if let spent = clock.spent[i] {
                times.append(spent)
                if isError && spent < 2 { fast += 1 }
            }
            if let left = clock.clockAfter[i], left < clock.base * 0.1 {
                lowTime += 1
                if isError { lowTimeErrors += 1 }
            }
        }
        let average = times.isEmpty ? nil : times.reduce(0, +) / Double(times.count)
        return TimeStats(averageSeconds: average, lowTimeMoves: lowTime,
                         errorsInLowTime: lowTimeErrors, fastErrors: fast)
    }
}
