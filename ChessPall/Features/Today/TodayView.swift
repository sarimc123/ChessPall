import SwiftUI
import SwiftData

/// Home screen: today's session with activity rings, three stats, this week's focus and new games.
struct TodayView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<GameRecord> { $0.analysisStatus == "done" }) private var analyzed: [GameRecord]
    @Query(sort: \SessionLog.date, order: .reverse) private var sessions: [SessionLog]
    @Query(sort: \PuzzleAttempt.date, order: .reverse) private var attempts: [PuzzleAttempt]
    @AppStorage(SettingsKeys.insightsIncludeBullet) private var includeBullet = false
    @AppStorage(SettingsKeys.sessionMinutes) private var minutes = 20
    @State private var dueCards = 0
    @State private var dueOpenings = 0

    private var insights: InsightsStore { environment.insights }
    private var profile: WeaknessProfile { insights.profile }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ScreenTitle(title: "Today", subtitle: Date.now.formatted(date: .complete, time: .omitted))
                if profile.isEmpty, sessions.isEmpty {
                    emptyCard
                } else {
                    sessionHero
                    statsRow
                    HStack(alignment: .top, spacing: 16) {
                        TodayFocusCard()
                        TodayGamesCard()
                    }
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .task(id: "\(analyzed.count)-\(includeBullet)") {
            await insights.refresh()
            MistakeDeck.sync(context)
            dueCards = MistakeDeck.counts(context).due
            let now = Date.now
            dueOpenings = (try? context.fetchCount(FetchDescriptor<RepertoireChoice>(predicate: #Predicate { $0.due <= now }))) ?? 0
        }
    }

    // MARK: Hero

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(insights.isLoading ? "Building your profile…" : "No analyzed games yet").font(.title.weight(.black))
            Text("Add your usernames in Settings. New games come in automatically and are analyzed in the background; then this page shows what to work on.")
                .foregroundStyle(AppStyle.secondaryText)
            Button("Go to Settings") { environment.navigator.sidebar = .settings }.appPrimaryButton()
        }
        .appCard()
    }

    @ViewBuilder
    private var sessionHero: some View {
        let today = todaysSession
        let counts = ringCounts(today)
        let canTrain = PuzzleStore.isInstalled || dueCards > 0 || dueOpenings > 0
        HStack(alignment: .center, spacing: 32) {
            ActivityRings(rings: [
                .init(progress: counts.mistakes.fraction, color: AppStyle.red, track: AppStyle.redTrack),
                .init(progress: counts.openings.fraction, color: AppStyle.gold, track: AppStyle.goldTint),
                .init(progress: counts.puzzles.fraction, color: AppStyle.accent, track: AppStyle.accentTrack),
            ])
            .frame(width: 190, height: 190)
            VStack(alignment: .leading, spacing: 14) {
                Text("TODAY'S SESSION · \(today?.minutes ?? minutes) MIN")
                    .font(.footnote.weight(.heavy)).tracking(1).foregroundStyle(AppStyle.accent)
                Text(headline(today)).font(.system(size: 30, weight: .black))
                VStack(spacing: 8) {
                    if counts.mistakes.total > 0 {
                        RingLegendRow(color: AppStyle.red, label: "Your mistakes", value: counts.mistakes.text)
                    }
                    if counts.openings.total > 0 {
                        RingLegendRow(color: AppStyle.gold, label: "Opening lines", value: counts.openings.text)
                    }
                    if counts.puzzles.total > 0 {
                        RingLegendRow(color: AppStyle.accent, label: puzzleLabel(today), value: counts.puzzles.text)
                    }
                }
                .frame(maxWidth: 420)
                HStack(spacing: 16) {
                    if canTrain {
                        Button(buttonTitle(today)) { environment.navigator.train(.session) }.appPrimaryButton()
                    } else if let action = reviewAction {
                        Button("Review your latest key moment") { environment.navigator.open(action) }.appPrimaryButton()
                    }
                    if today == nil || today?.completed == true, canTrain {
                        Menu("\(minutes) min") {
                            ForEach(SessionBuilder.minuteOptions, id: \.self) { option in
                                Button("\(option) minutes") { minutes = option }
                            }
                        }
                        .menuStyle(.button)
                        .buttonStyle(.borderless)
                        .fixedSize()
                        .foregroundStyle(AppStyle.secondaryText)
                    }
                }
                if !canTrain {
                    Text("Set up puzzles in Train to unlock daily sessions.")
                        .font(.caption).foregroundStyle(AppStyle.tertiaryText)
                }
            }
            Spacer(minLength: 0)
        }
        .appCard()
    }

    // MARK: Stats

    private var statsRow: some View {
        let recent = profile.games.prefix(10), previous = profile.games.dropFirst(10).prefix(10)
        let accuracyDelta = delta(average(recent), average(previous))
        let rating = attempts.first?.ratingAfter
        let weekChange = rating.map { $0 - (ratingAtWeekStart ?? PuzzleRating.start) }
        return HStack(spacing: 16) {
            StatTile(title: "Streak", value: "\(streak) day\(streak == 1 ? "" : "s")",
                     detail: bestStreak > 0 ? "Best: \(bestStreak) day\(bestStreak == 1 ? "" : "s")" : "Finish a session to start one")
            StatTile(title: "Puzzle rating", value: rating.map { "\(Int($0.rounded()))" } ?? "–",
                     detail: weekChange.map { String(format: "%+.0f this week", $0) },
                     detailColor: (weekChange ?? 0) >= 0 ? AppStyle.accent : AppStyle.coral)
            StatTile(title: "Accuracy · last 10", value: average(recent).map { String(format: "%.1f%%", $0) } ?? "–",
                     detail: accuracyDelta.map { String(format: "%+.1f vs the 10 before", $0) },
                     detailColor: (accuracyDelta ?? 0) >= 0 ? AppStyle.accent : AppStyle.coral)
        }
    }

    // MARK: Session numbers

    private struct Count {
        var done = 0
        var total = 0
        var fraction: Double { total == 0 ? 0 : Double(done) / Double(total) }
        var text: String { "\(done) of \(total)" }
    }

    /// From today's session (or a preview of the one you'd start), how much of each part is done.
    private func ringCounts(_ today: SessionLog?) -> (mistakes: Count, openings: Count, puzzles: Count) {
        let steps = today?.steps ?? previewSteps
        let finished = today?.stepIndex ?? 0
        var mistakes = Count(), openings = Count(), puzzles = Count()
        for (index, step) in steps.enumerated() {
            let done = index < finished
            switch step {
            case .mistakes(let n):
                mistakes.total += n
                if done { mistakes.done += n }
            case .openings(let n):
                openings.total += n
                if done { openings.done += n }
            case .puzzles(_, _, let n):
                puzzles.total += n
            case .review:
                break
            }
        }
        if today != nil {
            let solvedToday = attempts.prefix(while: { Calendar.current.isDateInToday($0.date) }).count
            puzzles.done = min(puzzles.total, solvedToday)
        }
        return (mistakes, openings, puzzles)
    }

    private var previewSteps: [SessionStep] {
        let focus = (insights.plan?.focus.map(\.area) ?? profile.focus)
            .compactMap { area in area.puzzleTheme.map { (title: area.title, theme: $0) } }
        return SessionBuilder.build(minutes: minutes, dueCards: dueCards, focus: focus, review: nil,
                                    puzzlesAvailable: PuzzleStore.isInstalled, dueOpenings: dueOpenings)
    }

    private func headline(_ today: SessionLog?) -> String {
        if today?.completed == true { return "Session done. Nice work." }
        return streak > 0 ? "Keep the streak: \(streak) day\(streak == 1 ? "" : "s")" : "Start a streak today"
    }

    private func buttonTitle(_ today: SessionLog?) -> String {
        guard let today else { return "Start session" }
        return today.completed ? "Another session" : "Continue session"
    }

    private func puzzleLabel(_ today: SessionLog?) -> String {
        let steps = today?.steps ?? previewSteps
        for step in steps {
            if case .puzzles(_, let title, _) = step { return "\(title) puzzles" }
        }
        return "Puzzles"
    }

    private var todaysSession: SessionLog? {
        sessions.first { Calendar.current.isDateInToday($0.date) }
    }

    // MARK: Streaks and numbers

    private var completedDays: Set<Date> {
        Set(sessions.filter(\.completed).map { Calendar.current.startOfDay(for: $0.date) })
    }

    /// Days in a row with a finished session, counting back from today (or yesterday if today isn't done).
    private var streak: Int {
        let calendar = Calendar.current, days = completedDays
        var day = calendar.startOfDay(for: .now)
        if !days.contains(day) { day = calendar.date(byAdding: .day, value: -1, to: day) ?? day }
        var count = 0
        while days.contains(day) {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }

    private var bestStreak: Int {
        let calendar = Calendar.current
        var best = 0, run = 0
        var previous: Date?
        for day in completedDays.sorted() {
            if let previous, calendar.date(byAdding: .day, value: 1, to: previous) == day { run += 1 } else { run = 1 }
            best = max(best, run)
            previous = day
        }
        return best
    }

    private var ratingAtWeekStart: Double? {
        let start = PlanBuilder.weekStart(for: .now)
        return attempts.first { $0.date < start }?.ratingAfter
    }

    /// Latest example of the top focus area, else the newest game's worst move.
    private var reviewAction: GameJump? {
        if let focus = insights.plan?.focus.first?.area ?? profile.focus.first,
           let jump = (insights.liveArea(focus.key) ?? focus).examples.first { return jump }
        return profile.games.lazy.compactMap(\.worst).first
    }

    private func average(_ games: ArraySlice<GameBrief>) -> Double? {
        let values = games.compactMap(\.accuracy)
        return values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    private func delta(_ now: Double?, _ before: Double?) -> Double? {
        guard let now, let before else { return nil }
        return now - before
    }


}
