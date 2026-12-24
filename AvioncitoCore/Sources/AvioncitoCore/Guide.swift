/// Decides which hint to show, from what the player does. A hint goes away as soon as its gesture is made.
public struct Guide: Sendable {
    public enum Hint: Equatable, Sendable {
        /// Hold the phone level, tilt towards the exit, and level it again to rise in a column of air.
        case center, right, level
        /// Tip the top edge away to drop.
        case dive
        /// The way to the spark, or to the instrument once the plane carries it: -1 is left, 1 is right.
        case findSpark(Int), carrySpark(Int)
    }
    private enum Step { case center, right, level, done }

    public private(set) var hint: Hint?
    /// Grows when the player seems stuck, to show the same hint again.
    public private(set) var replays = 0
    /// The player knows how to steer, so the next run needs no lesson.
    public var hasLearned: Bool { step == .done }

    private var step: Step?
    private let teaches: Bool
    private var hasDived = false
    private var held = 0.0, stuck = 0.0, farthest = 0.0
    private var riseFrom: Double?

    /// `teachSteering` is false for someone who has already learned it.
    public init(teachSteering: Bool) { teaches = teachSteering }

    /// Call after every step of the flight. Returns true at the moment the player first brakes and rises.
    public mutating func advance(by dt: Double, controls: Controls, session: Session) -> Bool {
        let flight = session.flight, room = flight.room
        if controls.dive { hasDived = true }
        var braked = false
        switch room.lesson {
        case .steer? where teaches && step != .done: (hint, braked) = steer(by: dt, controls.lean, flight)
        case .dive? where session.crashesHere >= 2 && session.crashedHigh && !hasDived: hint = .dive
        default:
            // Someone who found another way out of the first room is let through.
            if step != nil { step = .done }
            hint = Self.wayToSpark(flight)
        }
        return braked
    }

    private mutating func steer(by dt: Double, _ lean: Double, _ flight: Flight) -> (Hint?, Bool) {
        let x = flight.position.x, y = flight.position.y, room = flight.room
        if step == nil || flight.time <= dt * 1.5 {
            // A take-off that began with a tilt needs no lesson about the centre.
            if step == nil { step = abs(lean) > 0.2 ? .right : .center }
            (held, stuck, farthest, riseFrom) = (0, 0, x, nil)
        }
        if step != .center {
            if x > farthest + 0.1 { (farthest, stuck) = (x, 0) } else { stuck += dt }
            if stuck > 2, replays == 0, step == .right { replays += 1 }
        }
        switch step {
        case .center:
            held = abs(lean) < 0.15 ? held + dt : 0
            if held > 0.6 || x > room.start.x + 1 { step = .right }
            return (.center, false)
        case .right:
            if x > room.start.x + 1.2, lean > 0.2 { step = .level }
            return (.right, false)
        default:
            // Flying back is allowed, but the arrow keeps pointing at the exit.
            if lean < -0.3, x < farthest - 1 { return (.right, false) }
            let next = room.lifts.first { $0.x > room.start.x + 1 && x > $0.x - $0.width / 2 - 1.2 && x < $0.x + $0.width / 2 }
            guard let lift = next else { riseFrom = nil; return (nil, false) }
            guard lift.contains(flight.position), abs(lean) < 0.35 else { riseFrom = nil; return (.level, false) }
            let from = riseFrom ?? y
            riseFrom = from
            guard y - from >= 0.6 else { return (.level, false) }
            step = .done
            return (nil, true)
        }
    }

    private static func wayToSpark(_ flight: Flight) -> Hint? {
        let room = flight.room
        guard room.exit.needsSpark, !flight.instrumentLit, let goal = flight.hasSpark ? room.instrument : room.spark else { return nil }
        let away = goal.x - flight.position.x
        guard abs(away) > 1.2 else { return nil }
        return flight.hasSpark ? .carrySpark(away < 0 ? -1 : 1) : .findSpark(away < 0 ? -1 : 1)
    }
}
