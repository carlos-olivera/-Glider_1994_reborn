// Checks a level file: swift run --package-path AvioncitoCore levels [file.json]
// Without a file it checks the levels that come with the game.
import AvioncitoCore
import Foundation

func check() -> Bool {
    let rooms: [Room]
    do {
        let data = try CommandLine.arguments.dropFirst().first.map { try Data(contentsOf: URL(fileURLWithPath: $0)) } ?? LevelFile.builtIn
        rooms = try LevelFile.rooms(from: data)
    } catch let error as LevelFile.Invalid {
        print("The game cannot load this file:")
        error.problems.forEach { print("- \($0)") }
        return false
    } catch {
        print("Cannot read the file: \(error.localizedDescription)")
        return false
    }
    print("The file is valid. Flying demoRoute through each room:")
    var arrival: Flight?, allFinished = true
    for room in rooms {
        var flight = arrival.map { Flight(room: room, continuing: $0) } ?? Flight(room: room), pilot = Pilot()
        while flight.status == .flying, flight.time < 60 { _ = flight.advance(by: 1.0 / 60, controls: pilot.controls(for: flight)) }
        let seconds = String(format: "%.1f s", flight.time), at = String(format: "x %.1f, y %.1f", flight.position.x, flight.position.y)
        switch flight.status {
        case .escaped: print("- \(room.name): finished in \(seconds), \(flight.collectedDew.count) of \(room.dew.count) dew")
        case .crashed: print("- \(room.name): crashed after \(seconds) at \(at)")
        case .flying: print("- \(room.name): never got out, last at \(at)")
        }
        if flight.status != .escaped { allFinished = false }
        arrival = flight.status == .escaped ? flight : nil
    }
    if !allFinished { print("A crash here means demoRoute no longer fits the room, or that the room cannot be finished. Try it by hand.") }
    return allFinished
}
exit(check() ? 0 : 1)
