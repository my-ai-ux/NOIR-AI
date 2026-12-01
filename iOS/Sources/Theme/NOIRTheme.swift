
import SwiftUI

enum NOIRTheme {
    static let background = Color.black
    static let surface = Color.white.opacity(0.06)
    static let surfaceBorder = Color.white.opacity(0.10)

    static let purple = Color(
        red: 174.0 / 255.0,
        green: 145.0 / 255.0,
        blue: 1.0
    )

    static let secondaryText = Color.white.opacity(0.55)
    static let success = Color.green
    static let error = Color.red

    static let cornerRadius: CGFloat = 20
}
