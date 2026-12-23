import AvioncitoCore
import RealityKit
import simd

/// The living scenery of a room. It answers to the flight but never touches it.
///
/// Everything stays behind the flight plane, darker than what can hurt, and is placed from the room's
/// own elements, so it still fits when a level is edited.
@MainActor
final class Backdrop {
    struct Moment {
        /// Where the plane is, or nil in a room next to the one being flown.
        var plane: SIMD2<Float>?
        var hasSpark = false
        var isLit = false
        /// The plane has already flown out of this room.
        var passed = false
        /// Seconds in this room, on the same clock as its hazards.
        var time: Double = 0
        var dt: Float = 0
        /// Only what tells the player something may move.
        var calm = false
    }

    let root = Entity()
    /// Just in front of the back wall.
    nonisolated private static let wall: Float = -2.75
    private var animate: (Moment) -> Void = { _ in }

    init?(_ room: Room) {
        guard let background = room.background else { return nil }
        let w = Float(room.width), h = Float(room.height)
        switch background {
        case .seeds: seeds(room, w)
        case .atlas: atlas(room, w, h)
        case .candles: candles(room, w)
        case .flowers: flowers(room, w)
        case .pistons: pistons(room, w)
        case .clock: clock(room, w, h)
        case .automata: automata(w)
        case .flywheels: flywheels(w)
        case .constellation: constellation(room, w)
        }
    }

    func update(_ moment: Moment) { animate(moment) }

    private func add(_ e: Entity, _ x: Float, _ y: Float, _ z: Float = wall) -> Entity {
        let holder = Props.group([e])
        holder.position = [x, y, z]
        root.addChild(holder)
        return holder
    }

    /// Moves `value` towards `goal`, all the way in about `seconds`.
    private static func approach(_ value: Float, _ goal: Float, _ dt: Float, _ seconds: Float) -> Float {
        value + min(max(goal - value, -dt / seconds), dt / seconds)
    }

    // MARK: Rooms

    /// One seed shows the second column of air. The others let go when the plane has left.
    private func seeds(_ room: Room, _ w: Float) {
        let model = IntroModel.seed(), lift = room.lifts.dropFirst().first
        let leader = add(model.clone(recursive: true), 0, 0, -1.6)
        leader.scale = .init(repeating: 1.5)
        let others = (0..<9).map { i in add(model.clone(recursive: true), w * (Float(i) + 0.5) / 9, 2 + Float(i * 5 % 9) * 0.45, -2.4) }
        let homes = others.map(\.position)
        var loose: Float = 0, clock: Float = 0
        animate = { now in
            if !now.calm { clock += now.dt }
            let t = clock, column = Float(lift?.x ?? 6), top = Float(lift?.top ?? 7)
            // Drifts to the column in five seconds, then rises in it.
            let turn = t.truncatingRemainder(dividingBy: 9), drift = min(turn / 5, 1), rise = ease((turn - 4.6) / 3.4)
            leader.position = [column * drift, 4.6 - drift * 1.8 + rise * (top - 2.8) + sin(t * 1.4) * 0.12, -1.6]
            leader.orientation = .z(sin(t * 1.1) * 0.3)
            if now.passed, !now.calm { loose += now.dt }
            for (i, e) in others.enumerated() {
                let k = max(loose - Float(i) * 0.05, 0)
                e.position = homes[i] + [k * k * 2.2 + k, k * (1 + Float(i % 3) * 0.5) + sin(t + Float(i)) * 0.05, 0]
                e.orientation = .z(-min(k, 1) * 0.6 + sin(t * 0.8 + Float(i)) * 0.1)
            }
        }
    }

