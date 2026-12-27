import SwiftUI

/// The shared look of the Room log and How to play sheets.
private struct PanelView<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) { content }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
            }
            .background(LinearGradient(colors: [Color(hex: 0x21343B), Color(hex: 0x0F1C21)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .foregroundStyle(Color.cream)
        .tint(Color.panelTitle)
        .preferredColorScheme(.dark)
    }
}

struct RoomLogView: View {
    let game: Game

    var body: some View {
        let openRooms = game.openRoomNumbers
        PanelView(title: "Room log") {
            Text("\(openRooms.count) of \(Game.roomNumbers.count) rooms furnished. \(game.draws) of \(Game.cardCount) cards drawn.")
            if openRooms.isEmpty {
                Text("Start with room 11. Each room you open will appear here.")
            }
            ForEach(openRooms, id: \.self) { number in
                if let room = game.rooms[number] {
                    CodeSection(
                        title: "\(number) · \(room.name)", codes: room.pieces,
                        isExpanded: openRooms.count == 1 || game.message.code == number)
                }
            }
            CodeSection(title: "All \(Furniture.codes.count) furniture codes", codes: Furniture.codes)
        }
    }

    private struct CodeSection: View {
        let title: String
        let codes: [Int]
        @State var isExpanded = false

        var body: some View {
            DisclosureGroup(isExpanded: $isExpanded) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(codes, id: \.self) { code in
                        HStack(alignment: .firstTextBaseline, spacing: 14) {
                            Text(String(code))
                                .font(.body.monospaced())
                                .foregroundStyle(Color(hex: 0xB8E3C1))
                            Text(Furniture.name(code))
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
            } label: {
                Text(title).fontWeight(.semibold).foregroundStyle(Color.panelTitle)
            }
            .padding(.top, 12)
            .overlay(alignment: .top) { Divider() }
        }
    }
}

struct HelpView: View {
    private struct Topic: Identifiable {
        let title: String
        let text: String
        var id: String { title }
    }

    private let topics = [
        Topic(title: "Begin in the foyer.", text: "The first player moves into room 11. Press 1 twice, then Enter. Place the pieces shown. Each player gets three actions per turn, including that first move."),
        Topic(title: "Move.", text: "Go through a doorway into an adjacent room. Enter its two digits to furnish it. Show a Key to unlock a door for everyone. Keep the Key. A failed attempt uses one move."),
        Topic(title: "Look.", text: "Enter the three digits on a piece in your room. Follow the prompt. A piece that awards a draw can do so twice. Hide private clues before passing the device."),
        Topic(title: "Challenge.", text: "Pick another player. Each rolls one die. If your roll is higher, take one of their cards. A tie favors the defender."),
        Topic(title: "Win.", text: "Search the right piece with both requested cards in hand to claim the million. You can return to a piece when you have the cards."),
        Topic(title: "Controls and sound.", text: "Repeat says the last message again. Clear cancels the current entry or question. Power pauses and resumes. New game reshuffles everything after confirmation. Sound turns the voice and tones on or off. The voice plays even when the device is set to silent, so check the volume if you can't hear it. Your game is saved on this device."),
        Topic(title: "Keyboard.", text: "With a keyboard attached, use 1 to 4 and Enter, Y or N, R for Repeat, Escape for Clear, and Backspace to correct a digit."),
    ]

    var body: some View {
        PanelView(title: "How to play") {
            Text("This companion runs an original mystery with your 1990s electronic edition board. Use the physical pawns, furniture, dice and ten shuffled clue cards.")
            ForEach(topics) { topic in
                Text("\(Text(topic.title).bold().foregroundStyle(Color.panelTitle)) \(topic.text)")
            }
        }
    }
}
