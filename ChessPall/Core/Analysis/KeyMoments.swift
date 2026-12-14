import Foundation

/// Plies worth looking at first.
nonisolated enum KeyMoments {

    /// Every mistake/blunder/miss/great/brilliant, plus the 3 biggest Win% swings (≥ 10).
    static func plies(in analysis: GameAnalysis) -> [Int] {
        var result = Set<Int>()
        for (i, ply) in analysis.plies.enumerated()
        where [.mistake, .blunder, .miss, .great, .brilliant].contains(ply.classification) {
            result.insert(i + 1)
        }
        let swings = analysis.plies.enumerated()
            .map { (ply: $0.offset + 1, swing: abs($0.element.winBefore - $0.element.winAfter)) }
            .filter { $0.swing >= 10 }
            .sorted { $0.swing > $1.swing }
            .prefix(3)
            .map(\.ply)
        result.formUnion(swings)
        return result.sorted()
    }
}
