import SwiftUI
import SwiftData

/// The Train tab's home: session banner, four training tiles, quick puzzle chips.
/// Every action goes back to TrainHomeView as a TrainRequest.
struct TrainHomeContent: View {
    @Binding var installed: Bool
    let deck: (total: Int, due: Int)
    let openingDue: Int
    let onRequest: (AppNavigator.TrainRequest) -> Void

    @Environment(AppEnvironment.self) private var environment
    @Query(sort: \PuzzleAttempt.date, order: .reverse) private var attempts: [PuzzleAttempt]
    @Query(sort: \SessionLog.date, order: .reverse) private var sessions: [SessionLog]
    @Query private var choices: [RepertoireChoice]
    @Query private var endgameProgress: [EndgameProgress]
    @AppStorage(SettingsKeys.sessionMinutes) private var minutes = 20
    @State private var endgameCount = Endgame.loadAll().count

    /// Lichess themes offered under "More themes".
    static let themes: [(key: String, title: String)] = [
        ("fork", "Forks"), ("pin", "Pins"), ("skewer", "Skewers"), ("discoveredAttack", "Discovered attacks"),
        ("hangingPiece", "Hanging pieces"), ("mateIn1", "Mate in 1"), ("mateIn2", "Mate in 2"),
        ("mateIn3", "Mate in 3"), ("backRankMate", "Back-rank mates"), ("deflection", "Deflection"),
        ("attraction", "Attraction"), ("sacrifice", "Sacrifices"), ("trappedPiece", "Trapped pieces"),
        ("endgame", "Endgames"), ("rookEndgame", "Rook endgames"), ("pawnEndgame", "Pawn endgames"),
        ("defensiveMove", "Defensive moves"), ("crushing", "Crushing (convert the win)"),
    ]
    private static let quickThemes = ["pin", "mateIn2", "backRankMate", "rookEndgame"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ScreenTitle(title: "Train")
                sessionBanner
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                    tile(icon: "arrow.counterclockwise", color: AppStyle.coral, tint: AppStyle.coralTint,
                         title: "My mistakes", subtitle: "\(deck.total) cards from your games",
                         number: "\(deck.due)", unit: "due") { onRequest(.mistakes(tag: nil)) }
                    tile(icon: "book.closed.fill", color: AppStyle.gold, tint: AppStyle.goldTint,
                         title: "Openings", subtitle: "\(choices.filter(\.asWhite).count) positions as White · \(choices.filter { !$0.asWhite }.count) as Black",
                         number: "\(openingDue)", unit: "lines due") { onRequest(.openings) }
                    tile(icon: "flag.checkered", color: AppStyle.blue, tint: AppStyle.blueTint,
                         title: "Endgames", subtitle: "Lucena, Philidor, opposition, mates",
                         number: "\(endgameProgress.filter(\.isMastered).count)/\(endgameCount)", unit: "mastered") { onRequest(.endgames) }
                    tile(icon: "puzzlepiece.fill", color: AppStyle.accent, tint: AppStyle.accentTrack,
                         title: "Puzzles", subtitle: puzzleSubtitle,
                         number: installed ? weekChangeText : "–", unit: installed ? "this week" : "set up") {
                        if installed { onRequest(.puzzles(theme: nil, title: "Mixed")) }
                    }
                }
                if installed {
                    LearnCard { onRequest(.learn) }
                    quickPuzzles
                } else { setupCard }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Session banner

