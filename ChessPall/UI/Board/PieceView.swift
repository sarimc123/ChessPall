import SwiftUI
import AppKit
import ChessKit

/// Draws a piece. Uses an asset named like "wN" / "bP" if one exists,
/// otherwise falls back to a Unicode glyph.
struct PieceView: View {
    let piece: Piece

    var body: some View {
        if let image = NSImage(named: assetName) {
            Image(nsImage: image).resizable().scaledToFit()
        } else {
            GeometryReader { geo in
                Text(glyph)
                    .font(.system(size: geo.size.height * 0.85))
                    .foregroundStyle(piece.color == .white ? Color.white : Color.black)
                    .shadow(color: piece.color == .white ? .black : .white.opacity(0.6), radius: 0.8)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
        }
    }

    private var assetName: String { piece.color.rawValue + letter }   // "w" / "b" + letter

    private var letter: String {
        switch piece.kind {
        case .king: "K"
        case .queen: "Q"
        case .rook: "R"
        case .bishop: "B"
        case .knight: "N"
        case .pawn: "P"
        }
    }

    private var glyph: String {
        switch piece.kind {
        case .king: "♚"
        case .queen: "♛"
        case .rook: "♜"
        case .bishop: "♝"
        case .knight: "♞"
        case .pawn: "♟\u{FE0E}"
        }
    }
}
