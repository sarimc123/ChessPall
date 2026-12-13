import SwiftUI
import AppKit

/// Paste a PGN to review. (M2 adds Chess.com / Lichess usernames here.)
struct ImportSheet: View {
    let viewModel: ReviewViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Paste PGN").font(.headline)
            TextEditor(text: $text)
                .font(.system(.body, design: .monospaced))
                .frame(minWidth: 520, minHeight: 300)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(nsColor: .separatorColor)))
            if let message = viewModel.errorMessage {
                Text(message).foregroundStyle(.red).font(.callout)
            }
            HStack {
                Button("Paste from Clipboard") {
                    text = NSPasteboard.general.string(forType: .string) ?? text
                }
                Spacer()
                Button("Cancel", role: .cancel) {
                    viewModel.errorMessage = nil
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                Button("Load") {
                    if viewModel.load(pgn: text) { dismiss() }
                }
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
    }
}
