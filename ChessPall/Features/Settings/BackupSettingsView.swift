import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// Settings section: save all data to a JSON file, or merge one back in.
struct BackupSettingsView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @State private var document: BackupDocument?
    @State private var exporting = false
    @State private var importing = false
    @State private var message: String?

    var body: some View {
        Section {
            HStack {
                Button("Export backup…") { export() }
                Button("Import backup…") { importing = true }
                Spacer()
            }
            if let message {
                Text(message).font(.callout).foregroundStyle(AppStyle.secondaryText)
            }
        } header: {
            Text("Backup")
        } footer: {
            Text("One JSON file with your games, analysis and all training progress. Import adds what's missing and never deletes anything.")
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                      defaultFilename: "ChessPall backup \(Date.now.formatted(.iso8601.year().month().day()))") { result in
            if case .failure(let error) = result { message = error.localizedDescription }
            else { message = "Backup saved." }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url): restore(url)
            case .failure(let error): message = error.localizedDescription
            }
        }
    }

    private func export() {
        do {
            document = BackupDocument(data: try BackupService.export(context))
            exporting = true
        } catch {
            message = error.localizedDescription
        }
    }

    private func restore(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let report = try BackupService.restore(try Data(contentsOf: url), into: context)
            message = report.summary
            Task { await environment.insights.refresh() }
        } catch {
            message = "Couldn't import: \(error.localizedDescription)"
        }
    }
}

/// JSON file wrapper for fileExporter.
struct BackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
