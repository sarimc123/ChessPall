import SwiftUI

/// Keys for settings stored in @AppStorage.
nonisolated enum SettingsKeys {
    static let chessComUsername = "chesscomUsername"
    static let lichessUsername = "lichessUsername"
    static let contactEmail = "contactEmail"
}

struct SettingsView: View {
    @AppStorage(SettingsKeys.chessComUsername) private var chessComUser = ""
    @AppStorage(SettingsKeys.lichessUsername) private var lichessUser = ""
    @AppStorage(SettingsKeys.contactEmail) private var email = ""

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
        }
        .formStyle(.grouped)
        .frame(maxWidth: 520)
        .navigationTitle("Settings")
    }
}
