import SwiftUI

/// Keys for settings stored in @AppStorage.
nonisolated enum SettingsKeys {
    static let chessComUsername = "chesscomUsername"
    static let lichessUsername = "lichessUsername"
    static let contactEmail = "contactEmail"
    static let insightsIncludeBullet = "insightsIncludeBullet"
    static let sessionMinutes = "train.sessionMinutes"
    static let autoSync = "sync.automatic"
    static let pieceSet = "appearance.pieceSet"
    static let boardTheme = "appearance.boardTheme"
    static let soundOn = "appearance.soundOn"
}

struct SettingsView: View {
    @Environment(AppEnvironment.self) private var environment
    @AppStorage(SettingsKeys.chessComUsername) private var chessComUser = ""
    @AppStorage(SettingsKeys.lichessUsername) private var lichessUser = ""
    @AppStorage(SettingsKeys.contactEmail) private var email = ""
    @AppStorage(SettingsKeys.autoSync) private var autoSync = true
    @AppStorage(SettingsKeys.insightsIncludeBullet) private var includeBullet = false
    @State private var viewModel = SettingsViewModel()

    var body: some View {
        Form {
            Section {
                TextField("Chess.com username", text: $chessComUser)
                TextField("Lichess username", text: $lichessUser)
                Toggle("Get new games automatically", isOn: $autoSync)
            } header: {
                Text("Accounts")
            } footer: {
                Text("Checks for new games when the app opens, every 15 minutes, and when you switch back to it. New games are analyzed in the background.")
            }
            Section {
                TextField("Contact email", text: $email)
            } header: {
                Text("Chess.com API")
            } footer: {
                Text("Chess.com asks apps to include a contact email in their requests. It's only sent to Chess.com.")
            }
            AppearanceSettingsView()
            BackupSettingsView()
            Section {
                Toggle("Include bullet games", isOn: $includeBullet)
            } header: {
                Text("Insights")
            } footer: {
                Text("Today and Progress use your last 50 analyzed games. Bullet is left out by default because it's mostly speed.")
            }
            Section {
                HStack {
                    Button("Test Stockfish") {
                        Task { await viewModel.testEngine(environment.engine) }
                    }
                    .disabled(viewModel.isTesting)
                    if viewModel.isTesting { ProgressView().controlSize(.small) }
                }
                if let status = viewModel.engineStatus {
                    Text(status).font(.callout).textSelection(.enabled)
                }
            } header: {
                Text("Engine")
            } footer: {
                Text("Uses Stockfish from Homebrew (brew install stockfish).")
            }
        }
        .formStyle(.grouped)
        .frame(maxWidth: 560)
        .navigationTitle("Settings")
    }
}
