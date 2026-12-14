import Testing
import ChessKit
@testable import ChessPall

struct OpeningAdvisorTests {

    private func c(_ uci: String, _ cp: Int, habit: Bool = false, book: Bool = false) -> OpeningCandidate {
        var candidate = OpeningCandidate(uci: uci, san: uci)
        candidate.score = .cp(cp)
        candidate.isHabit = habit
        candidate.isBook = book
        return candidate
    }

    @Test func keepsHabitWhenItsClose() throws {
        let pick = try #require(OpeningAdvisor.suggestion([c("d2d4", 50), c("g1f3", 30, habit: true)], forWhite: true))
        #expect(pick.candidate.uci == "g1f3")
        #expect(pick.source == .habit)
    }

    @Test func badHabitFallsBackToTheory() throws {
        let list = [c("d2d4", 50), c("e2e4", 40, book: true), c("g1f3", -100, habit: true)]
        let pick = try #require(OpeningAdvisor.suggestion(list, forWhite: true))
        #expect(pick.candidate.uci == "e2e4")
        #expect(pick.source == .book)
        #expect((OpeningAdvisor.loss(of: list[2], in: list, forWhite: true) ?? 0) > 10)
    }

    @Test func engineMoveWhenNothingElseIsClose() throws {
        let pick = try #require(OpeningAdvisor.suggestion([c("d2d4", 50), c("e2e4", -50, book: true)], forWhite: true))
        #expect(pick.candidate.uci == "d2d4")
        #expect(pick.source == .engine)
    }

    @Test func blackSeesScoresFromBlacksSide() throws {
        // White-POV scores: −60 is good for Black, +20 is worse.
        let pick = try #require(OpeningAdvisor.suggestion([c("e7e5", -60), c("a7a6", 20, habit: true)], forWhite: false))
        #expect(pick.candidate.uci == "e7e5")
    }

    @Test func noScoresNoSuggestion() {
        #expect(OpeningAdvisor.suggestion([OpeningCandidate(uci: "e2e4", san: "e4")], forWhite: true) == nil)
    }

    @Test func theoryMovesFromStart() {
        let moves = BookDetector.shared.moves(from: .standard)
        #expect(moves.contains("e2e4"))
        #expect(moves.contains("d2d4"))
    }
}
