import Foundation
import SwiftData

/// The move you've chosen to play in one position of your repertoire.
@Model
final class RepertoireChoice {
    @Attribute(.unique) var key: String     // "w|<position key>" / "b|…"
    var asWhite: Bool
    var positionKey: String                 // FEN without move counters
    var fen: String
    var uci: String
    var san: String
    var source: String                      // habit | book | engine | manual
    var created: Date

    init(asWhite: Bool, fen: String, uci: String, san: String, source: String) {
        let positionKey = Repertoire.key(fen)
        self.key = "\(asWhite ? "w" : "b")|\(positionKey)"
        self.asWhite = asWhite
        self.positionKey = positionKey
        self.fen = fen
        self.uci = uci
        self.san = san
        self.source = source
        self.created = .now
    }
}
