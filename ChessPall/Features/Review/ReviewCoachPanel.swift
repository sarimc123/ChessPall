import SwiftUI

/// Review side panel, top part: accuracy, the coach bubble, actions and key-moment navigation.
struct ReviewCoachPanel: View {
    let viewModel: ReviewViewModel
    let record: GameRecord
    let onAnalyze: () -> Void
    var onPlayOut: (() -> Void)? = nil

    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        if let progress = viewModel.analysisProgress {
            VStack(alignment: .leading, spacing: 6) {
                ProgressView(value: Double(progress.done), total: Double(max(progress.total, 1)))
                    .tint(AppStyle.accent)
                Text("Analyzing position \(progress.done) of \(progress.total)…")
                    .font(.caption).foregroundStyle(AppStyle.tertiaryText)
            }
            .padding(16)
        } else if let analysis = viewModel.analysis {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    accuracyTile(record.myColor == "white" ? "You" : "White", analysis.whiteAccuracy)
                    accuracyTile(record.myColor == "black" ? "You" : "Black", analysis.blackAccuracy)
                }
                if let ply = viewModel.currentPly {
                    CoachBubble(moveClass: ply.classification,
                                title: "\(ply.playedSAN) · \(ply.classification.title)",
                                text: viewModel.coachText ?? "",
                                eval: ply.evalAfter.text,
                                motifs: ply.motifs?.dropFirst().map(\.text) ?? [])
                } else {
                    CoachBubble(moveClass: .book, title: "Let's review",
                                text: "Step through with → or jump between key moments with ↓.", eval: "")
                }
                actions
                Text("Space line · B best arrow · R retry · ↑↓ key moments")
                    .font(.caption2).foregroundStyle(AppStyle.tertiaryText)
            }
            .padding(16)
        } else if record.analysisStatus == "running" {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Analyzing in the background…").font(.callout).foregroundStyle(AppStyle.tertiaryText)
            }
            .padding(16)
        } else {
            Button("Analyze with Stockfish") { onAnalyze() }
                .appPrimaryButton()
                .padding(16)
        }
    }

    private var actions: some View {
        FlowLayout(spacing: 8) {
            if viewModel.canRetry {
                Button("Retry") { viewModel.toggleRetry(engine: environment.engine) }
                    .buttonStyle(ChunkyButtonStyle(color: AppStyle.accent))
                    .controlSize(.small)
            }
            Button("Show line") { viewModel.toggleLine() }.appSecondaryButton()
            if let onPlayOut {
                Button("Play from here") { onPlayOut() }.appSecondaryButton()
                    .help("Play this position out against Stockfish")
            }
            Button("Previous", systemImage: "chevron.up") { viewModel.previousKeyMoment() }
                .labelStyle(.iconOnly)
                .appSecondaryButton()
                .keyboardShortcut(.upArrow, modifiers: [])
                .help("Previous key moment")
            Button("Next key moment") { viewModel.nextKeyMoment() }
                .appSecondaryButton()
                .keyboardShortcut(.downArrow, modifiers: [])
        }
        .overlay(alignment: .bottomTrailing) {
            Text(viewModel.keyMomentText).font(.caption).foregroundStyle(AppStyle.tertiaryText)
                .offset(y: 18)
        }
        .padding(.bottom, 14)
    }

    private func accuracyTile(_ title: String, _ value: Double?) -> some View {
        VStack(spacing: 2) {
            Text(title.uppercased()).font(.caption.weight(.heavy)).foregroundStyle(AppStyle.tertiaryText)
            Text(value.map { String(format: "%.1f", $0) } ?? "–").font(.system(size: 28, weight: .black)).monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(AppStyle.pageBackground, in: .rect(cornerRadius: 12))
    }
}