    /// Bookshelves, and the pages of an atlas that fly up behind the table and settle before the basket.
    private func atlas(_ room: Room, _ w: Float, _ h: Float) {
        var shelves = Blocks()
        for row in 0..<5 {
            let y = 0.7 + Float(row) * 1.62
            shelves.box(w, 0.12, 0.5, at: [w / 2, y, Self.wall], 0.4)
            var x: Float = 0.3, i = row * 7
            while x < w - 0.5 {
                let wide = 0.16 + Float(i * 5 % 4) * 0.07, tall = 0.8 + Float(i * 7 % 5) * 0.12
                if i % 11 != 3 { shelves.box(wide, tall, 0.4, at: [x, y + 0.06 + tall / 2, Self.wall], i % 3 == 0 ? 0.16 : i % 3 == 1 ? 0.07 : 0.11) }
                x += wide + 0.05
                i += 1
            }
        }
        root.addChild(shelves.entity())
        let table = room.obstacles.first { $0.kind == .table }, basket = room.obstacles.first { $0.kind == .basket }
        let from = Float(table?.x ?? room.width * 0.35), stop = Float(basket?.x ?? room.width * 0.6) - 1.8, foot = Float(table.map { $0.y + $0.height / 2 } ?? 2)
        let pages = (0..<8).map { i in add(Props.box(0.5, 0.04, 0.36, 0.7), from + Float(i - 4) * 0.35, foot, -1.9) }
        var up: Float = 0, clock: Float = 0
        animate = { now in
            clock += now.dt
            let x = now.plane?.x ?? -1
            up = Self.approach(up, !now.calm && x > from - 2.5 && x < stop ? 1 : 0, now.dt, 0.8)
            for (i, page) in pages.enumerated() {
                let k = ease(up), side = Float(i) - 3.5, wave = clock * 2 + Float(i)
                page.position = [from + side * (0.3 + k * 0.35), foot + 0.05 + k * (1 + Float(i * 3 % 5) * 0.5 + sin(wave) * 0.15), -1.9]
                page.orientation = .z(k * sin(wave * 1.3) * 0.7) * .x(k * (0.5 + Float(i % 3) * 0.4))
            }
        }
    }

    /// Tall candle stands on the back wall. Their shadows grow once the first flame is behind.
    private func candles(_ room: Room, _ w: Float) {
        let first = Float(room.obstacles.first { $0.kind == .candle }?.x ?? room.width * 0.4), count = Int(w / 3.6)
        let shadows = (0..<count).map { i -> Entity in
            let x = w * (Float(i) + 0.5) / Float(count)
            _ = add(Props.group([Props.rod(2, 0.05, at: [0, 1, 0], 0.18), Props.rod(0.1, 0.3, at: [0, 0.05, 0], 0.18), Props.rod(0.5, 0.09, at: [0, 2.2, 0], 0.35)]), x, 0)
            return add(Props.box(0.3, 1, 0.02, at: [0, 0.5, 0], 0.03), x + 0.3, 1.75, -3.02)
        }
        var long: Float = 0
        animate = { now in
            long = Self.approach(long, now.passed || (now.plane?.x ?? 0) > first + 1 ? 1 : 0, now.dt, 0.8)
            for (i, e) in shadows.enumerated() { e.scale = [1 + long, 1.2 + ease(long) * (4 + Float(i % 2)), 1] }
        }
    }

    /// Flowers that turn to the instrument one after the other, and a light that runs to the door and opens it.
    private func flowers(_ room: Room, _ w: Float) {
        let goal = SIMD2<Float>(Float(room.instrument?.x ?? room.width), Float(room.instrument?.y ?? 6)), count = Int(w / 1.7)
        let heads = (0..<count).map { i -> Entity in
            let x = 0.8 + Float(i) * 1.7, tall = 1.9 + Float(i * 5 % 4) * 0.3
            var petals = Blocks()
            for k in 0..<6 { petals.box(0.16, 0.42, 0.1, at: simd_quatf.z(Float(k) * .pi / 3).act([0, 0.26, 0]), 0.6, turn: .z(Float(k) * .pi / 3)) }
            petals.box(0.2, 0.2, 0.16, at: .zero, 0.1)
            _ = add(Props.rod(tall, 0.05, at: [0, tall / 2, 0], 0.3), x, 0, -2.3)
            return add(petals.entity(), x, tall, -2.25)
        }
        let door = SIMD2<Float>(w - 0.3, Float(room.exit.bottom + room.exit.top) / 2)
        let beads = (0..<14).map { i -> Entity in
            let p = simd_mix(goal, door, .init(repeating: (Float(i) + 0.5) / 14))
            return add(Props.box(0.16, 0.16, 0.16, 1, glow: 4), p.x, p.y, -1.4)
        }
        var turned: Float = 0, run: Float = 0
        animate = { now in
            turned = now.hasSpark || now.isLit ? turned + now.dt : 0
            run = now.isLit ? run + now.dt : 0
            for (i, e) in heads.enumerated() {
                let to = goal - SIMD2(e.position.x, e.position.y), k = ease((turned - Float(i) * 0.09) / 0.5)
                e.orientation = .z(k * atan2(-to.x, to.y) * 0.8 - 0.35 * (1 - k))
                e.scale = .init(repeating: 0.8 + 0.35 * k)
            }
            for (i, e) in beads.enumerated() { e.isEnabled = run > Float(i) * 0.05 && run < 1.6 + Float(i) * 0.05 }
        }
    }

