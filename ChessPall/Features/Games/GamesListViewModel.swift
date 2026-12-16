import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class GamesListViewModel {

    enum TimeFilter: String, CaseIterable, Identifiable {
        case all, bullet, blitz, rapid, classical, daily
        var id: String { rawValue }
        var title: String { rawValue.capitalized }
    }

    enum DateFilter: Int, CaseIterable, Identifiable {
        case all = 0, week = 7, month = 30, quarter = 90, year = 365
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .all: "Any time"
            case .week: "Last 7 days"
            case .month: "Last 30 days"
            case .quarter: "Last 90 days"
            case .year: "Last year"
            }
        }
    }

    var timeFilter: TimeFilter = .all
    var dateFilter: DateFilter = .all
    var ratedOnly = false
    private(set) var status: String?
    private(set) var pasteError: String?

    func filtered(_ games: [GameRecord]) -> [GameRecord] {
        let cutoff = dateFilter == .all ? nil
            : Calendar.current.date(byAdding: .day, value: -dateFilter.rawValue, to: .now)
        return games.filter { game in
            (timeFilter == .all || game.timeClass == timeFilter.rawValue)
            && (!ratedOnly || game.rated)
            && (cutoff.map { game.playedAt >= $0 } ?? true)
        }
    }

    func addPasted(_ text: String, context: ModelContext, myNames: [String]) -> GameRecord? {
        do {
            pasteError = nil
            return try ImportService(context: context).addPasted(text, myNames: myNames)
        } catch {
            pasteError = error.localizedDescription
            return nil
        }
    }

    func addFile(_ url: URL, context: ModelContext, myNames: [String]) -> GameRecord? {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            status = "Couldn't open \(url.lastPathComponent)."
            return nil
        }
        return addPasted(text, context: context, myNames: myNames)
    }
}
