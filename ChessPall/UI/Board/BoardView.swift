import SwiftUI
import ChessKit

/// Board: squares, coordinates, last-move highlight, sliding pieces, arrows, move sounds.
/// Pass `onTap` to make it playable: click-click or drag-and-drop (both call onTap with squares).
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
    var playsSounds = true

    @AppStorage(SettingsKeys.boardTheme) private var themeID = BoardTheme.green.id
    @State private var drag: (from: Square, location: CGPoint)?
    @State private var justDropped = false

    private var theme: BoardTheme { BoardTheme.named(themeID) }

    /// Only show the floating piece once the board has actually selected it.
    private var dragged: Square? { drag.flatMap { $0.from == selectedSquare ? $0.from : nil } }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height) / 8
            ZStack(alignment: .topLeading) {
                squares(size: size)
                PieceLayer(position: position, squareSize: size, isFlipped: isFlipped,
                           hidden: dragged, animate: !justDropped)
                ArrowOverlay(arrows: arrows, squareSize: size, isFlipped: isFlipped)
                if let from = dragged, let drag, let piece = position.pieces.first(where: { $0.square == from }) {
                    PieceView(piece: piece)
                        .frame(width: size * 1.1, height: size * 1.1)
                        .position(drag.location)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: size * 8, height: size * 8)
            .contentShape(Rectangle())
            .gesture(boardGesture(size: size), including: onTap == nil ? .none : .all)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .onChange(of: position) {
            if playsSounds, let lastMove { SoundPlayer.shared.play(for: lastMove) }
            justDropped = false
        }
    }

    // MARK: Input

    /// One gesture for both: a short press is a click, a longer move is a drag.
    private func boardGesture(size: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let moved = hypot(value.translation.width, value.translation.height) > 4
                if drag == nil, moved, let from = square(at: value.startLocation, size: size) {
                    if selectedSquare != from { onTap?(from) }
                    drag = (from: from, location: value.location)
                } else if drag != nil {
                    drag?.location = value.location
                }
            }
            .onEnded { value in
                defer { drag = nil }
                if let current = drag {
                    if current.from == selectedSquare, let to = square(at: value.location, size: size), to != current.from {
                        justDropped = targets.contains(to)
                        onTap?(to)
                    }
                } else if let square = square(at: value.startLocation, size: size) {
                    onTap?(square)
                }
            }
    }

    private func square(at point: CGPoint, size: CGFloat) -> Square? {
        let col = Int(point.x / size), row = Int(point.y / size)
        guard (0..<8).contains(col), (0..<8).contains(row), point.x >= 0, point.y >= 0 else { return nil }
        return square(row: row, col: col)
    }

    // MARK: Drawing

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
    }
}
