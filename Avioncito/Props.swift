import AvioncitoCore
import RealityKit
import simd

/// Every object, built from simple shapes. Most follow the approved browser preview.
@MainActor
enum Props {
    static func box(_ w: Float, _ h: Float, _ d: Float, at p: SIMD3<Float> = .zero, _ grey: Float, glow: Float = 0) -> ModelEntity {
        place(.generateBox(size: [w, h, d]), p, grey, glow)
    }
    static func rod(_ height: Float, _ radius: Float, at p: SIMD3<Float> = .zero, _ grey: Float, glow: Float = 0) -> ModelEntity {
        place(.generateCylinder(height: height, radius: radius), p, grey, glow)
    }
    static func ball(_ radius: Float, at p: SIMD3<Float> = .zero, _ grey: Float, glow: Float = 0) -> ModelEntity {
        place(.generateSphere(radius: radius), p, grey, glow)
    }
    static func cone(_ height: Float, _ radius: Float, at p: SIMD3<Float> = .zero, _ grey: Float, glow: Float = 0) -> ModelEntity {
        place(.generateCone(height: height, radius: radius), p, grey, glow)
    }
    private static func place(_ mesh: MeshResource, _ p: SIMD3<Float>, _ grey: Float, _ glow: Float) -> ModelEntity {
        let e = ModelEntity(mesh: mesh, materials: [Shade.of(grey, glow: glow)])
        e.position = p
        return e
    }
    static func group(_ children: [Entity]) -> Entity {
        let g = Entity()
        children.forEach { g.addChild($0) }
        return g
    }

    /// The hero: a balsa-wood toy plane, nose towards +x.
    static func plane() -> (root: Entity, propeller: Entity) {
        let wood: Float = 1, dark: Float = 0.3
        let body = rod(0.72, 0.09, at: [-0.06, 0, 0], wood, glow: 0.5)
        body.orientation = .z(.pi / 2)
        let root = group([body, ball(0.12, at: [0.3, 0, 0], dark), ball(0.085, at: [0.06, 0.11, 0], dark)])
        var parts = Blocks()
        for side in [-1, 1] as [Float] {
            let tilt = simd_quatf.x(-side * 0.16)
            parts.box(0.27, 0.035, 0.62, at: [0.08, 0.07, side * 0.33], wood, glow: 0.5, turn: tilt)
            parts.box(0.28, 0.045, 0.09, at: [0.08, 0.1, side * 0.44], dark, turn: tilt)
            let wheel = rod(0.04, 0.07, at: [0.14, -0.2, side * 0.12], dark)
            wheel.orientation = .x(.pi / 2)
            root.addChild(wheel)
        }
        parts.box(0.15, 0.03, 0.42, at: [-0.38, 0.03, 0], wood, glow: 0.5)
        parts.box(0.15, 0.24, 0.035, at: [-0.4, 0.13, 0], wood, glow: 0.5)
        parts.box(0.025, 0.2, 0.02, at: [0.14, -0.1, 0], dark)
        root.addChild(parts.entity())
        let propeller = box(0.03, 0.5, 0.06, at: [0.43, 0, 0], wood, glow: 0.5)
        root.addChild(propeller)
        return (root, propeller)
    }

    static func lift(_ l: Room.Lift) -> Entity {
        let w = Float(l.width)
        switch l.kind {
        case .lamp:
            return group([rod(0.2, 0.32, at: [0, 0.1, 0], 0.25), rod(0.12, 0.22, at: [0, 0.26, 0], 0.6),
                          rod(0.42, 0.17, at: [0, 0.52, 0], 1, glow: 2), rod(0.07, 0.17, at: [0, 0.76, 0], 0.25)])
        case .bellows:
            var parts = Blocks()
            for i in 0..<5 {
                parts.box(w * (i.isMultiple(of: 2) ? 0.62 : 0.44), 0.09, 0.9, at: [0, 0.05 + Float(i) * 0.1, 0], i.isMultiple(of: 2) ? 0.75 : 0.12)
            }
            let glow = rod(0.12, 0.2, at: [0, 0.82, 0], 1, glow: 4)
            glow.name = "nozzle"
            return group([parts.entity(), rod(0.3, 0.13, at: [0, 0.62, 0], 0.85), glow])
        case .vent:
            // A floor register: raised frame, dark duct and slats.
            var parts = Blocks()
            parts.box(w, 0.04, 1.5, at: [0, 0.02, 0.2], 0.02)
            for z in [-0.55, 0.95] as [Float] { parts.box(w + 0.16, 0.16, 0.12, at: [0, 0.08, z], 0.95) }
            for x in [-w / 2, w / 2] { parts.box(0.12, 0.16, 1.5, at: [x, 0.08, 0.2], 0.95) }
            for i in 0..<7 { parts.box(0.07, 0.08, 1.4, at: [(Float(i) - 3) * w / 7.6, 0.08, 0.2], 0.8, turn: .z(0.5)) }
            return parts.entity()
        case .candle:
            return Entity()
        }
    }

