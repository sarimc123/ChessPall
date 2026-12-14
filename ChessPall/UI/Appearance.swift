import SwiftUI

/// Piece sets bundled in Assets.xcassets/Pieces as "<set>_<wN>" (from Lichess's lila repo, see Credits).
enum PieceSet: String, CaseIterable, Identifiable {
    case staunty, cburnett, merida, california

    var id: String { rawValue }
    var title: String { rawValue == "cburnett" ? "cburnett" : rawValue.capitalized }

    var credit: String {
        switch self {
        case .staunty: "Staunty by sadsnake1 · CC BY-NC-SA 4.0"
        case .cburnett: "cburnett by Colin M.L. Burnett · GPLv2+"
        case .merida: "Merida by Armando Hernandez Marroquin · GPLv2+"
        case .california: "California by Jerry S. · CC BY-NC-SA 4.0"
        }
    }
}

/// The app's one look: Chess.com-like. Dark charcoal, green accent, chunky buttons, rounded text.
enum AppStyle {
    static let accent = Color(red: 0.51, green: 0.71, blue: 0.30)
    static let pageBackground = Color(red: 0.19, green: 0.18, blue: 0.17)
    static let cardBackground = Color(red: 0.15, green: 0.14, blue: 0.13)
}

extension View {
    /// Rounded card used on Today, Train and Progress.
    func appCard(tint: Color? = nil) -> some View {
        padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((tint ?? .clear).opacity(0.18), in: .rect(cornerRadius: 12))
            .background(AppStyle.cardBackground, in: .rect(cornerRadius: 12))
    }

    /// Big main action button.
    func appPrimaryButton() -> some View {
        buttonStyle(ChunkyButtonStyle(color: AppStyle.accent))
    }

    /// Page background for a detail screen.
    func appPage() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppStyle.pageBackground)
    }

    /// Root-level look: accent, font design, dark mode.
    func appStyleRoot() -> some View {
        tint(AppStyle.accent)
            .fontDesign(.rounded)
            .preferredColorScheme(.dark)
    }
}

/// Chess.com-style chunky button: solid color, darker "edge" underneath, presses down.
struct ChunkyButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(color.mix(with: .black, by: 0.35)).offset(y: 4)
                    RoundedRectangle(cornerRadius: 10).fill(color)
                }
            }
            .offset(y: configuration.isPressed ? 3 : 0)
            .padding(.bottom, 4)
    }
}
