/// A run through every room: lives, score and moving from room to room.
public struct Session: Sendable {
    public static let livesPerRun = 3

    public let rooms: [Room]
    public private(set) var roomIndex: Int
    public private(set) var lives = Session.livesPerRun
    public private(set) var score = 0
    public private(set) var isWon = false
    public private(set) var flight: Flight

    public init(rooms: [Room], startAt index: Int = 0) {
        precondition(rooms.indices.contains(index), "A session needs at least one room")
        self.rooms = rooms
        roomIndex = index
        flight = Flight(room: rooms[index])
    }

    public var isOver: Bool { lives == 0 || isWon }

    public mutating func advance(by elapsed: Double, controls: Controls) -> [Flight.Event] {
        guard !isOver else { return [] }
        let events = flight.advance(by: elapsed, controls: controls)
        for event in events {
            switch event {
            case .instrumentLit: score += 50
            // Dew counts only once it is carried out, so a crash cannot farm it.
            case .escaped: score += 100 + 10 * flight.collectedDew.count
            case .crashed: lives -= 1
            case .dew, .spark, .gust: break
            }
        }
        return events
    }

    /// Call at once after an escape, and after a crash once its animation has finished.
    public mutating func proceed() {
        guard !isOver else { return }
        switch flight.status {
        case .flying:
            return
        case .crashed:
            flight = Flight(room: rooms[roomIndex])
        case .escaped:
            if roomIndex + 1 < rooms.count {
                roomIndex += 1
                flight = Flight(room: rooms[roomIndex], continuing: flight)
            } else {
                isWon = true
            }
        }
    }
}
