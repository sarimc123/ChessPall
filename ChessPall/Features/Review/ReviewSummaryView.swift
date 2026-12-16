import SwiftUI

/// Summary tab: accuracy tiles, move labels (rows with zero on both sides hidden), phases, clock.
struct ReviewSummaryView: View {
    let white: PlayerSummary
    let black: PlayerSummary
    let whiteName: String
    let blackName: String

    private let order: [MoveClass] = [.brilliant, .great, .best, .excellent, .good, .book,
                                      .inaccuracy, .mistake, .miss, .blunder]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    tile(whiteName, white.accuracy, isWhite: true)
                    tile(blackName, black.accuracy, isWhite: false)
                }
                card("Moves") {
                    ForEach(order.filter { (white.counts[$0] ?? 0) + (black.counts[$0] ?? 0) > 0 }, id: \.self) { moveClass in
                        row {
                            ClassificationBadge(moveClass: moveClass, size: 18)
                            Text(moveClass.title).font(.callout.weight(.semibold))
                        } left: { count(white.counts[moveClass] ?? 0, moveClass) } right: { count(black.counts[moveClass] ?? 0, moveClass) }
                    }
                }
                card("Accuracy by phase") {
                    ForEach(GamePhase.allCases, id: \.self) { phase in
                        let w = white.phaseAccuracy[phase], b = black.phaseAccuracy[phase]
                        if w != nil || b != nil {
                            row { Text(phase.title).font(.callout.weight(.semibold)) } left: { percent(w, better: (w ?? 0) > (b ?? 0)) } right: { percent(b, better: (b ?? 0) > (w ?? 0)) }
                        }
                    }
                }
                if let wt = white.time, let bt = black.time {
                    card("Clock") {
                        row { Text("Average per move").font(.callout.weight(.semibold)) } left: { plain(seconds(wt.averageSeconds)) } right: { plain(seconds(bt.averageSeconds)) }
                        row { Text("Moves in time trouble").font(.callout.weight(.semibold)) } left: { plain("\(wt.lowTimeMoves)") } right: { plain("\(bt.lowTimeMoves)") }
                        row { Text("Errors in time trouble").font(.callout.weight(.semibold)) } left: { warn(wt.errorsInLowTime) } right: { warn(bt.errorsInLowTime) }
                        row { Text("Errors in under 2 s").font(.callout.weight(.semibold)) } left: { warn(wt.fastErrors) } right: { warn(bt.fastErrors) }
                    }
                }
            }
            .padding(14)
        }
    }

    // MARK: Pieces

    private func tile(_ name: String, _ accuracy: Double?, isWhite: Bool) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 3).fill(isWhite ? Color.white : AppStyle.raised)
                    .frame(width: 12, height: 12)
                Text(name).font(.caption.weight(.heavy)).foregroundStyle(AppStyle.tertiaryText).lineLimit(1)
            }
            Text(accuracy.map { String(format: "%.1f", $0) } ?? "–")
                .font(.system(size: 28, weight: .black)).monospacedDigit()
            Text("accuracy").font(.caption2.weight(.bold)).foregroundStyle(AppStyle.tertiaryText)
            if let rating = (isWhite ? white : black).estimatedRating {
                Text("≈ \(rating) game rating").font(.caption.weight(.heavy)).foregroundStyle(AppStyle.accent)
                    .padding(.top, 4)
                    .help("Rough estimate from average centipawn loss, not an official rating.")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(AppStyle.pageBackground, in: .rect(cornerRadius: 12))
    }

    private func card(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased()).font(.caption.weight(.heavy)).tracking(0.8).foregroundStyle(AppStyle.tertiaryText)
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppStyle.pageBackground, in: .rect(cornerRadius: 12))
    }

    /// Label on the left, White's value, Black's value.
    private func row(@ViewBuilder _ label: () -> some View, @ViewBuilder left: () -> some View,
                     @ViewBuilder right: () -> some View) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) { label() }
            Spacer(minLength: 4)
            left().frame(width: 56, alignment: .trailing)
            right().frame(width: 56, alignment: .trailing)
        }
    }

    private func count(_ n: Int, _ moveClass: MoveClass) -> some View {
        Text("\(n)").font(.callout.weight(n > 0 ? .heavy : .regular).monospacedDigit())
            .foregroundStyle(n > 0 && moveClass.isError ? moveClass.color : n > 0 ? .white : AppStyle.tertiaryText)
    }

    private func percent(_ value: Double?, better: Bool) -> some View {
        Text(value.map { String(format: "%.1f%%", $0) } ?? "–").font(.callout.weight(.bold).monospacedDigit())
            .foregroundStyle(better ? AppStyle.accent : .white)
    }

    private func plain(_ text: String) -> some View {
        Text(text).font(.callout.weight(.bold).monospacedDigit())
    }

    private func warn(_ n: Int) -> some View {
        Text("\(n)").font(.callout.weight(.bold).monospacedDigit()).foregroundStyle(n > 0 ? AppStyle.coral : .white)
    }

    private func seconds(_ value: Double?) -> String {
        value.map { String(format: "%.1fs", $0) } ?? "–"
    }
}
