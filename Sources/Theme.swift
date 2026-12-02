import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

enum Theme {
    static let bg = Color(hex: 0x0F1216)
    static let panel = Color(hex: 0x171B21)
    static let panel2 = Color(hex: 0x1D222A)
    static let line = Color(hex: 0x2A313B)
    static let text = Color(hex: 0xE6E9EF)
    static let muted = Color(hex: 0x98A2B3)
    static let accent = Color(hex: 0x4ADE80)
    static let accentDim = Color(hex: 0x1F6F45)
    static let warn = Color(hex: 0xFBBF24)
    static let danger = Color(hex: 0xF87171)
    static let blue = Color(hex: 0x60A5FA)
    static let purple = Color(hex: 0xC084FC)

    static func categoryColor(_ category: String) -> Color {
        switch category {
        case "prayer": return blue
        case "gaming": return purple
        case "study": return accent
        case "class": return warn
        case "health": return Color(hex: 0x34D399)
        case "meal": return Color(hex: 0xFB923C)
        case "sleep": return Color(hex: 0x818CF8)
        default: return muted
        }
    }
}

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Theme.line, lineWidth: 1)
            )
    }
}

extension View {
    func card() -> some View { modifier(CardModifier()) }
}

struct TagView: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 9, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .overlay(
                Capsule().stroke(color.opacity(0.5), lineWidth: 1)
            )
            .clipShape(Capsule())
    }
}
