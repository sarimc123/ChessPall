import SwiftUI

/// Apple Fitness-style concentric rings. First ring is the outermost.
struct ActivityRings: View {
    struct Ring {
        let progress: Double        // 0…1 (values over 1 show a full ring)
        let color: Color
        let track: Color
    }

    let rings: [Ring]
    var lineWidth: CGFloat = 18
    var gap: CGFloat = 4

    var body: some View {
        ZStack {
            ForEach(Array(rings.enumerated()), id: \.offset) { index, ring in
                let inset = CGFloat(index) * (lineWidth + gap) + lineWidth / 2
                Circle().stroke(ring.track, lineWidth: lineWidth).padding(inset)
                Circle()
                    .trim(from: 0, to: max(0.002, min(ring.progress, 1)))
                    .stroke(ring.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(inset)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .animation(.easeOut(duration: 0.6), value: rings.map(\.progress))
    }
}

/// Colored dot + label + value, under or beside rings.
struct RingLegendRow: View {
    let color: Color
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(color).frame(width: 12, height: 12)
            Text(label)
            Spacer(minLength: 8)
            Text(value).foregroundStyle(AppStyle.tertiaryText).monospacedDigit()
        }
        .font(.body.weight(.semibold))
    }
}

/// Small title, big number, colored detail line.
struct StatTile: View {
    let title: String
    let value: String
    var detail: String? = nil
    var detailColor: Color = AppStyle.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline.weight(.bold)).foregroundStyle(AppStyle.tertiaryText)
            Text(value).font(.system(size: 32, weight: .black)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.6)
            if let detail {
                Text(detail).font(.subheadline.weight(.bold)).foregroundStyle(detailColor)
            }
        }
        .appCard()
    }
}

/// Rounded square with an SF Symbol, used on tiles.
struct IconTile: View {
    let systemImage: String
    let color: Color
    let tint: Color
    var size: CGFloat = 60

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.45, weight: .bold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(tint, in: .rect(cornerRadius: size * 0.27))
    }
}

/// Thin rounded progress bar.
struct BarView: View {
    let fraction: Double
    let color: Color
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(AppStyle.raised)
                Capsule().fill(color).frame(width: geo.size.width * max(0, min(fraction, 1)))
            }
        }
        .frame(height: height)
    }
}

/// Pill-shaped chip (theme pickers, quick puzzles).
struct ChipButtonStyle: ButtonStyle {
    var foreground: Color = .white
    var background: Color = AppStyle.raised

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.bold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(background.opacity(configuration.isPressed ? 0.7 : 1), in: .capsule)
            .contentShape(Capsule())
    }
}

/// Big screen title used at the top of each main screen.
struct ScreenTitle: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let subtitle {
                Text(subtitle).font(.subheadline.weight(.semibold)).foregroundStyle(AppStyle.tertiaryText)
            }
            Text(title).font(.system(size: 40, weight: .black))
        }
    }
}

/// Simple wrapping layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += row + spacing
                row = 0
            }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            row = max(row, size.height)
        }
        return CGSize(width: maxX, height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += row + spacing
                row = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            row = max(row, size.height)
        }
    }
}
