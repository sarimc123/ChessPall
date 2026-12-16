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
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(rows) { row in
                        HStack(spacing: 4) {
                            Text("\(row.number)")
                                .font(.callout.weight(.semibold).monospacedDigit())
                                .foregroundStyle(AppStyle.tertiaryText)
                                .frame(width: 30, alignment: .trailing)
                            cell(row.whitePly, placeholder: "…")
                            cell(row.blackPly, placeholder: "")
                        }
                        .padding(.vertical, 2)
                        .background(row.number % 2 == 0 ? AppStyle.pageBackground.opacity(0.35) : .clear)
                        .id(row.number)
                    }
                }
                .padding(.vertical, 8)
            }
            .onChange(of: currentPly) { _, ply in
                guard ply > 0 else { return }
                withAnimation { proxy.scrollTo(game.indices[ply - 1].number) }
            }
        }
        .font(.body.weight(.semibold))
    }

    @ViewBuilder
    private func cell(_ ply: Int?, placeholder: String) -> some View {
        if let ply {
            HStack(spacing: 5) {
                Text(game.moves[ply - 1].san)
                    .font(.body.weight(ply == currentPly ? .heavy : .semibold))
                    .foregroundStyle(ply == currentPly ? Color.white : AppStyle.secondaryText)
                if let moveClass = badge(for: ply) {
                    ClassificationBadge(moveClass: moveClass, size: 14)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(ply == currentPly ? AppStyle.raised : Color.clear, in: .rect(cornerRadius: 6))
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .onTapGesture { onSelect(ply) }
        } else {
            Text(placeholder)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 6)
        }
    }

    /// Badges only where something happened (brilliant, great, and every error), so the list stays calm.
    private func badge(for ply: Int) -> MoveClass? {
        guard let classes, ply - 1 < classes.count else { return nil }
        let moveClass = classes[ply - 1]
        return [.brilliant, .great, .inaccuracy, .mistake, .miss, .blunder].contains(moveClass) ? moveClass : nil
    }
}
