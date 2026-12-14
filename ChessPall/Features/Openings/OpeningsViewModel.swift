import Foundation
import Observation
import SwiftData
import ChessKit

/// Browses your repertoire tree (built off the main thread from saved analyses).
@MainActor
@Observable
final class OpeningsViewModel {
    var asWhite = true {
        didSet { path = [] }
    }
    private(set) var white: Repertoire?
    private(set) var black: Repertoire?
    private(set) var isLoading = false
    private(set) var path: [RepertoireMove] = []     // moves from the start to the current position
    private(set) var highlighted: String?            // move UCI to point at (from a problem jump)

    var repertoire: Repertoire? { asWhite ? white : black }

    var node: RepertoireNode? {
        guard let repertoire else { return nil }
        let key = path.last?.childKey ?? repertoire.rootKey
        return key.flatMap { repertoire.nodes[$0] }
    }

    var position: Position { node.flatMap { Position(fen: $0.fen) } ?? .standard }

    /// The last move on the path, replayed from the position before it (for the highlight).
    var lastMove: Move? {
        guard let last = path.last, let repertoire else { return nil }
        let parentKey = path.count >= 2 ? path[path.count - 2].childKey : repertoire.rootKey
        guard let parent = parentKey.flatMap({ repertoire.nodes[$0] }), let start = Position(fen: parent.fen) else { return nil }
        return BoardMoves.play(uci: last.uci, in: start)?.move
    }

    /// Name of the deepest known opening position on the path.
    var openingName: String? { BookDetector.shared.name(for: position) ?? lastKnownName }
    private var lastKnownName: String?

    // MARK: Loading

    func load(_ context: ModelContext) async {
        guard white == nil, !isLoading else { return }
        isLoading = true
        let descriptor = FetchDescriptor<GameRecord>(predicate: #Predicate { $0.analysisStatus == "done" })
        let inputs = ((try? context.fetch(descriptor)) ?? []).compactMap { record -> (String, Data, Bool, Double)? in
            record.analysisData.map { (record.id, $0, record.myColor == "white", record.myScore) }
        }
        let built = await Task.detached(priority: .userInitiated) {
            let games = inputs.compactMap { input -> RepertoireGame? in
                let (id, data, white, score) = input
                guard let analysis = try? JSONDecoder().decode(GameAnalysis.self, from: data) else { return nil }
                return RepertoireGame(id: id, myColorIsWhite: white, score: score,
                                      plies: Array(analysis.plies.prefix(Repertoire.depth)),
                                      bookPlies: analysis.bookPlies ?? 0)
            }
            return (Repertoire.build(games, asWhite: true), Repertoire.build(games, asWhite: false))
        }.value
        white = built.0
        black = built.1
        isLoading = false
    }

    // MARK: Navigation

    func choose(_ move: RepertoireMove) {
        guard move.childKey != nil else { return }
        if let name = openingName { lastKnownName = name }
        path.append(move)
        highlighted = nil
    }

    func back() {
        guard !path.isEmpty else { return }
        path.removeLast()
        highlighted = nil
        if path.isEmpty { lastKnownName = nil }
    }

    func reset() {
        path = []
        highlighted = nil
        lastKnownName = nil
    }

    /// Walks the problem's SAN path from the start and points at the problem move.
    func jump(to problem: RepertoireProblem) {
        reset()
        for san in problem.path {
            guard let move = node?.moves.values.first(where: { $0.san == san }) else { break }
            choose(move)
        }
        highlighted = problem.move.uci
    }
}
