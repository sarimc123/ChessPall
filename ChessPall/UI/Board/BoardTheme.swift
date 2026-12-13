import SwiftUI

struct BoardTheme {
    var light: Color
    var dark: Color
    var lastMove: Color

    static let standard = BoardTheme(
        light: Color(red: 0.93, green: 0.93, blue: 0.82),
        dark: Color(red: 0.46, green: 0.59, blue: 0.34),
        lastMove: Color(red: 0.96, green: 0.86, blue: 0.30).opacity(0.5)
    )
}
