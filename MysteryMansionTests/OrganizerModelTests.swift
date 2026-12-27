import XCTest
@testable import MysteryMansion

@MainActor
private final class FakeAnnouncer: Announcing {
    var onSpeakingChange: ((Bool) -> Void)?
    var spoken: [String] = []
    var beeps = 0
    var chimes = 0

    private var completion: ((Bool) -> Void)?

    func speak(_ text: String, completion: ((Bool) -> Void)?) {
        spoken.append(text)
        self.completion = completion
    }

    /// Ends the current speech, as the real voice does.
    func finishSpeaking(didSucceed: Bool = true) {
        let completion = self.completion
        self.completion = nil
        completion?(didSucceed)
    }

    func keyBeep() { beeps += 1 }
    func privateChime() { chimes += 1 }
    func stop() { completion = nil }
}

@MainActor
final class OrganizerModelTests: XCTestCase {
    private func makeStore() -> GameStore {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString)/game.json")
        addTeardownBlock { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        return GameStore(url: url)
    }

    private func enter(_ code: Int, into model: OrganizerModel) {
        for digit in String(code) { model.press(digit: digit.wholeNumberValue!) }
        model.enter()
    }

    /// A model showing the private clue at the returned piece.
    private func makePrivateClue(
        _ announcer: FakeAnnouncer, clueDuration: Duration = .seconds(12)
    ) throws -> (model: OrganizerModel, hint: String) {
        var game = Game(seed: 3)
        game.openEveryRoom()
        let piece = game.piece { if case .secret = $0 { true } else { false } }
        game.enter(code: piece)
        let store = makeStore()
        try store.save(SavedGame(game: game, isSoundOn: true, entry: ""))
        let model = OrganizerModel(announcer: announcer, store: store, clueDuration: clueDuration)
        return (model, game.results[piece]!.hint!)
    }

    /// A model with every room open, and a piece whose search matches.
    private func makeSearch(
        _ announcer: FakeAnnouncer, where matches: (SearchResult) -> Bool
    ) throws -> (model: OrganizerModel, piece: Int) {
        var game = Game(seed: 3)
        game.openEveryRoom()
        let store = makeStore()
        try store.save(SavedGame(game: game, isSoundOn: true, entry: ""))
        return (OrganizerModel(announcer: announcer, store: store), game.piece(where: matches))
    }

    func testPieceIsNamedBeforeItsResult() throws {
        let announcer = FakeAnnouncer()
        let (model, piece) = try makeSearch(announcer) { $0 == .trapdoor }
        enter(piece, into: model)
        XCTAssertEqual(announcer.spoken, [Furniture.spoken("\(Furniture.label(piece)).")])
        XCTAssertEqual(model.statusText, "Furniture")
        XCTAssertEqual(model.headingText, Furniture.label(piece))
        XCTAssertEqual(model.bodyText, "")
        XCTAssertFalse(model.canEnter)
        announcer.finishSpeaking()
        XCTAssertEqual(model.headingText, "Trapdoor!")
        XCTAssertEqual(announcer.spoken.last, "Trapdoor! Move your pawn back to the entrance.")
        XCTAssertTrue(model.canEnter)
    }

    func testQuestionWaitsForTheIntroduction() throws {
        let announcer = FakeAnnouncer()
        let (model, piece) = try makeSearch(announcer) { $0 == .prize }
        enter(piece, into: model)
        XCTAssertFalse(model.isAsking)
        XCTAssertFalse(model.canType)
        announcer.finishSpeaking()
        XCTAssertTrue(model.isAsking)
        XCTAssertEqual(model.headingText, "")
        model.answer(true)
        XCTAssertFalse(model.isIntroducing)
        XCTAssertEqual(model.headingText, "One more card")
    }

    func testIntroducedPrivateClueChimesAndStaysUnspoken() throws {
        let announcer = FakeAnnouncer()
        let (model, piece) = try makeSearch(announcer) { if case .secret = $0 { true } else { false } }
        enter(piece, into: model)
        XCTAssertFalse(model.showsClueButton)
        announcer.finishSpeaking()
        XCTAssertTrue(model.showsClueButton)
        XCTAssertEqual(announcer.chimes, 1)
        XCTAssertEqual(announcer.spoken.count, 1)
    }

    func testResultAppearsWhenTheVoiceFailsOrIsInterrupted() throws {
        let announcer = FakeAnnouncer()
        let (model, piece) = try makeSearch(announcer) { $0 == .trapdoor }
        enter(piece, into: model)
        announcer.finishSpeaking(didSucceed: false)
        XCTAssertEqual(model.headingText, "Trapdoor!")
        XCTAssertEqual(announcer.spoken.count, 1)

        model.repeatMessage()
        XCTAssertTrue(model.isIntroducing)
        model.hush()
        XCTAssertEqual(model.headingText, "Trapdoor!")
    }

    func testSoundOffShowsTheResultAtOnce() throws {
        let (model, piece) = try makeSearch(FakeAnnouncer()) { $0 == .trapdoor }
        model.toggleSound()
        enter(piece, into: model)
        XCTAssertFalse(model.isIntroducing)
        XCTAssertEqual(model.headingText, "Trapdoor!")
    }

