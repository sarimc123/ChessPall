import SwiftUI

/// Train home card shown until the puzzle database is installed: one-click download,
/// with the Terminal route for people building from source.
struct PuzzleSetupCard: View {
    @Binding var installed: Bool
    @State private var downloading = false
    @State private var error: String?
    @State private var showTerminal = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Set up puzzles (one time)").font(.title3.weight(.black))
            Text("Downloads the hand-picked Lichess puzzle set. Takes a minute or two.")
                .foregroundStyle(AppStyle.secondaryText)
            HStack(spacing: 12) {
                Button(downloading ? "Downloading…" : "Download puzzles") { download() }
                    .appPrimaryButton()
                    .disabled(downloading)
                if downloading { ProgressView().controlSize(.small) }
            }
            if let error {
                Text(error).font(.callout).foregroundStyle(AppStyle.coral)
            }
            DisclosureGroup("Build it yourself in Terminal instead", isExpanded: $showTerminal) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("brew install zstd\ncd ~/ChessPall && python3 Scripts/build_puzzle_db.py")
                        .font(.system(.callout, design: .monospaced))
                        .textSelection(.enabled)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppStyle.pageBackground, in: .rect(cornerRadius: 8))
                    Button("Check again") { installed = PuzzleStore.isInstalled }.appSecondaryButton()
                }
                .padding(.top, 6)
            }
            .font(.callout)
            .foregroundStyle(AppStyle.tertiaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func download() {
        downloading = true
        error = nil
        Task {
            do {
                try await PuzzleInstaller.install()
                installed = PuzzleStore.isInstalled
            } catch {
                self.error = error.localizedDescription
            }
            downloading = false
        }
    }
}