    static func dewDrop() -> Entity {
        group([ball(0.15, 1, glow: 0.5), cone(0.24, 0.13, at: [0, 0.15, 0], 1, glow: 0.5)])
    }

    static func spark() -> Entity {
        var rays = Blocks()
        for i in 0..<4 {
            rays.box(0.05, i.isMultiple(of: 2) ? 0.78 : 0.5, 0.05, at: .zero, 1, glow: 3, turn: .z(Float(i) * .pi / 4))
        }
        return group([ball(0.13, 1, glow: 3), rays.entity()])
    }

    /// `gap` is the empty place in the shape of the spark, and `star` fills it.
    static func orrery() -> (root: Entity, arms: [Entity], gap: Entity, star: Entity) {
        let star = spark()
        var hole = Blocks()
        for i in 0..<4 { hole.box(0.09, i.isMultiple(of: 2) ? 0.82 : 0.54, 0.05, at: .zero, 0.02, turn: .z(Float(i) * .pi / 4)) }
        let gap = group([rod(0.06, 0.5, 0.95), hole.entity()])
        gap.children[0].orientation = .x(.pi / 2)
        gap.children[1].position.z = 0.06
        star.position.z = 0.15
        let root = group([gap, star, rod(1, 0.03, at: [0, -0.9, 0], 0.3)])
        let arms = [0.45, 0.65, 0.85].enumerated().map { i, reach -> Entity in
            let r = Float(reach)
            let arm = group([box(r, 0.035, 0.035, at: [r / 2, 0, 0], 0.7), ball(0.08 + Float(i) * 0.02, at: [r, 0, 0], 0.9)])
            root.addChild(arm)
            return arm
        }
        return (root, arms, gap, star)
    }

    static func gear(_ r: Float, teeth: Int) -> Entity {
        let disc = rod(0.26, r * 0.82, 0.55), hub = rod(0.4, r * 0.24, 0.1)
        disc.orientation = .x(.pi / 2)
        hub.orientation = .x(.pi / 2)
        var parts = Blocks()
        for i in 0..<teeth {
            let a = Float(i) / Float(teeth) * 2 * .pi
            parts.box(r * 0.32, r * 0.26, 0.26, at: [cos(a) * r * 0.86, sin(a) * r * 0.86, 0], 0.55, turn: .z(a))
        }
        return group([disc, hub, parts.entity()])
    }
}

/// One obstacle and the parts of it that move.
@MainActor
final class ObstacleModel {
    let root = Entity()
    private let obstacle: Room.Obstacle
    private let ceiling: Float
    private var spin: Entity?, key: Entity?, flame: Entity?
    private var wings: [Entity] = [], bolt: [Entity] = [], ring: [Entity] = [], jaws: [Entity] = []

    init(_ o: Room.Obstacle, ceiling: Float) {
        obstacle = o
        self.ceiling = ceiling
        build(w: Float(o.width), h: Float(o.height), y: Float(o.y))
    }

    private func add(_ parts: Entity...) { parts.forEach { root.addChild($0) } }

