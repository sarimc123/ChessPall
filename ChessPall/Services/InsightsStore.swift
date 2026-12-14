import Foundation
import Observation
import SwiftData

/// Builds the weakness profile from the latest analyzed games (off the main thread)
/// and keeps this week's TrainingPlan. Shared by Today and Progress.
@MainActor
@Observable
final class InsightsStore {
    static let gameWindow = 50

    private(set) var profile = WeaknessProfile()
    private(set) var plan: TrainingPlan?
    private(set) var isLoading = false
    private(set) var analyzedCount = 0

    private let context: ModelContext
    private var generation = 0

    init(context: ModelContext) {
        self.context = context
    }

    func refresh() async {
        generation += 1
        let mine = generation
        isLoading = true
        let inputs = fetchInputs()
        let built = await Task.detached(priority: .userInitiated) {
            WeaknessProfile.build(inputs.compactMap(GameDigest.make))
        }.value
        guard mine == generation else { return }
        profile = built
        isLoading = false
        updatePlan(force: false)
    }

    func rebuildPlan() {
        updatePlan(force: true)
    }

    /// Live numbers for a plan's area (the plan itself is a snapshot).
    func liveArea(_ key: String) -> FocusArea? {
        profile.areas.first { $0.key == key }
    }

    // MARK: Private

    private func fetchInputs() -> [GameInput] {
        let descriptor = FetchDescriptor<GameRecord>(
            predicate: #Predicate { $0.analysisStatus == "done" },
            sortBy: [SortDescriptor(\.playedAt, order: .reverse)])
        let records = (try? context.fetch(descriptor)) ?? []
        analyzedCount = records.count
        let includeBullet = UserDefaults.standard.bool(forKey: SettingsKeys.insightsIncludeBullet)

        var inputs: [GameInput] = []
        for record in records where includeBullet || record.timeClass != "bullet" {
            guard let data = record.analysisData else { continue }
            let score: Double = switch record.outcome {
            case .win: 1
            case .draw: 0.5
            case .loss: 0
            }
            inputs.append(GameInput(id: record.id, pgn: record.pgn, analysisData: data,
                                    myColorIsWhite: record.myColor == "white", score: score,
                                    opponent: record.opponent, timeControl: record.timeControl,
                                    playedAt: record.playedAt, openingName: record.openingName))
            if inputs.count == Self.gameWindow { break }
        }
        return inputs
    }

    private func updatePlan(force: Bool) {
        var descriptor = FetchDescriptor<TrainingPlan>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        let latest = (try? context.fetch(descriptor))?.first
        let now = Date()
        if let latest, !force,
           !PlanBuilder.needsRebuild(weekStart: latest.weekStart, analyzedAtCreation: latest.analyzedAtCreation,
                                     analyzedNow: analyzedCount, now: now) {
            plan = latest
            return
        }
        guard !profile.areas.isEmpty else {
            plan = latest
            return
        }
        let fresh = TrainingPlan(weekStart: PlanBuilder.weekStart(for: now), analyzedAtCreation: analyzedCount,
                                 focus: PlanBuilder.plan(for: profile.areas))
        context.insert(fresh)
        try? context.save()
        plan = fresh
    }
}
