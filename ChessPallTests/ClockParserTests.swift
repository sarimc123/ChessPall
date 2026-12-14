import Testing
@testable import ChessPall

struct ClockParserTests {

    @Test func parsesClockComments() throws {
        let value = try #require(ClockParser.seconds(in: "[%clk 0:04:58.3]"))
        #expect(abs(value - 298.3) < 0.001)
        #expect(ClockParser.seconds(in: "[%eval 0.17] [%clk 0:03:00]") == 180)
        #expect(ClockParser.seconds(in: "no clock here") == nil)
    }

    @Test func parsesTimeControl() {
        let control = ClockParser.timeControl("300+2")
        #expect(control?.base == 300)
        #expect(control?.increment == 2)
        #expect(ClockParser.timeControl("1/86400") == nil)
        #expect(ClockParser.timeControl("-") == nil)
    }

    @Test func timeSpentFromPGN() throws {
        let game = try PGNLoader.load("1. e4 {[%clk 0:04:58]} 1... e5 {[%clk 0:04:55]} 2. Nf3 {[%clk 0:04:50]} *")
        let clock = try #require(ClockAnalyzer.analyze(game, timeControl: "300+2"))
        #expect(clock.spent[0] == 4)    // 300 − 298 + 2
        #expect(clock.spent[1] == 7)    // 300 − 295 + 2
        #expect(clock.spent[2] == 10)   // 298 − 290 + 2
    }
}
