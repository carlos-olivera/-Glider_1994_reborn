import Foundation

/// A point or offset in room space: metres, origin at the bottom-left corner.
public struct Vec2: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
}

/// One room of the observatory, loaded from `rooms.json`.
public struct Room: Codable, Equatable, Sendable {
    public struct Exit: Codable, Equatable, Sendable {
        public var bottom: Double
        public var top: Double
        /// The exit stays shut until the spark reaches the instrument.
        public var needsSpark: Bool
    }

    /// A column of rising air. With a `period` it blows only part of the time.
    /// A `candle` lift is only the warm air; the `candle` obstacle below it is the wax and the flame.
    public struct Lift: Codable, Equatable, Sendable {
        public enum Kind: String, Codable, Sendable { case lamp, bellows, vent, candle }
        public var kind: Kind
        public var x: Double
        public var width: Double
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

        public func contains(_ p: Vec2) -> Bool {
            abs(p.x - x) <= width / 2 && p.y <= top
        }
    }

    /// A solid box. `sway` moves it back and forth around its centre.
    public struct Obstacle: Codable, Equatable, Sendable {
        public enum Kind: String, Codable, Sendable {
            case table, coatStand, planter, basket, pendulum, gear, coil, arc, moth, candle, shelf
        }
        public struct Sway: Codable, Equatable, Sendable {
            public var dx: Double
            public var dy: Double
            public var period: Double
        }
        /// Dangerous for the first `duty` share of every period, harmless for the rest.
        public struct Pulse: Codable, Equatable, Sendable {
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
    public struct Waypoint: Codable, Equatable, Sendable {
        public var x: Double
        public var minY: Double
    }

    public var id: String
    public var names: [String: String]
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

    public func name(language: String) -> String { names[language] ?? names["en"] ?? id }
}

public enum RoomLibrary {
    public static func load() throws -> [Room] {
        guard let url = Bundle.module.url(forResource: "rooms", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode([Room].self, from: Data(contentsOf: url))
    }
}
