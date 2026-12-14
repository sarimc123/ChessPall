import SwiftUI
import SwiftData

/// Home screen: one big next action, new games, this week's focus, a few numbers.
struct TodayView: View {
    @Environment(AppEnvironment.self) private var environment
    @Query(filter: #Predicate<GameRecord> { $0.analysisStatus == "done" }) private var analyzed: [GameRecord]
    @AppStorage(SettingsKeys.insightsIncludeBullet) private var includeBullet = false

    private var insights: InsightsStore { environment.insights }
    private var profile: WeaknessProfile { insights.profile }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(Date.now.formatted(date: .complete, time: .omitted))
                    .font(.title3).foregroundStyle(.secondary)
                if profile.isEmpty {
                    emptyCard
                } else {
                    primaryCard
                    HStack(alignment: .top, spacing: 16) {
                        newGamesCard
                        focusCard
                    }
                    statsRow
                }
            }
            .padding(24)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Today")
        .task(id: "\(analyzed.count)-\(includeBullet)") { await insights.refresh() }
    }

    // MARK: Cards

    private var emptyCard: some View {
        card {
            Text(insights.isLoading ? "Building your profile…" : "No analyzed games yet").font(.title2.bold())
            Text("Add your usernames in Settings and sync. New games are analyzed in the background, then this page shows what to work on.")
                .foregroundStyle(.secondary)
            Button("Go to Games") { environment.navigator.sidebar = .games }
                .buttonStyle(.borderedProminent)
        }
    }

    @ViewBuilder
    private var primaryCard: some View {
        if let action = primaryAction {
            card(tint: .accentColor) {
                Text("Next up").font(.caption.bold()).foregroundStyle(.secondary)
                Text(action.title).font(.largeTitle.bold())
                Text(action.subtitle).foregroundStyle(.secondary)
                Button("Open the position", systemImage: "arrow.right.circle.fill") {
                    environment.navigator.open(action.jump)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                Text("Daily training sessions arrive with M7.").font(.caption).foregroundStyle(.tertiary)
            }
        }
    }

    private var newGamesCard: some View {
        let week = profile.games.filter { $0.playedAt > Date.now.addingTimeInterval(-7 * 86_400) }
        let blunders = week.reduce(0) { $0 + $1.blunders }
        let worst = week.filter { $0.worst != nil }.max { $0.blunders < $1.blunders }
        return card {
            Text("This week").font(.headline)
            Text(week.isEmpty ? "No new games this week." :
                 "\(week.count) games reviewed · \(blunders) blunder\(blunders == 1 ? "" : "s")")
            if let jump = worst?.worst, blunders > 0 {
                Button("See the worst moment") { environment.navigator.open(jump) }
            }
        }
    }

    private var focusCard: some View {
        let focus = insights.plan?.focus.map(\.area) ?? profile.focus
        return card {
            HStack {
                Text("This week's focus").font(.headline)
                Spacer()
                Button("Plan") { environment.navigator.sidebar = .progress }
                    .buttonStyle(.link)
            }
            if focus.isEmpty {
                Text("Not enough recurring errors yet.").foregroundStyle(.secondary)
            }
            ForEach(focus) { area in
                HStack(spacing: 6) {
                    TrendBadge(trend: (insights.liveArea(area.key) ?? area).trend)
                    Text(area.title)
                    Spacer()
                }
            }
        }
    }

    private var statsRow: some View {
        let recent = profile.games.prefix(10), previous = profile.games.dropFirst(10).prefix(10)
        return HStack(spacing: 16) {
            stat("Games in profile", "\(profile.games.count)", nil)
            stat("Accuracy (last 10)", average(recent).map { String(format: "%.1f%%", $0) } ?? "–",
                 delta(average(recent), average(previous), higherIsBetter: true))
            stat("Blunders per game (last 10)", String(format: "%.1f", blundersPerGame(recent)),
                 previous.isEmpty ? nil : delta(blundersPerGame(recent), blundersPerGame(previous), higherIsBetter: false))
        }
    }

    // MARK: Data

    /// Latest example of the top focus area; otherwise the newest game's worst move.
    private var primaryAction: (title: String, subtitle: String, jump: GameJump)? {
        let focus = insights.plan?.focus.first?.area ?? profile.focus.first
        if let focus, let jump = (insights.liveArea(focus.key) ?? focus).examples.first {
            return ("Review: \(focus.title)", "\(describe(jump)) · your latest example", jump)
        }
        if let jump = profile.games.lazy.compactMap(\.worst).first {
            return ("Review your latest key moment", describe(jump), jump)
        }
        return nil
    }

    private func describe(_ jump: GameJump) -> String {
        let opponent = profile.games.first { $0.id == jump.gameID }?.opponent ?? "?"
        return "vs \(opponent) · move \((jump.ply + 1) / 2)"
    }

    private func average(_ games: ArraySlice<GameBrief>) -> Double? {
        let values = games.compactMap(\.accuracy)
        return values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    private func blundersPerGame(_ games: ArraySlice<GameBrief>) -> Double {
        games.isEmpty ? 0 : Double(games.reduce(0) { $0 + $1.blunders }) / Double(games.count)
    }

    private func delta(_ now: Double?, _ before: Double?, higherIsBetter: Bool) -> (String, Color)? {
        guard let now, let before else { return nil }
        let change = now - before
        guard abs(change) >= 0.05 else { return ("±0", .secondary) }
        let good = higherIsBetter ? change > 0 : change < 0
        return (String(format: "%+.1f vs previous 10", change), good ? .green : .red)
    }

    // MARK: Building blocks

    private func stat(_ title: String, _ value: String, _ delta: (String, Color)?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.bold().monospacedDigit())
            if let delta { Text(delta.0).font(.caption).foregroundStyle(delta.1) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 10))
    }

    private func card(tint: Color = .clear, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(tint.opacity(0.12), in: .rect(cornerRadius: 12))
            .background(.quaternary.opacity(0.4), in: .rect(cornerRadius: 12))
    }
}
