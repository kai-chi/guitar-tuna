import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

enum Theme {
    static let accent = Color(hex: 0xB5332E)
    static let ink = Color(hex: 0x37424A)
    static let secondaryText = Color(hex: 0x6B7177)
    static let controlBorder = Color(hex: 0xC9CED2)
    static let chip = Color(hex: 0xEEF0F2)
    static let dotOff = Color(hex: 0xDDE1E4)
    static let downbeatDotOff = Color(hex: 0xE9C3C1)
}

/// Large left-aligned screen title ("Tuner", "Metronome").
struct ScreenTitle: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.system(size: 48, weight: .bold))
            .tracking(-0.5)
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 30)
            .padding(.top, 20)
            .accessibilityAddTraits(.isHeader)
    }
}
