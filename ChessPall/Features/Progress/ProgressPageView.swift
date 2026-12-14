import SwiftUI
import SwiftData
import Charts

/// Weekly plan with live trends, accuracy over time, weakness ranking, phases, openings.
/// (Named ProgressPageView so it doesn't clash with SwiftUI.ProgressView.)
struct ProgressPageView: View {
    @Environment(AppEnvironment.self) private var environment
    @Query(filter: #Predicate<GameRecord> { $0.analysisStatus == "done" }) private var analyzed: [GameRecord]
    @AppStorage(SettingsKeys.insightsIncludeBullet) private var includeBullet = false

    private var insights: InsightsStore { environment.insights }
    private var profile: WeaknessProfile { insights.profile }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if profile.isEmpty {
                    ContentUnavailableView("No analyzed games yet", systemImage: "chart.line.uptrend.xyaxis",
                                           description: Text("Progress appears once games are analyzed."))
                } else {
                    planSection
                    section("Accuracy over time") { accuracyChart }
                    if !profile.areas.isEmpty {
                        section("What costs you the most") {
                            WeaknessChartView(areas: Array(profile.areas.prefix(8))) { environment.navigator.open($0) }
                        }
                    }
                    section("By phase") { phaseRows }
                    if !profile.openings.isEmpty { section("Openings (3+ games)") { openingRows } }
                    Text("Based on your last \(profile.games.count) analyzed games (\(profile.moveCount) of your moves). Recent games count more.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Progress")
        .task(id: "\(analyzed.count)-\(includeBullet)") { await insights.refresh() }
    }

    // MARK: Plan

    @ViewBuilder
    private var planSection: some View {
        let focus = insights.plan?.focus ?? []
        section("This week's plan") {
            if focus.isEmpty {
                Text("Not enough recurring errors yet. Analyze a few more games.").foregroundStyle(.secondary)
            }
            ForEach(Array(focus.enumerated()), id: \.element.id) { index, item in
                focusCard(index + 1, item)
            }
            HStack {
                if let plan = insights.plan {
                    Text("Built \(plan.createdAt.formatted(date: .abbreviated, time: .shortened)). Rebuilds each week or after 10 new games.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Rebuild now") { insights.rebuildPlan() }
            }
        }
    }

    private func focusCard(_ number: Int, _ item: WeeklyFocus) -> some View {
        let live = insights.liveArea(item.area.key) ?? item.area
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("\(number). \(item.area.title)").font(.headline)
                TrendBadge(trend: live.trend)
                Spacer()
                if let before = live.rateBefore, let now = live.rateNow, live.kind != .phase {
                    Text(String(format: "%.1f → %.1f per 100 moves", before, now))
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            Text(live.detail).font(.callout).foregroundStyle(.secondary)
            ForEach(item.tasks) { task in
                HStack(alignment: .firstTextBaseline) {
                    Image(systemName: icon(task.kind)).frame(width: 18)
                    Text(task.title)
                    Spacer()
                    Text(isLater(task, live) ? "Opening trainer (M9)" : task.frequency)
                        .font(.caption).foregroundStyle(.secondary)
                    if let action = action(for: task, live) {
                        Button(action.label) { environment.navigator.train(action.request) }
                            .controlSize(.small)
                    }
                }
                .opacity(isLater(task, live) ? 0.5 : 1)
            }
            if !live.examples.isEmpty {
                HStack {
                    Text("Examples:").font(.caption).foregroundStyle(.secondary)
                    ForEach(Array(live.examples.enumerated()), id: \.offset) { index, jump in
                        Button("\(index + 1)") { environment.navigator.open(jump) }
                            .help(describe(jump))
                    }
                }
            }
        }
        .padding(14)
        .background(.quaternary.opacity(0.4), in: .rect(cornerRadius: 10))
    }

    // MARK: Charts and tables

    private struct ChartPoint: Identifiable {
        let id: Int            // game number, oldest = 1
        let accuracy: Double
    }

    private var accuracyChart: some View {
        let points = Array(profile.games.reversed().enumerated()).compactMap { index, game in
            game.accuracy.map { ChartPoint(id: index + 1, accuracy: $0) }
        }
        let average = points.indices.map { i in
            let window = points[max(0, i - 4)...i]
            return ChartPoint(id: points[i].id, accuracy: window.reduce(0) { $0 + $1.accuracy } / Double(window.count))
        }
        return Chart {
            ForEach(points) { point in
                PointMark(x: .value("Game", point.id), y: .value("Accuracy", point.accuracy))
                    .foregroundStyle(.secondary)
                    .symbolSize(20)
            }
            ForEach(average) { point in
                LineMark(x: .value("Game", point.id), y: .value("Accuracy", point.accuracy))
                    .foregroundStyle(Color.accentColor)
                    .interpolationMethod(.catmullRom)
            }
        }
        .chartYScale(domain: 0...100)
        .chartXAxisLabel("Games, oldest → newest (line = 5-game average)")
        .frame(height: 200)
    }

    private var phaseRows: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(GamePhase.allCases, id: \.self) { phase in
                if let rate = profile.phaseLossPerMove[phase] {
                    HStack {
                        Text(phase.title).frame(width: 110, alignment: .leading)
                        Text(String(format: "%.1f%% winning chances lost per move", rate))
                            .font(.callout.monospacedDigit())
                    }
                }
            }
            Text("Winning positions (80%+) not won: \(profile.conversionChances)")
                .font(.callout).padding(.top, 4)
        }
    }

    private var openingRows: some View {
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
            GridRow {
                Text("Opening"); Text("Color"); Text("Games"); Text("Score"); Text("Lost / move")
            }
            .font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(profile.openings.prefix(10)) { stat in
                GridRow {
                    Text(stat.name).lineLimit(1)
                    Text(stat.asWhite ? "White" : "Black")
                    Text("\(stat.games)").monospacedDigit()
                    Text("\(Int((stat.score * 100).rounded()))%").monospacedDigit()
                        .foregroundStyle(stat.score < 0.45 ? .red : .primary)
                    Text(String(format: "%.1f%%", stat.lossPerMove)).monospacedDigit()
                }
            }
        }
    }

    // MARK: Helpers

    /// Puzzle tasks start a run of that theme; deck tasks review due cards with this tag.
    private func action(for task: PlanTask, _ area: FocusArea) -> (label: String, request: AppNavigator.TrainRequest)? {
        if task.kind == .puzzles, let theme = area.puzzleTheme, PuzzleStore.isInstalled {
            return ("Start", .puzzles(theme: theme, title: area.title))
        }
        if task.id.hasSuffix(".deck") { return ("Review", .mistakes(tag: area.key)) }
        return nil
    }

    private func isLater(_ task: PlanTask, _ area: FocusArea) -> Bool {
        task.kind == .drill && area.kind == .opening
    }

    private func section(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title2.bold())
            content()
        }
    }

    private func describe(_ jump: GameJump) -> String {
        let opponent = profile.games.first { $0.id == jump.gameID }?.opponent ?? "?"
        return "vs \(opponent) · move \((jump.ply + 1) / 2)"
    }

    private func icon(_ kind: PlanTask.Kind) -> String {
        switch kind {
        case .puzzles: "puzzlepiece"
        case .review: "arrow.counterclockwise"
        case .drill: "repeat"
        case .habit: "checklist"
        }
    }
}
