import SwiftUI
import SwiftData

/// Train tab: routes between the home screen (TrainHomeContent) and each training mode.
struct TrainHomeView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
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
        case learn
        case library
    }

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
                OpeningsView(viewModel: openings, onDone: { openings.cancel(); start(.library) }, onDrill: { white in
                    start(.openingDrill(OpeningDrillViewModel(title: "Drill: as \(white ? "White" : "Black")",
                                                              context: context, color: white)))
                })
            case .endgames:
                EndgameHomeView { close() }
            case .openingDrill(let drill):
                OpeningDrillView(viewModel: drill) { close() }.id(ObjectIdentifier(drill))
            case .learn:
                LearnHomeView { close() }
            case .library:
                OpeningLibraryView(onDone: { close() }, onRepertoire: { handle(.openings) },
                                   onDrillRepertoire: { handle(.openingDrill) })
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
        TrainHomeContent(installed: $installed, deck: deck, openingDue: openingDue) { handle($0) }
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
        case .learn:
            start(.learn)
        case .openingLibrary:
            start(.library)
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
