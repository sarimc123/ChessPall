import SwiftUI

/// Small colored circle with the label's symbol.
struct ClassificationBadge: View {
    let moveClass: MoveClass
    var size: CGFloat = 14

    var body: some View {
        Text(moveClass.badgeText)
            .font(.system(size: size * 0.6, weight: .heavy))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(moveClass.color, in: .circle)
            .help(moveClass.title)
    }
}

extension MoveClass {
    var color: Color {
        switch self {
        case .brilliant: Color(red: 0.11, green: 0.68, blue: 0.65)
        case .great: Color(red: 0.36, green: 0.55, blue: 0.85)
        case .best: Color(red: 0.40, green: 0.68, blue: 0.24)
        case .excellent: Color(red: 0.59, green: 0.78, blue: 0.36)
        case .good: Color(red: 0.55, green: 0.65, blue: 0.55)
        case .book: Color(red: 0.66, green: 0.53, blue: 0.40)
        case .forced: Color.gray
        case .inaccuracy: Color(red: 0.94, green: 0.74, blue: 0.16)
        case .mistake: Color(red: 0.93, green: 0.53, blue: 0.17)
        case .miss: Color(red: 0.96, green: 0.45, blue: 0.42)
        case .blunder: Color(red: 0.86, green: 0.20, blue: 0.18)
        }
    }

    var badgeText: String {
        switch self {
        case .brilliant: "!!"
        case .great: "!"
        case .best: "★"
        case .excellent: "👍"
        case .good: "✓"
        case .book: "B"
        case .forced: "→"
        case .inaccuracy: "?!"
        case .mistake: "?"
        case .miss: "✕"
        case .blunder: "??"
        }
    }
}
