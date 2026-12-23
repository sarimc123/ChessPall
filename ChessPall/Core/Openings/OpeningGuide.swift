import Foundation

/// A popular opening with a short guide in plain words. `match` = name prefixes in openings.tsv.
nonisolated struct OpeningGuide: Hashable, Sendable {
    let name: String
    let asWhite: Bool
    let against: String          // "1.e4", "1.d4", "any"
    let style: String            // "Classical", "Sharp", "Solid", "Gambit", "System"
    let summary: String
    let ideas: [String]
    let match: [String]

    static let all: [OpeningGuide] = white + blackVsE4 + blackVsD4

    // MARK: White

    static let white: [OpeningGuide] = [
        .init(name: "Italian Game", asWhite: true, against: "1...e5", style: "Classical",
              summary: "Bishop to c4 aims straight at Black's weakest square, f7. Easy to learn, and it leads to open, attacking games.",
              ideas: ["Develop fast and castle early", "Build the centre with c3 and d4", "Watch out for tricks on f7 for both sides"],
              match: ["Italian Game"]),
        .init(name: "Ruy Lopez", asWhite: true, against: "1...e5", style: "Classical",
              summary: "Bishop to b5 pressures the knight that defends e5. A deep, strategic opening played at every level.",
              ideas: ["Slow pressure on e5 rather than quick attacks", "Castle, then play c3 and d4", "The bishop often retreats to a4 and b3"],
              match: ["Ruy Lopez"]),
        .init(name: "Scotch Game", asWhite: true, against: "1...e5", style: "Open",
              summary: "White opens the centre right away with d4. Clear plans and active pieces, with less theory than the Ruy Lopez.",
              ideas: ["Trade the d-pawn for Black's e-pawn", "Use the open centre for quick development", "Aim pieces at the kingside"],
              match: ["Scotch Game"]),
        .init(name: "Vienna Game", asWhite: true, against: "1...e5", style: "Flexible",
              summary: "Knight to c3 first, keeping the f-pawn free to push. It can turn into a quiet game or a wild attack.",
              ideas: ["f4 is the main attacking idea", "Bc4 adds pressure on f7", "Good surprise weapon"],
              match: ["Vienna Game"]),
        .init(name: "King's Gambit", asWhite: true, against: "1...e5", style: "Gambit",
              summary: "White offers the f-pawn on move two to rip open the f-file. Romantic, risky and great for learning attacks.",
              ideas: ["Win the centre with d4 after the pawn is taken", "Castle and use the open f-file", "Develop fast; you're a pawn down"],
              match: ["King's Gambit"]),
        .init(name: "London System", asWhite: true, against: "any", style: "System",
              summary: "The same setup almost every game: d4, Bf4, e3, Nf3, c3. Little theory and solid positions.",
              ideas: ["Get the bishop out before playing e3", "Pawn triangle c3, d4, e3", "Knight to e5 and a kingside push later"],
              match: ["London System", "Queen's Pawn Game: Accelerated London System", "Indian Defense: London System", "Indian Defense: Accelerated London System"]),
        .init(name: "Queen's Gambit", asWhite: true, against: "1...d5", style: "Classical",
              summary: "White offers the c-pawn to pull Black's d-pawn away from the centre. One of the oldest and most respected openings.",
              ideas: ["Black can't easily keep the extra pawn", "Pressure on d5 with Nc3 and Bg5", "Rooks to the half-open c-file"],
              match: ["Queen's Gambit"]),
        .init(name: "English Opening", asWhite: true, against: "any", style: "Flexible",
              summary: "1.c4 controls d5 from the side. Often a reversed Sicilian, with play on the queenside.",
              ideas: ["Fianchetto the king's bishop to g2", "Control the light squares, especially d5", "Expand on the queenside with b4"],
              match: ["English Opening"]),
        .init(name: "Catalan Opening", asWhite: true, against: "1...Nf6/d5", style: "Positional",
              summary: "Queen's Gambit plus a bishop on g2. The bishop presses down the long diagonal for the whole game.",
              ideas: ["The g2 bishop is your best piece", "Win back the c4 pawn calmly if Black takes it", "Slow queenside pressure"],
              match: ["Catalan Opening"]),
        .init(name: "Réti Opening", asWhite: true, against: "any", style: "Flexible",
              summary: "1.Nf3 and c4: attack the centre with pieces from the side instead of occupying it with pawns.",
              ideas: ["Fianchetto on g2", "Hit d5 with c4", "Keep options open; move order matters"],
              match: ["Réti Opening"]),
    ]

    // MARK: Black vs 1.e4

    static let blackVsE4: [OpeningGuide] = [
        .init(name: "Sicilian Defense", asWhite: false, against: "1.e4", style: "Sharp",
              summary: "1...c5 fights for d4 from the side and leads to unbalanced games. The most popular answer to 1.e4.",
              ideas: ["Trade the c-pawn for White's d-pawn", "Counterplay on the half-open c-file", "Opposite-side castling races are common"],
              match: ["Sicilian Defense"]),
        .init(name: "French Defense", asWhite: false, against: "1.e4", style: "Solid",
              summary: "1...e6 and 2...d5. A sturdy pawn chain; Black hits back at White's centre with ...c5 and ...f6.",
              ideas: ["Attack the base of White's chain with ...c5", "The c8 bishop is the problem piece", "Patience, then counterattack"],
              match: ["French Defense"]),
        .init(name: "Caro-Kann Defense", asWhite: false, against: "1.e4", style: "Solid",
              summary: "1...c6 and 2...d5. Like the French, but the light-squared bishop gets out before ...e6.",
              ideas: ["Develop the bishop to f5 or g4 early", "Very solid pawn structure", "Good endgames for Black"],
              match: ["Caro-Kann Defense"]),
        .init(name: "Scandinavian Defense", asWhite: false, against: "1.e4", style: "Direct",
              summary: "1...d5 hits e4 immediately. Simple plans and quick development, easy to play from move one.",
              ideas: ["After 2.exd5 Qxd5 the queen usually goes to a5 or d6", "Develop the bishop to f5 or g4", "Solid ...c6 and ...e6 setup"],
              match: ["Scandinavian Defense"]),
        .init(name: "Pirc Defense", asWhite: false, against: "1.e4", style: "Hypermodern",
              summary: "Let White build a big centre, then attack it with pieces and pawn breaks.",
              ideas: ["Fianchetto the bishop on g7", "Strike back with ...e5 or ...c5", "Don't fall behind against fast attacks"],
              match: ["Pirc Defense"]),
        .init(name: "Alekhine Defense", asWhite: false, against: "1.e4", style: "Provocative",
              summary: "1...Nf6 invites White's pawns forward so they become targets.",
              ideas: ["The knight moves several times early, on purpose", "Attack the advanced pawns with ...d6", "Counterattack the overextended centre"],
              match: ["Alekhine Defense"]),
        .init(name: "Petrov's Defense", asWhite: false, against: "1.e4 e5 2.Nf3", style: "Solid",
              summary: "2...Nf6 counterattacks e4 instead of defending e5. Known as one of the safest replies.",
              ideas: ["Don't copy White too long: 3.Nxe5 Nxe4? loses to Qe2", "Play ...d6 first, then take on e4", "Equal, symmetrical positions"],
              match: ["Petrov's Defense"]),
    ]

    // MARK: Black vs 1.d4

    static let blackVsD4: [OpeningGuide] = [
        .init(name: "Queen's Gambit Declined", asWhite: false, against: "1.d4 d5 2.c4", style: "Solid",
              summary: "2...e6 keeps the pawn on d5. Rock-solid, trusted by world champions.",
              ideas: ["Hold d5 with pawns and pieces", "Free your game with ...c5 or ...e5 later", "The c8 bishop needs care"],
              match: ["Queen's Gambit Declined"]),
        .init(name: "Slav Defense", asWhite: false, against: "1.d4 d5 2.c4", style: "Solid",
              summary: "2...c6 supports d5 while keeping the c8 bishop free to come out.",
              ideas: ["Bishop to f5 before ...e6", "Sometimes take on c4 and hold it with ...b5", "Solid and flexible"],
              match: ["Slav Defense", "Semi-Slav Defense"]),
        .init(name: "King's Indian Defense", asWhite: false, against: "1.d4", style: "Sharp",
              summary: "Black gives White the centre, then attacks it and White's king. Exciting, fighting chess.",
              ideas: ["Fianchetto on g7 and castle", "Break with ...e5 (or ...c5)", "Kingside pawn storm with ...f5"],
              match: ["King's Indian Defense"]),
        .init(name: "Nimzo-Indian Defense", asWhite: false, against: "1.d4 Nf6 2.c4 e6 3.Nc3", style: "Strategic",
              summary: "3...Bb4 pins the knight and stops e4. Black often trades the bishop to damage White's pawns.",
              ideas: ["Control e4", "Give up the bishop for doubled c-pawns", "Flexible pawn structure"],
              match: ["Nimzo-Indian Defense"]),
        .init(name: "Grünfeld Defense", asWhite: false, against: "1.d4 Nf6 2.c4 g6 3.Nc3", style: "Dynamic",
              summary: "3...d5 lets White take the centre so Black can attack it with the g7 bishop and ...c5.",
              ideas: ["Pressure d4 from g7", "Strike with ...c5", "Lots of theory but clear plans"],
              match: ["Grünfeld Defense"]),
        .init(name: "Queen's Indian Defense", asWhite: false, against: "1.d4 Nf6 2.c4 e6 3.Nf3", style: "Solid",
              summary: "3...b6 and a bishop on b7 fight for e4 and the light squares.",
              ideas: ["Bishop on b7 eyes e4", "Calm, solid development", "Good partner for the Nimzo-Indian"],
              match: ["Queen's Indian Defense"]),
        .init(name: "Dutch Defense", asWhite: false, against: "1.d4", style: "Aggressive",
              summary: "1...f5 grabs e4 and prepares a kingside attack. Unbalanced from the start.",
              ideas: ["Control e4", "Kingside attack with ...Qe8-h5", "Your king is a bit airy; be careful early"],
              match: ["Dutch Defense"]),
        .init(name: "Benoni Defense", asWhite: false, against: "1.d4", style: "Sharp",
              summary: "...c5 challenges d4 straight away and leads to a queenside majority and active pieces.",
              ideas: ["Fianchetto on g7", "Queenside expansion with ...a6 and ...b5", "Hit White's centre with ...e6 or ...b5"],
              match: ["Benoni Defense", "Benko Gambit"]),
    ]
}
