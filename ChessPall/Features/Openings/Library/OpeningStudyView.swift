import SwiftUI
import SwiftData

/// Board + panel for one opening line: Learn (step through) / Drill (play from memory),
/// then add to repertoire or play on vs Stockfish.
struct OpeningStudyView: View {
    @Bindable var viewModel: OpeningStudyViewModel
    let onBack: () -> Void
    @Environment(AppEnvironment.self) private var environment
    @AppStorage("playout.elo") private var playOutElo = 1600
    @State private var playOut: PlayOutViewModel?
    @State private var repertoireMessage: String?
    @Query private var studies: [OpeningStudy]

    var body: some View {
        HStack(spacing: 0) {
            BoardView(position: viewModel.position, lastMove: viewModel.lastMove,
                      isFlipped: !viewModel.asWhite,
                      arrows: viewModel.arrow.map { [BoardArrow(from: $0.from, to: $0.to, color: MoveClass.best.color)] } ?? [],
                      selectedSquare: viewModel.selected, targets: viewModel.targets,
                      onTap: { viewModel.tap($0) })
                .clipShape(.rect(cornerRadius: 6))
                .padding(16)
                .frame(minWidth: 400, minHeight: 400)
            panel.frame(width: 340).background(AppStyle.cardBackground)
        }
        .onDisappear { viewModel.cancel() }
        .sheet(item: $playOut) { model in
            PlayOutView(viewModel: model) { playOut = nil }
        }
    }

    private var panel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                Picker("Side", selection: $viewModel.asWhite) {
                    Text("Play as White").tag(true)
                    Text("Play as Black").tag(false)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                modeChips
                switch viewModel.mode {
                case .learn: learnSection
                case .drill: drillSection
                }
                Divider()
                actions
            }
            .padding(18)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button { onBack() } label: { Label(viewModel.family.name, systemImage: "chevron.left") }
                .buttonStyle(.borderless).foregroundStyle(AppStyle.secondaryText)
                .keyboardShortcut(.cancelAction)
            Text(viewModel.line.variation ?? "Main line").font(.title2.weight(.black))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Text(viewModel.line.eco).font(.caption.weight(.heavy)).foregroundStyle(AppStyle.tertiaryText)
                if let progress = studies.first(where: { $0.lineID == viewModel.line.id }) {
                    Text(progress.isLearned ? "Learned ✓" : "Drilled \(progress.drills)× · \(progress.perfect) clean")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(progress.isLearned ? AppStyle.accent : AppStyle.tertiaryText)
                }
            }
        }
    }

    private var modeChips: some View {
        HStack(spacing: 8) {
            chip("Learn", "book.fill", .learn)
            chip("Drill", "target", .drill)
        }
    }

    private func chip(_ title: String, _ icon: String, _ mode: OpeningStudyViewModel.Mode) -> some View {
        let on = viewModel.mode == mode
        return Button { viewModel.setMode(mode) } label: { Label(title, systemImage: icon) }
            .buttonStyle(ChipButtonStyle(foreground: on ? .white : AppStyle.secondaryText,
                                         background: on ? AppStyle.accent : AppStyle.raised))
    }

    // MARK: Learn

    private var learnSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Step through the moves. The green arrow shows the next one.")
                .font(.callout).foregroundStyle(AppStyle.secondaryText)
            FlowLayout(spacing: 6) {
                ForEach(Array(viewModel.line.sanMoves.enumerated()), id: \.offset) { i, san in
                    Button { viewModel.jump(to: i + 1) } label: {
                        Text(i % 2 == 0 ? "\(i / 2 + 1). \(san)" : san)
                            .font(.callout.weight(.bold).monospacedDigit())
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(viewModel.ply == i + 1 ? AppStyle.raised : .clear, in: .rect(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                }
            }
            if let name = viewModel.currentName {
                Text(name).font(.caption).foregroundStyle(AppStyle.tertiaryText)
            }
            HStack(spacing: 8) {
                Button("Start", systemImage: "backward.end.fill") { viewModel.jump(to: 0) }
                Button("Back", systemImage: "chevron.left") { viewModel.step(-1) }.keyboardShortcut(.leftArrow, modifiers: [])
                Button("Next", systemImage: "chevron.right") { viewModel.step(1) }.keyboardShortcut(.rightArrow, modifiers: [])
                Button("End", systemImage: "forward.end.fill") { viewModel.jump(to: viewModel.moves.count) }
            }
            .labelStyle(.iconOnly)
            .appSecondaryButton()
            Button("Now drill it") { viewModel.setMode(.drill) }.appPrimaryButton()
        }
    }

    // MARK: Drill

    private var drillSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Play \(viewModel.asWhite ? "White" : "Black")'s moves from memory. The other side moves by itself.")
                .font(.callout).foregroundStyle(AppStyle.secondaryText)
            ProgressView(value: Double(viewModel.ply), total: Double(max(1, viewModel.moves.count)))
                .tint(AppStyle.accent)
            drillStatus
            HStack {
                if case .done = viewModel.drillState {
                    Button("Again") { viewModel.startDrill() }.appPrimaryButton()
                } else {
                    Button("Hint") { viewModel.hint() }.appSecondaryButton().disabled(viewModel.showHint || !viewModel.isMyTurn)
                    Button("Restart") { viewModel.startDrill() }.appSecondaryButton()
                }
                Spacer()
                Text("Mistakes: \(viewModel.mistakes)").font(.caption.weight(.bold)).foregroundStyle(AppStyle.tertiaryText)
            }
        }
    }

    @ViewBuilder
    private var drillStatus: some View {
        switch viewModel.drillState {
        case .yourMove:
            Label("Your move", systemImage: "hand.point.up.left.fill").font(.headline).foregroundStyle(AppStyle.accent)
        case .opponent:
            Label("Opponent's move…", systemImage: "ellipsis").font(.headline).foregroundStyle(AppStyle.secondaryText)
        case .wrong(let text):
            Label(text, systemImage: "xmark.circle.fill").foregroundStyle(AppStyle.coral)
                .fixedSize(horizontal: false, vertical: true)
        case .done(let mistakes):
            Label(mistakes == 0 ? "Perfect! Line complete." : "Line complete with \(mistakes) mistake\(mistakes == 1 ? "" : "s").",
                  systemImage: "checkmark.seal.fill")
                .font(.headline).foregroundStyle(mistakes == 0 ? AppStyle.accent : AppStyle.gold)
        }
    }

    // MARK: Actions

    private var actions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button("Play from the end vs Stockfish", systemImage: "play.fill") {
                playOut = PlayOutViewModel(start: viewModel.finalPosition, engine: environment.engine,
                                           elo: playOutElo, playerIsWhite: viewModel.asWhite)
            }
            .appSecondaryButton()
            Button("Add to my repertoire", systemImage: "plus.circle.fill") {
                let result = viewModel.addToRepertoire()
                repertoireMessage = result.added == 0
                    ? "Already in your repertoire."
                    : "Added \(result.added) move\(result.added == 1 ? "" : "s"). They'll come up in your opening drills."
                    + (result.kept > 0 ? " Kept your own choice in \(result.kept) position\(result.kept == 1 ? "" : "s")." : "")
            }
            .appSecondaryButton()
            if let repertoireMessage {
                Text(repertoireMessage).font(.caption).foregroundStyle(AppStyle.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
