import Foundation
import Testing
@testable import ChessPall

struct WeaknessProfileTests {

    /// Game `i` (0 = newest): 40 moves, 1% lost per move, optional forks allowed.
    private func digest(_ i: Int, forks: Int = 0, score: Double = 0.5, maxWin: Double = 60,
                        opening: String? = nil, openingLoss: Double = 0) -> GameDigest {
        var d = GameDigest(id: "g\(i)", playedAt: Date(timeIntervalSince1970: Double(1_000 - i) * 86_400),
                           opponent: "opp\(i)", score: score, myColorIsWhite: true, opening: opening)
        d.moves = 40
        d.loss = 40
        d.phaseMoves = [.middlegame: 40]
        d.phaseLoss = [.middlegame: 40]
        d.maxWin = maxWin
        d.openingLoss = openingLoss
        for f in 0..<forks {
            d.motifs["allowed.fork", default: MotifStat()].add(ply: 21 + 2 * f, loss: 20)
        }
        return d
    }

    @Test func emptyProfile() {
        #expect(WeaknessProfile.build([]).isEmpty)
    }

    @Test func recurringForksBecomeTopFocus() throws {
        var games = (0..<10).map { digest($0, forks: $0 < 6 ? 1 : 0) }
        games[3].motifs["allowed.hangingPiece"] = MotifStat(count: 1, loss: 30, plies: [15])   // only once: ignored
        let profile = WeaknessProfile.build(games)
        let top = try #require(profile.focus.first)
        #expect(top.key == "allowed.fork")
        #expect(top.title == "Allowing forks")
        #expect(top.examples.first == GameJump(gameID: "g0", ply: 21))
        #expect(!profile.areas.contains { $0.key == "allowed.hangingPiece" })
    }

    @Test func fewerForksRecentlyIsImproving() throws {
        let games = (0..<10).map { digest($0, forks: $0 >= 5 ? 1 : 0) }   // forks only in the older half
        let forks = try #require(WeaknessProfile.build(games).areas.first { $0.key == "allowed.fork" })
        #expect(forks.rateBefore == 2.5)
        #expect(forks.rateNow == 0)
        #expect(forks.trend == .improving)
    }

    @Test func conversionAndOpenings() {
        let games = (0..<6).map { i in
            digest(i, score: i < 3 ? 0 : 1, maxWin: i < 3 ? 90 : 60,
                   opening: i < 3 ? "Italian Game" : nil, openingLoss: 12)
        }
        let profile = WeaknessProfile.build(games)
        #expect(profile.conversionChances == 3)
        #expect(profile.areas.contains { $0.key == "conversion" })
        #expect(profile.openings.first?.name == "Italian Game")
        #expect(profile.openings.first?.games == 3)
        #expect(profile.areas.contains { $0.key == "opening.Italian Game.white" })
    }
}

struct PlanBuilderTests {

    private func area(_ key: String, _ kind: FocusArea.Kind) -> FocusArea {
        FocusArea(key: key, kind: kind, title: key, detail: "", impact: 5, rateBefore: nil, rateNow: nil,
                  examples: [GameJump(gameID: "g", ply: 3)], theme: "fork")
    }

    @Test func tacticTasks() {
        let tasks = PlanBuilder.tasks(for: area("allowed.fork", .tactic))
        #expect(tasks.contains { $0.kind == .puzzles && $0.needsTraining && $0.title.contains("fork") })
        #expect(tasks.contains { $0.kind == .habit })
        #expect(tasks.contains { $0.kind == .review && !$0.needsTraining })
        #expect(!PlanBuilder.tasks(for: area("missed.fork", .tactic)).contains { $0.kind == .habit })
    }

    @Test func planTakesTopThree() {
        let areas = ["a", "b", "c", "d"].map { area($0, .time) }
        #expect(PlanBuilder.plan(for: areas).map(\.id) == ["a", "b", "c"])
    }

    @Test func weekStartsMonday() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let wednesday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 15)))
        let monday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 14)))
        #expect(PlanBuilder.weekStart(for: wednesday, calendar: calendar) == monday)
    }

    @Test func rebuildRules() {
        let now = Date()
        let thisWeek = PlanBuilder.weekStart(for: now)
        #expect(!PlanBuilder.needsRebuild(weekStart: thisWeek, analyzedAtCreation: 20, analyzedNow: 29, now: now))
        #expect(PlanBuilder.needsRebuild(weekStart: thisWeek, analyzedAtCreation: 20, analyzedNow: 30, now: now))
        #expect(PlanBuilder.needsRebuild(weekStart: thisWeek.addingTimeInterval(-7 * 86_400),
                                         analyzedAtCreation: 20, analyzedNow: 20, now: now))
    }
}
