import SwiftUI

/// One focus area of this week's plan: colored stripe, before → now, its tasks with buttons, example games.
struct PlanFocusCard: View {
    let number: Int
    let item: WeeklyFocus
    let color: Color

    @Environment(AppEnvironment.self) private var environment

    private var live: FocusArea { environment.insights.liveArea(item.area.key) ?? item.area }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Rectangle().fill(color).frame(height: 5).padding(.horizontal, -20).padding(.top, -20)
            HStack(alignment: .firstTextBaseline) {
                Text("\(number) · \(item.area.title)").font(.title3.weight(.black))
                Spacer()
                TrendBadge(trend: live.trend)
            }
            Text(rateText).font(.footnote.weight(.semibold)).foregroundStyle(AppStyle.tertiaryText)
            Text(live.detail).font(.callout).foregroundStyle(AppStyle.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 10) {
                ForEach(item.tasks) { task in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: icon(task.kind)).foregroundStyle(color).frame(width: 18)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title).font(.callout.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                            Text(task.frequency).font(.caption).foregroundStyle(AppStyle.tertiaryText)
                        }
                        Spacer(minLength: 4)
                        if let action = action(for: task) {
                            Button(action.label) { environment.navigator.train(action.request) }
                                .buttonStyle(ChipButtonStyle(foreground: .white, background: AppStyle.accent))
                                .controlSize(.small)
                        }
                    }
                }
            }
            if !live.examples.isEmpty {
                HStack(spacing: 6) {
                    Text("Examples").font(.caption.weight(.bold)).foregroundStyle(AppStyle.tertiaryText)
                    ForEach(Array(live.examples.enumerated()), id: \.offset) { index, jump in
                        Button("\(index + 1)") { environment.navigator.open(jump) }
                            .buttonStyle(ChipButtonStyle())
                            .help(describe(jump))
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .appCard()
        .clipShape(.rect(cornerRadius: 16))
    }

    private var rateText: String {
        if let before = live.rateBefore, let now = live.rateNow {
            return live.kind == .phase
                ? String(format: "%.1f%% → %.1f%% lost per move", before, now)
                : String(format: "%.1f → %.1f per 100 moves", before, now)
        }
        return String(format: "%.1f%% winning chances per 100 moves", live.impact)
    }

    /// Puzzle tasks start a run of that theme; deck tasks review due cards with this tag.
    private func action(for task: PlanTask) -> (label: String, request: AppNavigator.TrainRequest)? {
        let area = live
        if task.kind == .puzzles, let theme = area.puzzleTheme, PuzzleStore.isInstalled {
            return ("Start", .puzzles(theme: theme, title: area.title))
        }
        if task.id.hasSuffix(".endgames") { return ("Open", .endgames) }
        if task.id.hasSuffix(".deck") { return ("Review", .mistakes(tag: area.key)) }
        if area.kind == .opening, task.kind == .drill { return ("Openings", .openings) }
        return nil
    }

    private func describe(_ jump: GameJump) -> String {
        let opponent = environment.insights.profile.games.first { $0.id == jump.gameID }?.opponent ?? "?"
        return "vs \(opponent) · move \((jump.ply + 1) / 2)"
    }

    private func icon(_ kind: PlanTask.Kind) -> String {
        switch kind {
        case .puzzles: "puzzlepiece.fill"
        case .review: "arrow.counterclockwise"
        case .drill: "repeat"
        case .habit: "checklist"
        }
    }
}
