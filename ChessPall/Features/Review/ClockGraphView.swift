import SwiftUI

/// Time spent per move. Tall = slow. Mistakes are colored. Click or drag to jump.
struct ClockGraphView: View {
    let spent: [Double?]        // per ply
    let moverIsWhite: [Bool]    // per ply
    let classes: [MoveClass]    // per ply (may be empty)
    let currentPly: Int
    let onSelect: (Int) -> Void

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            Canvas { context, _ in
                let count = spent.count
                guard count > 0 else { return }
                let longest = max(1, spent.compactMap { $0 }.max() ?? 1)
                let barWidth = size.width / CGFloat(count)

                for i in 0..<count {
                    guard let seconds = spent[i] else { continue }
                    let height = max(1, size.height * CGFloat((seconds / longest).squareRoot()))
                    let rect = CGRect(x: CGFloat(i) * barWidth + 0.5, y: size.height - height,
                                      width: max(1, barWidth - 1), height: height)
                    let moveClass: MoveClass? = i < classes.count ? classes[i] : nil
                    let color: Color = if let moveClass, [.mistake, .blunder, .miss].contains(moveClass) {
                        moveClass.color
                    } else if i < moverIsWhite.count, moverIsWhite[i] {
                        Color(white: 0.85)
                    } else {
                        Color(white: 0.45)
                    }
                    context.fill(Path(rect), with: .color(color))
                }
                if currentPly > 0 {
                    let x = (CGFloat(currentPly) - 0.5) * barWidth
                    context.fill(Path(CGRect(x: x - 1, y: 0, width: 2, height: size.height)),
                                 with: .color(Color.accentColor))
                }
            }
            .background(Color(white: 0.15))
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                guard !spent.isEmpty, size.width > 0 else { return }
                let i = Int(value.location.x / size.width * CGFloat(spent.count)) + 1
                onSelect(min(max(i, 1), spent.count))
            })
        }
        .clipShape(.rect(cornerRadius: 4))
        .help("Time spent per move. Tall bars = long thinks. Colored = mistakes.")
    }
}
