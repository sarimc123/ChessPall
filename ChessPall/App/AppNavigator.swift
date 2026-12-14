import Foundation
import Observation

/// Sidebar selection + "open this game at this move" requests from Today / Progress.
@MainActor
@Observable
final class AppNavigator {
    var sidebar: SidebarItem? = .today
    var pendingJump: GameJump?

    func open(_ jump: GameJump) {
        pendingJump = jump
        sidebar = .games
    }
}
