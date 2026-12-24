import Foundation

/// A point or offset in room space: metres, origin at the bottom-left corner.
public struct Vec2: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
}

/// One room of the observatory, read from a level file by `LevelFile`.
public struct Room: Equatable, Sendable {
    public struct Exit: Equatable, Sendable {
        public var bottom: Double
        public var top: Double
        /// The exit stays shut until the spark reaches the instrument.
        public var needsSpark: Bool
    }

    /// A column of rising air. With a `period` it blows only part of the time.
    /// A `candle` lift is only the warm air; the `candle` obstacle below it is the wax and the flame.
    public struct Lift: Equatable, Sendable {
        public enum Kind: String, Sendable { case lamp, bellows, vent, candle }
        public var kind: Kind
        public var x: Double
        public var width: Double
        /// Where the air starts: the floor, or the foot of a candle.
        public var bottom = 0.0
        public var top: Double
        public var strength: Double
        public var period: Double?
        /// Share of the period during which a pulsed lift blows.
        public var duty: Double?

        public func isBlowing(at time: Double) -> Bool {
            guard let period, period > 0 else { return true }
            let phase = (time / period).truncatingRemainder(dividingBy: 1)
            return phase < (duty ?? 0.5)
        }

        /// How full a pulsed lift is: it empties while it blows and fills while it rests.
        public func fill(at time: Double) -> Double {
            guard let period, period > 0 else { return 0 }
            let phase = (time / period).truncatingRemainder(dividingBy: 1), duty = duty ?? 0.5
            return phase < duty ? 1 - phase / duty : (phase - duty) / (1 - duty)
        }

        /// Seconds until a resting lift blows again, or 0 while it blows.
        public func wait(at time: Double) -> Double {
            guard let period, !isBlowing(at: time) else { return 0 }
            return period - time.truncatingRemainder(dividingBy: period)
        }

        public func contains(_ p: Vec2) -> Bool {
            abs(p.x - x) <= width / 2 && p.y >= bottom && p.y <= top
        }
    }

    /// A solid box. `sway` moves it back and forth around its centre.
    public struct Obstacle: Equatable, Sendable {
        public enum Kind: String, Sendable {
            case table, coatStand, planter, basket, pendulum, gear, coil, arc, moth, candle, shelf
        }
        public struct Sway: Equatable, Sendable {
            public var dx: Double
            public var dy: Double
            public var period: Double
        }
        /// Dangerous for the first `duty` share of every period, harmless for the rest.
        public struct Pulse: Equatable, Sendable {
            public var period: Double
            public var duty: Double
        }
        public var kind: Kind
        public var x: Double
        public var y: Double
        public var width: Double
        public var height: Double
        public var sway: Sway?
        public var pulse: Pulse?

        /// How long before a change the arc shows and sounds that it is coming.
        public static let warning = 0.5

        public enum Cue: Equatable, Sendable {
            /// Harmless. `charging` runs from 0 to 1 just before it strikes, and `ending` just before it stops.
            case quiet, charging(Double), live, ending(Double)
        }

        public func cue(at time: Double) -> Cue {
            guard let pulse else { return .live }
            let now = time.truncatingRemainder(dividingBy: pulse.period), stop = pulse.period * pulse.duty
            if now < stop { return now > stop - Self.warning ? .ending((now - stop + Self.warning) / Self.warning) : .live }
            return now > pulse.period - Self.warning ? .charging((now - pulse.period + Self.warning) / Self.warning) : .quiet
        }

        public func isLive(at time: Double) -> Bool {
            guard let pulse else { return true }
            return (time / pulse.period).truncatingRemainder(dividingBy: 1) < pulse.duty
        }

        public func center(at time: Double) -> Vec2 {
            guard let sway else { return Vec2(x, y) }
            let s = sin(time / sway.period * 2 * .pi)
            return Vec2(x + sway.dx * s, y + sway.dy * s)
        }

        public func hits(_ p: Vec2, radius: Double, at time: Double) -> Bool {
            guard isLive(at: time) else { return false }
            let c = center(at: time)
            let dx = max(abs(p.x - c.x) - width / 2, 0)
            let dy = max(abs(p.y - c.y) - height / 2, 0)
            return dx * dx + dy * dy < radius * radius
        }
    }

    /// A step of the reference flight: reach `x`, then wait until at least `minY`.
    public struct Waypoint: Equatable, Sendable {
        public var x: Double
        public var minY: Double
    }

    /// What moves behind the flight. It never changes the rules.
    public enum Background: String, CaseIterable, Sendable {
        case seeds, atlas, candles, flowers, pistons, clock, automata, flywheels, constellation
    }

    /// What the room teaches with hints on the screen.
    public enum Lesson: String, CaseIterable, Sendable { case steer, dive }

    public var id: String
    public var name: String
    public var background: Background?
    public var lesson: Lesson?
    /// A crash here costs no plane.
    public var freeRetries = false
    public var width: Double
    public var height: Double
    public var start: Vec2
    public var exit: Exit
    public var lifts: [Lift]
    public var obstacles: [Obstacle]
    public var dew: [Vec2]
    public var spark: Vec2?
    public var instrument: Vec2?
    public var route: [Waypoint]
}
