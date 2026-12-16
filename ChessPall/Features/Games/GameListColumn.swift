import SwiftUI

/// The games column: grouped by day, compact rows with result, opponent, time control, opening and your accuracy.
struct GameListColumn: View {
    let games: [GameRecord]
    @Binding var selectedID: String?

    private struct Day: Identifiable {
        let id: Date
        let games: [GameRecord]
    }

    private var days: [Day] {
        let calendar = Calendar.current
        var result: [Day] = []
        for game in games {
            let day = calendar.startOfDay(for: game.playedAt)
            if result.last?.id == day {
                result[result.count - 1] = Day(id: day, games: result[result.count - 1].games + [game])
            } else {
                result.append(Day(id: day, games: [game]))
            }
        }
        return result
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4, pinnedViews: .sectionHeaders) {
                    ForEach(days) { day in
                        Section {
                            ForEach(day.games) { game in
                                GameListRow(game: game, selected: game.id == selectedID) { selectedID = game.id }
                                    .id(game.id)
                            }
                        } header: {
                            header(day)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
            }
            .onChange(of: selectedID) { _, id in
                if let id { withAnimation { proxy.scrollTo(id) } }
            }
        }
    }

    private func header(_ day: Day) -> some View {
        let wins = day.games.filter { $0.outcome == .win }.count
        let losses = day.games.filter { $0.outcome == .loss }.count
        return HStack {
            Text(title(for: day.id)).font(.subheadline.weight(.heavy))
            Spacer()
            Text("\(wins)W · \(losses)L · \(day.games.count - wins - losses)D")
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(AppStyle.tertiaryText)
        }
        .padding(.horizontal, 8)
        .padding(.top, 14)
        .padding(.bottom, 6)
        .background(AppStyle.cardBackground)
    }

    private func title(for day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }
}

/// One game: result badge, opponent + rating, time-control icon + opening, your accuracy.
private struct GameListRow: View {
    let game: GameRecord
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(result.text)
                    .font(.subheadline.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(result.color, in: .rect(cornerRadius: 7))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(game.opponent).font(.body.weight(.bold)).lineLimit(1)
                        if let rating = game.oppRating {
                            Text("\(rating)").font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(AppStyle.tertiaryText)
                        }
                    }
                    HStack(spacing: 5) {
                        Image(systemName: timeIcon).font(.caption2.weight(.bold))
                        Text(game.openingName ?? game.timeClass.capitalized).lineLimit(1)
                    }
                    .font(.caption)
                    .foregroundStyle(AppStyle.tertiaryText)
                }
                Spacer(minLength: 4)
                accuracy
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(selected ? AppStyle.raised : hovering ? AppStyle.raised.opacity(0.45) : .clear,
                        in: .rect(cornerRadius: 10))
            .contentShape(.rect(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help("\(game.timeClass.capitalized) · \(game.playedAt.formatted(date: .abbreviated, time: .shortened))")
    }

    @ViewBuilder
    private var accuracy: some View {
        if let value = game.myAccuracy {
            Text(String(format: "%.0f", value))
                .font(.caption.weight(.heavy).monospacedDigit())
                .foregroundStyle(value >= 80 ? AppStyle.accent : value >= 65 ? AppStyle.gold : AppStyle.coral)
                .help("Your accuracy")
        } else if game.analysisStatus == "running" {
            ProgressView().controlSize(.mini)
        } else {
            Circle().fill(AppStyle.raised).frame(width: 6, height: 6).help("Not analyzed yet")
        }
    }

    private var result: (text: String, color: Color) {
        switch game.outcome {
        case .win: ("W", AppStyle.accent)
        case .loss: ("L", Color(hex: 0xC94A3F))
        case .draw: ("D", Color(hex: 0x7A7875))
        }
    }

    private var timeIcon: String {
        switch game.timeClass {
        case "bullet": "bolt.fill"
        case "blitz": "flame.fill"
        case "rapid": "timer"
        case "daily", "correspondence": "sun.max.fill"
        default: "clock"
        }
    }
}
