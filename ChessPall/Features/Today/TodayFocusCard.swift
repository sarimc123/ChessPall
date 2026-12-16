import SwiftUI

/// Today: the week's three focus areas with their weight and trend.
struct TodayFocusCard: View {
    @Environment(AppEnvironment.self) private var environment

    private var insights: InsightsStore { environment.insights }

    var body: some View { focusCard }

    private var focusCard: some View {
        let focus = insights.plan?.focus.map(\.area) ?? insights.profile.focus
        let colors: [(Color, Color)] = [(AppStyle.coral, AppStyle.coralTint), (AppStyle.gold, AppStyle.goldTint),
                                        (AppStyle.blue, AppStyle.blueTint)]
        let top = focus.map { (insights.liveArea($0.key) ?? $0).impact }.max() ?? 1
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("This week's focus").font(.title3.weight(.black))
                Spacer()
                Button("Plan") { environment.navigator.sidebar = .progress }.buttonStyle(.link)
            }
            if focus.isEmpty {
                Text("Not enough recurring errors yet.").foregroundStyle(AppStyle.tertiaryText)
            }
            ForEach(Array(focus.prefix(3).enumerated()), id: \.element.id) { index, area in
                let live = insights.liveArea(area.key) ?? area
                let color = colors[index % colors.count]
                HStack(spacing: 12) {
                    Text("\(index + 1)").font(.headline.weight(.black)).foregroundStyle(color.0)
                        .frame(width: 36, height: 36).background(color.1, in: .rect(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 6) {
                        Text(area.title).font(.body.weight(.heavy))
                        BarView(fraction: live.impact / max(top, 0.01), color: color.0)
                    }
                    Text(trendText(live.trend)).font(.footnote.weight(.heavy)).foregroundStyle(trendColor(live.trend))
                        .frame(width: 92, alignment: .trailing)
                }
            }
        }
        .appCard()
    }

    private func trendText(_ trend: FocusArea.Trend) -> String {
        switch trend {
        case .improving: "Improving"
        case .steady: "Steady"
        case .worse: "Getting worse"
        case .unknown: "New"
        }
    }

    private func trendColor(_ trend: FocusArea.Trend) -> Color {
        switch trend {
        case .improving: AppStyle.accent
        case .worse: AppStyle.coral
        default: AppStyle.tertiaryText
        }
    }
}
