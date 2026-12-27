extension Game {
    static let roomNumbers = [11, 12, 13, 14, 21, 22, 23, 24, 31]
    static let lockedRooms: Set<Int> = [14, 22]

    private static let furnishings: [(name: String, pieces: [Int])] = [
        ("Dining room", [111, 112, 113, 114]), ("Kitchen", [132, 133, 134, 141]),
        ("Library", [144, 131, 244, 311]), ("Music Room", [213, 242, 243]),
        ("Game room", [142, 143, 223]), ("Bedroom", [123, 124, 241]),
        ("Living Room", [121, 122, 312, 313]), ("Gym", [211, 212, 234]),
        ("Study", [214, 222, 221]),
    ]
    private static let extraPieces = [224, 231, 232, 233]

    init() {
        var generator = SystemRandomNumberGenerator()
        self.init(using: &generator)
    }

    init<R: RandomNumberGenerator>(using rng: inout R) {
        // Furnish the nine rooms.
        var sets = Self.furnishings.shuffled(using: &rng)
        var extras = Self.extraPieces.shuffled(using: &rng)
        var rooms: [Int: Room] = [:]
        for number in Self.roomNumbers {
            let furnishing = sets.removeLast()
            var pieces = furnishing.pieces
            if pieces.count == 3, let extra = extras.popLast() { pieces.append(extra) }
            rooms[number] = Room(
                name: furnishing.name, pieces: pieces, isLocked: Self.lockedRooms.contains(number))
        }

        // Six draw pieces, all in unlocked rooms, so every card (and both
        // Keys) can be reached without a Key.
        let unlocked = Self.roomNumbers
            .filter { !Self.lockedRooms.contains($0) && $0 != Self.entrance }
            .shuffled(using: &rng)
        var results: [Int: SearchResult] = [:]
        for number in [Self.entrance] + unlocked.prefix(5) {
            results[rooms[number]!.pieces.randomElement(using: &rng)!] = .draw(used: 0)
        }

        // Hide the money.
        var rest = Furniture.codes.filter { results[$0] == nil }.shuffled(using: &rng)
        let stash = rest.removeLast()
        let item = Self.items.randomElement(using: &rng)!
        let person = Self.people.randomElement(using: &rng)!
        let location = Self.roomNumbers.first { rooms[$0]!.pieces.contains(stash) }!
        results[stash] = .prize
        for _ in 0..<2 { results[rest.removeLast()] = .take(used: false) }
        results[rest.removeLast()] = .trapdoor

        // Six helpful clues: four need a card, two are simply private.
        let helpful = [
            "The money is in the \(rooms[location]!.name.lowercased()).",
            "The \(person) knows where the money is.",
            "Keep the \(item) card. You will need it.",
            "The hiding place has a code ending in \(stash % 10).",
            "The money is in room \(location).",
            "The first digit on the hiding place is \(stash / 100).",
        ].shuffled(using: &rng)
        for (index, hint) in helpful.enumerated() {
            let card = (Self.items + Self.people).randomElement(using: &rng)!
            results[rest.removeLast()] =
                index < 4 ? .check(card: card, hint: hint) : .secret(hint: hint)
        }

        // Everything left rules something out.
        var emptyRooms = Self.roomNumbers.filter { $0 != location }.shuffled(using: &rng)
        var unneededCards = [Self.items, Self.people, Self.items]
            .map { cards in cards.filter { $0 != item && $0 != person } }
        // Skip pieces that share the hiding place's name. Ruling out one black
        // armchair could mislead if the money is in the other.
        var emptyPieces = rest
            .filter { Furniture.name($0) != Furniture.name(stash) }
            .shuffled(using: &rng)
        for piece in rest {
            let hint: String
            if let number = emptyRooms.popLast() {
                hint = Self.exclusion(rooms[number]!.name)
            } else if let cards = unneededCards.popLast() {
                hint = "You can win without the \(cards.randomElement(using: &rng)!) card."
            } else {
                hint = Self.exclusion(Furniture.label(emptyPieces.removeLast()))
            }
            results[piece] = Double.random(in: 0..<1, using: &rng) < 0.35
                ? .secret(hint: hint) : .announced(hint: hint)
        }

        self.rooms = rooms
        self.results = results
        self.stash = stash
        self.item = item
        self.person = person
    }

    private static func exclusion(_ name: String) -> String {
        "The money is not in the \(name.lowercased())."
    }
}
