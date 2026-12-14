import SwiftUI
import ChessKit

/// Draws the pieces and slides them between positions.
struct PieceLayer: View {
    let position: Position
    let squareSize: CGFloat
    let isFlipped: Bool
    var hidden: Square? = nil       // piece being dragged
    var animate = true              // false right after a drop (the piece is already there)

    private struct Placed: Identifiable {
        let id: Int
        let piece: Piece
    }

    @State private var placed: [Placed] = []
    @State private var nextID = 0

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(placed) { item in
                PieceView(piece: item.piece)
                    .padding(squareSize * 0.06)
                    .frame(width: squareSize, height: squareSize)
                    .position(center(of: item.piece.square))
                    .opacity(item.piece.square == hidden ? 0 : 1)
            }
        }
        .frame(width: squareSize * 8, height: squareSize * 8, alignment: .topLeading)
        .allowsHitTesting(false)
        .onAppear { placed = match(position.pieces, to: []) }
        .onChange(of: position) { _, newPosition in
            if animate {
                withAnimation(.easeInOut(duration: 0.18)) {
                    placed = match(newPosition.pieces, to: placed)
                }
            } else {
                placed = match(newPosition.pieces, to: placed)
            }
        }
    }

    /// Pieces that stayed keep their id. A moved piece takes the id of the nearest
    /// same-kind, same-color piece that disappeared, so it slides instead of popping.
    private func match(_ pieces: [Piece], to previous: [Placed]) -> [Placed] {
        var unused = previous
        var result: [Placed] = []
        var moved: [Piece] = []
        var counter = nextID

        for piece in pieces {
            if let i = unused.firstIndex(where: { $0.piece == piece }) {
                result.append(Placed(id: unused[i].id, piece: piece))
                unused.remove(at: i)
            } else {
                moved.append(piece)
            }
        }
        for piece in moved {
            let candidates = unused.indices.filter {
                unused[$0].piece.kind == piece.kind && unused[$0].piece.color == piece.color
            }
            if let i = candidates.min(by: {
                distance(unused[$0].piece.square, piece.square) < distance(unused[$1].piece.square, piece.square)
            }) {
                result.append(Placed(id: unused[i].id, piece: piece))
                unused.remove(at: i)
            } else {
                counter += 1
                result.append(Placed(id: counter, piece: piece))
            }
        }
        nextID = counter
        return result
    }

    private func distance(_ a: Square, _ b: Square) -> Int {
        max(abs(a.file.number - b.file.number), abs(a.rank.value - b.rank.value))
    }

    private func center(of square: Square) -> CGPoint {
        let col = isFlipped ? 8 - square.file.number : square.file.number - 1
        let row = isFlipped ? square.rank.value - 1 : 8 - square.rank.value
        return CGPoint(x: (CGFloat(col) + 0.5) * squareSize, y: (CGFloat(row) + 0.5) * squareSize)
    }
}
