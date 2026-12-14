import SwiftUI
import SwiftData

/// Train tab: puzzles for this week's focus, mixed puzzles, or any theme.
struct TrainHomeView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Query(sort: \PuzzleAttempt.date, order: .reverse) private var attempts: [PuzzleAttempt]
    @State private var session: PuzzleViewModel?
    @State private var installed = PuzzleStore.isInstalled

    /// Lichess themes offered in the picker.
    private static let themes: [(key: String, title: String)] = [
        ("fork", "Forks"), ("pin", "Pins"), ("skewer", "Skewers"), ("discoveredAttack", "Discovered attacks"),
        ("hangingPiece", "Hanging pieces"), ("mateIn1", "Mate in 1"), ("mateIn2", "Mate in 2"),
        ("mateIn3", "Mate in 3"), ("backRankMate", "Back-rank mates"), ("deflection", "Deflection"),
        ("attraction", "Attraction"), ("sacrifice", "Sacrifices"), ("trappedPiece", "Trapped pieces"),
        ("endgame", "Endgames"), ("rookEndgame", "Rook endgames"), ("pawnEndgame", "Pawn endgames"),
        ("defensiveMove", "Defensive moves"), ("crushing", "Crushing (convert the win)"),
    ]

    var body: some View {
        if let session {
            PuzzleView(viewModel: session) { self.session = nil }
                .id(ObjectIdentifier(session))
                .navigationTitle("Train")
        } else {
            home.navigationTitle("Train")
        }
    }

    private var home: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if installed { puzzleHome } else { setupCard }
            }
            .padding(24)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Sections

    @ViewBuilder
    private var puzzleHome: some View {
        let rating = attempts.first?.ratingAfter ?? PuzzleRating.start
        HStack(alignment: .firstTextBaseline) {
            Text("Puzzle rating \(Int(rating.rounded()))").font(.title.bold())
            Text("· \(attempts.count) tried · \(attempts.prefix(50).filter(\.solved).count) of last \(min(50, attempts.count)) solved")
                .foregroundStyle(.secondary)
        }
        let focus = (environment.insights.plan?.focus.map(\.area) ?? []).filter { $0.theme != nil }
        if !focus.isEmpty {
            group("This week's focus") {
                ForEach(focus) { area in
                    startButton("\(area.title): 10 puzzles", theme: Self.puzzleTheme(area.theme!), prominent: true)
                }
            }
        }
        group("Other practice") {
            startButton("10 mixed puzzles", theme: nil, prominent: focus.isEmpty)
            Menu("Pick a theme…") {
                ForEach(Self.themes, id: \.key) { theme in
                    Button(theme.title) { start(theme.title, theme: theme.key) }
                }
            }
            .fixedSize()
        }
        Text("Puzzles come from the Lichess puzzle database (CC0), picked near your puzzle rating. Your own-mistake deck arrives in M7b.")
            .font(.caption).foregroundStyle(.secondary)
    }

    private var setupCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Set up puzzles (one time)").font(.title2.bold())
            Text("Run these in Terminal. It downloads the Lichess puzzle file (about 280 MB) and builds a local database.")
                .foregroundStyle(.secondary)
            Text("brew install zstd\ncd ~/Developer/ChessPall && python3 Scripts/build_puzzle_db.py")
                .font(.system(.callout, design: .monospaced))
                .textSelection(.enabled)
                .padding(10)
                .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 8))
            Button("Check again") { installed = PuzzleStore.isInstalled }
        }
    }

    // MARK: Helpers

    private func start(_ title: String, theme: String?) {
        session = PuzzleViewModel(title: title, theme: theme, store: environment.puzzles, context: context)
    }

    @ViewBuilder
    private func startButton(_ title: String, theme: String?, prominent: Bool) -> some View {
        let button = Button(title) { start(title, theme: theme) }.controlSize(.large)
        if prominent {
            button.buttonStyle(.borderedProminent)
        } else {
            button.buttonStyle(.bordered)
        }
    }

    private func group(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.title3.bold())
            content()
        }
    }

    /// Our motif keys are Lichess themes, except plain "mate" (Lichess splits it by length).
    static func puzzleTheme(_ theme: String) -> String {
        theme == "mate" ? "mateIn2" : theme
    }
}
