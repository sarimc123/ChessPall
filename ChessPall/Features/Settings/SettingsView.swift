import SwiftUI

/// Keys for settings stored in @AppStorage.
nonisolated enum SettingsKeys {
    static let chessComUsername = "chesscomUsername"
    static let lichessUsername = "lichessUsername"
    static let contactEmail = "contactEmail"
}

struct SettingsView: View {
    @Environment(AppEnvironment.self) private var environment
    @AppStorage(SettingsKeys.chessComUsername) private var chessComUser = ""
    @AppStorage(SettingsKeys.lichessUsername) private var lichessUser = ""
    @AppStorage(SettingsKeys.contactEmail) private var email = ""
    @State private var viewModel = SettingsViewModel()

    var body: some View {
        Form {
            Section("Accounts") {
                TextField("Chess.com username", text: $chessComUser)
                TextField("Lichess username", text: $lichessUser)
            }
            Section {
                TextField("Contact email", text: $email)
            } header: {
                Text("Chess.com API")
            } footer: {
                Text("Chess.com asks apps to include a contact email in their requests. It's only sent to Chess.com.")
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
