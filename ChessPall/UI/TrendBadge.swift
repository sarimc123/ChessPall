import SwiftUI

/// Arrow showing whether a weakness is getting better (lower rate) or worse.
struct TrendBadge: View {
    let trend: FocusArea.Trend

    var body: some View {
        switch trend {
        case .improving: label("arrow.down.right", "Improving", .green)
        case .worse: label("arrow.up.right", "Getting worse", .red)
        case .steady: label("arrow.right", "Steady", .secondary)
        case .unknown: EmptyView()
        }
    }

    private func label(_ symbol: String, _ help: String, _ color: Color) -> some View {
        Image(systemName: symbol)
            .font(.caption.bold())
            .foregroundStyle(color)
            .help(help)
    }
}
