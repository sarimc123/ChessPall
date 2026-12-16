import Foundation

extension ReviewViewModel {
    /// A player's clock after the game position on the board (start time before their first move).
    func clockSeconds(white: Bool) -> Double? {
        guard let clock else { return nil }
        let movers = moverIsWhite
        var i = min(ply, clock.clockAfter.count) - 1
        while i >= 0 {
            if i < movers.count, movers[i] == white, let seconds = clock.clockAfter[i] { return seconds }
            i -= 1
        }
        return clock.base
    }
}
