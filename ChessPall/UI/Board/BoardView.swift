import SwiftUI
import ChessKit

/// Board: squares, coordinates, last-move highlight, sliding pieces, arrows.
/// Pass `onTap` to make it clickable (selection, legal-move dots, hint square).
struct BoardView: View {
    let position: Position
    var lastMove: Move? = nil
    var isFlipped = false
    var arrows: [BoardArrow] = []
    var highlightColor: Color? = nil
    var selectedSquare: Square? = nil
    var targets: [Square] = []
    var hintSquare: Square? = nil
    var onTap: ((Square) -> Void)? = nil
    var theme: BoardTheme = .standard

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height) / 8
            ZStack(alignment: .topLeading) {
                squares(size: size)
                PieceLayer(position: position, squareSize: size, isFlipped: isFlipped)
                ArrowOverlay(arrows: arrows, squareSize: size, isFlipped: isFlipped)
            }
            .frame(width: size * 8, height: size * 8)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func squares(size: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<8, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { col in
                        cell(square(row: row, col: col), row: row, col: col, size: size)
                    }
                }
            }
        }
    }

    /// Row 0 is the top of the screen. Square raw values: a1 = 0 … h8 = 63.
    private func square(row: Int, col: Int) -> Square {
        let file = isFlipped ? 8 - col : col + 1
        let rank = isFlipped ? row + 1 : 8 - row
        return Square(rawValue: (rank - 1) * 8 + (file - 1))!
    }

    private func cell(_ square: Square, row: Int, col: Int, size: CGFloat) -> some View {
        let isLight = square.color == .light
        let labelColor = isLight ? theme.dark : theme.light
        let highlighted = lastMove?.start == square || lastMove?.end == square
        let isTarget = targets.contains(square)
        let occupied = position.pieces.contains { $0.square == square }

        return ZStack {
            Rectangle().fill(isLight ? theme.light : theme.dark)
            if highlighted {
                Rectangle().fill(highlightColor ?? theme.lastMove)
            }
            if square == selectedSquare {
                Rectangle().fill(Color.yellow.opacity(0.45))
            }
            if square == hintSquare {
                Rectangle().strokeBorder(Color.blue, lineWidth: size * 0.07)
            }
            if isTarget {
                if occupied {
                    Circle().strokeBorder(Color.black.opacity(0.3), lineWidth: size * 0.08)
                } else {
                    Circle().fill(Color.black.opacity(0.25)).frame(width: size * 0.3, height: size * 0.3)
                }
            }
            if col == 0 {
                Text("\(square.rank.value)")
                    .font(.system(size: size * 0.16, weight: .semibold))
                    .foregroundStyle(labelColor)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(size * 0.04)
            }
            if row == 7 {
                Text(square.file.rawValue)
                    .font(.system(size: size * 0.16, weight: .semibold))
                    .foregroundStyle(labelColor)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(size * 0.04)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .onTapGesture { onTap?(square) }
        .allowsHitTesting(onTap != nil)
    }
}
