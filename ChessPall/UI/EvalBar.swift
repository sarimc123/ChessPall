import SwiftUI

/// Vertical bar: white share = White's win %.
struct EvalBar: View {
    let score: EngineScore?
    var isFlipped = false

    var body: some View {
        GeometryReader { geo in
            let white = score.map { WinProbability.percent($0, forWhite: true) / 100 } ?? 0.5
            ZStack(alignment: isFlipped ? .top : .bottom) {
                Rectangle().fill(Color(white: 0.25))
                Rectangle().fill(Color(white: 0.95)).frame(height: geo.size.height * white)
            }
            .overlay(alignment: (white >= 0.5) != isFlipped ? .bottom : .top) {
                if let score {
                    Text(score.text.replacingOccurrences(of: "+", with: ""))
                        .font(.system(size: 9, weight: .bold).monospacedDigit())
                        .foregroundStyle(white >= 0.5 ? Color.black : Color.white)
                        .padding(.vertical, 4)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: white)
        }
        .clipShape(.rect(cornerRadius: 3))
    }
}
