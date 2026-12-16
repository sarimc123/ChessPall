import SwiftUI
import ChessKit

struct ReviewView: View {
    let record: GameRecord
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel = ReviewViewModel()
    @State private var analysisTask: Task<Void, Never>?
    @State private var tab: PanelTab = .moves
    @State private var playOut: PlayOutViewModel?
    @AppStorage("playout.elo") private var playOutElo = 1600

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
            sidePanel.frame(width: 340).background(AppStyle.cardBackground)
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
        .sheet(item: $playOut) { model in
            PlayOutView(viewModel: model) { playOut = nil }
        }
    }

    /// Opened from Today / Progress: jump to the requested move.
    private func applyJump() {
        guard let jump = environment.navigator.pendingJump, jump.gameID == record.id else { return }
        viewModel.go(to: jump.ply)
        environment.navigator.pendingJump = nil
    }

    /// Opens the play-out sheet from the position on the board. Default strength ≈ your rating.
    private func startPlayOut() {
        if playOutElo == 1600, let mine = record.myRating { playOutElo = max(1320, min(2800, mine / 100 * 100)) }
        playOut = PlayOutViewModel(start: viewModel.position, engine: environment.engine, elo: playOutElo)
    }

    private func startAnalysis() {
        analysisTask?.cancel()
        analysisTask = Task { await viewModel.analyze(record: record, engine: environment.engine) }
    }

    // MARK: Board + eval bar

    private var boardArea: some View {
        GeometryReader { geo in
            let side = max(0, min(geo.size.width - 30, geo.size.height - 2 * 44))
            VStack(spacing: 10) {
                playerBar(white: viewModel.isFlipped).frame(width: side + 30)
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
                        .clipShape(.rect(cornerRadius: 6))
                        .overlay(alignment: .top) { lineBanner }
                }
                playerBar(white: !viewModel.isFlipped).frame(width: side + 30)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func playerBar(white: Bool) -> some View {
        let names = (white: viewModel.game.map { name($0.white, "White") } ?? "White",
                     black: viewModel.game.map { name($0.black, "Black") } ?? "Black")
        let meWhite = record.myColor == "white"
        return PlayerBar(name: white ? names.white : names.black,
                         rating: white == meWhite ? record.myRating : record.oppRating,
                         seconds: viewModel.clockSeconds(white: white),
                         isWhite: white,
                         toMove: (viewModel.position.sideToMove == .white) == white)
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
                    HStack(spacing: 4) {
                        ForEach(PanelTab.allCases) { option in
                            Button(option.rawValue) { tab = option }
                                .buttonStyle(ChipButtonStyle(foreground: tab == option ? .white : AppStyle.tertiaryText,
                                                             background: tab == option ? AppStyle.raised : .clear))
                        }
                    }
                    .padding(4)
                    .background(AppStyle.pageBackground, in: .capsule)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
                }
                Divider().overlay(AppStyle.raised)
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
                        ReviewCoachPanel(viewModel: viewModel, record: record, onAnalyze: { startAnalysis() },
                                         onPlayOut: { startPlayOut() })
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
            Text("\(name(game.white, "White")) – \(name(game.black, "Black"))").font(.title3.weight(.black))
            Text(game.result).font(.headline).foregroundStyle(AppStyle.tertiaryText)
            if let opening = viewModel.analysis?.openingName {
                Text(openingLine(opening)).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
        }
        .padding(16)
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

    private func openingLine(_ name: String) -> String {
        let plies = viewModel.analysis?.bookPlies ?? 0
        return plies > 0 ? "\(name) · book until move \((plies + 1) / 2)" : name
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
