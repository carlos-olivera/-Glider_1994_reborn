import Foundation

public struct Controls: Equatable, Sendable {
    /// -1 leans fully left, 1 fully right.
    public var lean: Double
    /// Pushes the nose down so that it drops fast.
    public var dive: Bool
    public init(lean: Double = 0, dive: Bool = false) {
        self.lean = lean
        self.dive = dive
    }
}

/// One attempt at one room. Pure rules: no rendering, input or clock.
public struct Flight: Sendable {
    public enum Event: Equatable, Sendable {
        case dew(Int), spark, instrumentLit, gust, crashed, escaped
    }
    public enum Status: Equatable, Sendable { case flying, crashed, escaped }

    public static let radius = 0.22
    public static let step = 1.0 / 120
    static let topSpeed = 3.2
    static let sink = 1.1
    static let sinkPerDew = 0.12
    static let diveSink = 3.4

    public let room: Room
    public private(set) var position: Vec2
    public private(set) var velocity = Vec2(0, 0)
    public private(set) var time = 0.0
    public private(set) var status = Status.flying
    public private(set) var collectedDew: Set<Int> = []
    public private(set) var hasSpark = false
    public private(set) var instrumentLit = false
    private var inGust = false
    private var remainder = 0.0

    public init(room: Room) {
        self.room = room
        position = room.start
    }

    /// Continues a flight from the previous room: same height and speed, so there is no cut.
    public init(room: Room, continuing previous: Flight) {
        self.room = room
        position = Vec2(0, previous.position.y)
        velocity = previous.velocity
    }

    public var exitIsOpen: Bool { !room.exit.needsSpark || instrumentLit }

    /// Advances by `elapsed` seconds in fixed steps, so results do not depend on frame rate.
    public mutating func advance(by elapsed: Double, controls: Controls) -> [Event] {
        var events: [Event] = []
        remainder += min(max(elapsed, 0), 0.1)
        while remainder >= Self.step, status == .flying {
            remainder -= Self.step
            tick(controls, &events)
        }
        return events
    }

    private mutating func tick(_ controls: Controls, _ events: inout [Event]) {
        let dt = Self.step
        time += dt

        let lift = room.lifts.first { $0.contains(position) && $0.isBlowing(at: time) }
        if lift != nil, !inGust { events.append(.gust) }
        inGust = lift != nil

        let sink = controls.dive ? Self.diveSink
            : Self.sink + Self.sinkPerDew * Double(collectedDew.count)
        let targetY = (lift?.strength ?? 0) - sink
        let targetX = min(max(controls.lean, -1), 1) * Self.topSpeed
        velocity.x += (targetX - velocity.x) * min(3.5 * dt, 1)
        velocity.y += (targetY - velocity.y) * min(4 * dt, 1)
        position.x += velocity.x * dt
        position.y += velocity.y * dt

        let r = Self.radius
        if position.x < r, velocity.x < 0 { position.x = max(position.x, 0); velocity.x = 0 }
        if position.y > room.height - r { position.y = room.height - r; velocity.y = min(velocity.y, 0) }

        if position.x > room.width - r {
            if exitIsOpen, position.y > room.exit.bottom + r, position.y < room.exit.top - r {
                // Inside the opening: the room ends at the middle of the wall.
                if position.x >= room.width {
                    status = .escaped
                    events.append(.escaped)
                    return
                }
            } else {
                position.x = room.width - r
                velocity.x = min(velocity.x, 0)
            }
        }

        if position.y < r || room.obstacles.contains(where: { $0.hits(position, radius: r, at: time) }) {
            status = .crashed
            events.append(.crashed)
            return
        }

        for (i, drop) in room.dew.enumerated() where !collectedDew.contains(i) && near(drop, 0.5) {
            collectedDew.insert(i)
            events.append(.dew(i))
        }
        if let spark = room.spark, !hasSpark, near(spark, 0.55) {
            hasSpark = true
            events.append(.spark)
        }
        if let instrument = room.instrument, hasSpark, !instrumentLit, near(instrument, 0.9) {
            instrumentLit = true
            events.append(.instrumentLit)
        }
    }

    private func near(_ p: Vec2, _ distance: Double) -> Bool {
        let dx = p.x - position.x, dy = p.y - position.y
        return dx * dx + dy * dy < distance * distance
    }
}
