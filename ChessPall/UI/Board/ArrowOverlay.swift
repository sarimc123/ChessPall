import SwiftUI
import ChessKit

struct BoardArrow: Identifiable {
    let from: Square
    let to: Square
    let color: Color
    var id: String { from.notation + to.notation }
}

/// Draws arrows on top of the board.
struct ArrowOverlay: View {
    let arrows: [BoardArrow]
    let squareSize: CGFloat
    let isFlipped: Bool

    var body: some View {
        Canvas { context, _ in
            for arrow in arrows {
                let start = center(of: arrow.from)
                let end = center(of: arrow.to)
                let dx = end.x - start.x
                let dy = end.y - start.y
                let length = (dx * dx + dy * dy).squareRoot()
                guard length > 0 else { continue }

                let shaft = squareSize * 0.18
                let headWidth = squareSize * 0.45
                let headLength = min(squareSize * 0.45, length * 0.6)
                let shaftEnd = length - headLength

                var path = Path()
                path.move(to: CGPoint(x: 0, y: -shaft / 2))
                path.addLine(to: CGPoint(x: shaftEnd, y: -shaft / 2))
                path.addLine(to: CGPoint(x: shaftEnd, y: -headWidth / 2))
                path.addLine(to: CGPoint(x: length, y: 0))
                path.addLine(to: CGPoint(x: shaftEnd, y: headWidth / 2))
                path.addLine(to: CGPoint(x: shaftEnd, y: shaft / 2))
                path.addLine(to: CGPoint(x: 0, y: shaft / 2))
                path.closeSubpath()

                let transform = CGAffineTransform(translationX: start.x, y: start.y)
                    .rotated(by: atan2(dy, dx))
                context.fill(path.applying(transform), with: .color(arrow.color.opacity(0.8)))
            }
        }
        .allowsHitTesting(false)
    }

    /// Same square layout as BoardView.
    private func center(of square: Square) -> CGPoint {
        let col = isFlipped ? 8 - square.file.number : square.file.number - 1
        let row = isFlipped ? square.rank.value - 1 : 8 - square.rank.value
        return CGPoint(x: (CGFloat(col) + 0.5) * squareSize, y: (CGFloat(row) + 0.5) * squareSize)
    }
}
