import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255,
                  green: Double(hex >> 8 & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }

    static let night = Color(hex: 0x061116)
    static let cream = Color(hex: 0xFFF2D3)
    static let brass = Color(hex: 0xDCBC7E)
    static let panelTitle = Color(hex: 0xF5D497)
    static let lcdInk = Color(hex: 0x162F27)
}

/// A raised console key that sinks when pressed.
struct KeyStyle: ButtonStyle {
    struct Palette {
        let top, bottom, edge, ink: Color

        static let digit = Palette(top: Color(hex: 0xFFF3D6), bottom: Color(hex: 0xD9C59E),
                                   edge: Color(hex: 0x796447), ink: Color(hex: 0x242521))
        static let yes = Palette(top: Color(hex: 0x45846C), bottom: Color(hex: 0x22543F),
                                 edge: Color(hex: 0x112D25), ink: Color(hex: 0xF9F4DF))
        static let no = Palette(top: Color(hex: 0xB95E52), bottom: Color(hex: 0x853C34),
                                edge: Color(hex: 0x411E1B), ink: Color(hex: 0xF9F4DF))
        static let enter = Palette(top: Color(hex: 0xF3D399), bottom: Color(hex: 0xC89852),
                                   edge: Color(hex: 0x735025), ink: Color(hex: 0x302313))
        static let function = Palette(top: Color(hex: 0x405159), bottom: Color(hex: 0x2A373E),
                                      edge: Color(hex: 0x11191E), ink: Color(hex: 0xF9F4DF))
    }

    let palette: Palette
    var height: CGFloat = 54
    /// Outlines the Yes and No keys while a question waits.
    var isHighlighted = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let isPressed = configuration.isPressed
        configuration.label
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(palette.ink)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background {
                shape
                    .fill(LinearGradient(colors: [palette.top, palette.bottom],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay {
                        shape.strokeBorder(
                            LinearGradient(colors: [.white.opacity(0.4), .clear],
                                           startPoint: .top, endPoint: .center),
                            lineWidth: 1.5)
                    }
            }
            .offset(y: isPressed ? 4 : 0)
            .background {
                shape.fill(palette.edge)
                    .offset(y: 5)
                    .background {
                        shape.fill(Color(hex: 0x080F11))
                            .padding(-4)
                            .offset(y: 3)
                    }
            }
            .overlay {
                if isHighlighted {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color(hex: 0xFFDF96), lineWidth: 2)
                        .padding(-5)
                }
            }
            .saturation(isEnabled ? 1 : 0.7)
            .brightness(isEnabled ? 0 : -0.08)
            .contentShape(shape)
            .animation(.easeOut(duration: 0.09), value: isPressed)
    }
}
