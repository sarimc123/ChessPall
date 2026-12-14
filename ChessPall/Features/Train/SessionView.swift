import SwiftUI

/// Step chips on top, the current step below.
struct SessionView: View {
    let viewModel: SessionViewModel
    let onOpenGame: (GameJump) -> Void
    let onExit: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            switch viewModel.current {
            case .mistakes(let deck):
                MistakeDeckView(viewModel: deck) { viewModel.finishStep() }
                    .id(ObjectIdentifier(deck))
            case .puzzles(let run):
                PuzzleView(viewModel: run) { viewModel.finishStep() }
                    .id(ObjectIdentifier(run))
            case .openings(let drill):
                OpeningDrillView(viewModel: drill) { viewModel.finishStep() }
                    .id(ObjectIdentifier(drill))
            case .review(let jump, let title):
                reviewStep(jump, title)
            case .done:
                doneView
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("Today's session").font(.headline)
            ForEach(Array(viewModel.steps.enumerated()), id: \.offset) { index, step in
                let state = index < viewModel.stepIndex ? "checkmark.circle.fill"
                    : index == viewModel.stepIndex ? "circle.inset.filled" : "circle"
                Label(step.title, systemImage: state)
                    .font(.caption)
                    .foregroundStyle(index == viewModel.stepIndex ? .primary : .secondary)
            }
            Spacer()
            Button("Pause") { onExit() }   // the Train tab pauses (saves time + step)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func reviewStep(_ jump: GameJump, _ title: String) -> some View {
        VStack(spacing: 14) {
            Text("Last step").font(.caption.bold()).foregroundStyle(.secondary)
            Text(title).font(.title.bold())
            Text("Go to move \((jump.ply + 1) / 2), find what went wrong, and try R to retry it.")
                .foregroundStyle(.secondary)
            Button("Open the game") {
                viewModel.finishStep()
                onOpenGame(jump)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Button("Skip") { viewModel.finishStep() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var doneView: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 48)).foregroundStyle(MoveClass.best.color)
            Text("Session done").font(.title.bold())
            Text("\(Int((viewModel.log.seconds / 60).rounded())) minutes today. See you tomorrow.")
                .foregroundStyle(.secondary)
            Button("Back to Train") { onExit() }.buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
