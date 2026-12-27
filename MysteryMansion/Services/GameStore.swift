import Foundation

struct SavedGame: Codable {
    var game: Game
    var isSoundOn: Bool
    var entry: String
}

/// Keeps the game in progress in a file on this device.
struct GameStore {
    var url = URL.applicationSupportDirectory.appending(path: "game.json")

    /// Returns nil when there is no save, or it can't be read.
    func load() -> SavedGame? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SavedGame.self, from: data)
    }

    func save(_ saved: SavedGame) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(saved).write(to: url, options: .atomic)
    }
}
