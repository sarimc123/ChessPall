import SwiftUI

struct ReviewView: View {
    let record: GameRecord
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel = ReviewViewModel()
    @State private var analysisTask: Task<Void, Never>?

    var body: some View {
        HStack(spacing: 0) {
            BoardView(position: viewModel.position,
                      lastMove: viewModel.lastMove,
                      isFlipped: viewModel.isFlipped)
                .padding(16)
                .frame(minWidth: 360, minHeight: 360)
            Divider()
            sidePanel.frame(width: 280)
        }
        .toolbar { navigationButtons }
        .task {
            viewModel.load(record: record)
            if viewModel.isFlipped != (record.myColor == "black") { viewModel.flip() }
        }
        .onDisappear { analysisTask?.cancel() }
    }

    private func startAnalysis() {
        analysisTask?.cancel()
        analysisTask = Task { await viewModel.analyze(record: record, engine: environment.engine) }
    }

    // MARK: Side panel

    private var sidePanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let game = viewModel.game {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(name(game.white, "White")) – \(name(game.black, "Black"))").font(.headline)
                    Text(game.result).foregroundStyle(.secondary)
                }
                .padding(12)
                Divider()
                analysisSection
                MoveListView(game: game, currentPly: viewModel.ply,
                             classes: viewModel.analysis?.plies.map(\.classification)) { viewModel.go(to: $0) }
            }
            if let message = viewModel.errorMessage {
                Text(message).foregroundStyle(.red).font(.callout).padding(12)
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var analysisSection: some View {
        if let progress = viewModel.analysisProgress {
            VStack(alignment: .leading, spacing: 4) {
                ProgressView(value: Double(progress.done), total: Double(max(progress.total, 1)))
                Text("Analyzing position \(progress.done) of \(progress.total)…")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(12)
            Divider()
        } else if let analysis = viewModel.analysis {
            VStack(alignment: .leading, spacing: 6) {
                Text("Accuracy  White \(percent(analysis.whiteAccuracy))  ·  Black \(percent(analysis.blackAccuracy))")
                    .font(.callout.monospacedDigit())
                if let ply = viewModel.currentPly {
                    HStack(spacing: 6) {
                        ClassificationBadge(moveClass: ply.classification, size: 18)
                        Text("\(ply.playedSAN) is \(ply.classification.title)").font(.headline)
                    }
                    Text(detail(for: ply)).font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("Step through the moves to see each label.").font(.caption).foregroundStyle(.secondary)
                }
                if let seconds = viewModel.lastDuration {
                    Text("Analyzed \(analysis.plies.count + 1) positions in \(String(format: "%.0f", seconds))s (\(String(format: "%.2f", seconds / Double(analysis.plies.count + 1)))s each)")
                        .font(.caption2).foregroundStyle(.tertiary)
                }
            }
            .padding(12)
            Divider()
        } else {
            Button("Analyze with Stockfish", systemImage: "cpu") { startAnalysis() }
                .padding(12)
            Divider()
        }
    }

    private func detail(for ply: PlyAnalysis) -> String {
        var text = "Eval \(ply.evalAfter.text)"
        if ply.classification != .best, ply.classification != .forced, let best = ply.bestSAN {
            text += " · Best was \(best) (\(ply.evalBefore.text))"
        }
        return text
    }

    private func percent(_ value: Double?) -> String {
        value.map { String(format: "%.1f%%", $0) } ?? "–"
    }

    private func name(_ value: String, _ fallback: String) -> String {
        value.isEmpty || value == "?" ? fallback : value
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var navigationButtons: some ToolbarContent {
        ToolbarItemGroup {
            Button(viewModel.analysis == nil ? "Analyze" : "Re-analyze", systemImage: "cpu") { startAnalysis() }
                .keyboardShortcut("a", modifiers: [.command, .shift])
                .disabled(viewModel.isAnalyzing || viewModel.game == nil)
            Button("Flip Board", systemImage: "arrow.up.arrow.down") { viewModel.flip() }
                .keyboardShortcut("f", modifiers: [])
            Button("First", systemImage: "backward.end") { viewModel.first() }
                .keyboardShortcut(.leftArrow, modifiers: .command)
                .disabled(!viewModel.canGoBack)
            Button("Previous", systemImage: "chevron.left") { viewModel.previous() }
                .keyboardShortcut(.leftArrow, modifiers: [])
                .disabled(!viewModel.canGoBack)
            Button("Next", systemImage: "chevron.right") { viewModel.next() }
                .keyboardShortcut(.rightArrow, modifiers: [])
                .disabled(!viewModel.canGoForward)
            Button("Last", systemImage: "forward.end") { viewModel.last() }
                .keyboardShortcut(.rightArrow, modifiers: .command)
                .disabled(!viewModel.canGoForward)
        }
    }
}
