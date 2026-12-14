import Foundation
import SwiftData

/// This week's plan: the top focus areas and their tasks, frozen when the plan is made.
@Model
final class TrainingPlan {
    var weekStart: Date
    var createdAt: Date
    var analyzedAtCreation: Int         // analyzed games when built (rebuild after 10 more)
    var focusData: Data                 // encoded [WeeklyFocus]

    init(weekStart: Date, analyzedAtCreation: Int, focus: [WeeklyFocus]) {
        self.weekStart = weekStart
        self.createdAt = .now
        self.analyzedAtCreation = analyzedAtCreation
        self.focusData = (try? JSONEncoder().encode(focus)) ?? Data()
    }

    var focus: [WeeklyFocus] {
        (try? JSONDecoder().decode([WeeklyFocus].self, from: focusData)) ?? []
    }
}
