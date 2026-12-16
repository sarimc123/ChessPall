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

/// The app's one look: Chess.com-like dark charcoal with a green accent, plus Fitness-style ring colors.
enum AppStyle {
    // Surfaces
    static let pageBackground = Color(hex: 0x302E2B)
    static let cardBackground = Color(hex: 0x262421)
    static let raised = Color(hex: 0x3C3A37)
    // Text
    static let secondaryText = Color(hex: 0xC3C2C1)
    static let tertiaryText = Color(hex: 0xA7A6A2)
    // Accent (buttons, "good")
    static let accent = Color(hex: 0x81B64C)
    static let accentEdge = Color(hex: 0x537A2E)
    static let accentTrack = Color(hex: 0x33421F)
    // Ring / category colors with their dark tints
    static let red = Color(hex: 0xFA412D)
    static let redTrack = Color(hex: 0x4A2B29)
    static let coral = Color(hex: 0xFA8A7B)
    static let coralTint = Color(hex: 0x5A2E2A)
    static let gold = Color(hex: 0xF7C631)
    static let goldTint = Color(hex: 0x4A3D24)
    static let blue = Color(hex: 0x6FB3F0)
    static let blueTint = Color(hex: 0x23384A)
    static let purple = Color(hex: 0xC792EA)
    // Session banner
    static let banner = Color(hex: 0x3A4A2A)
    static let bannerLabel = Color(hex: 0xB6E07F)
    static let bannerText = Color(hex: 0xD6E7C3)
    static let bannerControl = Color(hex: 0x2C3A20)
}

extension Color {
    /// 0xRRGGBB
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

extension View {
    /// Rounded card used on Today, Train and Progress.
    func appCard(tint: Color? = nil) -> some View {
        padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((tint ?? .clear).opacity(0.18), in: .rect(cornerRadius: 16))
            .background(AppStyle.cardBackground, in: .rect(cornerRadius: 16))
    }

    /// Secondary action: raised gray, rounded.
    func appSecondaryButton() -> some View {
        buttonStyle(RaisedButtonStyle())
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
            .padding(.horizontal, 28)
            .padding(.vertical, 13)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(color.mix(with: .black, by: 0.35)).offset(y: 5)
                    RoundedRectangle(cornerRadius: 12).fill(color)
                }
            }
            .offset(y: configuration.isPressed ? 4 : 0)
            .padding(.bottom, 5)
            .contentShape(Rectangle())
    }
}

/// Secondary button: raised charcoal, rounded, bold.
struct RaisedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(AppStyle.raised.opacity(configuration.isPressed ? 0.7 : 1), in: .rect(cornerRadius: 10))
            .contentShape(Rectangle())
    }
}
