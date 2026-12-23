import SwiftUI

/// One opening family: guide (for popular ones) and every named line, shortest first.
struct OpeningFamilyView: View {
    let family: OpeningFamily
    let learned: Set<String>
    let onOpen: (OpeningLine) -> Void
    let onBack: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Button { onBack() } label: { Label("Openings", systemImage: "chevron.left") }
                    .buttonStyle(.borderless).foregroundStyle(AppStyle.secondaryText)
                    .keyboardShortcut(.cancelAction)
                HStack(spacing: 10) {
                    SideDot(asWhite: family.asWhite)
                    ScreenTitle(title: family.name)
                }
                if let guide = family.guide { guideCard(guide) }
                if let main = family.mainLine {
                    Button("Start with the main line: \(main.movesText(limit: 8))") { onOpen(main) }
                        .appPrimaryButton()
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(family.lines.count) lines · \(family.lines.filter { learned.contains($0.id) }.count) learned")
                        .font(.headline).foregroundStyle(AppStyle.secondaryText)
                    LazyVStack(spacing: 0) {
                        ForEach(family.lines) { line in
                            Button { onOpen(line) } label: {
                                OpeningLineRow(line: line, learned: learned.contains(line.id), showFamily: family.guide != nil)
                            }
                            .buttonStyle(.plain)
                            Divider().opacity(0.4)
                        }
                    }
                    .appCard()
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 1000, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func guideCard(_ guide: OpeningGuide) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(guide.summary).font(.title3)
                .fixedSize(horizontal: false, vertical: true)
            Text("Key ideas").font(.headline.weight(.heavy)).padding(.top, 4)
            ForEach(guide.ideas, id: \.self) { idea in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(AppStyle.accent)
                    Text(idea)
                }
            }
            Text("Played by \(guide.asWhite ? "White" : "Black") · against \(guide.against) · \(guide.style)")
                .font(.caption.weight(.bold)).foregroundStyle(AppStyle.tertiaryText).padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }
}

/// A line in a list: name, ECO, first moves, learned tick.
struct OpeningLineRow: View {
    let line: OpeningLine
    let learned: Bool
    var showFamily = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(line.eco).font(.caption.weight(.heavy).monospaced()).foregroundStyle(AppStyle.tertiaryText)
                .frame(width: 34, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text(showFamily ? line.name : (line.variation ?? "Main line")).font(.callout.weight(.bold))
                Text(line.movesText(limit: 12)).font(.caption.monospacedDigit()).foregroundStyle(AppStyle.secondaryText)
                    .lineLimit(1)
            }
            Spacer()
            if learned {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(AppStyle.accent).help("Learned: 3 clean drills")
            }
            Text("\((line.plyCount + 1) / 2) moves").font(.caption).foregroundStyle(AppStyle.tertiaryText)
        }
        .padding(.vertical, 9).padding(.horizontal, 12)
        .contentShape(.rect)
    }
}
