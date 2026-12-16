import SwiftUI
import SwiftData
import Charts

/// This week in rings, accuracy over time, the weekly plan, what costs you most, phases, openings.
/// (Named ProgressPageView so it doesn't clash with SwiftUI.ProgressView.)
struct ProgressPageView: View {
    @Environment(AppEnvironment.self) private var environment
    @Query(filter: #Predicate<GameRecord> { $0.analysisStatus == "done" }) private var analyzed: [GameRecord]
    @Query(sort: \SessionLog.date, order: .reverse) private var sessions: [SessionLog]
    @Query(sort: \PuzzleAttempt.date, order: .reverse) private var attempts: [PuzzleAttempt]
    @AppStorage(SettingsKeys.insightsIncludeBullet) private var includeBullet = false
    @AppStorage(SettingsKeys.sessionMinutes) private var sessionMinutes = 20

    private var insights: InsightsStore { environment.insights }
    private var profile: WeaknessProfile { insights.profile }
    private static let planColors = [AppStyle.coral, AppStyle.gold, AppStyle.blue]
    static let weeklyPuzzleGoal = 50

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ScreenTitle(title: "Progress",
                            subtitle: profile.isEmpty ? nil : "Your last \(profile.games.count) analyzed games · recent games count more")
                if profile.isEmpty {
                    Text("Progress appears once games are analyzed.").foregroundStyle(AppStyle.tertiaryText).appCard()
                } else {
                    HStack(alignment: .top, spacing: 16) {
                        weekCard.frame(maxWidth: 380)
                        accuracyCard
                    }
                    planSection
                    HStack(alignment: .top, spacing: 16) {
                        costsCard
                        phaseCard.frame(maxWidth: 340)
                    }
                    if !profile.openings.isEmpty { openingsCard }
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .task(id: "\(analyzed.count)-\(includeBullet)") { await insights.refresh() }
    }

    // MARK: This week

    private var weekCard: some View {
        let start = PlanBuilder.weekStart(for: .now)
        let week = sessions.filter { $0.date >= start }
        let minutes = Int((week.reduce(0) { $0 + $1.seconds } / 60).rounded())
        let done = week.filter(\.completed).count
        let puzzles = attempts.prefix { $0.date >= start }.count
        let minuteGoal = sessionMinutes * 7
        return HStack(spacing: 22) {
            ActivityRings(rings: [
                .init(progress: Double(minutes) / Double(max(1, minuteGoal)), color: AppStyle.red, track: AppStyle.redTrack),
                .init(progress: Double(done) / 7, color: AppStyle.gold, track: AppStyle.goldTint),
                .init(progress: Double(puzzles) / Double(Self.weeklyPuzzleGoal), color: AppStyle.accent, track: AppStyle.accentTrack),
            ], lineWidth: 14)
            .frame(width: 140, height: 140)
            VStack(alignment: .leading, spacing: 10) {
                Text("THIS WEEK").font(.footnote.weight(.heavy)).tracking(1).foregroundStyle(AppStyle.tertiaryText)
                goalLine("\(minutes)", " / \(minuteGoal) min", AppStyle.red)
                goalLine("\(done)", " / 7 sessions", AppStyle.gold)
                goalLine("\(puzzles)", " / \(Self.weeklyPuzzleGoal) puzzles", AppStyle.accent)
            }
        }
        .appCard()
    }

    private func goalLine(_ value: String, _ rest: String, _ color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(value).font(.title2.weight(.black)).foregroundStyle(color).monospacedDigit()
            Text(rest).foregroundStyle(AppStyle.tertiaryText)
        }
    }

    private struct ChartPoint: Identifiable {
        let id: Int            // game number, oldest = 1
        let accuracy: Double
    }

