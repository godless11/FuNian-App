import SwiftUI
import UIKit

private func rgbComponents(_ hex: String) -> (CGFloat, CGFloat, CGFloat) {
    let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
    var value: UInt64 = 0
    Scanner(string: cleaned).scanHexInt64(&value)
    let r = Double((value >> 16) & 0xFF) / 255.0
    let g = Double((value >> 8) & 0xFF) / 255.0
    let b = Double(value & 0xFF) / 255.0
    return (CGFloat(r), CGFloat(g), CGFloat(b))
}

extension UIColor {
    convenience init(hex: String) {
        let (r, g, b) = rgbComponents(hex)
        self.init(red: r, green: g, blue: b, alpha: 1)
    }
}

extension Color {
    init(hex: String) {
        let (r, g, b) = rgbComponents(hex)
        self.init(.sRGB, red: Double(r), green: Double(g), blue: Double(b), opacity: 1)
    }

    static func adaptive(light: String, dark: String) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

enum Theme {
    static let canvas = Color.adaptive(light: "F6F4EE", dark: "161714")
    static let card = Color.adaptive(light: "FFFFFF", dark: "222420")
    static let field = Color.adaptive(light: "F3F1EA", dark: "2C2E29")
    static let ink = Color.adaptive(light: "2E2C27", dark: "F1EEE6")
    static let secondaryInk = Color.adaptive(light: "878278", dark: "A7A298")
    static let hairline = Color.adaptive(light: "ECE8DF", dark: "31332D")

    static let accent = Color(hex: "C67E4E")
    static let accentSoft = Color.adaptive(light: "F5E6D8", dark: "3C2E23")
    static let accentInk = Color.adaptive(light: "9A5B32", dark: "E8B58D")

    static func tagForeground(_ tag: IdeaTag) -> Color {
        switch tag {
        case .spark: return Color.adaptive(light: "A8731E", dark: "E8C274")
        case .life: return Color.adaptive(light: "4E7D59", dark: "93C9A2")
        case .work: return Color.adaptive(light: "4C749B", dark: "96BCE3")
        case .drift: return Color.adaptive(light: "7B659E", dark: "BFAEE2")
        }
    }

    static func tagBackground(_ tag: IdeaTag) -> Color {
        switch tag {
        case .spark: return Color.adaptive(light: "FBF0D8", dark: "3A2F1D")
        case .life: return Color.adaptive(light: "E5F1E7", dark: "213328")
        case .work: return Color.adaptive(light: "E4EEF8", dark: "1E2E3F")
        case .drift: return Color.adaptive(light: "EFEAF7", dark: "2E273E")
        }
    }

    static func tagGlow(_ tag: IdeaTag) -> Color {
        switch tag {
        case .spark: return Color(hex: "F3C969")
        case .life: return Color(hex: "8CC59B")
        case .work: return Color(hex: "8DB8E4")
        case .drift: return Color(hex: "B5A0DC")
        }
    }

    static func stageForeground(_ stage: ActionStage) -> Color {
        switch stage {
        case .notStarted: return Color.adaptive(light: "7B766C", dark: "B0ABA0")
        case .inProgress: return tagForeground(.spark)
        case .done: return tagForeground(.life)
        case .shelved: return tagForeground(.drift)
        }
    }

    static func stageBackground(_ stage: ActionStage) -> Color {
        switch stage {
        case .notStarted: return field
        case .inProgress: return tagBackground(.spark)
        case .done: return tagBackground(.life)
        case .shelved: return tagBackground(.drift)
        }
    }
}

struct CardPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.85), value: configuration.isPressed)
    }
}