    func testOpeningTheFirstRoomIsSpoken() {
        let announcer = FakeAnnouncer()
        let model = OrganizerModel(announcer: announcer, store: makeStore())
        enter(11, into: model)
        XCTAssertEqual(model.statusText, "Room 11")
        XCTAssertEqual(model.entry, "")
        XCTAssertEqual(announcer.beeps, 2)
        XCTAssertTrue(announcer.spoken.last!.hasPrefix("Room 11. The "))
    }

    func testFourthDigitIsIgnoredAndDeleteCorrects() {
        let model = OrganizerModel(announcer: FakeAnnouncer(), store: makeStore())
        for digit in [1, 2, 3, 4] { model.press(digit: digit) }
        XCTAssertEqual(model.entry, "123")
        model.deleteDigit()
        XCTAssertEqual(model.headingText, "12_")
    }

    func testOneDigitShowsATipUntilTheNextPress() {
        let model = OrganizerModel(announcer: FakeAnnouncer(), store: makeStore())
        model.press(digit: 1)
        model.enter()
        XCTAssertEqual(model.bodyText, "Enter at least two digits.")
        model.press(digit: 1)
        XCTAssertEqual(model.bodyText, "Enter for room, or add a digit.")
    }

    func testDigitsAreIgnoredDuringAQuestionAndClearCancelsIt() {
        let model = OrganizerModel(announcer: FakeAnnouncer(), store: makeStore())
        enter(11, into: model)
        enter(14, into: model)
        XCTAssertTrue(model.isAsking)
        model.press(digit: 1)
        XCTAssertEqual(model.entry, "")
        model.clear()
        XCTAssertFalse(model.isAsking)
        XCTAssertTrue(model.canType)
    }

    func testPrivateClueIsNeverSpoken() throws {
        let announcer = FakeAnnouncer()
        let (model, hint) = try makePrivateClue(announcer)
        XCTAssertNotEqual(model.bodyText, hint)
        model.repeatMessage()
        model.enter()
        XCTAssertEqual(announcer.chimes, 2)
        model.toggleClue()
        XCTAssertEqual(model.bodyText, hint)
        XCTAssertEqual(announcer.spoken, [])
        model.toggleClue()
        XCTAssertEqual(model.headingText, "Clue hidden")
        XCTAssertFalse(model.showsClueButton)
    }

    func testLeavingTheAppHidesAClue() throws {
        let (model, hint) = try makePrivateClue(FakeAnnouncer())
        model.toggleClue()
        model.hush()
        XCTAssertNotEqual(model.bodyText, hint)
        XCTAssertTrue(model.showsClueButton)
    }

    func testClueHidesByItself() async throws {
        let (model, _) = try makePrivateClue(FakeAnnouncer(), clueDuration: .milliseconds(50))
        model.toggleClue()
        XCTAssertTrue(model.isClueRevealed)
        try await Task.sleep(for: .seconds(1))
        XCTAssertFalse(model.isClueRevealed)
    }

    func testSoundOffAndPowerOffAreSilent() {
        let announcer = FakeAnnouncer()
        let model = OrganizerModel(announcer: announcer, store: makeStore())
        model.toggleSound()
        enter(11, into: model)
        XCTAssertEqual(announcer.spoken, [])
        XCTAssertEqual(announcer.beeps, 0)
        model.toggleSound()
        XCTAssertEqual(announcer.spoken, ["Sound on."])
        model.togglePower()
        XCTAssertFalse(model.canType)
        model.repeatMessage()
        XCTAssertEqual(announcer.spoken.count, 1)
        model.togglePower()
        XCTAssertEqual(announcer.spoken.count, 2)
    }

    func testGameResumesAfterRelaunch() {
        let store = makeStore()
        let first = OrganizerModel(announcer: FakeAnnouncer(), store: store)
        enter(11, into: first)
        first.press(digit: 2)
        let second = OrganizerModel(announcer: FakeAnnouncer(), store: store)
        XCTAssertEqual(second.game, first.game)
        XCTAssertEqual(second.entry, "2")
    }

    func testDamagedSaveStartsAFreshGame() throws {
        let store = makeStore()
        try FileManager.default.createDirectory(
            at: store.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{\"game\":".utf8).write(to: store.url)
        let model = OrganizerModel(announcer: FakeAnnouncer(), store: store)
        XCTAssertFalse(model.game.hasStarted)
        XCTAssertTrue(model.canType)
    }

    func testFailedSaveIsReportedAndPlayContinues() {
        let store = GameStore(url: URL(filePath: "/dev/null/game.json"))
        let model = OrganizerModel(announcer: FakeAnnouncer(), store: store)
        enter(11, into: model)
        XCTAssertFalse(model.canSave)
        XCTAssertTrue(model.game.hasStarted)
    }

    func testNewGameStartsOver() {
        let model = OrganizerModel(announcer: FakeAnnouncer(), store: makeStore())
        enter(11, into: model)
        model.newGame()
        XCTAssertFalse(model.game.hasStarted)
        XCTAssertEqual(model.headingText, "Welcome, detective.")
    }
}
