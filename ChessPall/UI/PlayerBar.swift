import SwiftUI

/// Name, rating and clock above / below the board.
struct PlayerBar: View {
    let name: String
    let rating: Int?
    let seconds: Double?
    let isWhite: Bool
    let toMove: Bool

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 6)
                .fill(isWhite ? Color.white : AppStyle.raised)
                .frame(width: 26, height: 26)
            Text(name).font(.body.weight(.heavy)).lineLimit(1)
            if let rating {
                Text("(\(rating))").foregroundStyle(AppStyle.tertiaryText)
            }
            Spacer()
            if let seconds {
                Text(Self.format(seconds))
                    .font(.body.weight(.heavy).monospacedDigit())
                    .foregroundStyle(isWhite ? Color(hex: 0x262421) : .white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(isWhite ? Color.white : AppStyle.raised, in: .rect(cornerRadius: 6))
                    .opacity(toMove ? 1 : 0.6)
            }
        }
        .frame(height: 34)
    }

    /// 3:07, 1:02:45, or 0:09.4 under ten seconds.
    static func format(_ seconds: Double) -> String {
        let s = max(0, seconds)
        if s < 10 { return String(format: "0:%04.1f", s) }
        let total = Int(s.rounded(.down))
        let h = total / 3600, m = (total % 3600) / 60, sec = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }
}
