import SwiftUI

/// Rows of name · bar · value (Win% lost per 100 of your moves). Click a row to open its latest example.
struct WeaknessChartView: View {
    let areas: [FocusArea]
    let onOpen: (GameJump) -> Void

    var body: some View {
        let top = max(areas.map(\.impact).max() ?? 1, 0.01)
        VStack(alignment: .leading, spacing: 10) {
            ForEach(areas) { area in
                Button {
                    if let jump = area.examples.first { onOpen(jump) }
                } label: {
                    HStack(spacing: 12) {
                        Text(area.title)
                            .font(.callout.weight(.semibold))
                            .lineLimit(1)
                            .frame(width: 210, alignment: .leading)
                        BarView(fraction: area.impact / top, color: color(area.kind), height: 14)
                        Text(String(format: "%.1f", area.impact))
                            .font(.callout.weight(.bold).monospacedDigit())
                            .foregroundStyle(AppStyle.tertiaryText)
                            .frame(width: 52, alignment: .trailing)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(area.examples.isEmpty)
                .help(area.examples.isEmpty ? area.detail : "\(area.detail) · click for the latest example")
            }
            Text("Winning chances lost per 100 of your moves · click a row to see an example")
                .font(.caption).foregroundStyle(AppStyle.tertiaryText)
                .padding(.top, 4)
        }
    }

    private func color(_ kind: FocusArea.Kind) -> Color {
        switch kind {
        case .tactic: AppStyle.coral
        case .phase: AppStyle.blue
        case .time: AppStyle.gold
        case .opening: MoveClass.book.color
        case .conversion: AppStyle.purple
        }
    }
}
