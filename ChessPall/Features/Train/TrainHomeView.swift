import SwiftUI
import SwiftData

/// Train tab: today's session, your mistake deck, focus / mixed / theme puzzles.
struct TrainHomeView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Query(sort: \PuzzleAttempt.date, order: .reverse) private var attempts: [PuzzleAttempt]
    @Query(sort: \SessionLog.date, order: .reverse) private var sessions: [SessionLog]
    @AppStorage(SettingsKeys.sessionMinutes) private var minutes = 20
    @State private var active: Active?
    @State private var installed = PuzzleStore.isInstalled
    @State private var deck: (total: Int, due: Int) = (0, 0)
    @State private var openingDue = 0

    private enum Active {
        case puzzles(PuzzleViewModel)
        case deck(MistakeDeckViewModel)
        case session(SessionViewModel)
        case openings(OpeningsViewModel)
        case openingDrill(OpeningDrillViewModel)
        case endgames
    }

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
        Group {
            switch active {
            case .puzzles(let run):
                PuzzleView(viewModel: run) { close() }.id(ObjectIdentifier(run))
            case .deck(let deck):
                MistakeDeckView(viewModel: deck) { close() }.id(ObjectIdentifier(deck))
            case .session(let session):
                SessionView(viewModel: session,
                            onOpenGame: { environment.navigator.open($0) },
                            onExit: { close() })
                    .id(ObjectIdentifier(session))
            case .openings(let openings):
                OpeningsView(viewModel: openings, onDone: { close() }, onDrill: { white in
                    start(.openingDrill(OpeningDrillViewModel(title: "Drill: as \(white ? "White" : "Black")",
                                                              context: context, color: white)))
                })
            case .endgames:
                EndgameHomeView { close() }
            case .openingDrill(let drill):
                OpeningDrillView(viewModel: drill) { close() }.id(ObjectIdentifier(drill))
            case nil:
                home
            }
        }
        .navigationTitle("Train")
        .task { refreshDeck() }
        .onChange(of: environment.navigator.pendingTrain, initial: true) { _, request in
            guard let request else { return }
            environment.navigator.pendingTrain = nil
            handle(request)
        }
    }

    private var home: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                sessionCard
                deckCard
                openingsCard
                endgamesCard
                if installed { puzzleSection } else { setupCard }
            }
            .padding(24)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Sections

    private var sessionCard: some View {
        let today = todaysSession
        return VStack(alignment: .leading, spacing: 10) {
            Text(today.map { $0.completed ? "Today's session is done ✓" : "Continue today's session" }
                 ?? "Today's session").font(.title2.bold())
            if let today, !today.completed, today.steps.indices.contains(today.stepIndex) {
                Text("Step \(today.stepIndex + 1) of \(today.steps.count) · \(today.steps[today.stepIndex].title)")
                    .foregroundStyle(.secondary)
            } else {
                Text("Due mistakes first, then puzzles for this week's focus, then one review from a recent loss.")
                    .foregroundStyle(.secondary)
            }
            HStack {
                if today == nil || today?.completed == true {
                    Picker("Length", selection: $minutes) {
                        ForEach(SessionBuilder.minuteOptions, id: \.self) { Text("\($0) min").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                }
                Button(today.map { $0.completed ? "Another session" : "Continue" } ?? "Start session") {
                    handle(.session)
                }
                .appPrimaryButton()
                .disabled(!installed && deck.due == 0 && openingDue == 0)
            }
        }
        .appCard(tint: .accentColor)
    }

    private var deckCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("My mistakes").font(.title3.bold())
                Text("\(deck.total) cards from your games · \(deck.due) due").foregroundStyle(.secondary)
            }
            Spacer()
            Button("Review due (\(deck.due))") { handle(.mistakes(tag: nil)) }
                .disabled(deck.due == 0)
        }
        .appCard()
    }

    private var openingsCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Openings").font(.title3.bold())
                Text("Build your repertoire: what you play, what theory says and what Stockfish says, move by move.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Drill (\(openingDue) due)") { handle(.openingDrill) }
                .disabled(openingDue == 0)
            Button("Open") { handle(.openings) }
        }
        .appCard()
    }

    private var endgamesCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Endgames").font(.title3.bold())
                Text("Key positions (Lucena, Philidor, opposition, basic mates) against perfect tablebase defence.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Open") { handle(.endgames) }
        }
        .appCard()
    }

    @ViewBuilder
    private var puzzleSection: some View {
        let rating = attempts.first?.ratingAfter ?? PuzzleRating.start
        HStack(alignment: .firstTextBaseline) {
            Text("Puzzles · rating \(Int(rating.rounded()))").font(.title3.bold())
            Text("· \(attempts.count) tried · \(attempts.prefix(50).filter(\.solved).count) of last \(min(50, attempts.count)) solved")
                .foregroundStyle(.secondary)
        }
        let focus = (environment.insights.plan?.focus.map(\.area) ?? []).filter { $0.puzzleTheme != nil }
        HStack {
            ForEach(focus) { area in
                Button(area.title) { handle(.puzzles(theme: area.puzzleTheme!, title: area.title)) }
            }
            Button("Mixed") { start(.puzzles(PuzzleViewModel(title: "Mixed", theme: nil, store: environment.puzzles, context: context))) }
            Menu("Theme…") {
                ForEach(Self.themes, id: \.key) { theme in
                    Button(theme.title) { handle(.puzzles(theme: theme.key, title: theme.title)) }
                }
            }
            .fixedSize()
        }
        Text("Puzzles come from the Lichess puzzle database (CC0), picked near your puzzle rating.")
            .font(.caption).foregroundStyle(.secondary)
    }

    private var setupCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Set up puzzles (one time)").font(.title3.bold())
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

    // MARK: Actions

    private var todaysSession: SessionLog? {
        sessions.first { Calendar.current.isDateInToday($0.date) }
    }

    private func handle(_ request: AppNavigator.TrainRequest) {
        switch request {
        case .puzzles(let theme, let title):
            start(.puzzles(PuzzleViewModel(title: title, theme: theme, store: environment.puzzles, context: context)))
        case .mistakes(let tag):
            refreshDeck()
            let cards = MistakeDeck.due(context, tag: tag, limit: 20)
            start(.deck(MistakeDeckViewModel(cards: cards, engine: environment.engine, context: context)))
        case .endgames:
            start(.endgames)
        case .openingDrill:
            start(.openingDrill(OpeningDrillViewModel(context: context)))
        case .openings:
            start(.openings(OpeningsViewModel(engine: environment.engine, context: context)))
        case .session:
            let log = (todaysSession.flatMap { $0.completed ? nil : $0 }) ?? newSession()
            start(.session(SessionViewModel(log: log, store: environment.puzzles, engine: environment.engine,
                                            context: context)))
        }
    }

    private func newSession() -> SessionLog {
        refreshDeck()
        let profile = environment.insights.profile
        let focus = (environment.insights.plan?.focus.map(\.area) ?? profile.focus)
            .compactMap { area in area.puzzleTheme.map { (title: area.title, theme: $0) } }
        let loss = profile.games.first { $0.score == 0 && $0.worst != nil }
        let steps = SessionBuilder.build(minutes: minutes, dueCards: deck.due, focus: focus,
                                         review: loss.map { (jump: $0.worst!, opponent: $0.opponent) },
                                         puzzlesAvailable: installed, dueOpenings: openingDue)
        let log = SessionLog(minutes: minutes, steps: steps)
        context.insert(log)
        try? context.save()
        return log
    }

    private func start(_ next: Active) {
        active = next
    }

    private func close() {
        if case .session(let session) = active { session.pause() }
        if case .openings(let openings) = active { openings.cancel() }
        if case .openingDrill(let drill) = active { drill.cancel() }
        active = nil
        refreshDeck()
    }

    private func refreshDeck() {
        MistakeDeck.sync(context)
        deck = MistakeDeck.counts(context)
        let now = Date.now
        openingDue = (try? context.fetchCount(FetchDescriptor<RepertoireChoice>(predicate: #Predicate { $0.due <= now }))) ?? 0
    }
}
