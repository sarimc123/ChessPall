import Foundation

/// One game in the profile, for lists and the accuracy chart.
nonisolated struct GameBrief: Sendable, Identifiable {
    let id: String
    let playedAt: Date
    let opponent: String
    let score: Double
    let accuracy: Double?
    let blunders: Int
    let worst: GameJump?
}

nonisolated struct OpeningStat: Sendable, Identifiable {
    let name: String
    let asWhite: Bool
    let games: Int
    let score: Double            // 0–1
    let lossPerMove: Double      // Win% lost per move in my first 12 moves
    var id: String { name + (asWhite ? ".white" : ".black") }
}

/// Recurring weaknesses over the last N analyzed games. Impact = how often × how costly.
nonisolated struct WeaknessProfile: Sendable {
    var games: [GameBrief] = []              // newest first
    var moveCount = 0
    var areas: [FocusArea] = []              // most impact first
    var phaseLossPerMove: [GamePhase: Double] = [:]
    var conversionChances = 0                // reached ≥ 80% and didn't win
    var openings: [OpeningStat] = []

    var focus: [FocusArea] { Array(areas.prefix(3)) }
    var isEmpty: Bool { games.isEmpty }

    /// `digests` newest first.
    static func build(_ digests: [GameDigest]) -> WeaknessProfile {
        var p = WeaknessProfile()
        guard !digests.isEmpty else { return p }
        let n = digests.count
        // Newest game counts 1.0, oldest 0.5.
        let weights = (0..<n).map { 1 - 0.5 * Double($0) / Double(max(1, n - 1)) }
        let newer = Array(digests.prefix((n + 1) / 2)), older = Array(digests.dropFirst((n + 1) / 2))
        let totalMoves = digests.reduce(0) { $0 + $1.moves }
        let overallRate = digests.reduce(0) { $0 + $1.loss } / Double(max(1, totalMoves))

        p.moveCount = totalMoves
        p.games = digests.map {
            GameBrief(id: $0.id, playedAt: $0.playedAt, opponent: $0.opponent, score: $0.score,
                      accuracy: $0.accuracy, blunders: $0.blunders, worst: $0.worstJump)
        }

        /// Builds one area from a per-game stat. Needs ≥ 2 occurrences.
        func area(_ key: String, _ kind: FocusArea.Kind, _ title: String, theme: String?,
                  detail: (Int, Double) -> String, stat: (GameDigest) -> MotifStat) -> FocusArea? {
            let stats = digests.map(stat)
            let count = stats.reduce(0) { $0 + $1.count }
            guard count >= 2 else { return nil }
            let loss = stats.reduce(0) { $0 + $1.loss }
            let weightedLoss = zip(stats, weights).reduce(0) { $0 + $1.0.loss * $1.1 }
            let weightedMoves = zip(digests, weights).reduce(0) { $0 + Double($1.0.moves) * $1.1 }
            func rate(_ games: [GameDigest]) -> Double? {
                let moves = games.reduce(0) { $0 + $1.moves }
                guard games.count >= 3, moves > 0 else { return nil }
                return Double(games.map(stat).reduce(0) { $0 + $1.count }) * 100 / Double(moves)
            }
            let examples = zip(digests, stats).flatMap { d, s in s.plies.reversed().map { GameJump(gameID: d.id, ply: $0) } }
            return FocusArea(key: key, kind: kind, title: title, detail: detail(count, loss / Double(count)),
                             impact: weightedLoss * 100 / max(1, weightedMoves),
                             rateBefore: rate(older), rateNow: rate(newer),
                             examples: Array(examples.prefix(5)), theme: theme)
        }

        var areas: [FocusArea] = []

        // Tactics (from motif tags).
        for key in Set(digests.flatMap { $0.motifs.keys }) {
            let motif = key.split(separator: ".").last.map(String.init)
            areas += [area(key, .tactic, FocusArea.tacticTitle(key), theme: motif,
                           detail: { "\($0) times · about \(Int($1.rounded()))% winning chances lost each" },
                           stat: { $0.motifs[key] ?? MotifStat() })].compactMap { $0 }
        }

        // Time trouble and fast blunders.
        areas += [area("time", .time, "Time trouble", theme: nil,
                       detail: { c, _ in "\(c) mistakes with under 10% of your clock or in under 2 seconds" },
                       stat: \.timeErrors)].compactMap { $0 }

        // Conversion: reached ≥ 80% and didn't win. "Loss" = Win% thrown away from the peak.
        areas += [area("conversion", .conversion, "Converting winning positions", theme: "crushing",
                       detail: { c, _ in "\(c) games where you were winning (80%+) and didn't win" },
                       stat: { d in
                           var s = MotifStat()
                           if d.maxWin >= 80, d.score < 1 { s.add(ply: d.worstPly ?? 0, loss: d.maxWin - d.score * 100) }
                           return s
                       })].compactMap { $0 }
        p.conversionChances = digests.filter { $0.maxWin >= 80 && $0.score < 1 }.count

        // Phases: Win% lost per move compared with your overall rate.
        for phase in GamePhase.allCases {
            let moves = digests.reduce(0) { $0 + ($1.phaseMoves[phase] ?? 0) }
            guard moves > 0 else { continue }
            let rate = digests.reduce(0) { $0 + ($1.phaseLoss[phase] ?? 0) } / Double(moves)
            p.phaseLossPerMove[phase] = rate
            guard moves >= 30, rate > overallRate * 1.2 else { continue }
            let excess = (rate - overallRate) * Double(moves) * 100 / Double(max(1, totalMoves))
            func phaseRate(_ games: [GameDigest]) -> Double? {
                let m = games.reduce(0) { $0 + ($1.phaseMoves[phase] ?? 0) }
                guard games.count >= 3, m > 0 else { return nil }
                return games.reduce(0) { $0 + ($1.phaseLoss[phase] ?? 0) } / Double(m)
            }
            let examples = digests.compactMap { d in d.phaseWorstPly[phase].map { GameJump(gameID: d.id, ply: $0) } }
            areas.append(FocusArea(key: "phase.\(phase.rawValue)", kind: .phase, title: "\(phase.title) play",
                                   detail: String(format: "%.1f%% lost per move vs %.1f%% overall", rate, overallRate),
                                   impact: excess, rateBefore: phaseRate(older), rateNow: phaseRate(newer),
                                   examples: Array(examples.prefix(5)), theme: phase.rawValue))
        }

        // Openings: ≥ 3 games with the same opening and color.
        let groups = Dictionary(grouping: digests.filter { $0.opening != nil }) { "\($0.opening!)|\($0.myColorIsWhite)" }
        for games in groups.values where games.count >= 3 {
            let first = games[0]
            let moves = games.reduce(0) { $0 + min(12, $1.moves) }
            let stat = OpeningStat(name: first.opening!, asWhite: first.myColorIsWhite, games: games.count,
                                   score: games.reduce(0) { $0 + $1.score } / Double(games.count),
                                   lossPerMove: games.reduce(0) { $0 + $1.openingLoss } / Double(max(1, moves)))
            p.openings.append(stat)
            guard stat.score < 0.45 else { continue }
            let color = stat.asWhite ? "White" : "Black"
            areas.append(FocusArea(key: "opening.\(stat.id)", kind: .opening, title: "\(stat.name) as \(color)",
                                   detail: "\(stat.games) games · \(Int((stat.score * 100).rounded()))% score",
                                   impact: games.reduce(0) { $0 + $1.openingLoss } * 100 / Double(max(1, totalMoves)),
                                   rateBefore: nil, rateNow: nil,
                                   examples: games.compactMap(\.worstJump).prefix(5).map { $0 }, theme: "opening"))
        }
        p.openings.sort { $0.games > $1.games }

        p.areas = areas.filter { $0.impact > 0.2 }.sorted { $0.impact > $1.impact }
        return p
    }
}
