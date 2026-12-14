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

    /// Your result as a score: 1 win, 0.5 draw, 0 loss.
    var myScore: Double {
        switch outcome {
        case .win: 1
        case .draw: 0.5
        case .loss: 0
        }
    }
}
