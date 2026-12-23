import Foundation
import Observation

/// Sidebar selection + requests from one screen to open something on another.
@MainActor
@Observable
final class AppNavigator {

    /// What Today / Progress can ask the Train tab to start.
    enum TrainRequest: Equatable {
        case session
        case puzzles(theme: String?, title: String)
        case mistakes(tag: String?)
        case openings
        case openingDrill
        case endgames
        case learn
        case openingLibrary
    }

    var sidebar: SidebarItem? = .today
    var pendingJump: GameJump?
    var pendingTrain: TrainRequest?

    func open(_ jump: GameJump) {
        pendingJump = jump
        sidebar = .games
    }

    func train(_ request: TrainRequest) {
        pendingTrain = request
        sidebar = .train
    }
}
