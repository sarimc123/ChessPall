import Foundation
import Testing
import ChessKit
@testable import ChessPall

struct SpacedRepetitionTests {

    @Test func fastReviewsClimbTheLadder() {
        var state = SRSState()
        var intervals: [Int] = []
        for _ in 0..<6 {
            state = SpacedRepetition.next(state, grade: .fast)
            intervals.append(state.intervalDays)
        }
        #expect(intervals == [1, 3, 7, 14, 30, 90])     // then interval × ease (3.0)
        #expect(state.ease == 3.0)
    }

    @Test func slowAndFailed() {
        let week = SRSState(intervalDays: 7, ease: 2.5, reps: 3, lapses: 0)
        #expect(SpacedRepetition.next(week, grade: .slow).intervalDays == 9)
        let failed = SpacedRepetition.next(week, grade: .failed)
        #expect(failed == SRSState(intervalDays: 1, ease: 2.3, reps: 0, lapses: 1))
        let floor = SRSState(intervalDays: 3, ease: 1.35, reps: 1, lapses: 4)
        #expect(SpacedRepetition.next(floor, grade: .failed).ease == 1.3)
    }

    @Test func grading() {
        #expect(SpacedRepetition.grade(solved: true, attempts: 1, usedHint: false, seconds: 12) == .fast)
        #expect(SpacedRepetition.grade(solved: true, attempts: 2, usedHint: false, seconds: 12) == .slow)
        #expect(SpacedRepetition.grade(solved: true, attempts: 1, usedHint: true, seconds: 12) == .slow)
        #expect(SpacedRepetition.grade(solved: true, attempts: 1, usedHint: false, seconds: 45) == .slow)
        #expect(SpacedRepetition.grade(solved: false, attempts: 3, usedHint: false, seconds: 5) == .failed)
    }

    @Test func dueAtStartOfDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 15)))
        let expected = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 17)))
        #expect(SpacedRepetition.dueDate(after: 3, from: now, calendar: calendar) == expected)
    }
}

struct SessionBuilderTests {
    private let review = (jump: GameJump(gameID: "g1", ply: 30), opponent: "Magnus")
    private let focus = [(title: "Allowing forks", theme: "fork"), (title: "Walking into pins", theme: "pin")]

    @Test func twentyMinuteSession() {
        let steps = SessionBuilder.build(minutes: 20, dueCards: 8, focus: focus, review: review, puzzlesAvailable: true)
        #expect(steps == [
            .mistakes(count: 5),
            .puzzles(theme: "fork", title: "Allowing forks", count: 5),
            .puzzles(theme: "pin", title: "Walking into pins", count: 4),
            .review(jump: review.jump, title: "Review your loss vs Magnus"),
        ])
    }

    @Test func withoutPuzzleDatabaseUsesMoreCards() {
        let steps = SessionBuilder.build(minutes: 20, dueCards: 20, focus: focus, review: review, puzzlesAvailable: false)
        #expect(steps.first == .mistakes(count: 13))
        #expect(!steps.contains { if case .puzzles = $0 { true } else { false } })
    }

    @Test func nothingDueNoFocus() {
        let steps = SessionBuilder.build(minutes: 15, dueCards: 0, focus: [], review: nil, puzzlesAvailable: true)
        #expect(steps == [.puzzles(theme: nil, title: "Mixed", count: 15)])
    }
}

/// Runs the tactic detectors on real Lichess puzzles of each theme (target ≥ 90%).
/// Skipped until puzzles.sqlite is built. Rates are printed to the test log.
@Suite(.enabled(if: PuzzleStore.isInstalled, "Needs puzzles.sqlite (run Scripts/build_puzzle_db.py)"))
struct DetectorAccuracyTests {

    @Test(arguments: [Motif.fork, .pin, .skewer, .hangingPiece, .discoveredAttack])
    func detectorFindsTheme(_ motif: Motif) async throws {
        let puzzles = try await PuzzleStore().puzzles(theme: motif.rawValue, around: 1500, excluding: [], count: 300)
        var hits = 0
        var misses: [String] = []
        for puzzle in puzzles {
            guard var position = puzzle.setup()?.position else { continue }
            var found = false
            // Any of your moves in the solution showing the motif counts (forks often come after a sacrifice).
            for (i, uci) in puzzle.solution.enumerated() {
                guard let step = BoardMoves.play(uci: uci, in: position) else { break }
                if i % 2 == 0, TacticTagger.findings(move: step.move, before: position, after: step.position)
                    .contains(where: { $0.motif == motif }) {
                    hits += 1
                    found = true
                    break
                }
                position = step.position
            }
            if !found {
                misses.append("\(puzzle.id)\t\(puzzle.fen)\t\(puzzle.moves.joined(separator: " "))\t\(puzzle.themes.joined(separator: " "))")
            }
        }
        let rate = Double(hits) / Double(max(1, puzzles.count))
        let summary = "[DetectorAccuracy] \(motif.rawValue): \(hits)/\(puzzles.count) = \(Int((rate * 100).rounded()))%"
        print(summary)
        DetectorReport.write(motif.rawValue, summary: summary, misses: misses)
        #expect(rate >= 0.9, "\(motif.rawValue): found in \(hits) of \(puzzles.count) puzzles")
    }

    @Test func backRankMates() async throws {
        let puzzles = try await PuzzleStore().puzzles(theme: "backRankMate", around: 1500, excluding: [], count: 300)
        var hits = 0
        for puzzle in puzzles {
            guard let setup = puzzle.setup() else { continue }
            let line = LineBuilder.play(puzzle.solution, from: setup.position, limit: 20)
            if let last = line.last, last.move.checkState == .checkmate,
               MateDetector.isBackRankMate(last.position, lastMove: last.move) {
                hits += 1
            }
        }
        let rate = Double(hits) / Double(max(1, puzzles.count))
        let summary = "[DetectorAccuracy] backRankMate: \(hits)/\(puzzles.count) = \(Int((rate * 100).rounded()))%"
        print(summary)
        DetectorReport.write("backRankMate", summary: summary, misses: [])
        #expect(rate >= 0.9, "backRankMate: found in \(hits) of \(puzzles.count) puzzles")
    }
}

/// Writes each detector's rate and missed puzzles to Scripts/detector-report/<motif>.txt (git-ignored),
/// so misses can be studied without copying test logs.
enum DetectorReport {
    static func write(_ name: String, summary: String, misses: [String]) {
        let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Scripts/detector-report", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let text = ([summary, "id\tfen\tmoves\tthemes"] + misses).joined(separator: "\n") + "\n"
        try? text.write(to: folder.appending(path: "\(name).txt"), atomically: true, encoding: .utf8)
    }
}
