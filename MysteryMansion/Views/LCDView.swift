import Accessibility
import SwiftUI

/// The green display.
struct LCDView: View {
    let model: OrganizerModel

    var body: some View {
        let isOff = model.game.isOff
        VStack(spacing: 0) {
            HStack {
                Text(model.statusText.uppercased())
                    .font(.lcd(14))
                    .tracking(0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 6)
                Text(model.codeText)
                    .font(.lcd(19))
                    .tracking(2)
                    .lineLimit(1)
            }
            .padding(.bottom, 8)
            .overlay(alignment: .bottom) {
                Rectangle().fill(Color.lcdInk.opacity(0.4)).frame(height: 1)
            }
            message
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, 8)
        }
        .foregroundStyle(Color.lcdInk)
        .opacity(isOff ? 0 : 1)
        .accessibilityHidden(isOff)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(minHeight: 168)
        .background {
            RoundedRectangle(cornerRadius: 6)
                .fill(LinearGradient(
                    colors: isOff
                        ? [Color(hex: 0x464F43)]
                        : [Color(hex: 0xB6D5AD), Color(hex: 0xC5DFA8), Color(hex: 0xA3BC93)],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        .padding(8)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x080E11), Color(hex: 0x29373A)],
                                     startPoint: .top, endPoint: .bottom))
        }
        .onChange(of: model.game.message) { _, message in
            // With the organizer's own voice off, let VoiceOver read results.
            if !model.isSoundOn {
                AccessibilityNotification.Announcement(message.spokenText).post()
            }
        }
    }

    private var message: some View {
        VStack(spacing: 7) {
            if !model.headingText.isEmpty {
                Text(model.headingText)
                    .font(.lcd(model.entry.isEmpty ? 22 : 36))
                    .tracking(model.entry.isEmpty ? -0.8 : 5)
                    .minimumScaleFactor(0.7)
                    .accessibilityLabel(model.entry.isEmpty ? model.headingText : model.entry)
            }
            if !model.bodyText.isEmpty {
                Text(model.bodyText)
                    .font(.lcd(16))
            }
            if model.showsClueButton {
                Button(action: model.toggleClue) {
                    Text(model.isClueRevealed ? "Hide clue" : "Reveal clue")
                        .font(.lcd(15))
                        .foregroundStyle(Color(hex: 0xCFEBC1))
                        .padding(.horizontal, 16)
                        .frame(minHeight: 30)
                        .background(Color(hex: 0x233E31), in: RoundedRectangle(cornerRadius: 4))
                        .contentShape(Rectangle().inset(by: -7))
                }
                .buttonStyle(.plain)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private extension Font {
    static func lcd(_ size: CGFloat) -> Font {
        .custom("CourierNewPS-BoldMT", size: size, relativeTo: .body)
    }
}
