import SwiftUI

/// Chess.com-style summary: accuracy, label counts, phase accuracy, time.
struct ReviewSummaryView: View {
    let white: PlayerSummary
    let black: PlayerSummary
    let whiteName: String
    let blackName: String

    private let order: [MoveClass] = [.brilliant, .great, .best, .excellent, .good, .book,
                                      .inaccuracy, .mistake, .miss, .blunder]

    var body: some View {
        ScrollView {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                GridRow {
                    Text("")
                    Text(whiteName).bold().lineLimit(1)
                    Text(blackName).bold().lineLimit(1)
                }
                GridRow {
                    Text("Accuracy")
                    percent(white.accuracy).bold()
                    percent(black.accuracy).bold()
                }
                Divider()
                ForEach(order, id: \.self) { moveClass in
                    GridRow {
                        HStack(spacing: 6) {
                            ClassificationBadge(moveClass: moveClass, size: 14)
                            Text(moveClass.title)
                        }
                        Text("\(white.counts[moveClass] ?? 0)").monospacedDigit()
                        Text("\(black.counts[moveClass] ?? 0)").monospacedDigit()
                    }
                }
                Divider()
                ForEach(GamePhase.allCases, id: \.self) { phase in
                    GridRow {
                        Text(phase.title)
                        percent(white.phaseAccuracy[phase])
                        percent(black.phaseAccuracy[phase])
                    }
                }
                if let whiteTime = white.time, let blackTime = black.time {
                    Divider()
                    GridRow {
                        Text("Avg time / move")
                        Text(seconds(whiteTime.averageSeconds))
                        Text(seconds(blackTime.averageSeconds))
                    }
                    GridRow {
                        Text("Low-time moves")
                        Text("\(whiteTime.lowTimeMoves)")
                        Text("\(blackTime.lowTimeMoves)")
                    }
                    GridRow {
                        Text("Errors in low time")
                        Text("\(whiteTime.errorsInLowTime)")
                        Text("\(blackTime.errorsInLowTime)")
                    }
                    GridRow {
                        Text("Fast errors (< 2 s)")
                        Text("\(whiteTime.fastErrors)")
                        Text("\(blackTime.fastErrors)")
                    }
                }
            }
            .font(.callout)
            .padding(12)
        }
    }

    private func percent(_ value: Double?) -> Text {
        Text(value.map { String(format: "%.1f%%", $0) } ?? "–").monospacedDigit()
    }

    private func seconds(_ value: Double?) -> String {
        value.map { String(format: "%.1fs", $0) } ?? "–"
    }
}
