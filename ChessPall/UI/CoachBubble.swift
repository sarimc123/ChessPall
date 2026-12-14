import SwiftUI

/// Label badge + one-line verdict + coach explanation.
struct CoachBubble: View {
    let moveClass: MoveClass
    let title: String
    let text: String
    let eval: String
    var motifs: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                ClassificationBadge(moveClass: moveClass, size: 20)
                Text(title).font(.headline)
                Spacer()
                Text(eval).font(.callout.monospacedDigit().bold()).foregroundStyle(.secondary)
            }
            Text(text)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(motifs, id: \.self) { motif in
                Label(motif, systemImage: "bolt.fill")
                    .font(.caption.bold())
                    .foregroundStyle(moveClass.color)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .background(moveClass.color.opacity(0.14), in: .rect(cornerRadius: 8))
    }
}
