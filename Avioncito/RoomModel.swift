import AvioncitoCore
import RealityKit
import simd

/// One room of the row. Its right wall has the exit; the room before supplies the left one.
@MainActor
final class RoomModel {
    let room: Room
    let root = Entity()
    /// The plane has already left this room, so its door stays open.
    var passed = false
    private var obstacles: [ObstacleModel] = []
    private var lifts: [Entity] = [], drops: [Entity] = [], arms: [Entity] = []
    private var spark: Entity?, door: Entity?, star: Entity?
    private let backdrop: Backdrop?
    /// Two halves of a roof that opens once the instrument is lit.
    private var roof: [Entity] = []
    private var roofOpening: Float = 0

    init(_ room: Room) {
        self.room = room
        backdrop = Backdrop(room)
        buildShell()
        if let backdrop { root.addChild(backdrop.root) }
        let ceiling = Float(room.height)
        obstacles = room.obstacles.map { ObstacleModel($0, ceiling: ceiling) }
        obstacles.forEach { root.addChild($0.root) }
        lifts = room.lifts.map { l in
            let e = Props.lift(l)
            e.position.x = Float(l.x)
            root.addChild(e)
            return e
        }
        drops = room.dew.map { _ in
            let e = Props.dewDrop()
            root.addChild(e)
            return e
        }
        if room.spark != nil {
            let e = Props.spark()
            root.addChild(e)
            spark = e
        }
        if let at = room.instrument {
            let o = Props.orrery()
            o.root.position = [Float(at.x), Float(at.y), -0.9]
            arms = o.arms
            star = o.star
            root.addChild(o.root)
        }
    }

    /// Darker than the plane and the furniture, so that both stand out.
    private static let wall: Float = 0.45

    private func buildShell() {
        let w = Float(room.width), h = Float(room.height), back: Float = -3.2
        var s = Blocks()
        s.box(w, 0.4, 9, at: [w / 2, -0.2, 0.5], 0.4)
        if room.background == .constellation {
            roof = [Props.box(w / 2, 0.4, 5, at: [w / 4, h + 0.2, -1], 0.2), Props.box(w / 2, 0.4, 5, at: [w * 3 / 4, h + 0.2, -1], 0.2)]
            roof.forEach { root.addChild($0) }
        } else {
            s.box(w, 0.4, 5, at: [w / 2, h + 0.2, -1], 0.2)
        }
        for i in 0..<Int(w / 2) { s.box(0.05, 0.02, 9, at: [Float(i) * 2 + 1, 0.005, 0.5], 0.08) }
        s.box(w, 1.6, 0.3, at: [w / 2, 0.8, back], Self.wall)
        s.box(w, 0.9, 0.3, at: [w / 2, h - 0.45, back], Self.wall)
        s.box(w, 0.16, 0.6, at: [w / 2, 1.66, back + 0.1], 0.8)
        // Dark columns keep the bright lines of the constellation in sight.
        let column: Float = room.background == .constellation ? 0.25 : 0.7
        let bays = Int((w / 4).rounded()), bay = w / Float(bays)
        for i in 0..<bays {
            let x = (Float(i) + 0.5) * bay
            for side in [-1, 1] as [Float] {
                s.box(0.75, h, 0.36, at: [x + side * (bay / 2 - 0.375), h / 2, back], Self.wall)
                s.box(0.1, h - 2, 0.1, at: [x + side * 0.42, h / 2 + 0.3, back], Self.wall)
            }
            root.addChild(Props.rod(h, 0.2, at: [x - bay / 2, h / 2, back + 0.4], column))
            for y in [0.15, h - 0.3] { s.box(0.7, 0.3, 0.7, at: [x - bay / 2, y, back + 0.4], column) }
            for j in 1..<4 { s.box(bay - 1.4, 0.1, 0.1, at: [x, 1.6 + Float(j) * 1.6, back], Self.wall) }
            for k in 0..<7 {
                let a = Float(i * 7 + k * 13), size: Float = k.isMultiple(of: 3) ? 0.16 : 0.09
                s.box(size, size, size, at: [x + sin(a) * 1.3, 5 + cos(a * 1.7) * 2.7, back - 1.2], 1, glow: 3)
            }
        }
        let low = Float(room.exit.bottom), high = Float(room.exit.top)
        s.box(0.3, low, 5, at: [w, low / 2, -1], 0.45)
        s.box(0.3, h - high, 5, at: [w, (h + high) / 2, -1], 0.45)
        for y in [low, high] { s.box(0.6, 0.2, 2.6, at: [w, y, 0], 1, glow: 0.6) }
        root.addChild(s.entity())
        if room.exit.needsSpark {
            var slats = Blocks()
            for i in 0..<6 { slats.box(0.16, (high - low) / 6 - 0.1, 2.2, at: [w, low + (high - low) * (Float(i) + 0.5) / 6, 0], 0.2) }
            let e = slats.entity()
            root.addChild(e)
            door = e
        }
    }

    /// `flight` is nil for a neighbour of the room being played.
    func update(_ flight: Flight?, time: Double, clock: Float, dt: Float, calm: Bool) {
        obstacles.forEach { $0.update(at: time) }
        for (e, l) in zip(lifts, room.lifts) where l.kind == .bellows {
            // Swells while it fills, and its mouth lights up just before it blows.
            e.scale.y = 0.5 + 1.3 * Float(l.fill(at: time))
            e.findEntity(named: "nozzle")?.isEnabled = l.wait(at: time) < 0.4
        }
        for (i, e) in drops.enumerated() {
            e.isEnabled = !(flight?.collectedDew.contains(i) ?? false)
            e.position = [Float(room.dew[i].x), Float(room.dew[i].y) + sin(clock * 2 + Float(i)) * 0.06, 0]
        }
        let lit = flight?.instrumentLit ?? false
        star?.isEnabled = lit
        backdrop?.update(.init(plane: flight.map { [Float($0.position.x), Float($0.position.y)] }, hasSpark: flight?.hasSpark ?? false,
                               isLit: lit, passed: passed, time: time, dt: dt, calm: calm))
        if !roof.isEmpty {
            roofOpening += ((lit || passed ? 1 : 0) - roofOpening) * min(dt * 2, 1)
            let w = Float(room.width)
            for (i, half) in roof.enumerated() { half.position.x = w / 4 + Float(i) * w / 2 + (i == 0 ? -1 : 1) * roofOpening * w * 0.35 }
        }
        if let spark, let home = room.spark {
            spark.isEnabled = !lit
            if let flight, flight.hasSpark {
                spark.position = [Float(flight.position.x), Float(flight.position.y) + 0.85, -0.1]
            } else {
                spark.position = [Float(home.x), Float(home.y), 0]
            }
            spark.orientation = .z(clock * 2)
        }
        for (i, arm) in arms.enumerated() {
            let turn = clock * (lit ? 2.6 : 0.2) * (1 - Float(i) * 0.25) + Float(i) * 2.1
            arm.orientation = .y(turn) * .x(0.15 + Float(i) * 0.12)
        }
        if let door {
            let open = passed || (flight?.exitIsOpen ?? false)
            let goal = open ? Float(room.exit.top - room.exit.bottom) : 0
            door.position.y += (goal - door.position.y) * min(dt * 3, 1)
        }
    }
}