    /// Pistons that breathe with the first bellows of the room.
    private func pistons(_ room: Room, _ w: Float) {
        let bellows = room.lifts.first { $0.kind == .bellows }, count = Int(w / 3)
        let heads = (0..<count).map { i -> Entity in
            let x = w * (Float(i) + 0.5) / Float(count)
            _ = add(Props.group([Props.rod(2.4, 0.62, at: [0, 1.2, 0], 0.22), Props.rod(0.2, 0.7, at: [0, 2.4, 0], 0.4)]), x, 0, -2.4)
            return add(Props.group([Props.rod(2.2, 0.14, at: [0, -1.1, 0], 0.4), Props.rod(0.35, 0.5, at: .zero, 0.35)]), x, 4.6, -2.4)
        }
        animate = { now in
            let full = now.calm ? 0.5 : Float(bellows?.fill(at: now.time) ?? 0.5)
            for e in heads { e.position.y = 3.5 + ease(full) * 1.2 }
        }
    }

    /// A wall clock that keeps time with the moving gear. Its hand rests behind the lamp before the crossing.
    private func clock(_ room: Room, _ w: Float, _ h: Float) {
        let gear = room.obstacles.first { $0.kind == .gear }
        let lamp = room.lifts.last { $0.x < (gear?.x ?? room.width) }, x = Float(lamp?.x ?? room.width / 2), period = gear?.sway?.period ?? 4
        var dial = Blocks()
        for i in 0..<48 {
            let q = simd_quatf.z(Float(i) / 48 * 2 * .pi)
            dial.box(0.42, 0.14, 0.2, at: q.act([0, 3.3, 0]), 0.3, turn: q)
            if i.isMultiple(of: 4) { dial.box(0.12, 0.5, 0.2, at: q.act([0, 2.85, 0]), 0.6, turn: q) }
        }
        _ = add(dial.entity(), x, h / 2)
        let hand = add(Props.group([Props.box(0.13, 2.6, 0.1, at: [0, 1.2, 0], 0.7), Props.rod(0.2, 0.18, 0.5)]), x, h / 2, Self.wall + 0.15)
        // The works sit inside the dial and stay dark, so that only the real gear looks like one.
        let cogs = ([[-0.8, 0.7], [0.85, -0.6]] as [SIMD2<Float>]).map { at -> Entity in
            var cog = Blocks()
            for i in 0..<12 {
                let q = simd_quatf.z(Float(i) / 12 * 2 * .pi)
                cog.box(0.34, 0.3, 0.1, at: q.act([0, 0.75, 0]), 0.1, turn: q)
            }
            return add(cog.entity(), x + at.x, h / 2 + at.y, Self.wall - 0.1)
        }
        animate = { now in
            // One turn for every trip of the gear, so that the hand points up when the gear is highest.
            let turn = now.calm ? 0 : Float(now.time / period - 0.25)
            hand.orientation = .z(-turn * 2 * .pi)
            for (i, cog) in cogs.enumerated() { cog.orientation = .z((i == 0 ? 1 : -1) * turn * 4 * .pi) }
        }
    }

