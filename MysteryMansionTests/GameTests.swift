import XCTest
@testable import MysteryMansion

/// A repeatable random source (SplitMix64).
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

extension Game {
    init(seed: UInt64) {
        var generator = SeededGenerator(state: seed)
        self.init(using: &generator)
    }

    mutating func openEveryRoom() {
        for number in Game.roomNumbers {
            enter(code: number)
            if question != nil { answer(true) }
        }
    }

    func piece(where matches: (SearchResult) -> Bool) -> Int {
        results.first { matches($0.value) }!.key
    }
}

final class GameTests: XCTestCase {
    private let seeds: Range<UInt64> = 0..<300

    func testEveryPieceIsPlacedOnceAndHasAResult() {
        for seed in seeds {
            let game = Game(seed: seed)
            XCTAssertEqual(game.rooms.keys.sorted(), Game.roomNumbers)
            XCTAssertEqual(game.rooms.values.flatMap(\.pieces).sorted(), Furniture.codes)
            XCTAssertEqual(game.results.keys.sorted(), Furniture.codes)
            XCTAssertEqual(game.results[game.stash], .prize)
        }
    }

    func testEveryMysteryCanBeWonStartingWithoutAKey() {
        for seed in seeds {
            var game = Game(seed: seed)

            // All ten cards, Keys included, come from unlocked rooms.
            for number in Game.roomNumbers where !Game.lockedRooms.contains(number) {
                game.enter(code: number)
                for piece in game.rooms[number]!.pieces {
                    guard case .draw = game.results[piece] else { continue }
                    game.enter(code: piece)
                    game.enter(code: piece)
                }
            }
            XCTAssertEqual(game.draws, Game.cardCount, "seed \(seed)")

            game.openEveryRoom()
            game.enter(code: game.stash)
            XCTAssertEqual(game.message.body, "Do you have the \(game.item) card?")
            game.answer(true)
            XCTAssertEqual(game.message.body, "Do you also have the \(game.person) card?")
            XCTAssertFalse(game.hasWon)
            game.answer(true)
            XCTAssertTrue(game.hasWon, "seed \(seed)")
        }
    }

    func testCluesAreTrue() {
        for seed in seeds {
            let game = Game(seed: seed)
            let location = game.rooms.first { $0.value.pieces.contains(game.stash) }!
            let hints = game.results.values.compactMap(\.hint)
            XCTAssertEqual(hints.count, 25)
            XCTAssertTrue(hints.contains("The money is in room \(location.key)."))
            XCTAssertTrue(hints.contains("The money is in the \(location.value.name.lowercased())."))
            XCTAssertTrue(hints.contains("Keep the \(game.item) card. You will need it."))
            XCTAssertFalse(hints.contains("The money is not in the \(location.value.name.lowercased())."))
            // Includes other pieces that share the hiding place's name.
            let ruledOut = "The money is not in the \(Furniture.name(game.stash).lowercased())"
            XCTAssertFalse(
                hints.contains { $0 == ruledOut + "." || $0.hasPrefix(ruledOut + " ") }, "seed \(seed)")
            // A clue about a piece with a shared name always gives its code.
            for name in ["dining chair", "black armchair", "white armchair"] {
                XCTAssertFalse(hints.contains("The money is not in the \(name)."))
            }
            XCTAssertEqual(hints.filter { $0.hasPrefix("The money is not in the ") }.count, 16)
            XCTAssertFalse(hints.contains("You can win without the \(game.item) card."))
            XCTAssertFalse(hints.contains("You can win without the \(game.person) card."))
        }
    }

    func testSharedNamesIncludeTheCode() {
        XCTAssertEqual(Furniture.sharedNameCodes, [111, 112, 244, 311, 312, 313])
        XCTAssertEqual(Furniture.label(112), "Dining chair 112")
        XCTAssertEqual(Furniture.label(244), "Black armchair 244")
        XCTAssertEqual(Furniture.label(134), "Stove")
        XCTAssertEqual(Furniture.spoken("White armchair 313."), "White armchair 3 1 3.")
    }

    func testRoomAnnouncementNumbersSharedNames() {
        var game = Game(seed: 1)
        game.enter(code: 11)
        let number = game.rooms.first { $0.value.pieces.contains(244) }!.key
        game.enter(code: number)
        if game.question != nil { game.answer(true) }
        XCTAssertTrue(game.message.spokenText.contains("Black armchair 2 4 4. Black armchair 3 1 1."))
        XCTAssertTrue(game.message.body.contains("Black armchair 244 · Black armchair 311"))
    }

