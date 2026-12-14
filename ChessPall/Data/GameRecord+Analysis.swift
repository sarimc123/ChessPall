import Foundation
import SwiftData

extension GameRecord {
    /// The saved analysis, if it exists and matches the current analysis version.
    var savedAnalysis: GameAnalysis? {
        guard let analysisData,
              let analysis = try? JSONDecoder().decode(GameAnalysis.self, from: analysisData),
              analysis.version == GameAnalysis.currentVersion
        else { return nil }
        return analysis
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
