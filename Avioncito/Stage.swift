import AvioncitoCore
import Foundation
import RealityKit
import simd

/// The 3D world: intro, the endless row of rooms, light and camera.
@MainActor
final class Stage {
    let root = Entity()
    let dots = DotEffect()

    private let camera = PerspectiveCamera()
    private let sun = DirectionalLight()
    private let lamps = (0..<4).map { _ in PointLight() }
    private let intro = IntroModel()
    private let world = Entity()
    private let air = Air()
    private let hero = Props.plane()
    private let end: Entity
    /// The night sky past the last exit.
    private let outside: Entity
    private var parts: [RoomModel] = []
    private var index = 0
    private var left: Float = 0
    private var heading: Float = 0, lean: Float = 0, wind: Float = 0
    private var eye = SIMD3<Float>(5.2, 5, 10)
    private var clock: Float = 0
    private var shake = Shake()
    private var introGusted = false
    private var run = -1
    private var lastCamera: float4x4?

    /// How much of the flight plane an iPhone's wide screen shows per metre of distance.
    private static let viewWidthPerMetre: Float = 1.8
    /// Far enough to see a room from its floor to its ceiling, with space above it for the score and the menu.
    private static let eyeDistance: Float = 12

    init() {
        camera.camera.fieldOfViewInDegrees = 45
        camera.camera.fieldOfViewOrientation = .vertical
        camera.camera.near = 0.3
        camera.camera.far = 60
        sun.light.intensity = 1400
        sun.shadow = .init(maximumDistance: 26, depthBias: 2)
        end = Props.box(0.3, 9, 5, at: [-0.15, 4.5, -1], 0.45)
        var stars = Blocks()
        for i in 0..<50 {
            let size: Float = i.isMultiple(of: 5) ? 0.16 : 0.08
            stars.box(size, size, size, at: [0.8 + Float(i * 37 % 50) * 0.16, 0.4 + Float(i * 23 % 50) * 0.18, -4.4 - Float(i % 3)], 1, glow: 3)
        }
        outside = stars.entity()
        hero.root.scale = .init(repeating: 1.6)
        for lamp in lamps { lamp.light.attenuationRadius = 9 }
        ([camera, sun, intro.root, world, air.root] + lamps).forEach { root.addChild($0) }
        world.addChild(end)
        world.addChild(outside)
        world.addChild(hero.root)
        world.isEnabled = false
    }

    // MARK: Frame

    func update(game: Game, events: [Flight.Event], dt: TimeInterval, calm: Bool) {
        let dt = Float(min(dt, 0.05))
        clock += dt
        shake.intensity = game.settings.shake && !calm ? 1 : 0
        let showIntro = game.phase == .intro || game.phase == .title
        intro.root.isEnabled = showIntro
        world.isEnabled = !showIntro
        var look = DotEffect.Look()
        look.motionStrength = calm ? 0 : 0.8
        look.clock = clock
        if showIntro {
            show(intro: Float(game.introTime), dt: dt, calm: calm, look: &look)
        } else {
            if run != game.runNumber {
                run = game.runNumber
                start(game.session)
            }
            react(events, game.session)
            fly(game.session.flight, dt: game.phase == .paused ? 0 : dt, calm: calm || game.settings.calmBackground, look: &look)
        }
        applyShake(dt)
        look.camera = camera.transformMatrix(relativeTo: nil)
        look.previousCamera = lastCamera ?? look.camera
        lastCamera = look.camera
        dots.set(look)
    }

    private func applyShake(_ dt: Float) {
        let s = shake.advance(by: Double(dt))
        camera.position += camera.orientation.act([Float(s.x), Float(s.y), 0])
        camera.orientation *= .z(Float(s.roll))
    }

    private func show(intro t: Float, dt: Float, calm: Bool, look: inout DotEffect.Look) {
        if t > IntroModel.gustTime, !introGusted {
            introGusted = true
            air.gust(x: -4, y: 3, spread: 5, count: 70)
            shake.hit(0.7)
        }
        air.update(dt)
        let shot = intro.update(t, calm: calm)
        camera.look(at: shot.target, from: shot.eye, relativeTo: nil)
        sun.look(at: [0, 1, -3], from: [-7, 11, 8], relativeTo: nil)
        light(0, at: [2.5, 4.6, 3.5], power: min(t / 0.9, 1) * 4 * (1 + 0.06 * sin(t * 17) * sin(t * 5.3)))
        for i in 1..<lamps.count { light(i, at: .zero, power: 0) }
        look.focusDistance = distance(shot.eye, shot.target)
        look.focusStrength = 1
        look.wind = shot.wind
    }

    // MARK: Rooms

    /// Builds the row for a new run.
    private func start(_ session: Session) {
        parts.forEach { $0.root.removeFromParent() }
        parts = session.rooms.map(RoomModel.init)
        parts.forEach { world.addChild($0.root) }
        var x: Float = 0
        for (i, part) in parts.enumerated() {
            if i == session.roomIndex { left = x }
            part.root.position.x = x
            part.passed = i < session.roomIndex
            x += Float(part.room.width)
        }
        outside.position.x = x
        index = session.roomIndex
        showNeighbours()
        eye = [left + 9.4, 4.8, Self.eyeDistance]
        heading = 0
        wind = 1
        lastCamera = nil
        air.gust(x: left, y: 5, spread: 5)
    }

    /// Only the current room and the ones on both sides are ever drawn.
    private func showNeighbours() {
        for (i, part) in parts.enumerated() { part.root.isEnabled = abs(i - index) <= 1 }
    }

