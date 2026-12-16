import SwiftUI

extension SidebarItem {
    /// Icon color and its dark tint, matching the Train tiles.
    var colors: (icon: Color, tint: Color) {
        switch self {
        case .today: (AppStyle.gold, AppStyle.goldTint)
        case .games: (AppStyle.blue, AppStyle.blueTint)
        case .train: (AppStyle.accent, AppStyle.accentTrack)
        case .progress: (AppStyle.coral, AppStyle.coralTint)
        case .settings: (AppStyle.secondaryText, AppStyle.raised)
        }
    }
}

/// Logo, one row per screen (colored icon tile, raised highlight, hover), status card at the bottom. ⌘1–⌘5.
struct SidebarView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        let navigator = environment.navigator
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Image("AppLogo")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 36, height: 36)
                    .clipShape(.rect(cornerRadius: 8))
                Text("ChessPall").font(.title2.weight(.heavy))
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 18)

            ForEach(Array(SidebarItem.allCases.enumerated()), id: \.element) { index, item in
                SidebarRow(item: item, selected: navigator.sidebar == item) { navigator.sidebar = item }
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
            }

            Spacer(minLength: 16)
            statusCard
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppStyle.cardBackground.ignoresSafeArea())
    }

    /// Sync + background analysis, as a small rounded card.
    @ViewBuilder
    private var statusCard: some View {
        let queue = environment.analysisQueue
        let syncing = environment.sync.isSyncing
        if syncing || queue.isRunning || queue.isPaused {
            VStack(alignment: .leading, spacing: 8) {
                if syncing {
                    statusLine(color: AppStyle.blue, text: "Getting new games…")
                }
                if queue.isRunning || queue.isPaused {
                    HStack(spacing: 8) {
                        statusLine(color: queue.isPaused ? AppStyle.gold : AppStyle.accent,
                                   text: queue.isPaused ? "Analysis paused" : "Analyzing · \(queue.remaining) left")
                        Button(queue.isPaused ? "Resume" : "Pause",
                               systemImage: queue.isPaused ? "play.fill" : "pause.fill") {
                            queue.isPaused ? queue.resume() : queue.pause()
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.plain)
                        .foregroundStyle(AppStyle.secondaryText)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppStyle.pageBackground, in: .rect(cornerRadius: 12))
        }
    }

    private func statusLine(color: Color, text: String) -> some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).font(.caption.weight(.semibold)).foregroundStyle(AppStyle.secondaryText)
            Spacer(minLength: 0)
        }
    }
}

/// One sidebar row: colored icon tile + title. Selected = raised background, solid tile.
private struct SidebarRow: View {
    let item: SidebarItem
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: item.systemImage)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(selected ? Color.white : item.colors.icon)
                    .frame(width: 30, height: 30)
                    .background(selected ? item.colors.icon : item.colors.tint, in: .rect(cornerRadius: 8))
                Text(item.title)
                    .font(.system(size: 15, weight: selected ? .heavy : .semibold))
                    .foregroundStyle(selected ? Color.white : AppStyle.secondaryText)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(background, in: .rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var background: Color {
        selected ? AppStyle.raised : hovering ? AppStyle.raised.opacity(0.45) : .clear
    }
}
