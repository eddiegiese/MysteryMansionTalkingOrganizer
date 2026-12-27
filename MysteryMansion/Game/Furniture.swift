/// The printed codes on the 1990s electronic edition board and pieces.
enum Furniture {
    static let names: [Int: String] = [
        111: "Dining chair", 112: "Dining chair", 113: "Dining table", 114: "China cabinet",
        121: "Sofa", 122: "Coffee table", 123: "Bed", 124: "Dresser",
        131: "Small bookcase", 132: "Refrigerator", 133: "Sink", 134: "Stove",
        141: "Kitchen table", 142: "Pool table", 143: "Pinball machines", 144: "Large bookcase",
        211: "Whirlpool", 212: "Treadmill", 213: "Piano", 214: "Telescope",
        221: "Clock", 222: "Computer", 223: "Jukebox", 224: "Rug",
        231: "Fireplace", 232: "Knight", 233: "Television", 234: "Fish tank",
        241: "Floor lamp", 242: "Planter", 243: "Easel", 244: "Black armchair",
        311: "Black armchair", 312: "White armchair", 313: "White armchair",
    ]

    static let codes = names.keys.sorted()

    static func name(_ code: Int) -> String {
        names[code] ?? "Piece \(code)"
    }

    /// Pieces that share a name with another: the dining chairs and armchairs.
    static let sharedNameCodes = codes.filter { code in
        codes.contains { $0 != code && name($0) == name(code) }
    }

    /// The name, followed by the code when another piece has the same name.
    static func label(_ code: Int) -> String {
        sharedNameCodes.contains(code) ? "\(name(code)) \(code)" : name(code)
    }

    /// Spaces out the codes in labels so the voice reads "2 4 4", matching
    /// the keys, instead of "two hundred forty-four".
    static func spoken(_ text: String) -> String {
        sharedNameCodes.reduce(text) { text, code in
            let digits = String(code).map { String($0) }.joined(separator: " ")
            return text.replacing(" \(code)", with: " \(digits)")
        }
    }
}
