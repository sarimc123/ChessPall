import SwiftUI
import ChessKit

struct ReviewView: View {
    let record: GameRecord
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel = ReviewViewModel()
    @State private var analysisTask: Task<Void, Never>?
    @State private var tab: PanelTab = .moves

    private enum PanelTab: String, CaseIterable, Identifiable {
        case moves = "Moves"
        case summary = "Summary"
        var id: String { rawValue }
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 8) {
                boardArea
                if viewModel.analysis != nil {
                    EvalGraphView(values: viewModel.whiteWinSeries,
                                  classes: viewModel.classes,
                                  phaseStarts: viewModel.analysis?.phaseStartPlies ?? [],
                                  currentPly: viewModel.ply) { viewModel.go(to: $0) }
                        .frame(height: 70)
                        .opacity(viewModel.isPreviewing ? 0.35 : 1)
                }
                if !viewModel.timeSpent.isEmpty {
                    ClockGraphView(spent: viewModel.timeSpent,
                                   moverIsWhite: viewModel.moverIsWhite,
                                   classes: viewModel.classes,
                                   currentPly: viewModel.ply) { viewModel.go(to: $0) }
                        .frame(height: 34)
                        .opacity(viewModel.isPreviewing ? 0.35 : 1)
                }
            }
            .padding(16)
            .frame(minWidth: 400, minHeight: 400)
            Divider()
            sidePanel.frame(width: 300)
        }
        .toolbar { toolbarButtons }
        .task {
            viewModel.load(record: record)
            if viewModel.isFlipped != (record.myColor == "black") { viewModel.flip() }
            applyJump()
        }
        .onChange(of: environment.navigator.pendingJump) { applyJump() }
        .onChange(of: record.analysisStatus) { _, status in
            if status == "done", viewModel.analysis == nil { viewModel.reloadAnalysis(from: record) }
        }
        .onDisappear { analysisTask?.cancel() }
    }

    /// Opened from Today / Progress: jump to the requested move.
    private func applyJump() {
        guard let jump = environment.navigator.pendingJump, jump.gameID == record.id else { return }
        viewModel.go(to: jump.ply)
        environment.navigator.pendingJump = nil
    }

    private func startAnalysis() {
        analysisTask?.cancel()
        analysisTask = Task { await viewModel.analyze(record: record, engine: environment.engine) }
    }

    // MARK: Board + eval bar

    private var boardArea: some View {
        GeometryReader { geo in
            let side = max(0, min(geo.size.width - 30, geo.size.height))
            HStack(spacing: 8) {
                EvalBar(score: viewModel.currentEval, isFlipped: viewModel.isFlipped)
                    .frame(width: 22, height: side)
                BoardView(position: viewModel.position,
                          lastMove: viewModel.lastMove,
                          isFlipped: viewModel.isFlipped,
                          arrows: boardArrows,
                          highlightColor: highlightColor,
                          selectedSquare: viewModel.retry?.selected,
                          targets: viewModel.retry?.targets ?? [],
                          hintSquare: viewModel.retry?.hintSquare,
                          onTap: viewModel.retry.map { retry in { (square: Square) in retry.tap(square) } })
                    .frame(width: side, height: side)
                    .overlay(alignment: .top) { lineBanner }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// Last-move squares take the color of that move's label.
    private var highlightColor: Color? {
        guard !viewModel.isPreviewing, let ply = viewModel.currentPly else { return nil }
        return ply.classification.color.opacity(0.55)
    }

    @ViewBuilder
    private var lineBanner: some View {
        if let banner {
            Text(banner.text)
                .font(.callout.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(banner.color, in: .capsule)
                .padding(.top, 8)
        }
    }

    private var banner: (text: String, color: Color)? {
        if let line = viewModel.line { return ("\(line.title) · not the game · Esc to exit", .orange) }
        if let retry = viewModel.retry {
            return ("Retry \(retry.moveNumberText) · beat \(retry.gameSAN) · Esc to exit", .blue)
        }
        return nil
    }

    private var boardArrows: [BoardArrow] {
        viewModel.arrows.map { arrow in
            let color: Color = switch arrow.kind {
            case .missedBest: MoveClass.best.color
            case .nextBest: .blue
            case .line: .orange
            }
            return BoardArrow(from: arrow.from, to: arrow.to, color: color, label: arrow.label)
        }
    }

    // MARK: Side panel

    private var sidePanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let game = viewModel.game {
                header(game)
                if viewModel.analysis != nil, !viewModel.isPreviewing {
                    Picker("Panel", selection: $tab) {
                        ForEach(PanelTab.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                }
                Divider()
                if tab == .summary, !viewModel.isPreviewing, let summary = viewModel.summary {
                    ReviewSummaryView(white: summary.white, black: summary.black,
                                      whiteName: name(game.white, "White"),
                                      blackName: name(game.black, "Black"))
                } else {
                    if let retry = viewModel.retry {
                        RetryPanelView(retry: retry) { viewModel.exitRetry() }
                    } else if viewModel.line != nil {
                        lineSection
                    } else {
                        analysisSection
                    }
                    MoveListView(game: game, currentPly: viewModel.ply,
                                 classes: viewModel.analysis?.plies.map(\.classification)) { viewModel.go(to: $0) }
                        .opacity(viewModel.isPreviewing ? 0.35 : 1)
                }
            }
            if let message = viewModel.errorMessage {
                Text(message).foregroundStyle(.red).font(.callout).padding(12)
            }
            Spacer(minLength: 0)
        }
    }

    private func header(_ game: LoadedGame) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(name(game.white, "White")) – \(name(game.black, "Black"))").font(.headline)
            Text(game.result).foregroundStyle(.secondary)
            if let opening = viewModel.analysis?.openingName {
                Text(openingLine(opening)).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
        }
        .padding(12)
    }

    @ViewBuilder
    private var lineSection: some View {
        if let line = viewModel.line {
            VStack(alignment: .leading, spacing: 6) {
                Text(line.title).font(.headline)
                Text(viewModel.lineText).font(.system(.callout, design: .monospaced))
                HStack {
                    Text("← → to step").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Exit Line") { viewModel.exitLine() }
                        .keyboardShortcut(.cancelAction)
                }
            }
            .padding(12)
            .background(Color.orange.opacity(0.12))
            Divider()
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
            VStack(alignment: .leading, spacing: 8) {
                Text("Accuracy  White \(percent(analysis.whiteAccuracy))  ·  Black \(percent(analysis.blackAccuracy))")
                    .font(.callout.monospacedDigit())
                if let ply = viewModel.currentPly {
                    CoachBubble(moveClass: ply.classification,
                                title: "\(ply.playedSAN) · \(ply.classification.title)",
                                text: viewModel.coachText ?? "",
                                eval: ply.evalAfter.text,
                                motifs: ply.motifs?.dropFirst().map(\.text) ?? [])
                    if viewModel.canRetry {
                        Button("Retry this move", systemImage: "arrow.counterclockwise") {
                            viewModel.toggleRetry(engine: environment.engine)
                        }
                    }
                } else {
                    Text("Step through the moves to see each label.").font(.caption).foregroundStyle(.secondary)
                }
                HStack(spacing: 8) {
                    Button("Previous key moment", systemImage: "chevron.up") { viewModel.previousKeyMoment() }
                        .keyboardShortcut(.upArrow, modifiers: [])
                    Button("Next key moment", systemImage: "chevron.down") { viewModel.nextKeyMoment() }
                        .keyboardShortcut(.downArrow, modifiers: [])
                    Text(viewModel.keyMomentText).font(.caption).foregroundStyle(.secondary)
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                Text("Space: show line · B: best-move arrow · R: retry")
                    .font(.caption2).foregroundStyle(.tertiary)
            }
            .padding(12)
            Divider()
        } else if record.analysisStatus == "running" {
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Analyzing in the background…").font(.caption).foregroundStyle(.secondary)
            }
            .padding(12)
            Divider()
        } else {
            Button("Analyze with Stockfish", systemImage: "cpu") { startAnalysis() }
                .padding(12)
            Divider()
        }
    }

    private func openingLine(_ name: String) -> String {
        let plies = viewModel.analysis?.bookPlies ?? 0
        return plies > 0 ? "\(name) · book until move \((plies + 1) / 2)" : name
    }

    private func percent(_ value: Double?) -> String {
        value.map { String(format: "%.1f%%", $0) } ?? "–"
    }

    private func name(_ value: String, _ fallback: String) -> String {
        value.isEmpty || value == "?" ? fallback : value
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbarButtons: some ToolbarContent {
        ToolbarItemGroup {
            Button(viewModel.analysis == nil ? "Analyze" : "Re-analyze", systemImage: "cpu") { startAnalysis() }
                .keyboardShortcut("a", modifiers: [.command, .shift])
                .disabled(viewModel.isAnalyzing || viewModel.game == nil)
            Button("Show Line", systemImage: "list.number") { viewModel.toggleLine() }
                .keyboardShortcut(.space, modifiers: [])
                .disabled(viewModel.analysis == nil || viewModel.retry != nil)
            Button("Retry", systemImage: "arrow.counterclockwise") {
                viewModel.toggleRetry(engine: environment.engine)
            }
            .keyboardShortcut("r", modifiers: [])
            .disabled(!viewModel.canRetry && viewModel.retry == nil)
            Toggle("Best-Move Arrow", systemImage: "arrow.up.right", isOn: $viewModel.showNextBest)
                .keyboardShortcut("b", modifiers: [])
                .disabled(viewModel.analysis == nil)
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
