struct Room: Codable, Equatable {
    var name: String
    var pieces: [Int]
    var isOpen = false
    var isLocked = false
}

/// What searching a piece of furniture does.
enum SearchResult: Codable, Equatable {
    /// Draw a clue card. Works twice per piece.
    case draw(used: Int)
    /// The hiding place. Needs the item card, then the person card.
    case prize
    /// Take a card from another player. Works once.
    case take(used: Bool)
    case trapdoor
    /// A private clue, given only to a player holding `card`.
    case check(card: String, hint: String)
    /// A private clue.
    case secret(hint: String)
    /// A clue announced to everyone.
    case announced(hint: String)

    var hint: String? {
        switch self {
        case .check(_, let hint), .secret(let hint), .announced(let hint): hint
        case .draw, .prize, .take, .trapdoor: nil
        }
    }
}

/// A yes or no question the organizer is waiting on.
enum Question: Codable, Equatable {
    case hasKey(room: Int)
    case hasCheckCard(piece: Int)
    case hasItem(piece: Int)
    case hasPerson(piece: Int)
}

struct Message: Codable, Equatable {
    var title: String
    var heading = ""
    var body: String
    var code: Int?
    var isPrivate = false
    /// Spoken instead of the heading and body when set.
    var speech: String?
    /// Whether the voice names the searched piece before giving the result.
    var announcesPiece = false

    static let welcome = Message(
        title: "Ready", heading: "Welcome, detective.", body: "Enter 11 to open the first room.")

    var spokenText: String {
        if let speech { return Furniture.spoken(speech) }
        var text = heading
        if !text.isEmpty, !body.isEmpty {
            text += text.hasSuffix(".") || text.hasSuffix("!") || text.hasSuffix("?") ? " " : ". "
        }
        return Furniture.spoken(text + body)
    }
}

/// One shuffled mystery and everything that has happened in it.
struct Game: Codable, Equatable {
    static let entrance = 11
    static let cardCount = 10
    static let people = ["Maid", "Chauffeur", "Cook", "Butler"]
    static let items = ["Map", "Photos", "Tape", "Letter"]

    var rooms: [Int: Room]
    var results: [Int: SearchResult]
    /// The piece hiding the money, and the two cards needed to claim it.
    let stash: Int
    let item: String
    let person: String

    var draws = 0
    var hasWon = false
    var message = Message.welcome
    var question: Question?
    var isOff = false

    var openRoomNumbers: [Int] {
        rooms.filter { $0.value.isOpen }.keys.sorted()
    }

    var hasStarted: Bool { rooms[Self.entrance]?.isOpen == true }
}
