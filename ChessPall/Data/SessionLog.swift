import Foundation
import SwiftData

/// One training session: its steps, how far you got, time spent. Powers "Continue", streak and minutes.
@Model
final class SessionLog {
    var date: Date
    var minutes: Int                    // planned
    var stepsData: Data                 // encoded [SessionStep]
    var stepIndex: Int
    var completed: Bool
    var seconds: Double                 // time actually spent

    init(minutes: Int, steps: [SessionStep]) {
        self.date = .now
        self.minutes = minutes
        self.stepsData = (try? JSONEncoder().encode(steps)) ?? Data()
        self.stepIndex = 0
        self.completed = false
        self.seconds = 0
    }

    var steps: [SessionStep] {
        (try? JSONDecoder().decode([SessionStep].self, from: stepsData)) ?? []
    }
}
