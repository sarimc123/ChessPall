import SwiftUI
import ChessKit

struct BoardArrow: Identifiable {
    let from: Square
    let to: Square
    let color: Color
    var label: String? = nil
    var id: String { from.notation + to.notation }
}

/// Draws arrows (with optional labels) on top of the board.
struct ArrowOverlay: View {
    let arrows: [BoardArrow]
    let squareSize: CGFloat
    let isFlipped: Bool

    var body: some View {
        Canvas { context, size in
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

                if let label = arrow.label {
                    let text = context.resolve(
                        Text(label)
                            .font(.system(size: max(10, squareSize * 0.2), weight: .bold))
                            .foregroundStyle(.white))
                    let textSize = text.measure(in: CGSize(width: 400, height: 100))
                    var rect = CGRect(x: end.x - textSize.width / 2 - 6,
                                      y: end.y - squareSize * 0.62 - textSize.height / 2 - 3,
                                      width: textSize.width + 12, height: textSize.height + 6)
                    rect.origin.x = min(max(rect.origin.x, 2), size.width - rect.width - 2)
                    rect.origin.y = min(max(rect.origin.y, 2), size.height - rect.height - 2)
                    context.fill(Path(roundedRect: rect, cornerRadius: rect.height / 2), with: .color(arrow.color))
                    context.draw(text, at: CGPoint(x: rect.midX, y: rect.midY))
                }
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
