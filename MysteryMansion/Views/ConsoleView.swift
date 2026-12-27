import SwiftUI

/// The organizer itself: switches, display and keypad.
struct ConsoleView: View {
    let model: OrganizerModel
    /// False while a panel is open, so hardware keys can't play behind it.
    let acceptsKeyboard: Bool

    var body: some View {
        VStack(spacing: 0) {
            switches.padding(.bottom, 8)
            LCDView(model: model).padding(.bottom, 20)
            keypad
        }
        .padding(.horizontal, 26)
        .padding(.top, 22)
        .padding(.bottom, 32)
        .background { ConsoleCase() }
        .background { deleteShortcut }
    }

    private var switches: some View {
        HStack {
            Button(action: model.togglePower) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color(hex: model.game.isOff ? 0x5A625A : 0x86FFC8))
                        .frame(width: 10, height: 10)
                        .shadow(color: model.game.isOff ? .clear : Color(hex: 0x3AFAA6), radius: 5)
                    Text(model.game.isOff ? "Resume" : "Power")
                }
                .switchLabel()
            }
            .accessibilityLabel("Power")
            .accessibilityValue(model.game.isOff ? "Off" : "On")
            Spacer()
            SpeakerGrille(isSpeaking: model.isSpeaking)
            Spacer()
            Button(action: model.toggleSound) {
                HStack(spacing: 6) {
                    Image(systemName: model.isSoundOn ? "speaker.wave.2" : "speaker.slash")
                        .foregroundStyle(Color.brass)
                    Text(model.isSoundOn ? "Sound on" : "Sound off")
                }
                .switchLabel()
            }
            .accessibilityLabel("Sound")
            .accessibilityValue(model.isSoundOn ? "On" : "Off")
        }
        .buttonStyle(.plain)
    }

    private var keypad: some View {
        Grid(horizontalSpacing: 13, verticalSpacing: 18) {
            GridRow {
                ForEach(1...4, id: \.self) { digit in
                    Button { model.press(digit: digit) } label: {
                        Text(String(digit))
                            .font(.custom("Georgia-Bold", fixedSize: 31))
                    }
                    .buttonStyle(KeyStyle(palette: .digit))
                    .keyboardShortcut(shortcut(KeyEquivalent(Character(String(digit)))))
                    .disabled(!model.canType)
                }
            }
            GridRow {
                Button("YES") { model.answer(true) }
                    .buttonStyle(KeyStyle(palette: .yes, isHighlighted: model.isAsking))
                    .keyboardShortcut(shortcut("y"))
                    .disabled(!model.isAsking)
                Button("NO") { model.answer(false) }
                    .buttonStyle(KeyStyle(palette: .no, isHighlighted: model.isAsking))
                    .keyboardShortcut(shortcut("n"))
                    .disabled(!model.isAsking)
                Button("ENTER") { model.enter() }
                    .buttonStyle(KeyStyle(palette: .enter))
                    .keyboardShortcut(shortcut(.return))
                    .disabled(!model.canEnter)
                    .gridCellColumns(2)
            }
            GridRow {
                Button { model.repeatMessage() } label: {
                    Label("Repeat", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(KeyStyle(palette: .function, height: 44))
                .keyboardShortcut(shortcut("r"))
                .disabled(model.game.isOff)
                .gridCellColumns(2)
                Button { model.clear() } label: {
                    Label("Clear", systemImage: "delete.left")
                }
                .buttonStyle(KeyStyle(palette: .function, height: 44))
                .keyboardShortcut(shortcut(.escape))
                .disabled(!model.canClear)
                .gridCellColumns(2)
            }
            .font(.system(size: 15, weight: .semibold))
        }
        .font(.system(size: 17, weight: .bold))
    }

    private func shortcut(_ key: KeyEquivalent) -> KeyboardShortcut? {
        acceptsKeyboard ? KeyboardShortcut(key, modifiers: []) : nil
    }

    /// Backspace on a hardware keyboard corrects one digit.
    private var deleteShortcut: some View {
        Button("Delete digit") { model.deleteDigit() }
            .keyboardShortcut(shortcut(.delete))
            .opacity(0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private extension View {
    func switchLabel() -> some View {
        font(.system(size: 14, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(Color(hex: 0xF5E5C5))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
    }
}

private struct SpeakerGrille: View {
    let isSpeaking: Bool

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<9, id: \.self) { _ in
                Capsule()
                    .fill(isSpeaking ? Color(hex: 0x91E8BA) : Color(hex: 0x060E11))
                    .frame(width: 4, height: 26)
            }
        }
        .shadow(color: isSpeaking ? Color(hex: 0x83F1B7).opacity(0.5) : .clear, radius: 3)
        .animation(.easeOut(duration: 0.15), value: isSpeaking)
        .accessibilityHidden(true)
    }
}

private struct ConsoleCase: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 32, style: .continuous)
        shape
            .fill(LinearGradient(
                stops: [.init(color: Color(hex: 0x36474C), location: 0),
                        .init(color: Color(hex: 0x243237), location: 0.18),
                        .init(color: Color(hex: 0x19262C), location: 0.63),
                        .init(color: Color(hex: 0x182429), location: 1)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay { shape.strokeBorder(Color(hex: 0x858B7E).opacity(0.7), lineWidth: 1) }
            .overlay {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .strokeBorder(Color(hex: 0xBB975D).opacity(0.8), lineWidth: 1)
                    .padding(10)
            }
            .overlay(alignment: .topLeading) { Screw(angle: 0).padding(17) }
            .overlay(alignment: .topTrailing) { Screw(angle: 87).padding(17) }
            .overlay(alignment: .bottomLeading) { Screw(angle: 20).padding(17) }
            .overlay(alignment: .bottomTrailing) { Screw(angle: 117).padding(17) }
            .shadow(color: .black.opacity(0.7), radius: 18, y: 14)
            .accessibilityHidden(true)
    }
}

private struct Screw: View {
    let angle: Double

    var body: some View {
        Circle()
            .fill(LinearGradient(colors: [Color(hex: 0xFFE8AC), Color(hex: 0x725935)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                Rectangle()
                    .fill(Color(hex: 0x312716))
                    .frame(height: 1.5)
                    .rotationEffect(.degrees(angle - 45))
            }
            .clipShape(Circle())
            .frame(width: 9, height: 9)
    }
}
