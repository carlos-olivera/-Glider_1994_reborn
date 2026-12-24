/// A run through every room: lives, score and moving from room to room.
public struct Session: Sendable {
    public static let livesPerRun = 3

    public let rooms: [Room]
    /// One room, as often as wanted, with no planes to lose and no points.
    public let isPractice: Bool
    public private(set) var roomIndex: Int
    public private(set) var lives = Session.livesPerRun
    public private(set) var score = 0
    /// The last room is behind, or the practised one.
    public private(set) var isWon = false
    public private(set) var flight: Flight
    /// Crashes in the current room since the plane came in.
    public private(set) var crashesHere = 0
    /// The last of them was in the upper half of the room, where dropping sooner would have helped.
    public private(set) var crashedHigh = false
    /// Drops carried out of each room that was crossed.
    public private(set) var deliveredDew: [Int: Int] = [:]
    private var litRooms: Set<Int> = []

    public init(rooms: [Room], startAt index: Int = 0, practice: Bool = false) {
        precondition(rooms.indices.contains(index), "A session needs at least one room")
        self.rooms = rooms
        isPractice = practice
        roomIndex = index
        flight = Flight(room: rooms[index])
    }

    public var isOver: Bool { lives == 0 || isWon }

    /// Rooms that were crossed with drops left behind, and how many.
    public var dewLeftBehind: [(room: Int, count: Int)] {
        deliveredDew.keys.sorted().compactMap { i in
            let left = rooms[i].dew.count - (deliveredDew[i] ?? 0)
            return left > 0 ? (i, left) : nil
        }
    }

    public mutating func advance(by elapsed: Double, controls: Controls) -> [Flight.Event] {
        guard !isOver else { return [] }
        let events = flight.advance(by: elapsed, controls: controls)
        for event in events {
            switch event {
            // Counts once a run, so that crashing afterwards cannot farm it.
            case .instrumentLit: if litRooms.insert(roomIndex).inserted { add(50) }
            // Dew counts only once it is carried out, for the same reason.
            case .escaped:
                add(100 + 10 * flight.collectedDew.count)
                deliveredDew[roomIndex] = flight.collectedDew.count
            case .crashed:
                crashesHere += 1
                crashedHigh = flight.position.y > flight.room.height / 2
                if !isPractice, !flight.room.freeRetries { lives -= 1 }
            case .dew, .spark, .gust: break
            }
        }
        return events
    }

    private mutating func add(_ points: Int) { if !isPractice { score += points } }

    /// Call at once after an escape, and after a crash once its animation has finished.
    public mutating func proceed() {
        guard !isOver else { return }
        switch flight.status {
        case .flying:
            return
        case .crashed:
            flight = Flight(room: rooms[roomIndex])
        case .escaped:
            crashesHere = 0
            if !isPractice, roomIndex + 1 < rooms.count {
                roomIndex += 1
                flight = Flight(room: rooms[roomIndex], continuing: flight)
            } else {
                isWon = true
            }
        }
    }
}
