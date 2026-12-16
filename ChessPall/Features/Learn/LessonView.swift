import SwiftUI

/// One lesson: the idea, what to look for, a tip, and the two puzzle stages.
struct LessonView: View {
    let lesson: Lesson
    let attempts: (total: Int, solved: Int)
    let onStart: (_ easy: Bool) -> Void
    let onBack: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Button { onBack() } label: { Label("Lessons", systemImage: "chevron.left") }
                    .buttonStyle(.borderless).foregroundStyle(AppStyle.secondaryText)
                HStack(spacing: 16) {
                    IconTile(systemImage: lesson.icon, color: AppStyle.purple, tint: AppStyle.raised, size: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lesson.title).font(.largeTitle.weight(.black))
                        Text(attempts.total == 0 ? "New pattern" : "\(attempts.solved) of \(attempts.total) solved first try")
                            .foregroundStyle(AppStyle.secondaryText)
                    }
                }
                VStack(alignment: .leading, spacing: 14) {
                    Text("The idea").font(.headline.weight(.heavy))
                    Text(lesson.idea).font(.title3)
                    Text("Look for").font(.headline.weight(.heavy)).padding(.top, 4)
                    ForEach(lesson.lookFor, id: \.self) { item in
                        Label(item, systemImage: "checkmark.circle.fill")
                            .labelStyle(TintedIconLabel(color: AppStyle.accent))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .appCard()
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "lightbulb.fill").foregroundStyle(AppStyle.gold)
                    Text(lesson.tip)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(AppStyle.goldTint, in: .rect(cornerRadius: 12))
                HStack(spacing: 12) {
                    Button("Start: \(Lesson.puzzlesPerStage) easy puzzles") { onStart(true) }.appPrimaryButton()
                    Button("\(Lesson.puzzlesPerStage) at my level") { onStart(false) }.appSecondaryButton()
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }
}

/// Label with a colored icon and normal text.
private struct TintedIconLabel: LabelStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            configuration.icon.foregroundStyle(color)
            configuration.title
        }
    }
}
