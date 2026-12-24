import AvioncitoCore
import RealityKit
import simd

/// Air made visible: fluff and streaks, stretched along their own speed.
@MainActor
final class Air {
    private struct Particle {
        var p: SIMD3<Float>
        var v = SIMD3<Float>.zero
        var life: Float = 1
        var radius: Float = 0.04
        var stretch: Float = 0.05
        var drag: Float = 0, fall: Float = 0, swirl: Float = 0, phase: Float = 0
        var age: Float = 0
    }
    let root = Entity()
    private var pool: [ModelEntity] = []
    private var particles: [Particle] = []
    private var shown = 0
    private var debt: Float = 0

    init(capacity: Int = 280) {
        let mesh = MeshResource.generateBox(size: 2, cornerRadius: 0.9), material = Shade.of(1, glow: 1.6)
        for _ in 0..<capacity {
            let e = ModelEntity(mesh: mesh, materials: [material])
            e.isEnabled = false
            pool.append(e)
            root.addChild(e)
        }
    }

    private func add(_ p: Particle) { if particles.count < pool.count { particles.append(p) } }
    private func random(_ a: Float, _ b: Float) -> Float { .random(in: a...b) }

    /// A fast sideways gust: long streaks that curl, with fluff tumbling in between.
    /// It blows behind the plane, which must stay readable.
    func gust(x: Float, y: Float, spread: Float, count: Int = 46) {
        for i in 0..<count {
            let line = i % 3 > 0, k = random(0, 1)
            add(Particle(p: [x - random(0, 5), y + random(-0.5, 0.5) * spread, random(-2.6, -0.5)], v: [9 + k * 7, 0, 0], life: 0.9 + k * 0.7,
                         radius: line ? 0.022 : 0.06 + k * 0.04, stretch: line ? 0.13 : 0.03, drag: 0.7, swirl: 1.5 + k * 3, phase: k * 6))
        }
    }

    /// Splinters flying in every direction.
    func burst(x: Float, y: Float) {
        for _ in 0..<60 {
            let a = random(0, 2 * .pi), b = random(-1, 1), speed = random(1.5, 6.5), c = sqrt(1 - b * b)
            add(Particle(p: [x, y, 0], v: [cos(a) * c * speed, b * speed + 1, sin(a) * c * speed], life: random(0.9, 1.9), radius: random(0.03, 0.08),
                         stretch: 0.06, drag: 2.4, fall: 0.8, swirl: 0.6, phase: a))
        }
    }

    func rise(_ lift: Room.Lift, x: Float, dt: Float) {
        let gentle = lift.kind == .lamp || lift.kind == .candle
        debt += dt * (gentle ? 5 : 15)
        while debt > 1 {
            debt -= 1
            let k = random(0, 1), line = k > 0.45, speed = Float(lift.strength) * (0.8 + k * 0.7), w = Float(lift.width) * 0.45
            add(Particle(p: [x + random(-w, w), Float(lift.bottom) + 0.8, random(-0.6, 0.6)], v: [0, speed, 0], life: max(Float(lift.top - lift.bottom) - 0.8, 0) / speed,
                         radius: line ? 0.024 : 0.05, stretch: line ? 0.16 : 0.02, swirl: 0.9, phase: k * 40))
        }
    }

    /// Dust that is always in the air.
    func dust(around x: Float, dt: Float) {
        guard random(0, 1) < dt * 9 else { return }
        add(Particle(p: [x + random(-5.6, 8.4), random(0, 8.5), random(-2, 3)], v: [0.4, 0.1, 0], life: 5, radius: 0.022, stretch: 0, swirl: 0.25, phase: random(0, 6)))
    }

    func update(_ dt: Float) {
        for i in particles.indices { particles[i].age += dt }
        particles.removeAll { $0.age >= $0.life }
        for i in particles.indices {
            var q = particles[i]
            let slow = exp(-q.drag * dt), w = q.swirl * cos(q.age * 7 + q.phase), sideways = q.v.x > 4
            q.v = [q.v.x * slow, q.v.y * slow - q.fall * dt, q.v.z * slow]
            let v = q.v + (sideways ? [0, w, w * 0.4] : [w, 0, w * 0.4])
            q.p += v * dt
            particles[i] = q
            let speed = max(length(v), 0.001), fade = min(1, q.age * 8, (q.life - q.age) * 4), e = pool[i]
            e.transform = Transform(scale: [q.radius * fade, (q.radius + speed * q.stretch * 0.5) * fade, q.radius * fade],
                                    rotation: simd_quatf(from: [0, 1, 0], to: v / speed), translation: q.p)
            if i >= shown { e.isEnabled = true }
        }
        if particles.count < shown { for i in particles.count..<shown { pool[i].isEnabled = false } }
        shown = particles.count
    }
}
