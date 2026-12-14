import Foundation
import Observation

/// Shared services for the whole app (one engine for everything).
@MainActor
@Observable
final class AppEnvironment {
    let engine = UCIEngine()
}
