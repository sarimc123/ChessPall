import Foundation
import Observation
import SwiftData

/// Keeps your games up to date: syncs Chess.com + Lichess on launch, every 15 minutes while the app
/// is open, and when you come back to the app (if the last sync is 5+ minutes old). New games go
/// straight to the background analysis queue. Turn off in Settings.
@MainActor
@Observable
final class GameSync {
    static let interval: Duration = .seconds(15 * 60)
    static let staleAfter: TimeInterval = 5 * 60

    private(set) var isSyncing = false
    private(set) var status: String?
    private(set) var lastSync: Date?

    private let context: ModelContext
    private let queue: AnalysisQueue
    private var loop: Task<Void, Never>?

    init(context: ModelContext, queue: AnalysisQueue) {
        self.context = context
        self.queue = queue
    }

    private var defaults: UserDefaults { .standard }
    var isAutomatic: Bool { defaults.object(forKey: SettingsKeys.autoSync) as? Bool ?? true }

    /// Starts the launch + every-15-minutes loop (once).
    func startAutomatic() {
        guard loop == nil else { return }
        loop = Task { [weak self] in
            while !Task.isCancelled {
                if let self, isAutomatic { await syncNow() }
                try? await Task.sleep(for: Self.interval)
            }
        }
    }

    /// When the app becomes active again.
    func syncIfStale() {
        guard isAutomatic, !isSyncing else { return }
        if let lastSync, Date.now.timeIntervalSince(lastSync) < Self.staleAfter { return }
        Task { await syncNow() }
    }

    /// Manual Sync button and the automatic loop both land here.
    func syncNow() async {
        guard !isSyncing else { return }
        let chessCom = (defaults.string(forKey: SettingsKeys.chessComUsername) ?? "").trimmingCharacters(in: .whitespaces)
        let lichess = (defaults.string(forKey: SettingsKeys.lichessUsername) ?? "").trimmingCharacters(in: .whitespaces)
        let email = defaults.string(forKey: SettingsKeys.contactEmail) ?? ""
        guard !chessCom.isEmpty || !lichess.isEmpty else {
            status = "Add your usernames in Settings first."
            return
        }
        isSyncing = true
        defer { isSyncing = false }

        let service = ImportService(context: context)
        var results: [String] = []
        var added = 0
        if !chessCom.isEmpty {
            do {
                let new = try await service.syncChessCom(username: chessCom, email: email) { [weak self] in self?.status = $0 }
                added += new
                results.append("Chess.com: \(new) new")
            } catch {
                results.append(error.localizedDescription)
            }
        }
        if !lichess.isEmpty {
            do {
                let new = try await service.syncLichess(username: lichess) { [weak self] in self?.status = $0 }
                added += new
                results.append("Lichess: \(new) new")
            } catch {
                results.append(error.localizedDescription)
            }
        }
        lastSync = .now
        status = results.joined(separator: " · ") + " · \(lastSync!.formatted(date: .omitted, time: .shortened))"
        if added > 0 { queue.start() }
    }
}
