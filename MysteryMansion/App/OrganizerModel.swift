import Foundation
import Observation

/// Turns key presses into game moves, display text, speech and saves.
@MainActor
@Observable
final class OrganizerModel {
    private(set) var game: Game
    private(set) var isSoundOn: Bool
    /// Digits typed so far, up to three.
    private(set) var entry: String
    private(set) var isClueRevealed = false
    private(set) var isSpeaking = false
    /// True while the voice names a searched piece. The display holds back
    /// the result until it finishes.
    private(set) var isIntroducing = false
    private(set) var canSave = true
    /// Counts presses, to trigger a haptic for each.
    private(set) var pressCount = 0
    /// Replaces the display's body text until the next press.
    private var tip: String?

    @ObservationIgnored private let announcer: any Announcing
    @ObservationIgnored private let store: GameStore
    @ObservationIgnored private let clueDuration: Duration
    @ObservationIgnored private var clueTimer: Task<Void, Never>?

    init(
        announcer: any Announcing, store: GameStore = GameStore(),
        clueDuration: Duration = .seconds(12)
    ) {
        self.announcer = announcer
        self.store = store
        self.clueDuration = clueDuration
        let saved = store.load()
        game = saved?.game ?? Game()
        isSoundOn = saved?.isSoundOn ?? true
        entry = saved?.entry ?? ""
        announcer.onSpeakingChange = { [weak self] in self?.isSpeaking = $0 }
    }

    // MARK: Display

    var statusText: String {
        if !entry.isEmpty { return "Code entry" }
        return isIntroducing ? "Furniture" : game.message.title
    }

    var codeText: String {
        switch entry.count {
        case 0: game.message.code.map { String($0) } ?? "· · ·"
        case 1: ""
        case 2: "Room"
        default: "Piece"
        }
    }

    var headingText: String {
        if !entry.isEmpty { return entry.padding(toLength: 3, withPad: "_", startingAt: 0) }
        if isIntroducing, let code = game.message.code { return Furniture.label(code) }
        return isClueRevealed ? "Private clue" : game.message.heading
    }

    var bodyText: String {
        if let tip { return tip }
        switch entry.count {
        case 0 where isIntroducing: return ""
        case 0: return isClueRevealed ? privateHint : game.message.body
        case 1: return "Enter another digit."
        case 2: return "Enter for room, or add a digit."
        default: return "Press Enter to search."
        }
    }

    var showsClueButton: Bool {
        game.message.isPrivate && entry.isEmpty && !game.isOff && !isIntroducing
    }

    private var privateHint: String {
        game.message.code.flatMap { game.results[$0]?.hint } ?? game.message.body
    }

    // MARK: What can be pressed

    var isAsking: Bool { game.question != nil && !game.isOff && !isIntroducing }
    var canEnter: Bool { acceptsCodes && !isIntroducing }
    /// Typing the next code cuts an introduction short.
    var canType: Bool { acceptsCodes && entry.count < 3 }
    private var acceptsCodes: Bool { !game.isOff && !game.hasWon && game.question == nil }
    var canClear: Bool { !game.isOff && !game.hasWon }

    // MARK: Keys

    func press(digit: Int) {
        guard canType, (1...4).contains(digit) else { return }
        beginPress()
        beep()
        entry += String(digit)
        save()
    }

    func deleteDigit() {
        guard canClear else { return }
        guard !entry.isEmpty else { return clear() }
        beginPress()
        entry.removeLast()
        save()
    }

    func clear() {
        guard canClear else { return }
        beginPress()
        beep()
        if entry.isEmpty {
            game.question = nil
            game.message = game.hasStarted
                ? Message(title: "Ready", heading: "Enter a code",
                          body: "Use two digits for a room or three for furniture.")
                : .welcome
        }
        entry = ""
        save()
    }

    func enter() {
        guard canEnter else { return }
        beginPress()
        if entry.isEmpty, game.message.isPrivate { return announce() }
        guard entry.count >= 2, let code = Int(entry) else {
            let text = !entry.isEmpty ? "Enter at least two digits."
                : game.hasStarted ? "Enter a room or furniture code first."
                : "Enter 11 to open the first room."
            tip = text
            speak(text)
            return
        }
        entry = ""
        game.enter(code: code)
        game.message.announcesPiece = Furniture.names[code] != nil
        save()
        announce()
    }

    func answer(_ yes: Bool) {
        guard isAsking else { return }
        beginPress()
        game.answer(yes)
        save()
        announce()
    }

    func repeatMessage() {
        guard !game.isOff else { return }
        beginPress()
        if entry.isEmpty {
            announce()
        } else {
            speak(entry.map { String($0) }.joined(separator: ". "))
        }
    }

    func toggleClue() {
        guard showsClueButton else { return }
        let wasRevealed = isClueRevealed
        beginPress()
        if wasRevealed {
            game.message = Message(title: "Ready", heading: "Clue hidden",
                                   body: "Enter the next room or furniture code.")
            save()
        } else {
            isClueRevealed = true
            clueTimer = Task { [weak self, clueDuration] in
                try? await Task.sleep(for: clueDuration)
                guard !Task.isCancelled else { return }
                self?.concealClue()
            }
        }
    }

    // MARK: Switches

    func togglePower() {
        beginPress()
        game.isOff.toggle()
        save()
        if !game.isOff, entry.isEmpty { announce() }
    }

    func toggleSound() {
        pressCount += 1
        silence()
        isSoundOn.toggle()
        save()
        speak("Sound on.")
    }

    func newGame() {
        beginPress()
        entry = ""
        game = Game()
        save()
        announce()
    }

    /// Quiets the organizer and hides any private clue, for example when a
    /// panel opens or the app leaves the screen.
    func hush() {
        silence()
        concealClue()
    }

    // MARK: Helpers

    private func beginPress() {
        pressCount += 1
        hush()
    }

    private func silence() {
        tip = nil
        isIntroducing = false
        announcer.stop()
    }

    private func concealClue() {
        clueTimer?.cancel()
        clueTimer = nil
        isClueRevealed = false
    }

    private func announce() {
        guard isSoundOn, !game.isOff else { return }
        guard game.message.announcesPiece, let piece = game.message.code else {
            return announceResult()
        }
        isIntroducing = true
        announcer.speak(Furniture.spoken("\(Furniture.label(piece)).")) { [weak self] didSucceed in
            guard let self else { return }
            isIntroducing = false
            // Without a working voice, the display alone gives the result.
            if didSucceed || game.message.isPrivate { announceResult() }
        }
    }

    private func announceResult() {
        // Private clues are never spoken.
        if game.message.isPrivate {
            announcer.privateChime()
        } else {
            announcer.speak(game.message.spokenText)
        }
    }

    private func speak(_ text: String) {
        guard isSoundOn, !game.isOff else { return }
        announcer.speak(text)
    }

    private func beep() {
        if isSoundOn { announcer.keyBeep() }
    }

    private func save() {
        do {
            try store.save(SavedGame(game: game, isSoundOn: isSoundOn, entry: entry))
            canSave = true
        } catch {
            canSave = false
        }
    }
}
