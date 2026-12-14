import SwiftUI
import Charts

/// Horizontal bars: Win% lost per 100 moves for each weakness. Click a bar to open its latest example.
struct WeaknessChartView: View {
    let areas: [FocusArea]
    let onOpen: (GameJump) -> Void

    var body: some View {
        Chart(areas) { area in
            BarMark(x: .value("Win% lost per 100 moves", area.impact),
                    y: .value("Weakness", area.title))
                .foregroundStyle(color(area.kind))
                .annotation(position: .trailing) {
                    Text(String(format: "%.1f", area.impact)).font(.caption2).foregroundStyle(.secondary)
                }
        }
        .chartXAxisLabel("Winning chances lost per 100 of your moves")
        .chartOverlay { proxy in
            GeometryReader { _ in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .onTapGesture { location in
                        if let title: String = proxy.value(atY: location.y),
                           let jump = areas.first(where: { $0.title == title })?.examples.first {
                            onOpen(jump)
                        }
                    }
            }
        }
        .frame(height: CGFloat(max(1, areas.count)) * 32 + 40)
    }

    private func color(_ kind: FocusArea.Kind) -> Color {
        switch kind {
        case .tactic: MoveClass.mistake.color
        case .phase: .blue
        case .time: .purple
        case .opening: MoveClass.book.color
        case .conversion: MoveClass.miss.color
        }
    }
}
