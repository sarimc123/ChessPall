import SwiftUI

/// White's win % across the game, with phase lines. Click or drag to jump to a move.
struct EvalGraphView: View {
    let values: [Double]          // one per position (index 0 = start)
    let classes: [MoveClass]      // one per ply
    let phaseStarts: [Int]        // [middlegame, endgame] plies
    let currentPly: Int
    let onSelect: (Int) -> Void

    private struct Marker {
        let ply: Int
        let color: Color
    }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack(alignment: .topLeading) {
                Rectangle().fill(Color(white: 0.22))
                whiteArea(in: size).fill(Color(white: 0.88))
                Path { p in
                    p.move(to: CGPoint(x: 0, y: size.height / 2))
                    p.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                }
                .stroke(Color.gray.opacity(0.6), lineWidth: 0.5)
                ForEach(visiblePhaseStarts, id: \.self) { start in
                    Path { p in
                        let x = point(start, in: size).x
                        p.move(to: CGPoint(x: x, y: 0))
                        p.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    .stroke(Color.blue.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
                ForEach(markers, id: \.ply) { marker in
                    Circle()
                        .fill(marker.color)
                        .frame(width: 7, height: 7)
                        .position(point(marker.ply, in: size))
                }
                Rectangle()
                    .fill(Color.accentColor)
                    .frame(width: 2, height: size.height)
                    .position(x: point(currentPly, in: size).x, y: size.height / 2)
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                onSelect(index(at: value.location.x, width: size.width))
            })
        }
        .clipShape(.rect(cornerRadius: 4))
        .help("Eval graph. Dashed lines: middlegame and endgame start.")
    }

    private var visiblePhaseStarts: [Int] {
        Array(Set(phaseStarts.filter { $0 > 0 && $0 < values.count })).sorted()
    }

    private var markers: [Marker] {
        classes.enumerated().compactMap { i, moveClass in
            [.mistake, .miss, .blunder, .great, .brilliant].contains(moveClass)
                ? Marker(ply: i + 1, color: moveClass.color) : nil
        }
    }

    private func point(_ i: Int, in size: CGSize) -> CGPoint {
        guard values.count > 1, values.indices.contains(i) else {
            return CGPoint(x: 0, y: size.height / 2)
        }
        return CGPoint(x: size.width * CGFloat(i) / CGFloat(values.count - 1),
                       y: size.height * (1 - values[i] / 100))
    }

    private func whiteArea(in size: CGSize) -> Path {
        Path { p in
            guard values.count > 1 else { return }
            p.move(to: CGPoint(x: 0, y: size.height))
            for i in values.indices { p.addLine(to: point(i, in: size)) }
            p.addLine(to: CGPoint(x: size.width, y: size.height))
            p.closeSubpath()
        }
    }

    private func index(at x: CGFloat, width: CGFloat) -> Int {
        guard values.count > 1, width > 0 else { return 0 }
        let i = Int((x / width * CGFloat(values.count - 1)).rounded())
        return min(max(i, 0), values.count - 1)
    }
}
