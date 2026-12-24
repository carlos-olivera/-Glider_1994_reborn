import AvioncitoCore
import Foundation

/// Where rooms come from: the player's `levels.json` in the app's folder in Files, or the ones in the app.
/// The file is read again before every flight, so an edit needs no new build.
enum Levels {
    static let fileName = "levels.json"

    private static func file(_ name: String) -> URL { .documentsDirectory.appending(path: name) }

    static var hasOwnFile: Bool { FileManager.default.fileExists(atPath: file(fileName).path) }

    /// Leaves a copy of the built-in levels in Files, as a starting point.
    static func shareOriginal() {
        do { try LevelFile.builtIn.write(to: file("levels-original.json")) } catch { print("Cannot write levels-original.json: \(error)") }
    }

    static func builtIn() -> [Room] {
        do { return try LevelFile.rooms(from: LevelFile.builtIn) } catch { fatalError("The built-in levels are invalid: \(error)") }
    }

    static func load() throws -> [Room] {
        guard hasOwnFile else { return builtIn() }
        return try LevelFile.rooms(from: Data(contentsOf: file(fileName)))
    }
}
