import Testing
@testable import ChessPall

struct TemplateExplainerTests {

    private func facts(_ label: MoveClass, swing: Int? = nil, mateAgainst: Int? = nil,
                       spent: Double? = nil) -> MoveFacts {
        MoveFacts(actor: "You", moveSAN: "Nb5", label: label, bestSAN: "d4", bestLineSAN: ["d4", "exd4"],
                  winBefore: 55, winAfter: 20, onlyMoveGap: 15, materialSwing: swing,
                  mateFor: nil, mateAgainst: mateAgainst, phase: .opening,
                  secondsLeft: 200, secondsSpent: spent, openingName: "Petrov Defense")
    }

    @Test func blunderWithMaterial() {
        let text = TemplateExplainer.text(for: facts(.blunder, swing: 3, spent: 1.2))
        #expect(text.contains("Nb5 is a blunder"))
        #expect(text.contains("a piece"))
        #expect(text.contains("under 2 seconds"))
    }

    @Test func mistakeAllowingMate() {
        #expect(TemplateExplainer.text(for: facts(.mistake, mateAgainst: 2)).contains("mate in 2"))
    }

    @Test func mistakeWithoutMaterialUsesWinChances() {
        #expect(TemplateExplainer.text(for: facts(.mistake)).contains("55% to 20%"))
    }

    @Test func bookAndGreat() {
        #expect(TemplateExplainer.text(for: facts(.book)).contains("Petrov Defense"))
        #expect(TemplateExplainer.text(for: facts(.great)).contains("only good move"))
    }
}
