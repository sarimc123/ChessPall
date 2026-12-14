import SwiftUI
import ChessKit

/// Two-column move list with label badges. Click a move to jump to it.
struct MoveListView: View {
    let game: LoadedGame
    let currentPly: Int
    var classes: [MoveClass]? = nil
    let onSelect: (Int) -> Void

    private struct Row: Identifiable {
        let number: Int
        var whitePly: Int?
        var blackPly: Int?
        var id: Int { number }
    }

    private var rows: [Row] {
        var rows: [Row] = []
        for (i, index) in game.indices.enumerated() {
            if index.color == .white || rows.last?.number != index.number {
                rows.append(Row(number: index.number))
            }
            if index.color == .white {
                rows[rows.count - 1].whitePly = i + 1
            } else {
                rows[rows.count - 1].blackPly = i + 1
            }
        }
        return rows
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(rows) { row in
                        HStack(spacing: 4) {
                            Text("\(row.number).")
                                .foregroundStyle(.secondary)
                                .frame(width: 36, alignment: .trailing)
                            cell(row.whitePly, placeholder: "…")
                            cell(row.blackPly, placeholder: "")
                        }
                        .id(row.number)
                    }
                }
                .padding(8)
            }
            .onChange(of: currentPly) { _, ply in
                guard ply > 0 else { return }
                withAnimation { proxy.scrollTo(game.indices[ply - 1].number) }
            }
        }
        .font(.system(.body, design: .monospaced))
    }

    @ViewBuilder
    private func cell(_ ply: Int?, placeholder: String) -> some View {
        if let ply {
            HStack(spacing: 4) {
                Text(game.moves[ply - 1].san)
                if let moveClass = badge(for: ply) {
                    ClassificationBadge(moveClass: moveClass, size: 13)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(ply == currentPly ? Color.accentColor.opacity(0.3) : Color.clear,
                        in: .rect(cornerRadius: 4))
            .contentShape(.rect)
            .onTapGesture { onSelect(ply) }
        } else {
            Text(placeholder)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 6)
        }
    }

    /// Show badges for notable moves only, to keep the list readable.
    private func badge(for ply: Int) -> MoveClass? {
        guard let classes, ply - 1 < classes.count else { return nil }
        let moveClass = classes[ply - 1]
        return [.good, .excellent, .forced].contains(moveClass) ? nil : moveClass
    }
}