    private func build(w: Float, h: Float, y: Float) {
        var blocks = Blocks()
        switch obstacle.kind {
        case .table:
            blocks.box(w, 0.16, 1.5, at: [0, h / 2 - 0.08, 0], 0.9)
            blocks.box(w * 0.8, 0.3, 1.2, at: [0, h / 2 - 0.32, 0], 0.5)
            for x in [-1, 1] as [Float] {
                for z in [-0.6, 0.6] as [Float] { blocks.box(0.13, h - 0.16, 0.13, at: [x * (w / 2 - 0.15), -0.08, z], 0.16) }
            }
            // A closed front, because the space between the legs is solid too.
            blocks.box(w - 0.3, h - 0.45, 0.9, at: [0, -0.2, 0], 0.3)
            add(Props.ball(0.07, at: [0, h / 2 - 0.32, 0.63], 0.9))
        case .shelf:
            // A wall shelf with books. Only the board is in the flight plane.
            blocks.box(w, h * 0.6, 3.2, at: [0, 0, -1.2], 0.9)
            for x in [-1, 1] as [Float] { blocks.box(0.1, 0.6, 0.6, at: [x * w * 0.36, -0.4, -2.5], 0.16) }
            for i in 0..<5 { blocks.box(0.16, 0.6 + Float(i % 3) * 0.12, 0.5, at: [w * 0.4 - Float(i) * 0.2, 0.45, -2.2], i.isMultiple(of: 2) ? 0.2 : 0.6) }
        case .candle:
            let wax = h - 0.4
            let f = Props.group([Props.ball(0.1, at: .zero, 1, glow: 4), Props.cone(0.34, 0.09, at: [0, 0.18, 0], 1, glow: 4)])
            f.position = [0, h / 2 - 0.3, 0]
            flame = f
            add(Props.rod(wax, w * 0.42, at: [0, -h / 2 + wax / 2, 0], 0.9), Props.rod(0.08, w * 1.3, at: [0, -h / 2 + 0.04, 0], 0.2),
                Props.rod(0.1, 0.02, at: [0, h / 2 - 0.38, 0], 0.05), f)
        case .coatStand:
            add(Props.rod(h, 0.07, 0.5), Props.rod(0.14, 0.42, at: [0, -h / 2 + 0.07, 0], 0.16))
            for i in 0..<5 {
                let a = Float(i) * 1.257 + 0.4
                add(Props.ball(0.09, at: [cos(a) * 0.24, h / 2 - 0.12, sin(a) * 0.24], 0.9))
            }
        case .planter:
            let pot = min(h * 0.45, 1.1), rows = max(Int((h - pot) / 0.5), 1)
            add(Props.rod(pot, w * 0.42, at: [0, -h / 2 + pot / 2, 0], 0.5), Props.rod(0.16, w * 0.5, at: [0, -h / 2 + pot, 0], 0.9))
            for r in 0..<rows {
                for i in 0..<6 {
                    let a = Float(i) * 1.047 + Float(r) * 0.6
                    let leaf = Props.ball(0.5, at: [cos(a) * w * 0.27, -h / 2 + pot + (h - pot) * (Float(r) + 0.45) / Float(rows), sin(a) * 0.4], r.isMultiple(of: 2) ? 0.75 : 0.35)
                    leaf.scale = [w * 0.4, 0.26, 0.4]
                    leaf.orientation = .z(cos(a) * 0.6)
                    add(leaf)
                }
            }
        case .basket:
            let bowl = Props.ball(0.5, at: [0, -h / 2 + 0.45, 0], 0.5)
            bowl.scale = [w, 0.9, w]
            add(bowl, Props.rod(h, 0.03, at: [0, 0.45, 0], 0.16))
            for i in 0..<5 { add(Props.ball(0.16, at: [cos(Float(i) * 1.257) * 0.42, -h / 2 + 0.85, sin(Float(i) * 1.257) * 0.42], 0.85)) }
        case .pendulum:
            let disc = Props.rod(0.16, w / 2, 0.9), rim = Props.rod(0.2, w / 2 - 0.12, 0.5), length = ceiling - y
            disc.orientation = .x(.pi / 2)
            rim.orientation = .x(.pi / 2)
            add(disc, rim, Props.rod(length, 0.04, at: [0, length / 2, -0.05], 0.16))
        case .gear:
            let g = Props.gear(w / 2, teeth: 10)
            spin = g
            add(g)
        case .coil:
            add(Props.rod(0.3, w * 0.6, at: [0, -h / 2 + 0.15, 0], 0.16), Props.rod(h - 0.5, w * 0.26, 0.5), Props.ball(w * 0.42, at: [0, h / 2 - 0.3, 0], 0.9))
            for i in 0..<6 { add(Props.rod(0.09, w * 0.35, at: [0, -h / 2 + 0.5 + Float(i) * (h - 1.3) / 5, 0], 0.16)) }
        case .arc:
            bolt = (0..<14).map { _ in Props.box(0.075, 1, 0.075, 1, glow: 5) }
            bolt.forEach { add($0) }
            ring = (0..<10).map { _ in Props.box(0.2, 0.08, 0.08, 1, glow: 3) }
            jaws = ([-1, 1] as [Float]).map { side in Props.group([Props.box(0.1, 0.5, 0.3, at: [side * 0.1, 0.2, 0], 0.95)]) }
            jaws.forEach { $0.position.y = -h / 2 }
            (ring + jaws).forEach { add($0) }
            let hang = max(ceiling - y - h / 2, 0.1)
            add(Props.ball(0.16, at: [0, h / 2 + 0.1, 0], 0.16), Props.rod(hang, 0.04, at: [0, h / 2 + hang / 2 + 0.1, 0], 0.16))
        case .moth:
            // A clockwork moth: tin body, wind-up key and stiff wings.
            let body = Props.ball(0.16, 0.5)
            body.scale = [2, 1, 1]
            let k = Props.group([Props.rod(0.16, 0.02, at: [0, 0.2, 0], 0.16), Props.box(0.2, 0.1, 0.03, at: [0, 0.3, 0], 0.9)])
            key = k
            add(body, k, Props.ball(0.11, at: [-0.34, 0.03, 0], 0.16), Props.ball(0.045, at: [-0.41, 0.06, 0.07], 0.9))
            wings = ([-1, 1] as [Float]).map { side in
                var wing = Blocks()
                wing.box(0.46, 0.03, 0.5, at: [0.02, 0, side * 0.28], 0.9)
                wing.box(0.3, 0.035, 0.34, at: [0.24, -0.02, side * 0.2], 0.5)
                let e = wing.entity()
                add(e)
                return e
            }
        }
        root.addChild(blocks.entity())
    }

