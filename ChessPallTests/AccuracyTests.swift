
import Testing
@testable import ChessPall

struct AccuracyTests {

    @Test func winPercentCurve() {
        #expect(WinProbability.percent(cp: 0) == 50)
        #expect(abs(WinProbability.percent(cp: 300) - 75.1) < 0.5)
        let white = WinProbability.percent(.cp(100), forWhite: true)
        let black = WinProbability.percent(.cp(100), forWhite: false)
        #expect(abs(white + black - 100) < 0.0001)
    }

    @Test func mateCountsAsWinning() {
        #expect(WinProbability.percent(.mate(2), forWhite: true) > 99)
        #expect(WinProbability.percent(.mate(-2), forWhite: true) < 1)
    }

    @Test func moveAccuracySanity() {
        // From PROJECT_CONTEXT §6.2: −10 Win% ≈ 64%, −20 Win% ≈ 40%
        #expect(abs(Accuracy.move(winBefore: 60, winAfter: 50) - 63.6) < 1)
        #expect(abs(Accuracy.move(winBefore: 60, winAfter: 40) - 40.0) < 1)
        #expect(Accuracy.move(winBefore: 50, winAfter: 55) > 99.9)
    }
}
