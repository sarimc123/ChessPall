import SwiftUI
import SwiftData

/// Learn: tactic lessons, least-practised first. A lesson explains the idea, then runs
/// easy puzzles of that theme and then puzzles at your level.
struct LearnHomeView: View {
    let onDone: () -> Void
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Query private var attempts: [PuzzleAttempt]
    @State private var open: Lesson?
    @State private var run: PuzzleViewModel?

    var body: some View {
        if let run {
            PuzzleView(viewModel: run) { self.run = nil }
                .id(ObjectIdentifier(run))
        } else if let open {
            LessonView(lesson: open, attempts: stats(for: open),
                       onStart: { easy in start(open, easy: easy) },
                       onBack: { self.open = nil })
        } else {
            list
        }
    }

    private var list: some View {
        let ordered = Lesson.ordered(attemptThemes: attempts.map(\.themes))
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Button { onDone() } label: { Label("Train", systemImage: "chevron.left") }
                        .buttonStyle(.borderless).foregroundStyle(AppStyle.secondaryText)
                    Spacer()
                }
                ScreenTitle(title: "Learn tactics")
                Text("New patterns first: the ones you've practised least are at the top.")
                    .foregroundStyle(AppStyle.secondaryText)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16)], spacing: 16) {
                    ForEach(ordered, id: \.lesson.id) { item in
                        Button { open = item.lesson } label: { row(item.lesson, attempts: item.attempts) }
                            .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func row(_ lesson: Lesson, attempts: Int) -> some View {
        HStack(spacing: 14) {
            IconTile(systemImage: lesson.icon, color: AppStyle.purple, tint: AppStyle.raised, size: 48)
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title).font(.headline.weight(.heavy))
                Text(lesson.idea).font(.caption).foregroundStyle(AppStyle.secondaryText).lineLimit(2)
            }
            Spacer(minLength: 8)
            Text(attempts == 0 ? "New" : "\(attempts) done")
                .font(.caption.weight(.heavy))
                .foregroundStyle(attempts == 0 ? AppStyle.gold : AppStyle.tertiaryText)
        }
        .appCard()
        .contentShape(.rect)
    }

    private func stats(for lesson: Lesson) -> (total: Int, solved: Int) {
        let mine = attempts.filter { $0.themes.contains(lesson.id) }
        return (mine.count, mine.filter(\.solved).count)
    }

    private func start(_ lesson: Lesson, easy: Bool) {
        run = PuzzleViewModel(title: "\(lesson.title) · \(easy ? "easy" : "your level")", theme: lesson.id,
                              count: Lesson.puzzlesPerStage, ratingOffset: easy ? -Lesson.easyOffset : 0,
                              store: environment.puzzles, context: context)
    }
}
