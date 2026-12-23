import Testing
import Foundation
import SwiftData
@testable import ChessPall

@MainActor
struct BackupTests {

    private func makeContext() throws -> ModelContext {
        let schema = Schema([GameRecord.self, TrainingPlan.self, PuzzleAttempt.self, MistakeCard.self,
                             SessionLog.self, RepertoireChoice.self, EndgameProgress.self, OpeningStudy.self])
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    @Test func roundTripAddsThenSkips() throws {
        let source = try makeContext()
        source.insert(GameRecord(id: "lichess:abc", source: "lichess", pgn: "1. e4 e5", white: "Sarim-C", black: "x",
                                 myColor: "white", result: "1-0", timeControl: "300+0", timeClass: "blitz",
                                 rated: true, playedAt: .now, openingName: nil, myRating: 1500, oppRating: 1480))
        source.insert(PuzzleAttempt(puzzleID: "p1", themes: ["fork"], solved: true, seconds: 12,
                                    puzzleRating: 1400, ratingAfter: 1510))
        source.insert(EndgameProgress(endgameID: "lucena"))
        source.insert(RepertoireChoice(asWhite: true, fen: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
                                       uci: "e2e4", san: "e4", source: "manual"))
        try source.save()
        let data = try BackupService.export(source)

        let target = try makeContext()
        let first = try BackupService.restore(data, into: target)
        #expect(first.added == 4)
        #expect(try target.fetchCount(FetchDescriptor<GameRecord>()) == 1)

        let second = try BackupService.restore(data, into: target)
        #expect(second.added == 0)
        #expect(second.skipped == 4)
    }

    @Test func rejectsNewerFormat() throws {
        let json = #"{"version": 99, "created": "2026-01-01T00:00:00Z", "games": [], "puzzleAttempts": [], "mistakeCards": [], "repertoire": [], "sessions": [], "endgames": [], "plans": []}"#
        #expect(throws: (any Error).self) { try BackupService.decode(Data(json.utf8)) }
    }
}
