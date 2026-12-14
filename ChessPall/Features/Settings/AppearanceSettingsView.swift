import SwiftUI
import AppKit

/// Settings → Appearance (pieces, board, sound) and Credits.
struct AppearanceSettingsView: View {
    @AppStorage(SettingsKeys.pieceSet) private var pieceSet = PieceSet.staunty.rawValue
    @AppStorage(SettingsKeys.boardTheme) private var boardTheme = BoardTheme.green.id
    @AppStorage(SettingsKeys.soundOn) private var soundOn = true

    var body: some View {
        Section("Appearance") {
            LabeledContent("Pieces") {
                HStack(spacing: 10) {
                    ForEach(PieceSet.allCases) { set in
                        tile(selected: pieceSet == set.rawValue, title: set.title) { pieceSet = set.rawValue } content: {
                            piecePreview(set)
                        }
                    }
                }
            }
            LabeledContent("Board") {
                HStack(spacing: 10) {
                    ForEach(BoardTheme.all) { theme in
                        tile(selected: boardTheme == theme.id, title: theme.name) { boardTheme = theme.id } content: {
                            Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                                GridRow { theme.light; theme.dark }
                                GridRow { theme.dark; theme.light }
                            }
                            .frame(width: 44, height: 44)
                        }
                    }
                }
            }
            Toggle("Move sounds", isOn: $soundOn)
        }
        Section("Credits") {
            ForEach(PieceSet.allCases) { Text("Pieces: \($0.credit)") }
            Text("Sounds: Lichess \"standard\" set (lila, AGPLv3+)")
            Text("Puzzles and opening names: Lichess databases (CC0)")
            Text("Engine: Stockfish (GPLv3), stockfishchess.org")
        }
        .font(.callout)
        .foregroundStyle(.secondary)
    }

    /// Selectable tile with a caption.
    private func tile(selected: Bool, title: String, action: @escaping () -> Void,
                      @ViewBuilder content: () -> some View) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                content()
                    .clipShape(.rect(cornerRadius: 6))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 2.5)
                    }
                Text(title).font(.caption)
            }
        }
        .buttonStyle(.plain)
    }

    /// Knight and queen of a set on a light square, drawn directly from the asset catalog.
    private func piecePreview(_ set: PieceSet) -> some View {
        HStack(spacing: 0) {
            ForEach(["wN", "bQ"], id: \.self) { name in
                if let image = NSImage(named: "\(set.rawValue)_\(name)") {
                    Image(nsImage: image).resizable().interpolation(.high).frame(width: 30, height: 30)
                }
            }
        }
        .padding(4)
        .background(BoardTheme.named(boardTheme).light)
    }
}
