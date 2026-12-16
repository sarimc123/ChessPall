import SwiftUI

/// Board + panel for drilling your repertoire lines.
struct OpeningDrillView: View {
    let viewModel: OpeningDrillViewModel
    let onDone: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            BoardView(position: viewModel.position, lastMove: viewModel.lastMove,
                      isFlipped: !viewModel.asWhite,
                      arrows: viewModel.answerArrow.map {
                          [BoardArrow(from: $0.from, to: $0.to, color: MoveClass.best.color, label: viewModel.expectedSAN)]
                      } ?? [],
                      selectedSquare: viewModel.selected, targets: viewModel.targets,
                      onTap: { viewModel.tap($0) })
                .clipShape(.rect(cornerRadius: 6))
                .padding(16)
                .frame(minWidth: 400, minHeight: 400)
            panel.frame(width: 300).background(AppStyle.cardBackground)
        }
        .task { await viewModel.load() }
        .onDisappear { viewModel.cancel() }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("Back", systemImage: "chevron.left") { onDone() }
                    .labelStyle(.iconOnly)
                    .keyboardShortcut(.cancelAction)
                Text(viewModel.title).font(.headline)
            }
            switch viewModel.feedback {
            case .loading:
                ProgressView("Finding your lines…")
            case .empty:
                Text("No repertoire moves to drill yet. Open Openings and add moves (or use \"Fill from my games\").")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Button("Done") { onDone() }
            case .finished:
                summary
            default:
                lineInfo
            }
            Spacer()
        }
        .padding(14)
    }

    @ViewBuilder
    private var lineInfo: some View {
        Text("Line \(viewModel.lineIndex + 1) of \(viewModel.lineCount) · as \(viewModel.asWhite ? "White" : "Black")"
             + (viewModel.isPractice ? " · practice" : ""))
            .font(.caption).foregroundStyle(.secondary)
        Text(lineText).font(.system(.callout, design: .monospaced)).fixedSize(horizontal: false, vertical: true)
        switch viewModel.feedback {
        case .watching:
            Text("Watch the moves…").foregroundStyle(.secondary)
        case .yourMove:
            Text("Your move: play your repertoire move.").font(.headline)
            Button("Show my move") { viewModel.reveal() }.disabled(viewModel.showAnswer)
        case .wrong(let text):
            Label(text, systemImage: "xmark.circle.fill").foregroundStyle(MoveClass.mistake.color)
                .fixedSize(horizontal: false, vertical: true)
        case .lineDone:
            Label("End of your prepared line.", systemImage: "checkmark.seal.fill")
                .font(.headline).foregroundStyle(MoveClass.best.color)
            Button(viewModel.lineIndex + 1 < viewModel.lineCount ? "Next line" : "Finish") { viewModel.nextLine() }
                .appPrimaryButton()
                .keyboardShortcut(.defaultAction)
        default:
            EmptyView()
        }
    }

    private var summary: some View {
        let fast = viewModel.grades.filter { $0 == .fast }.count
        let failed = viewModel.grades.filter { $0 == .failed }.count
        return VStack(alignment: .leading, spacing: 10) {
            Text("Drill done").font(.title2.weight(.black))
            Text("\(viewModel.grades.count) moves · \(fast) instant · \(failed) missed")
            Text("Missed moves come back tomorrow.").font(.caption).foregroundStyle(.secondary)
            Button("Done") { onDone() }.appPrimaryButton()
        }
    }

    /// "1. e4 e5 2. Nf3"
    private var lineText: String {
        viewModel.sanLine.isEmpty ? "Start position"
            : viewModel.sanLine.enumerated().map { i, san in i % 2 == 0 ? "\(i / 2 + 1). \(san)" : san }.joined(separator: " ")
    }
}
