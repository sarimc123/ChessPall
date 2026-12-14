import Testing
@testable import ChessPall

struct MoveClassifierTests {

    private func label(_ before: Double, _ after: Double) -> MoveClass {
        MoveClassifier.classify(playedUCI: "a2a3", bestUCI: "e2e4",
                                winBefore: before, winAfter: after, legalMoveCount: 20)
    }

    @Test func thresholds() {
        #expect(label(50, 49) == .excellent)
        #expect(label(50, 46) == .good)
        #expect(label(50, 42) == .inaccuracy)
        #expect(label(50, 35) == .mistake)
        #expect(label(50, 20) == .blunder)
    }

    @Test func alreadyWinningIsNotAnError() {
        #expect(label(99, 92) == .good)
    }

    @Test func bestAndForced() {
        #expect(MoveClassifier.classify(playedUCI: "e2e4", bestUCI: "e2e4",
                                        winBefore: 50, winAfter: 48, legalMoveCount: 20) == .best)
        #expect(MoveClassifier.classify(playedUCI: "e1f1", bestUCI: "e1f1",
                                        winBefore: 50, winAfter: 50, legalMoveCount: 1) == .forced)
    }
}
