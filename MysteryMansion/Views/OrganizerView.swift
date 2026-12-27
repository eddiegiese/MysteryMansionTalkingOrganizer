import SwiftUI
import UIKit

struct OrganizerView: View {
    private enum Panel: String, Identifiable {
        case roomLog, help
        var id: Self { self }
    }

    let model: OrganizerModel
    @State private var panel: Panel? = nil
    @State private var isConfirmingNewGame = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let isWide = size.width > size.height && size.width >= 700
            ScrollView {
                layout(in: size, isWide: isWide)
                    .padding(.bottom, 8)
                    .frame(maxWidth: .infinity, minHeight: size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .background { MansionBackdrop(isWide: isWide) }
        }
        .background(Color.night.ignoresSafeArea())
        .foregroundStyle(Color.cream)
        .preferredColorScheme(.dark)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .sensoryFeedback(.impact(weight: .light), trigger: model.pressCount)
        .sheet(item: $panel) { panel in
            switch panel {
            case .roomLog: RoomLogView(game: model.game)
            case .help: HelpView()
            }
        }
        .alert("Start a new game?", isPresented: $isConfirmingNewGame) {
            Button("Cancel", role: .cancel) {}
            Button("New game", role: .destructive) { model.newGame() }
        } message: {
            Text("This will replace the current mystery. Return all furniture to the table and shuffle the ten clue cards.")
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            // Hide private clues before the app switcher takes its picture.
            if phase != .active { model.hush() }
            keepAwake(phase == .active && !model.game.isOff)
        }
        .onChange(of: model.game.isOff) { _, isOff in
            keepAwake(scenePhase == .active && !isOff)
        }
    }

    @ViewBuilder
    private func layout(in size: CGSize, isWide: Bool) -> some View {
        if isWide {
            HStack(spacing: 24) {
                BrandView(titleSize: min(size.width * 0.067, 100), isStacked: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 56)
                console
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 24)
        } else {
            VStack(spacing: 12) {
                BrandView(titleSize: min(size.width * 0.082, 54), isStacked: false)
                    .frame(minHeight: 60, maxHeight: .infinity, alignment: .bottom)
                console
                if size.width >= 700 { Spacer(minLength: 0) }
            }
            .padding(.horizontal, 12)
        }
    }

    private var console: some View {
        VStack(spacing: 12) {
            ConsoleView(model: model, acceptsKeyboard: panel == nil && !isConfirmingNewGame)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                toolButton("Room log", icon: "book.closed") { panel = .roomLog }
                    .disabled(model.game.isOff)
                Spacer(minLength: 4)
                toolButton("How to play", icon: "questionmark.circle") { panel = .help }
                Spacer(minLength: 4)
                toolButton("New game", icon: "arrow.counterclockwise") { isConfirmingNewGame = true }
            }
            .padding(.horizontal, 10)
            if !model.canSave {
                Text("Progress can't be saved. Keep the app open to finish this game.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: 480)
    }

    private func toolButton(
        _ title: String, icon: String, action: @escaping () -> Void
    ) -> some View {
        Button {
            model.hush()
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundStyle(Color.brass)
                Text(title).lineLimit(1).minimumScaleFactor(0.7)
            }
            .font(.system(size: 14, weight: .medium))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .shadow(color: .black, radius: 2, y: 2)
    }

    /// The screen stays awake while the organizer is on.
    private func keepAwake(_ isAwake: Bool) {
        UIApplication.shared.isIdleTimerDisabled = isAwake
    }
}

private struct BrandView: View {
    let titleSize: CGFloat
    let isStacked: Bool

    var body: some View {
        VStack(spacing: 10) {
            Text(isStacked ? "MYSTERY\nMANSION" : "MYSTERY MANSION")
                .font(.custom("Georgia", fixedSize: titleSize))
                .tracking(-titleSize * 0.04)
                .lineLimit(isStacked ? 2 : 1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(LinearGradient(
                    colors: [Color(hex: 0xFFF7D8), Color(hex: 0xF8E5B9), Color(hex: 0xDCA963)],
                    startPoint: .top, endPoint: .bottom))
                .accessibilityLabel("Mystery Mansion")
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 8) {
                Image(systemName: "key.horizontal")
                Text("TALKING ORGANIZER").tracking(3)
            }
            .font(.system(size: isStacked ? 16 : 12, weight: .semibold))
            .foregroundStyle(Color(hex: 0xF9E1AF))
        }
        .multilineTextAlignment(.center)
        .shadow(color: .black, radius: 6, y: 3)
    }
}

private struct MansionBackdrop: View {
    let isWide: Bool

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            if isWide {
                artwork
                    .frame(width: size.width, height: size.height, alignment: .leading)
                    .clipped()
                    .overlay {
                        LinearGradient(colors: [.clear, Color.night.opacity(0.85)],
                                       startPoint: .center, endPoint: .bottom)
                    }
            } else {
                artwork
                    .frame(width: size.width, height: size.height * 0.46, alignment: .leading)
                    .clipped()
                    .mask {
                        LinearGradient(stops: [.init(color: .black, location: 0.44),
                                               .init(color: .clear, location: 0.98)],
                                       startPoint: .top, endPoint: .bottom)
                    }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var artwork: some View {
        Image("Mansion").resizable().scaledToFill()
    }
}
