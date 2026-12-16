import SwiftUI

/// Today: the newest analyzed games with result and blunder count; click opens the worst moment.
struct TodayGamesCard: View {
    @Environment(AppEnvironment.self) private var environment

    private var profile: WeaknessProfile { environment.insights.profile }

    var body: some View { newGamesCard }

    private var newGamesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("New games").font(.title3.weight(.black))
            if profile.games.isEmpty {
                Text("Analyzed games show up here.").foregroundStyle(AppStyle.tertiaryText)
            }
            ForEach(profile.games.prefix(4)) { game in
                Button {
                    environment.navigator.open(game.worst ?? GameJump(gameID: game.id, ply: 0))
                } label: {
                    HStack(spacing: 12) {
                        Text(game.score == 1 ? "W" : game.score == 0 ? "L" : "D")
                            .font(.headline.weight(.black)).foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(game.score == 1 ? AppStyle.accent : game.score == 0 ? Color(hex: 0xC94A3F) : Color(hex: 0x7A7875),
                                        in: .rect(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("vs \(game.opponent)").font(.body.weight(.bold)).lineLimit(1)
                            Text(game.playedAt.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption).foregroundStyle(AppStyle.tertiaryText)
                        }
                        Spacer()
                        if game.blunders > 0 {
                            Text("\(game.blunders) blunder\(game.blunders == 1 ? "" : "s")")
                                .font(.caption.weight(.heavy)).foregroundStyle(AppStyle.coral)
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(AppStyle.coralTint, in: .rect(cornerRadius: 6))
                        } else {
                            Text("Clean").font(.caption.weight(.bold)).foregroundStyle(AppStyle.tertiaryText)
                        }
                    }
                    .padding(10)
                    .background(AppStyle.pageBackground, in: .rect(cornerRadius: 12))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .appCard()
    }
}