    func testWinningMessageIsSpokenCorrectly() {
        let message = Message(title: "", heading: "You found $1,000,000!",
                              body: "The money was hidden in the black armchair 311. You win!")
        XCTAssertEqual(message.spokenText, "You found $1,000,000! The money was hidden in the black armchair 3 1 1. You win!")
    }

    func testRoomNames() {
        XCTAssertEqual(Set(Game(seed: 1).rooms.values.map(\.name)), [
            "Dining room", "Kitchen", "Library", "Music Room", "Game room",
            "Bedroom", "Living Room", "Gym", "Study",
        ])
    }

    func testMustStartAtTheEntrance() {
        var game = Game(seed: 1)
        game.enter(code: 12)
        XCTAssertEqual(game.message.title, "Entrance")
        XCTAssertFalse(game.rooms[12]!.isOpen)
        game.enter(code: 11)
        XCTAssertTrue(game.hasStarted)
    }

    func testUnknownCodeAndClosedRoom() {
        var game = Game(seed: 1)
        game.enter(code: 11)
        game.enter(code: 444)
        XCTAssertEqual(game.message.title, "Unknown code")
        let before = game.results
        game.enter(code: game.rooms[12]!.pieces[0])
        XCTAssertEqual(game.message.title, "Not yet available")
        XCTAssertEqual(game.results, before)
    }

    func testLockedRoomNeedsAKeyOnlyOnce() {
        var game = Game(seed: 1)
        game.enter(code: 11)
        game.enter(code: 14)
        XCTAssertEqual(game.question, .hasKey(room: 14))
        game.answer(false)
        XCTAssertEqual(game.message.title, "Door locked")
        XCTAssertFalse(game.rooms[14]!.isOpen)
        game.enter(code: 14)
        game.answer(true)
        XCTAssertTrue(game.rooms[14]!.isOpen)
        game.enter(code: 14)
        XCTAssertNil(game.question)
        XCTAssertEqual(game.message.title, "Room 14")
    }

    func testPieceGivesTwoDraws() {
        var game = Game(seed: 1)
        game.openEveryRoom()
        let piece = game.piece { if case .draw = $0 { true } else { false } }
        game.enter(code: piece)
        game.enter(code: piece)
        XCTAssertEqual(game.message.heading, "Clue found!")
        game.enter(code: piece)
        XCTAssertEqual(game.message.body, "No more cards here. Try another piece.")
        XCTAssertEqual(game.draws, 2)
    }

    func testTakeWorksOnce() {
        var game = Game(seed: 1)
        game.openEveryRoom()
        let piece = game.piece { $0 == .take(used: false) }
        game.enter(code: piece)
        XCTAssertTrue(game.message.body.hasPrefix("Take one clue card"))
        game.enter(code: piece)
        XCTAssertEqual(game.message.body, "The hiding spot is empty.")
    }

    func testTrapdoorCanSpringAgain() {
        var game = Game(seed: 1)
        game.openEveryRoom()
        let piece = game.piece { $0 == .trapdoor }
        for _ in 0..<2 {
            game.enter(code: piece)
            XCTAssertEqual(game.message.heading, "Trapdoor!")
        }
    }

    func testCheckedClueNeedsItsCard() {
        var game = Game(seed: 1)
        game.openEveryRoom()
        let piece = game.piece { if case .check = $0 { true } else { false } }
        game.enter(code: piece)
        game.answer(false)
        XCTAssertFalse(game.message.isPrivate)
        game.enter(code: piece)
        game.answer(true)
        XCTAssertTrue(game.message.isPrivate)
        XCTAssertFalse(game.message.spokenText.contains(game.results[piece]!.hint!))
    }

    func testMissingPersonCardDoesNotWin() {
        var game = Game(seed: 1)
        game.openEveryRoom()
        game.enter(code: game.stash)
        game.answer(true)
        game.answer(false)
        XCTAssertFalse(game.hasWon)
        XCTAssertNil(game.question)
    }

    func testSpokenTextPunctuation() {
        XCTAssertEqual(Message(title: "", heading: "Trapdoor!", body: "Go.").spokenText, "Trapdoor! Go.")
        XCTAssertEqual(Message(title: "", heading: "Room 14", body: "Key?").spokenText, "Room 14. Key?")
        XCTAssertEqual(Message(title: "", body: "Only.").spokenText, "Only.")
    }

    func testSavedGameRoundTrips() throws {
        var game = Game(seed: 7)
        game.enter(code: 11)
        game.enter(code: 14)
        let data = try JSONEncoder().encode(game)
        XCTAssertEqual(try JSONDecoder().decode(Game.self, from: data), game)
    }
}
