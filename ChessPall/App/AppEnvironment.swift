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
    }
}
