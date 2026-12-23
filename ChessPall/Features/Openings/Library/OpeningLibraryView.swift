import SwiftUI
import SwiftData

/// Openings home: every named opening, popular ones first with a short guide.
/// Pick one to learn, drill and play it. "My repertoire" opens the repertoire builder.
struct OpeningLibraryView: View {
    let onDone: () -> Void
    let onRepertoire: () -> Void
    let onDrillRepertoire: () -> Void
    @Environment(\.modelContext) private var context
    @Query private var studies: [OpeningStudy]
    @State private var search = ""
    @State private var side: Side = .all
    @State private var family: OpeningFamily?
    @State private var study: OpeningStudyViewModel?

    enum Side: String, CaseIterable { case all = "All", white = "White", black = "Black" }

    var body: some View {
        if let study {
            OpeningStudyView(viewModel: study) { self.study = nil }.id(study.line.id)
        } else if let family {
            OpeningFamilyView(family: family, learned: learnedIDs, onOpen: { open($0, in: family) },
                              onBack: { self.family = nil })
        } else {
            home
        }
    }

    private var learnedIDs: Set<String> { Set(studies.filter(\.isLearned).map(\.lineID)) }

    private func open(_ line: OpeningLine, in family: OpeningFamily) {
        study = OpeningStudyViewModel(line: line, family: family, context: context)
    }

    private func keep(_ f: OpeningFamily) -> Bool {
        switch side {
        case .all: true
        case .white: f.asWhite
        case .black: !f.asWhite
        }
    }

    // MARK: Home

    private var home: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Button { onDone() } label: { Label("Train", systemImage: "chevron.left") }
                        .buttonStyle(.borderless).foregroundStyle(AppStyle.secondaryText)
                    Spacer()
                    Button("Drill my repertoire", systemImage: "target") { onDrillRepertoire() }.appSecondaryButton()
                    Button("My repertoire", systemImage: "book.closed.fill") { onRepertoire() }.appSecondaryButton()
                }
                ScreenTitle(title: "Openings")
                HStack(spacing: 12) {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(AppStyle.tertiaryText)
                        TextField("Search openings, e.g. Najdorf, London, B90", text: $search)
                            .textFieldStyle(.plain)
                    }
                    .padding(10)
                    .background(AppStyle.raised, in: .rect(cornerRadius: 10))
                    ForEach(Side.allCases, id: \.self) { option in
                        Button(option.rawValue) { side = option }
                            .buttonStyle(ChipButtonStyle(foreground: side == option ? .white : AppStyle.secondaryText,
                                                         background: side == option ? AppStyle.accent : AppStyle.raised))
                    }
                }
                if search.isEmpty {
                    popular
                    allFamilies
                } else {
                    results
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var popular: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Popular openings").font(.title2.weight(.black))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16)], spacing: 16) {
                ForEach(OpeningLibrary.featured.filter(keep)) { f in
                    Button { family = f } label: { FeaturedCard(family: f, learned: learnedCount(f)) }
                        .buttonStyle(.plain)
                }
            }
        }
    }

    private var allFamilies: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("All openings A–Z").font(.title2.weight(.black))
            LazyVStack(spacing: 0) {
                ForEach(OpeningLibrary.families.filter(keep)) { f in
                    Button { family = f } label: {
                        HStack {
                            SideDot(asWhite: f.asWhite)
                            Text(f.name).font(.callout.weight(.bold))
                            Spacer()
                            Text("\(f.lines.count) line\(f.lines.count == 1 ? "" : "s")")
                                .font(.caption).foregroundStyle(AppStyle.tertiaryText)
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(AppStyle.tertiaryText)
                        }
                        .padding(.vertical, 9).padding(.horizontal, 12)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    Divider().opacity(0.4)
                }
            }
            .appCard()
        }
    }

    private var results: some View {
        let found = OpeningLibrary.search(search).filter { keep(familyFor($0)) }
        return VStack(alignment: .leading, spacing: 8) {
            Text(found.isEmpty ? "No openings match \"\(search)\"." : "\(found.count)\(found.count == 120 ? "+" : "") matches")
                .font(.headline).foregroundStyle(AppStyle.secondaryText)
            LazyVStack(spacing: 0) {
                ForEach(found) { line in
                    Button { open(line, in: familyFor(line)) } label: {
                        OpeningLineRow(line: line, learned: learnedIDs.contains(line.id), showFamily: true)
                    }
                    .buttonStyle(.plain)
                    Divider().opacity(0.4)
                }
            }
        }
    }

    private func familyFor(_ line: OpeningLine) -> OpeningFamily {
        OpeningLibrary.families.first { $0.name == line.family }
            ?? OpeningFamily(name: line.family, asWhite: OpeningLibrary.inferWhite(line.family), lines: [line], guide: nil)
    }

    private func learnedCount(_ f: OpeningFamily) -> Int {
        let ids = learnedIDs
        return f.lines.filter { ids.contains($0.id) }.count
    }
}

/// Popular-opening card: name, side, style, one-line summary.
private struct FeaturedCard: View {
    let family: OpeningFamily
    let learned: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                SideDot(asWhite: family.asWhite)
                Text(family.name).font(.headline.weight(.heavy))
                Spacer()
                if let style = family.guide?.style {
                    Text(style).font(.caption2.weight(.heavy)).foregroundStyle(AppStyle.gold)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(AppStyle.goldTint, in: .capsule)
                }
            }
            Text(family.guide?.summary ?? "").font(.caption).foregroundStyle(AppStyle.secondaryText).lineLimit(2)
            Text("\(family.asWhite ? "White" : "Black") · vs \(family.guide?.against ?? "any") · \(family.lines.count) lines"
                 + (learned > 0 ? " · \(learned) learned" : ""))
                .font(.caption2.weight(.bold)).foregroundStyle(AppStyle.tertiaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
        .contentShape(.rect)
    }
}

/// White or black dot for the side that chooses the opening.
struct SideDot: View {
    let asWhite: Bool
    var body: some View {
        Circle().fill(asWhite ? Color.white : Color.black)
            .overlay(Circle().stroke(AppStyle.tertiaryText, lineWidth: 1))
            .frame(width: 12, height: 12)
            .help(asWhite ? "Played by White" : "Played by Black")
    }
}
