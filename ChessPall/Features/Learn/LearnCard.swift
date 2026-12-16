import SwiftUI
import SwiftData

/// Train home card suggesting the least-practised tactic lesson.
struct LearnCard: View {
    let onOpen: () -> Void
    @Query private var attempts: [PuzzleAttempt]

    var body: some View {
        let next = Lesson.ordered(attemptThemes: attempts.map(\.themes)).first
        Button(action: onOpen) {
            HStack(spacing: 16) {
                IconTile(systemImage: "graduationcap.fill", color: AppStyle.purple, tint: AppStyle.raised, size: 56)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Learn a new tactic").font(.title3.weight(.heavy))
                    Text(next.map { "Next up: \($0.lesson.title). \($0.lesson.idea)" } ?? "Short lessons with puzzles.")
                        .font(.callout).foregroundStyle(AppStyle.secondaryText).lineLimit(2)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.headline).foregroundStyle(AppStyle.tertiaryText)
            }
            .appCard()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
