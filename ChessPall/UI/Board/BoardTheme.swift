import SwiftUI

/// Board square colors. Picked in Settings (stored by id).
struct BoardTheme: Identifiable {
    let id: String
    let name: String
    var light: Color
    var dark: Color
    var lastMove: Color

    static let green = BoardTheme(id: "green", name: "Green",
                                  light: Color(red: 0.93, green: 0.93, blue: 0.82),
                                  dark: Color(red: 0.46, green: 0.59, blue: 0.34),
                                  lastMove: Color(red: 0.96, green: 0.86, blue: 0.30).opacity(0.5))
    static let brown = BoardTheme(id: "brown", name: "Brown",
                                  light: Color(red: 0.94, green: 0.85, blue: 0.71),
                                  dark: Color(red: 0.71, green: 0.53, blue: 0.39),
                                  lastMove: Color(red: 0.80, green: 0.82, blue: 0.20).opacity(0.5))
    static let blue = BoardTheme(id: "blue", name: "Blue",
                                 light: Color(red: 0.87, green: 0.89, blue: 0.90),
                                 dark: Color(red: 0.55, green: 0.64, blue: 0.68),
                                 lastMove: Color(red: 0.61, green: 0.78, blue: 0.40).opacity(0.55))
    static let slate = BoardTheme(id: "slate", name: "Slate",
                                  light: Color(red: 0.78, green: 0.79, blue: 0.80),
                                  dark: Color(red: 0.42, green: 0.45, blue: 0.48),
                                  lastMove: Color(red: 0.95, green: 0.80, blue: 0.35).opacity(0.5))

    static let all = [green, brown, blue, slate]
    static let standard = green

    static func named(_ id: String) -> BoardTheme {
        all.first { $0.id == id } ?? green
    }
}