    func update(at time: Double) {
        let c = obstacle.center(at: time), t = Float(time)
        root.position = [Float(c.x), Float(c.y), 0]
        if obstacle.kind == .pendulum { root.orientation = .z(atan2(Float(c.x - obstacle.x), ceiling - Float(obstacle.y))) }
        spin?.orientation = .z(t * 0.9)
        key?.orientation = .y(t * 6)
        for (i, wing) in wings.enumerated() { wing.orientation = .x((i == 0 ? 1 : -1) * sin(t * 22) * 0.8) }
        if let flame {
            flame.scale = [1, 1 + 0.16 * sin(t * 17) * sin(t * 5.3), 1]
            flame.orientation = .z(0.14 * sin(t * 9) * sin(t * 3.7))
        }
        if !bolt.isEmpty {
            strike(live: obstacle.isLive(at: time), t)
            warn(obstacle.cue(at: time))
        }
    }

    /// A ring closes on the coil before it strikes, and the terminal opens before it stops.
    private func warn(_ cue: Room.Obstacle.Cue) {
        var closing: Float?, open: Float = 0
        switch cue {
        case .charging(let k): closing = Float(k)
        case .ending(let k): open = Float(k)
        case .quiet: open = 1
        case .live: break
        }
        for (i, piece) in ring.enumerated() {
            piece.isEnabled = closing != nil
            guard let closing else { continue }
            let a = Float(i) / Float(ring.count) * 2 * .pi, r = 1.3 - closing * 1.05
            piece.position = [cos(a) * r, -Float(obstacle.height) / 2 + 0.3 + sin(a) * r, 0.35]
            piece.orientation = .z(a + .pi / 2)
        }
        for (i, jaw) in jaws.enumerated() { jaw.orientation = .z((i == 0 ? 1 : -1) * open * 1.1) }
    }

    /// A new jagged path about 18 times a second: nine main segments and a five-segment branch.
    private func strike(live: Bool, _ t: Float) {
        bolt.forEach { $0.isEnabled = live }
        guard live else { return }
        let h = Float(obstacle.height), beat = floor(t * 18)
        func random(_ i: Int) -> Float {
            let v = sin(beat * 91.7 + Float(i) * 47.3) * 437.585
            return v - floor(v) - 0.5
        }
        var x: Float = 0, y = -h / 2
        for (i, segment) in bolt.enumerated() {
            let main = i < 9
            if i == 9 { x = 0; y = -h / 2 + h * 0.3 }
            let nx = i == 8 ? 0 : x + random(i) * (main ? 0.5 : 0.75), ny = y + h / 9 * (main ? 1 : 0.5)
            segment.position = [(x + nx) / 2, (y + ny) / 2, random(i + 40) * 0.1]
            segment.scale = [main ? 1 : 0.6, hypot(nx - x, ny - y) + 0.05, 1]
            segment.orientation = .z(-atan2(nx - x, ny - y))
            x = nx
            y = ny
        }
    }
}
