import Foundation

/// Move labels. Great/Miss/Book come in M4, Brilliant in v2.
nonisolated enum MoveClass: String, Codable, Sendable, CaseIterable {
    case brilliant, great, best, excellent, good, book, forced, inaccuracy, mistake, miss, blunder

    var title: String { rawValue.capitalized }

    var isError: Bool {
        self == .inaccuracy || self == .mistake || self == .miss || self == .blunder
    }
}
