import Foundation

/// Scheduling numbers for one card.
nonisolated struct SRSState: Codable, Sendable, Equatable {
    var intervalDays = 0
    var ease = 2.5
    var reps = 0
    var lapses = 0
}

/// Simplified SM-2 (§8.4). Early reviews follow 1 → 3 → 7 → 14 → 30 days.
nonisolated enum SpacedRepetition {

    enum Grade: Sendable, Equatable {
        case fast       // right first try, no hint, under 30 s
        case slow       // solved, but with retries, a hint or slowly
        case failed     // gave up / showed the answer / skipped
    }

    static let ladder = [1, 3, 7, 14, 30]

    static func next(_ s: SRSState, grade: Grade) -> SRSState {
        var n = s
        switch grade {
        case .fast:
            n.intervalDays = s.reps < ladder.count
                ? max(ladder[s.reps], s.intervalDays)
                : Int((Double(s.intervalDays) * s.ease).rounded())
            n.ease = min(3.0, s.ease + 0.1)
            n.reps += 1
        case .slow:
            n.intervalDays = max(1, Int((Double(s.intervalDays) * 1.2).rounded(.up)))
            n.reps += 1
        case .failed:
            n.intervalDays = 1
            n.ease = max(1.3, s.ease - 0.2)
            n.reps = 0
            n.lapses += 1
        }
        return n
    }

    static func grade(solved: Bool, attempts: Int, usedHint: Bool, seconds: Double) -> Grade {
        guard solved else { return .failed }
        return attempts == 1 && !usedHint && seconds < 30 ? .fast : .slow
    }

    /// Start of the day `days` after `now` (cards come due in the morning, not at an odd hour).
    static func dueDate(after days: Int, from now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: now)) ?? now
    }
}
