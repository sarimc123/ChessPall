import Foundation
import Observation
import SwiftData

/// Shared services for the whole app.
@MainActor
@Observable
final class AppEnvironment {
    let engine = UCIEngine()
    let analysisQueue: AnalysisQueue
    let insights: InsightsStore
    let sync: GameSync
    let navigator = AppNavigator()
    let puzzles = PuzzleStore()
    let tablebase = TablebaseClient()

    init(container: ModelContainer) {
        analysisQueue = AnalysisQueue(context: container.mainContext, engine: engine)
        insights = InsightsStore(context: container.mainContext)
        sync = GameSync(context: container.mainContext, queue: analysisQueue)
        // Load the opening book in the background so the first review doesn't wait for it.
        Task.detached(priority: .utility) { _ = BookDetector.shared }
    }
}
