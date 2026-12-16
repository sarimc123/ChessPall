import SwiftUI

/// The coach: a knight avatar next to a white speech bubble with the label, eval and explanation.
struct CoachBubble: View {
    let moveClass: MoveClass
    let title: String
    let text: String
    let eval: String
    var motifs: [String] = []

    @AppStorage(SettingsKeys.pieceSet) private var pieceSet = PieceSet.staunty.rawValue

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            avatar
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    ClassificationBadge(moveClass: moveClass, size: 22)
                    Text(title).font(.headline.weight(.heavy)).lineLimit(2)
                    Spacer(minLength: 4)
                    Text(eval).font(.callout.monospacedDigit().weight(.bold)).foregroundStyle(Color(hex: 0x7A7875))
                }
                Text(text)
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(motifs, id: \.self) { motif in
                    Label(motif, systemImage: "bolt.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(moveClass.color.mix(with: .black, by: 0.25))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .foregroundStyle(Color(hex: 0x262421))
            .padding(12)
            .background(.white, in: .rect(cornerRadius: 14))
        }
    }

    private var avatar: some View {
        Group {
            if let image = NSImage(named: "\(pieceSet)_wN") {
                Image(nsImage: image).resizable().interpolation(.high).padding(6)
            } else {
                Image(systemName: "graduationcap.fill").font(.title2).foregroundStyle(.white)
            }
        }
        .frame(width: 52, height: 52)
        .background(AppStyle.accent, in: .rect(cornerRadius: 14))
    }
}