    private var accuracyCard: some View {
        let points = Array(profile.games.reversed().enumerated()).compactMap { index, game in
            game.accuracy.map { ChartPoint(id: index + 1, accuracy: $0) }
        }
        let average = points.indices.map { i in
            let window = points[max(0, i - 4)...i]
            return ChartPoint(id: points[i].id, accuracy: window.reduce(0) { $0 + $1.accuracy } / Double(window.count))
        }
        let recent = profile.games.prefix(10).compactMap(\.accuracy)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Accuracy").font(.title3.weight(.black))
                Spacer()
                if !recent.isEmpty {
                    Text(String(format: "%.1f%% last 10", recent.reduce(0, +) / Double(recent.count)))
                        .font(.headline.weight(.heavy)).foregroundStyle(AppStyle.accent)
                }
            }
            Chart {
                ForEach(average) { point in
                    AreaMark(x: .value("Game", point.id), y: .value("Accuracy", point.accuracy))
                        .foregroundStyle(AppStyle.accent.opacity(0.15))
                        .interpolationMethod(.catmullRom)
                    LineMark(x: .value("Game", point.id), y: .value("Accuracy", point.accuracy))
                        .foregroundStyle(AppStyle.accent)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                        .interpolationMethod(.catmullRom)
                }
                ForEach(points) { point in
                    PointMark(x: .value("Game", point.id), y: .value("Accuracy", point.accuracy))
                        .foregroundStyle(AppStyle.tertiaryText.opacity(0.6))
                        .symbolSize(16)
                }
            }
            .chartYScale(domain: 0...100)
            .chartXAxis(.hidden)
            .frame(height: 150)
            Text("Oldest → newest · line = 5-game average").font(.caption).foregroundStyle(AppStyle.tertiaryText)
        }
        .appCard()
    }

    // MARK: Plan

    @ViewBuilder
    private var planSection: some View {
        let focus = insights.plan?.focus ?? []
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("This week's plan").font(.title2.weight(.black))
                Spacer()
                if let plan = insights.plan {
                    Text("Built \(plan.createdAt.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption).foregroundStyle(AppStyle.tertiaryText)
                }
                Button("Rebuild") { insights.rebuildPlan() }.appSecondaryButton()
            }
            if focus.isEmpty {
                Text("Not enough recurring errors yet. Analyze a few more games.")
                    .foregroundStyle(AppStyle.tertiaryText).appCard()
            } else {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(Array(focus.enumerated()), id: \.element.id) { index, item in
                        PlanFocusCard(number: index + 1, item: item, color: Self.planColors[index % Self.planColors.count])
                    }
                }
            }
        }
    }

    // MARK: Costs, phases, openings

    private var costsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What costs you the most").font(.title3.weight(.black))
            if profile.areas.isEmpty {
                Text("No recurring weaknesses found.").foregroundStyle(AppStyle.tertiaryText)
            } else {
                WeaknessChartView(areas: Array(profile.areas.prefix(8))) { environment.navigator.open($0) }
            }
        }
        .appCard()
    }

    private var phaseCard: some View {
        let rates = GamePhase.allCases.compactMap { phase in profile.phaseLossPerMove[phase].map { (phase, $0) } }
        let worst = rates.map(\.1).max()
        return VStack(alignment: .leading, spacing: 14) {
            Text("By phase").font(.title3.weight(.black))
            ForEach(rates, id: \.0) { phase, rate in
                HStack {
                    Text(phase.title)
                    Spacer()
                    Text(String(format: "%.1f%% lost / move", rate)).font(.body.weight(.heavy)).monospacedDigit()
                        .foregroundStyle(rate == worst && rates.count > 1 ? AppStyle.coral : .white)
                }
            }
            Divider().overlay(AppStyle.raised)
            HStack {
                Text("Winning positions not won")
                Spacer()
                Text("\(profile.conversionChances)").font(.body.weight(.heavy))
            }
        }
        .appCard()
    }

    private var openingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Openings (3+ games)").font(.title3.weight(.black))
            Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 8) {
                GridRow {
                    Text("Opening"); Text("Color"); Text("Games"); Text("Score"); Text("Lost / move")
                }
                .font(.caption.weight(.bold)).foregroundStyle(AppStyle.tertiaryText)
                ForEach(profile.openings.prefix(10)) { stat in
                    GridRow {
                        Text(stat.name).lineLimit(1)
                        Text(stat.asWhite ? "White" : "Black").foregroundStyle(AppStyle.secondaryText)
                        Text("\(stat.games)").monospacedDigit()
                        Text("\(Int((stat.score * 100).rounded()))%").monospacedDigit().fontWeight(.heavy)
                            .foregroundStyle(stat.score < 0.45 ? AppStyle.coral : stat.score >= 0.55 ? AppStyle.accent : .white)
                        Text(String(format: "%.1f%%", stat.lossPerMove)).monospacedDigit()
                    }
                }
            }
        }
        .appCard()
    }
}
