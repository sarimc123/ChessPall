import Foundation

/// One line from the engine (MultiPV entry).
nonisolated struct EngineLine: Sendable, Equatable {
    let multipv: Int          // 1 = best line, 2 = second best…
    let depth: Int
    let score: EngineScore    // White POV
    let pv: [String]          // moves in UCI format, e.g. ["e2e4", "e7e5"]
}
