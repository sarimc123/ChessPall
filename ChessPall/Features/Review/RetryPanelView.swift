import SwiftUI

/// Side-panel section shown while retrying a move.
struct RetryPanelView: View {
    let retry: RetryViewModel
    let onExit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Retry \(retry.moveNumberText) \(retry.gameSAN)").font(.headline)
            Text("\(retry.moverIsWhite ? "White" : "Black") to move. Find something better than \(retry.gameSAN). Click a piece, then a square.")
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            feedbackRow
            HStack {
                if retry.isFinished {
                    Button("Try Again", systemImage: "arrow.counterclockwise") { retry.reset() }
                } else {
                    Button("Hint") { retry.hint() }
                        .disabled(retry.showHint)
                    Button("Show Answer") { retry.reveal() }
                }
                Spacer()
                Button("Exit") { onExit() }
                    .keyboardShortcut(.cancelAction)
            }
            if retry.attempts > 0 {
                Text("Attempts: \(retry.attempts)").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(Color.blue.opacity(0.12))
        Divider()
    }

    @ViewBuilder
    private var feedbackRow: some View {
        switch retry.feedback {
        case .yourTurn:
            EmptyView()
        case .checking:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Checking with Stockfish…").font(.callout).foregroundStyle(.secondary)
            }
        case .correct(let text):
            message(text, icon: "checkmark.circle.fill", color: MoveClass.best.color)
        case .wrong(let text):
            message(text, icon: "xmark.circle.fill", color: MoveClass.mistake.color)
        case .revealed(let text):
            message(text, icon: "lightbulb.fill", color: .blue)
        case .failed(let text):
            message(text, icon: "exclamationmark.triangle.fill", color: .red)
        }
    }

    private func message(_ text: String, icon: String, color: Color) -> some View {
        Label {
            Text(text).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: icon).foregroundStyle(color)
        }
        .font(.callout.bold())
    }
}