    private var sessionBanner: some View {
        let today = sessions.first { Calendar.current.isDateInToday($0.date) }
        let inProgress = today.map { !$0.completed } ?? false
        let canStart = installed || deck.due > 0 || openingDue > 0
        return HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text(inProgress ? "TODAY'S SESSION · IN PROGRESS" : "DAILY SESSION")
                    .font(.footnote.weight(.heavy)).tracking(1).foregroundStyle(AppStyle.bannerLabel)
                Text(bannerHeadline(today)).font(.system(size: 26, weight: .black))
                    .fixedSize(horizontal: false, vertical: true)
                Text(inProgress ? "Picks up where you left off." : "About \(minutes) minutes: your mistakes first, then openings and puzzles.")
                    .foregroundStyle(AppStyle.bannerText)
            }
            Spacer(minLength: 12)
            if !inProgress {
                HStack(spacing: 6) {
                    ForEach(SessionBuilder.minuteOptions, id: \.self) { option in
                        Button("\(option)") { minutes = option }
                            .buttonStyle(ChipButtonStyle(foreground: option == minutes ? .white : AppStyle.bannerText,
                                                         background: option == minutes ? AppStyle.accent : AppStyle.bannerControl))
                            .accessibilityLabel("\(option) minutes")
                    }
                }
            }
            Button(inProgress ? "Continue" : (today?.completed == true ? "Again" : "Start")) { onRequest(.session) }
                .appPrimaryButton()
                .disabled(!canStart)
        }
        .padding(26)
        .background(AppStyle.banner, in: .rect(cornerRadius: 18))
    }

    private func bannerHeadline(_ today: SessionLog?) -> String {
        if let today, !today.completed, today.steps.indices.contains(today.stepIndex) {
            return "Step \(today.stepIndex + 1) of \(today.steps.count) · \(today.steps[today.stepIndex].title)"
        }
        let focus = (environment.insights.plan?.focus.map(\.area) ?? environment.insights.profile.focus)
            .compactMap { area in area.puzzleTheme.map { (title: area.title, theme: $0) } }
        let steps = SessionBuilder.build(minutes: minutes, dueCards: deck.due, focus: focus, review: nil,
                                         puzzlesAvailable: installed, dueOpenings: openingDue)
        let parts = steps.map { step -> String in
            switch step {
            case .mistakes(let n): "\(n) mistake\(n == 1 ? "" : "s")"
            case .openings(let n): "\(n) opening line\(n == 1 ? "" : "s")"
            case .puzzles(_, let title, let n): "\(n) \(title.lowercased()) puzzles"
            case .review: "1 review"
            }
        }
        return parts.isEmpty ? "Nothing due yet" : parts.joined(separator: " · ")
    }

    // MARK: Tiles

    private func tile(icon: String, color: Color, tint: Color, title: String, subtitle: String,
                      number: String, unit: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 18) {
                IconTile(systemImage: icon, color: color, tint: tint, size: 64)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title3.weight(.black))
                    Text(subtitle).font(.subheadline).foregroundStyle(AppStyle.tertiaryText).lineLimit(2)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(number).font(.system(size: 30, weight: .black)).foregroundStyle(color).monospacedDigit()
                    Text(unit).font(.caption.weight(.bold)).foregroundStyle(AppStyle.tertiaryText)
                }
            }
            .appCard()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var puzzleSubtitle: String {
        guard installed else { return "Needs the puzzle database (one-time setup)" }
        let rating = Int((attempts.first?.ratingAfter ?? PuzzleRating.start).rounded())
        let recent = attempts.prefix(50)
        return "Rating \(rating) · \(recent.filter(\.solved).count) of last \(recent.count) solved"
    }

    private var weekChangeText: String {
        let start = PlanBuilder.weekStart(for: .now)
        guard let now = attempts.first?.ratingAfter else { return "+0" }
        let before = attempts.first { $0.date < start }?.ratingAfter ?? PuzzleRating.start
        return String(format: "%+.0f", now - before)
    }

    // MARK: Puzzles

    private var quickPuzzles: some View {
        let focus = (environment.insights.plan?.focus.map(\.area) ?? []).filter { $0.puzzleTheme != nil }
        let focusThemes = Set(focus.compactMap(\.puzzleTheme))
        return VStack(alignment: .leading, spacing: 12) {
            Text("Quick puzzles").font(.title3.weight(.black))
            FlowLayout(spacing: 10) {
                ForEach(focus) { area in
                    Button("\(area.title) · your focus") { onRequest(.puzzles(theme: area.puzzleTheme, title: area.title)) }
                        .buttonStyle(ChipButtonStyle(foreground: AppStyle.coral, background: AppStyle.coralTint))
                }
                Button("Mixed") { onRequest(.puzzles(theme: nil, title: "Mixed")) }
                    .buttonStyle(ChipButtonStyle())
                ForEach(Self.themes.filter { Self.quickThemes.contains($0.key) && !focusThemes.contains($0.key) }, id: \.key) { theme in
                    Button(theme.title) { onRequest(.puzzles(theme: theme.key, title: theme.title)) }
                        .buttonStyle(ChipButtonStyle())
                }
                Menu("More themes…") {
                    ForEach(Self.themes, id: \.key) { theme in
                        Button(theme.title) { onRequest(.puzzles(theme: theme.key, title: theme.title)) }
                    }
                }
                .menuStyle(.button)
                .buttonStyle(ChipButtonStyle())
                .fixedSize()
            }
            Text("From the Lichess puzzle database (CC0), picked near your puzzle rating.")
                .font(.caption).foregroundStyle(AppStyle.tertiaryText)
        }
    }

    private var setupCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Set up puzzles (one time)").font(.title3.weight(.black))
            Text("Run these in Terminal. It downloads the Lichess puzzle file (about 280 MB) and builds a local database.")
                .foregroundStyle(AppStyle.secondaryText)
            Text("brew install zstd\ncd ~/Developer/ChessPall && python3 Scripts/build_puzzle_db.py")
                .font(.system(.callout, design: .monospaced))
                .textSelection(.enabled)
                .padding(10)
                .background(AppStyle.pageBackground, in: .rect(cornerRadius: 8))
            Button("Check again") { installed = PuzzleStore.isInstalled }.appSecondaryButton()
        }
        .appCard()
    }
}
