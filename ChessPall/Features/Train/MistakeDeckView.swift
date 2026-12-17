import SwiftUI

/// Board + Retry panel for reviewing your own mistakes.
struct MistakeDeckView: View {
    let viewModel: MistakeDeckViewModel
    let onDone: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            if let retry = viewModel.retry {
                BoardView(position: retry.position,
                          lastMove: retry.lastMove,
                          isFlipped: !retry.moverIsWhite,
                          arrows: retry.answerArrow.map {
                              [BoardArrow(from: $0.from, to: $0.to, color: MoveClass.best.color, label: retry.bestSAN)]
                          } ?? [],
                          selectedSquare: retry.selected,
                          targets: retry.targets,
                          hintSquare: retry.hintSquare,
                          onTap: { retry.tap($0) })
                    .clipShape(.rect(cornerRadius: 6))
                    .padding(16)
                    .frame(minWidth: 400, minHeight: 400)
            } else {
                Spacer()
            }
            panel.frame(width: 300).background(AppStyle.cardBackground)
        }
        .onDisappear { viewModel.cancel() }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(viewModel.title).font(.headline)
                Spacer()
                if !viewModel.isFinished {
                    Text("Card \(viewModel.index + 1) of \(viewModel.cards.count)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(12)
            Divider()
            if viewModel.isFinished {
                summary.padding(12)
            } else if let card = viewModel.current, let retry = viewModel.retry {
                HStack(alignment: .top, spacing: 8) {
                    ClassificationBadge(moveClass: card.moveClass, size: 16)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("In your game you played \(card.playedSAN) (\(card.moveClass.title.lowercased())).")
                            .font(.callout)
                        if let source = viewModel.explanation?.source {
                            Text(source).font(.caption).foregroundStyle(AppStyle.tertiaryText)
                        }
                    }
                }
                .padding(12)
                RetryPanelView(retry: retry) { onDone() }
                if retry.isFinished, let why = viewModel.explanation {
                    whyCard(why)
                }
                HStack {
                    Spacer()
                    Button(retry.isFinished ? "Next card" : "Skip") { viewModel.next() }
                        .appPrimaryButton()
                        .keyboardShortcut(.defaultAction)
                }
                .padding(12)
            }
            Spacer()
        }
    }

    /// Shown after solving or revealing, so it doesn't give the answer away.
    private func whyCard(_ why: MistakeExplainer.Explanation) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Why", systemImage: "lightbulb.fill")
                .font(.subheadline.weight(.heavy))
                .foregroundStyle(AppStyle.gold)
            Text(why.text)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            if !why.bestLine.isEmpty {
                Text("Best line: \(why.bestLine.joined(separator: " "))")
                    .font(.caption.monospaced())
                    .foregroundStyle(AppStyle.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AppStyle.goldTint, in: .rect(cornerRadius: 10))
        .padding(.horizontal, 12)
    }

    private var summary: some View {
        let fast = viewModel.grades.filter { $0 == .fast }.count
        let failed = viewModel.grades.filter { $0 == .failed }.count
        return VStack(alignment: .leading, spacing: 10) {
            Text(viewModel.cards.isEmpty ? "Nothing due" : "Deck done").font(.title2.weight(.black))
            if !viewModel.cards.isEmpty {
                Text("\(fast) quick · \(viewModel.grades.count - fast - failed) slow · \(failed) missed")
                Text("Missed cards come back tomorrow; the rest move further out.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Button("Continue") { onDone() }.appPrimaryButton()
        }
    }
}
