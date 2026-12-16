import Foundation

/// One thing to do this week.
nonisolated struct PlanTask: Codable, Sendable, Hashable, Identifiable {
    enum Kind: String, Codable, Sendable { case puzzles, review, drill, habit }
    let id: String
    let kind: Kind
    let title: String
    let perWeek: Int             // 7 = daily
    let needsTraining: Bool      // puzzles / drills arrive in M7

    var frequency: String { perWeek >= 7 ? "Daily" : perWeek == 1 ? "Once" : "\(perWeek)× this week" }
}

/// A focus area and its tasks.
nonisolated struct WeeklyFocus: Codable, Sendable, Hashable, Identifiable {
    let area: FocusArea
    let tasks: [PlanTask]
    var id: String { area.key }
}

/// Turns the top focus areas into a weekly plan.
nonisolated enum PlanBuilder {

    static func plan(for areas: [FocusArea]) -> [WeeklyFocus] {
        areas.prefix(3).map { WeeklyFocus(area: $0, tasks: tasks(for: $0)) }
    }

    static func tasks(for area: FocusArea) -> [PlanTask] {
        let key = area.key
        let review = PlanTask(id: key + ".review", kind: .review,
                              title: "Replay your \(min(area.examples.count, 5)) latest examples and find the better move",
                              perWeek: 1, needsTraining: false)
        switch area.kind {
        case .tactic:
            var tasks = [PlanTask(id: key + ".puzzles", kind: .puzzles,
                                  title: "10 \(area.theme ?? "tactic") puzzles near your rating",
                                  perWeek: 7, needsTraining: true),
                         PlanTask(id: key + ".deck", kind: .drill, title: "Due cards from your own mistakes with this tag",
                                  perWeek: 7, needsTraining: true),
                         review]
            if key.hasPrefix("allowed.") {
                tasks.append(PlanTask(id: key + ".habit", kind: .habit,
                                      title: "Before each move: what does their best reply attack?",
                                      perWeek: 7, needsTraining: false))
            }
            return tasks
        case .phase:
            var tasks = [PlanTask(id: key + ".puzzles", kind: .puzzles,
                                  title: "\(area.theme ?? "phase")-theme puzzles", perWeek: 3, needsTraining: true),
                         review]
            if area.theme == "endgame" {
                tasks.insert(PlanTask(id: key + ".endgames", kind: .drill, title: "Key endgame positions",
                                      perWeek: 2, needsTraining: false), at: 1)
            }
            return tasks
        case .time:
            return [review,
                    PlanTask(id: key + ".habit", kind: .habit,
                             title: "Play a longer time control this week", perWeek: 7, needsTraining: false)]
        case .opening:
            return [PlanTask(id: key + ".review", kind: .review,
                             title: "Review your worst games in this opening up to move 12", perWeek: 1, needsTraining: false),
                    PlanTask(id: key + ".drill", kind: .drill, title: "Check this line in Openings and fix your problem moves",
                             perWeek: 2, needsTraining: true)]
        case .conversion:
            return [review,
                    PlanTask(id: key + ".habit", kind: .habit,
                             title: "When winning: check their threats first, then trade pieces", perWeek: 7,
                             needsTraining: false)]
        }
    }

    /// Monday 00:00 of the week containing `date`.
    static func weekStart(for date: Date, calendar: Calendar = .current) -> Date {
        var cal = calendar
        cal.firstWeekday = 2
        return cal.dateInterval(of: .weekOfYear, for: date)?.start ?? cal.startOfDay(for: date)
    }

    /// New week, or 10+ newly analyzed games since the plan was made.
    static func needsRebuild(weekStart: Date, analyzedAtCreation: Int, analyzedNow: Int, now: Date) -> Bool {
        weekStart < self.weekStart(for: now) || analyzedNow - analyzedAtCreation >= 10
    }
}
