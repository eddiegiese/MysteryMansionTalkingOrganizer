extension Game {
    /// Handles a two-digit room or three-digit furniture code.
    mutating func enter(code: Int) {
        guard hasStarted || code == Self.entrance else {
            show(code, "Entrance", "Enter 11 to open the first room.")
            return
        }
        if let room = rooms[code] {
            enterRoom(code, room)
        } else if let result = results[code] {
            search(code, result)
        } else {
            show(code, "Unknown code", "Use a two-digit room or a three-digit furniture code.")
        }
    }

    /// Answers the current yes or no question, if there is one.
    mutating func answer(_ yes: Bool) {
        guard let asked = question else { return }
        question = nil

        switch asked {
        case .hasKey(let number):
            guard yes else {
                show(number, "Door locked", "Stay in your previous room. Try again with a Key.")
                return
            }
            rooms[number]?.isLocked = false
            enter(code: number)

        case .hasCheckCard(let piece):
            guard yes else { return showMissingCard(piece) }
            showPrivateClue(piece)

        case .hasItem(let piece):
            guard yes else { return showMissingCard(piece) }
            question = .hasPerson(piece: piece)
            show(piece, Furniture.label(piece), "Do you also have the \(person) card?",
                 heading: "One more card")

        case .hasPerson(let piece):
            guard yes else { return showMissingCard(piece) }
            hasWon = true
            show(piece, "Case closed",
                 "The money was hidden in the \(Furniture.label(piece).lowercased()). You win!",
                 heading: "You found $1,000,000!")
        }
    }

    private mutating func enterRoom(_ number: Int, _ room: Room) {
        if room.isLocked {
            question = .hasKey(room: number)
            show(number, "Locked door", "Do you have a Key card?", heading: "Room \(number)")
            return
        }
        rooms[number]?.isOpen = true
        let names = room.pieces.map(Furniture.label)
        message = Message(
            title: "Room \(number)",
            heading: room.name,
            body: room.pieces.map { "\(Furniture.name($0)) \($0)" }.joined(separator: " · "),
            code: number,
            speech: "Room \(number). The \(room.name). Place the following pieces. "
                + names.joined(separator: ". ") + ".")
    }

    private mutating func search(_ piece: Int, _ result: SearchResult) {
        guard rooms.values.contains(where: { $0.isOpen && $0.pieces.contains(piece) }) else {
            show(piece, "Not yet available",
                 "Open the room containing this piece before you search it.")
            return
        }
        let name = Furniture.label(piece)
        switch result {
        case .draw(let used):
            guard used < 2, draws < Self.cardCount else {
                show(piece, name, "No more cards here. Try another piece.")
                return
            }
            results[piece] = .draw(used: used + 1)
            draws += 1
            show(piece, name, "Draw one card from the clue deck.", heading: "Clue found!")
        case .take(let used):
            results[piece] = .take(used: true)
            show(piece, name, used
                 ? "The hiding spot is empty."
                 : "Take one clue card from another player if they have one.")
        case .trapdoor:
            show(piece, name, "Move your pawn back to the entrance.", heading: "Trapdoor!")
        case .check(let card, _):
            question = .hasCheckCard(piece: piece)
            show(piece, name, "Do you have the \(card) card?")
        case .prize:
            question = .hasItem(piece: piece)
            show(piece, name, "Do you have the \(item) card?")
        case .secret:
            showPrivateClue(piece)
        case .announced(let hint):
            show(piece, name, hint)
        }
    }

    private mutating func show(_ code: Int, _ title: String, _ body: String, heading: String = "") {
        message = Message(title: title, heading: heading, body: body, code: code)
    }

    private mutating func showPrivateClue(_ piece: Int) {
        message = Message(title: "Private clue", heading: "For your eyes only",
                          body: "Turn the screen toward you.", code: piece, isPrivate: true)
    }

    private mutating func showMissingCard(_ piece: Int) {
        show(piece, Furniture.label(piece),
             "Come back with the card to continue this search.")
    }
}
