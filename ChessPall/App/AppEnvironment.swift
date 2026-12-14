import Foundation
import Observation
import SwiftData

/// Shared services for the whole app.
@MainActor
@Observable
final class AppEnvironment {
    let engine = UCIEngine()
    let analysisQueue: AnalysisQueue

    init(container: ModelContainer) {
        analysisQueue = AnalysisQueue(context: container.mainContext, engine: engine)
        // Load the opening book in the background so the first review doesn't wait for it.
        Task.detached(priority: .utility) { _ = BookDetector.shared }
    }
}
