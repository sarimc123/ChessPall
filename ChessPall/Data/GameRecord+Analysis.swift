import Foundation
import SwiftData

extension GameRecord {
    /// The saved analysis (any version; callers relabel old versions).
    var savedAnalysis: GameAnalysis? {
        guard let analysisData else { return nil }
        return try? JSONDecoder().decode(GameAnalysis.self, from: analysisData)
    }

    /// Saves an analysis result and the accuracy summary.
    func store(_ analysis: GameAnalysis) throws {
        analysisData = try JSONEncoder().encode(analysis)
        analysisStatus = "done"
        let iAmWhite = myColor == "white"
        myAccuracy = iAmWhite ? analysis.whiteAccuracy : analysis.blackAccuracy
        oppAccuracy = iAmWhite ? analysis.blackAccuracy : analysis.whiteAccuracy
    }
}
