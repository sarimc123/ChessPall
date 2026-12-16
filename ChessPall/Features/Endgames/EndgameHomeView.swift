import SwiftUI
import SwiftData

/// List of curated endgames by topic, with your progress. Opens one to play.
struct EndgameHomeView: View {
    let onDone: () -> Void
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Query private var progress: [EndgameProgress]
    @State private var endgames = Endgame.loadAll()
    @State private var playing: EndgameViewModel?

    var body: some View {
        if let playing {
            EndgameView(viewModel: playing, onNext: nextEndgame(after: playing.endgame).map { next in { open(next) } },
                        onDone: { self.playing = nil })
                .id(playing.endgame.id + "\(ObjectIdentifier(playing).hashValue)")
        } else {
            list
        }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Button("Back to Train", systemImage: "chevron.left") { onDone() }
                        .labelStyle(.iconOnly)
                        .keyboardShortcut(.cancelAction)
                    Text("Endgames").font(.title.weight(.black))
                    Spacer()
                    Text("\(progress.filter(\.isMastered).count) of \(endgames.count) mastered")
                        .foregroundStyle(.secondary)
                }
                Text("Key positions every player should know. You play against perfect defence from the Lichess tablebase; a move that throws the result away is taken back.")
                    .foregroundStyle(.secondary)
                if endgames.isEmpty {
                    Text("Resources/endgames.json is missing from the app bundle.").foregroundStyle(.red)
                }
                ForEach(categories, id: \.self) { category in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(category).font(.title3.weight(.heavy))
                        ForEach(endgames.filter { $0.category == category }) { endgame in
                            Button { open(endgame) } label: { row(endgame) }
                                .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func row(_ endgame: Endgame) -> some View {
        let record = progress.first { $0.endgameID == endgame.id }
        return HStack(spacing: 10) {
            Image(systemName: record?.isMastered == true ? "checkmark.seal.fill"
                  : (record?.solved ?? 0) > 0 ? "checkmark.circle" : "circle")
                .foregroundStyle(record?.isMastered == true ? MoveClass.best.color : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(endgame.title).font(.headline)
                Text(endgame.goal == .win ? "Win" : "Draw").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(repeating: "●", count: endgame.level) + String(repeating: "○", count: 3 - endgame.level))
                .font(.caption).foregroundStyle(.secondary)
                .help("Difficulty")
        }
        .appCard()
        .contentShape(Rectangle())
    }

    private var categories: [String] {
        endgames.map(\.category).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
    }

    private func open(_ endgame: Endgame) {
        playing = EndgameViewModel(endgame: endgame, tablebase: environment.tablebase,
                                   engine: environment.engine, context: context)
    }

    private func nextEndgame(after endgame: Endgame) -> Endgame? {
        guard let i = endgames.firstIndex(of: endgame), i + 1 < endgames.count else { return nil }
        return endgames[i + 1]
    }
}