    /// Clockwork moths in glass cases turn once when the plane comes in, then fold their wings.
    private func automata(_ w: Float) {
        let count = Int(w / 4)
        struct Figure { var body: Entity, wings: [Entity] }
        let figures = (0..<count).map { i -> Figure in
            let x = w * (Float(i) + 0.5) / Float(count)
            var frame = Blocks()
            for side in [-1, 1] as [Float] {
                frame.box(0.1, 2.6, 0.1, at: [side * 0.95, 0, 0], 0.45)
                frame.box(2, 0.1, 0.1, at: [0, side * 1.3, 0], 0.45)
            }
            _ = add(frame.entity(), x, 4.7)
            let wings = ([-1, 1] as [Float]).map { side -> Entity in
                var wing = Blocks()
                wing.box(0.85, 0.5, 0.04, at: [side * 0.42, 0.3, 0], 0.32, turn: .z(side * 0.5))
                wing.box(0.5, 0.36, 0.04, at: [side * 0.3, -0.18, 0], 0.22, turn: .z(-side * 0.6))
                wing.box(0.04, 0.4, 0.04, at: [side * 0.12, 0.62, 0], 0.5, turn: .z(-side * 0.4))
                return wing.entity()
            }
            let body = add(Props.group([Props.rod(0.9, 0.09, 0.5)] + wings), x, 4.7, Self.wall + 0.1)
            return Figure(body: body, wings: wings)
        }
        var since: Float = 0
        animate = { now in
            since = now.plane == nil ? 0 : since + now.dt
            for (i, f) in figures.enumerated() {
                let k = now.calm ? 1 : ease((since - Float(i) * 0.08) / 1.1)
                f.body.orientation = .y(k * 2 * .pi)
                for (j, wing) in f.wings.enumerated() { wing.orientation = .y((j == 0 ? -1 : 1) * k * 0.9) }
            }
        }
    }

    private func flywheels(_ w: Float) {
        let count = Int(w / 5.5)
        let wheels = (0..<count).map { i -> Entity in
            var wheel = Blocks()
            for k in 0..<28 {
                let q = simd_quatf.z(Float(k) / 28 * 2 * .pi)
                wheel.box(0.4, 0.24, 0.25, at: q.act([0, 1.7, 0]), 0.28, turn: q)
                if k.isMultiple(of: 7) { wheel.box(0.14, 1.7, 0.12, at: q.act([0, 0.85, 0]), 0.4, turn: q) }
            }
            return add(wheel.entity(), w * (Float(i) + 0.5) / Float(count), i.isMultiple(of: 2) ? 2.6 : 5.6)
        }
        var turn: Float = 0
        animate = { now in
            if !now.calm { turn += now.dt * 0.7 }
            for (i, e) in wheels.enumerated() { e.orientation = .z(i.isMultiple(of: 2) ? turn : -turn) }
        }
    }

    /// Nine stars, one for each room. Lighting the instrument joins them into a plane, and the first seed flies out with it.
    private func constellation(_ room: Room, _ w: Float) {
        let points: [SIMD2<Float>] = [[-1, 1.45], [-0.35, 1.15], [2.2, -0.1], [0.5, -0.4], [-0.6, -1.6], [-1.1, -1.6], [-0.5, -0.4], [-0.4, 0], [-1.5, 0.2]]
        // Left of the instrument, where its warm air does not bend the lines, and in front of the columns.
        let middle = SIMD2<Float>(Float(room.instrument?.x ?? room.width) - 2.9, 5.1), z: Float = -2.3
        let stars = points.map { p in add(Props.box(0.2, 0.2, 0.2, 1, glow: 4), middle.x + p.x, middle.y + p.y, z) }
        let lines = points.indices.map { i -> Entity in
            let a = points[i], b = points[(i + 1) % points.count], d = b - a
            let line = add(Props.box(length(d), 0.08, 0.08, 1, glow: 3), middle.x + (a.x + b.x) / 2, middle.y + (a.y + b.y) / 2, z)
            line.orientation = .z(atan2(d.y, d.x))
            line.isEnabled = false
            return line
        }
        let seed = add(IntroModel.seed(), middle.x - 2, 3, -1.5)
        seed.scale = .init(repeating: 1.5)
        var lit: Float = 0
        animate = { now in
            lit = now.isLit || now.passed ? lit + now.dt : 0
            for (i, e) in lines.enumerated() { e.isEnabled = lit > Float(i) * 0.09 }
            for (i, e) in stars.enumerated() { e.scale = .init(repeating: lit > Float(i) * 0.09 ? 1.5 : 1) }
            seed.isEnabled = lit > 0
            let k = now.calm ? 0.4 : lit
            seed.position = [middle.x - 2 + k * 2.6, 3 + k * 1.1, -1.5]
            seed.orientation = .z(-0.4)
        }
    }
}
