import Foundation

/// A short tactic lesson: the idea in plain words, then Lichess puzzles of that theme,
/// easy first (≈ 400 below your puzzle rating), then at your level.
nonisolated struct Lesson: Identifiable, Hashable, Sendable {
    let id: String          // Lichess theme key
    let title: String
    let icon: String        // SF Symbol
    let idea: String
    let lookFor: [String]
    let tip: String

    static let easyOffset = 400
    static let puzzlesPerStage = 5

    /// Lessons ordered by how little you've practised them (attempts with that theme), then by list order.
    static func ordered(attemptThemes: [[String]]) -> [(lesson: Lesson, attempts: Int)] {
        var counts: [String: Int] = [:]
        for themes in attemptThemes { for theme in themes { counts[theme, default: 0] += 1 } }
        return all.enumerated()
            .map { (index: $0.offset, lesson: $0.element, attempts: counts[$0.element.id] ?? 0) }
            .sorted { ($0.attempts, $0.index) < ($1.attempts, $1.index) }
            .map { ($0.lesson, $0.attempts) }
    }

    static let all: [Lesson] = [
        Lesson(id: "fork", title: "Fork", icon: "arrow.triangle.branch",
               idea: "One piece attacks two things at once. They can only save one, so you win the other.",
               lookFor: ["Enemy king and queen on squares a knight can hit together", "Two loose pieces in a line or on the same color", "Checks that also attack something"],
               tip: "Knights fork best because nothing can block them. Pawns fork too, and they're the cheapest attacker."),
        Lesson(id: "pin", title: "Pin", icon: "pin.fill",
               idea: "A piece can't move because something more valuable is behind it. Then you attack the pinned piece again.",
               lookFor: ["A piece in line with its king or queen", "Bishops and rooks that line up with that pair", "Adding a pawn attack on the pinned piece"],
               tip: "A piece pinned to the king can't move at all. Pile on it before they can unpin."),
        Lesson(id: "skewer", title: "Skewer", icon: "arrow.right.to.line",
               idea: "A reverse pin: you attack a valuable piece, it has to move, and you take what was behind it.",
               lookFor: ["King or queen in front of another piece on a line", "Checks along a file, rank or diagonal", "Open lines in the endgame"],
               tip: "In rook endgames, a skewer check often wins the enemy rook behind the king."),
        Lesson(id: "discoveredAttack", title: "Discovered attack", icon: "eye.fill",
               idea: "Move one piece out of the way and the piece behind it attacks. Now two pieces threaten at once.",
               lookFor: ["Your own piece blocking your rook, bishop or queen", "A move for that piece that also threatens something", "Best of all: a discovered check"],
               tip: "The moving piece is free to go anywhere, even somewhere it can be taken, because they must deal with the other threat."),
        Lesson(id: "doubleCheck", title: "Double check", icon: "exclamationmark.2",
               idea: "Two pieces give check at the same time. Blocking or capturing can't stop both, so the king must move.",
               lookFor: ["A discovered check where the moving piece also checks", "A king with few free squares"],
               tip: "Double check often leads straight to mate, even if the checking pieces are hanging."),
        Lesson(id: "backRankMate", title: "Back-rank mate", icon: "rectangle.bottomhalf.inset.filled",
               idea: "The king is stuck behind its own pawns, and a rook or queen mates it on the back rank.",
               lookFor: ["King on the back rank with three pawns in front", "Only one defender of that rank", "Removing or distracting that defender"],
               tip: "Before you trade on the back rank, check if a heavy piece can slip in with check."),
        Lesson(id: "smotheredMate", title: "Smothered mate", icon: "square.grid.3x3.fill",
               idea: "The king is boxed in by its own pieces and a knight mates it. Nothing can capture or block.",
               lookFor: ["King in the corner surrounded by its own pieces", "A queen check that forces a piece to block next to the king", "Knight jumps to f7, h6, g6 or similar"],
               tip: "The classic pattern sacrifices the queen to block the last escape square."),
        Lesson(id: "deflection", title: "Deflection", icon: "arrow.uturn.right",
               idea: "A defender has an important job. Force it to move away, then strike what it was guarding.",
               lookFor: ["One piece guarding two things", "A capture or check it must answer", "What becomes undefended once it moves"],
               tip: "Ask: what is that piece defending? If the answer is \"everything\", attack it."),
        Lesson(id: "attraction", title: "Attraction", icon: "scope",
               idea: "Lure a piece, usually the king, onto a bad square with a sacrifice, then use a fork, pin or mate.",
               lookFor: ["A sacrifice the king must take", "The follow-up check or fork on the new square"],
               tip: "Count the follow-up first. The sacrifice only works if the next move wins more back."),
        Lesson(id: "intermezzo", title: "In-between move", icon: "arrow.left.arrow.right",
               idea: "Instead of the expected recapture, first play a stronger move like a check or a bigger threat.",
               lookFor: ["Checks before recapturing", "Attacks on the queen before recapturing", "Pieces that can't be taken back after the in-between move"],
               tip: "Before every automatic recapture, ask if there's a check or a bigger threat first."),
        Lesson(id: "trappedPiece", title: "Trapped piece", icon: "lock.fill",
               idea: "A piece with no safe squares. Attack it and it's lost.",
               lookFor: ["Bishops grabbing pawns on the edge (a7, h7)", "Knights on the rim", "Queens deep in enemy camp"],
               tip: "Before attacking a piece, check where it can run. If nowhere, a pawn push can win it."),
        Lesson(id: "xRayAttack", title: "X-ray", icon: "rays",
               idea: "A piece attacks or defends through another piece on the same line.",
               lookFor: ["Rooks doubled on a file", "Captures that open the line for the piece behind"],
               tip: "Count attackers and defenders including the ones standing behind others."),
        Lesson(id: "clearance", title: "Clearance", icon: "arrow.up.forward.square",
               idea: "Move your own piece out of the way, often with tempo, so another piece can use that square or line.",
               lookFor: ["A great square occupied by your own piece", "A line blocked by your own piece"],
               tip: "The clearing move is best with a check or capture so they have no time to react."),
        Lesson(id: "interference", title: "Interference", icon: "line.diagonal",
               idea: "Put a piece between an enemy piece and what it defends, cutting the line.",
               lookFor: ["A defender guarding from far away along a line", "A square on that line you can occupy"],
               tip: "It often costs a piece. That's fine if the cut line wins more."),
    ]
}
