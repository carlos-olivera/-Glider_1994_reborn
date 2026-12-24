/// Follows a room's reference route. Proves rooms can be finished and drives the demo mode.
public struct Pilot: Sendable {
    private var next = 0
    public init() {}

    public mutating func controls(for flight: Flight) -> Controls {
        let route = flight.room.route
        while next < route.count {
            let target = route[next]
            let dx = target.x - flight.position.x
            if abs(dx) < 0.3, flight.position.y >= target.minY {
                next += 1
                continue
            }
            return Controls(lean: min(max(dx * 1.6 - flight.velocity.x * 0.35, -1), 1))
        }
        return Controls(lean: 1)
    }
}