    private func react(_ events: [Flight.Event], _ session: Session) {
        for event in events {
            switch event {
            case .crashed:
                let p = session.flight.position
                air.burst(x: left + Float(p.x), y: Float(p.y))
                shake.hit(0.95)
            case .escaped:
                shake.hit(0.15)
                guard session.roomIndex != index else { break }
                parts[index].passed = true
                left += Float(parts[index].room.width)
                index = session.roomIndex
                showNeighbours()
                wind = 1
                air.gust(x: left, y: 5, spread: 4)
            case .instrumentLit: shake.hit(0.45)
            case .gust: shake.hit(0.2)
            case .dew, .spark: break
            }
        }
    }

    private func light(_ i: Int, at p: SIMD3<Float>, power: Float) {
        lamps[i].position = p
        lamps[i].light.intensity = power * 6_000
    }

    private func fly(_ f: Flight, dt: Float, calm: Bool, look: inout DotEffect.Look) {
        let x = left + Float(f.position.x), y = Float(f.position.y), vx = Float(f.velocity.x), vy = Float(f.velocity.y)
        for i in max(index - 1, 0)...min(index + 1, parts.count - 1) {
            let current = i == index
            parts[i].update(current ? f : nil, time: current ? f.time : Double(clock), clock: clock, dt: dt, calm: calm)
        }
        lightRoom(f, x: x, dt: dt)
        sun.look(at: [x + 2, 1, -2], from: [x - 5, 11, 9], relativeTo: nil)
        air.dust(around: x, dt: dt)
        air.update(dt)
        wind = max(wind - dt * 1.6, 0)
        look.wind = wind

        lean += (-0.16 * vx - lean) * min(dt * 6, 1)
        // Turns to face where it flies, and noses up or down with the air.
        let goal: Float = vx < -0.4 ? .pi : vx > 0.4 ? 0 : heading > 1.6 ? .pi : 0
        heading += (goal - heading) * min(dt * 7, 1)
        hero.root.position = [x, y, 0]
        hero.root.orientation = .y(heading - 0.22) * .z(min(max(vy * 0.13, -0.7), 0.45)) * .x(0.3 + lean * 0.5 + wind * 0.5 * sin(clock * 14))
        hero.propeller.orientation *= .x(dt * (12 + 9 * abs(vx)))
        hero.root.isEnabled = f.status != .crashed

        let middle = Float(f.room.height) / 2
        var want = SIMD3<Float>(x + vx * 0.55 + 0.6, middle + 0.3 + min(max((y - middle) * 0.1, -0.15), 0.15), Self.eyeDistance + hypot(vx, vy) * 0.1)
        // Keeps the ends of the row at the edges of a wide screen, not in the middle of it.
        let reach = want.z * Self.viewWidthPerMetre / 2, width = parts.reduce(0) { $0 + Float($1.room.width) }
        let inside = reach...max(width - reach, reach)
        want.x = min(max(want.x, inside.lowerBound), inside.upperBound)
        eye += (want - eye) * min(dt * 2.6, 1)
        let aim = min(max(eye.x * 0.75 + x * 0.25, inside.lowerBound), inside.upperBound)
        camera.look(at: [aim, eye.y - 0.1, 0], from: eye, relativeTo: nil)
        look.focusDistance = distance(eye, hero.root.position)
        look.focusStrength = 0.7
        if let l = f.room.lifts.first(where: { abs(f.position.x - $0.x) < $0.width * 1.5 && $0.isBlowing(at: f.time) }) {
            look.column = [left + Float(l.x), Float(l.width) / 2, Float(l.top), 1]
            look.hot = l.kind == .lamp || l.kind == .candle ? 1 : 0
        }
    }

    /// The four lights go to whatever burns nearest. An electric arc always wins one.
    private func lightRoom(_ f: Flight, x: Float, dt: Float) {
        struct Source { var rank: Float, p: SIMD3<Float>, power: Float }
        var sources: [Source] = []
        for i in max(index - 1, 0)...min(index + 1, parts.count - 1) {
            let room = parts[i].room, at = parts[i].root.position.x, time = i == index ? f.time : Double(clock)
            for l in room.lifts {
                let lx = at + Float(l.x), away = abs(lx - x)
                if l.kind == .lamp { sources.append(.init(rank: away, p: [lx, 1.2, 0.9], power: 1)) }
                if away < 12, l.isBlowing(at: time) { air.rise(l, x: lx, dt: dt) }
            }
            for o in room.obstacles {
                let p = SIMD3<Float>(at + Float(o.x), Float(o.y), 0.9)
                if o.kind == .candle { sources.append(.init(rank: abs(p.x - x), p: p + [0, Float(o.height) / 2, 0], power: 1 + 0.12 * sin(clock * 17) * sin(clock * 5.3))) }
                if o.kind == .arc, i == index, o.isLive(at: time) { sources.append(.init(rank: -1, p: p, power: 1.5 + 1.7 * abs(sin(clock * 47)))) }
            }
        }
        if f.instrumentLit, let p = f.room.instrument { sources.append(.init(rank: 0, p: [left + Float(p.x), Float(p.y) + 0.4, 0.9], power: 2.3)) }
        sources.sort { $0.rank < $1.rank }
        for i in lamps.indices {
            if i < sources.count { light(i, at: sources[i].p, power: sources[i].power) } else { light(i, at: .zero, power: 0) }
        }
    }
}
