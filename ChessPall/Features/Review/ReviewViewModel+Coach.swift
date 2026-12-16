import Foundation
import ChessKit

/// Read-only views of the analysis: coach text, summary, clock series, key moments.
extension ReviewViewModel {

    // MARK: Coach, summary, clock

    var classes: [MoveClass] { analysis?.plies.map(\.classification) ?? [] }

    var moverIsWhite: [Bool] { game?.moves.map { $0.piece.color == .white } ?? [] }

    var timeSpent: [Double?] { clock?.spent ?? [] }

    /// Template coach text for the move that led to the current position.
    var coachText: String? {
        guard let analysis, let game, ply > 0, ply <= analysis.plies.count else { return nil }
        let facts = MoveFacts.make(plyIndex: ply - 1, analysis: analysis, game: game,
                                   myColorIsWhite: myColorIsWhite, clock: clock)
        return TemplateExplainer.text(for: facts)
    }

    var summary: (white: PlayerSummary, black: PlayerSummary)? {
        analysis.map { GameSummary.make($0, clock: clock) }
    }

    // MARK: Key moments

    var keyMoments: [Int] { analysis.map(KeyMoments.plies(in:)) ?? [] }

    var keyMomentText: String {
        let moments = keyMoments
        if let i = moments.firstIndex(of: ply) { return "Key moment \(i + 1) of \(moments.count)" }
        return "\(moments.count) key moments · ↑ ↓"
    }

    func nextKeyMoment() {
        if let target = keyMoments.first(where: { $0 > ply }) { go(to: target) }
    }

    func previousKeyMoment() {
        if let target = keyMoments.last(where: { $0 < ply }) { go(to: target) }
    }
}
