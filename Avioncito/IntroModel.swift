import RealityKit
import simd

/// The opening shot: the camera drops through a dome, a gust strips a dandelion and lifts the title.
@MainActor
final class IntroModel {
    static let gustTime: Float = 3.4
    static let length = 9.0

    struct Shot { var eye: SIMD3<Float>, target: SIMD3<Float>, wind: Float }

    let root = Entity()
    private struct Seed { var entity: Entity, home: SIMD3<Float>, turn: simd_quatf, delay: Float }
    private var seeds: [Seed] = []
    private var gears: [Entity] = []
    private let stem = Props.group([Props.rod(3, 0.07, at: [0, 1.5, 0], 0.7), Props.ball(0.26, at: [0, 3, 0], 0.3)])
    private let title: Entity
    private let hero = Props.plane()

    init() {
        title = Self.word("AVIONCITO", size: 1.28)
        var dome = Blocks()
        for i in 0..<16 {
            let around = simd_quatf.y(Float(i) / 16 * 2 * .pi)
            for j in 0..<5 {
                let a = (Float(j) + 0.5) / 5 * .pi / 2
                dome.box(0.45, 3.9, 0.5, at: around.act([0, sin(a) * 12, -cos(a) * 12]), 0.5, turn: around * .x(a))
            }
        }
        for k in 0..<60 {
            let a = Float(k) * 2.4, y = 0.15 + Float(k * 17 % 60) / 70, r = 15 * sqrt(max(1 - y * y, 0)), size: Float = k.isMultiple(of: 4) ? 0.24 : 0.14
            dome.box(size, size, size, at: [cos(a) * r, y * 15, sin(a) * r], 1, glow: 3)
        }
        root.addChild(Props.rod(0.3, 14, at: [0, -0.15, 0], 0.6))
        root.addChild(dome.entity())
        for (r, p) in [(1.6, [-3.6, 7.6, 4.2]), (2, [3.4, 8.6, 3]), (2.4, [0.2, 10, 0.8])] as [(Float, SIMD3<Float>)] {
            let g = Props.gear(r, teeth: 14)
            g.position = p
            gears.append(g)
            root.addChild(g)
        }
        root.addChild(stem)
        root.addChild(title)
        let model = Self.seed(), count = 70
        for i in 0..<count {
            let y = 1 - 2 * (Float(i) + 0.5) / Float(count), a = Float(i) * 2.39996, k = sqrt(1 - y * y)
            let out = SIMD3<Float>(cos(a) * k, y, sin(a) * k), e = model.clone(recursive: true)
            e.scale = .init(repeating: 1.4)
            root.addChild(e)
            seeds.append(Seed(entity: e, home: out * 0.78 + [0, 3, 0], turn: simd_quatf(from: [0, 1, 0], to: out), delay: Float(i * 29 % count) / Float(count)))
        }
        hero.root.scale = .init(repeating: 2.1)
        root.addChild(hero.root)
    }

    /// A dandelion seed as one small mesh, because there are seventy of them.
    private static func seed() -> Entity {
        var b = Blocks()
        b.box(0.036, 0.4, 0.036, at: [0, -0.12, 0], 1, glow: 0.9)
        b.box(0.1, 0.22, 0.1, at: [0, -0.36, 0], 0.2)
        for (count, tilt) in [(11, 1.2), (6, 0.55)] as [(Int, Float)] {
            for i in 0..<count {
                let q = simd_quatf.y(Float(i) / Float(count) * 2 * .pi + tilt) * .z(tilt)
                b.box(0.022, 0.32, 0.022, at: q.act([0, 0.16, 0]) + [0, 0.07, 0], 1, glow: 0.9, turn: q)
                b.box(0.06, 0.06, 0.06, at: q.act([0, 0.32, 0]) + [0, 0.07, 0], 1, glow: 0.9, turn: q)
            }
        }
        return b.entity()
    }

    /// The title as solid strokes, drawn for this game.
    private static func word(_ text: String, size: Float) -> Entity {
        let strokes: [Character: [SIMD4<Float>]] = [
            "V": [[-0.5, 1, 0, 0], [0, 0, 0.5, 1]], "I": [[0, 0, 0, 1]],
            "A": [[-0.5, 0, 0, 1], [0, 1, 0.5, 0], [-0.28, 0.36, 0.28, 0.36]],
            "N": [[-0.42, 0, -0.42, 1], [-0.42, 1, 0.42, 0], [0.42, 0, 0.42, 1]], "T": [[-0.42, 1, 0.42, 1], [0, 1, 0, 0]],
            "O": ring(open: 0), "C": ring(open: 0.85),
        ]
        func width(_ c: Character) -> Float { c == "I" ? 0.55 : c == "C" ? 1.02 : 1.25 }
        var b = Blocks(), x = -text.map(width).reduce(0, +) / 2
        for c in text {
            for s in strokes[c] ?? [] {
                let dx = s.z - s.x, dy = s.w - s.y
                b.box(hypot(dx, dy) + 0.18, 0.18, 0.6, at: [x + width(c) / 2 + (s.x + s.z) / 2, (s.y + s.w) / 2, 0], 0.95, turn: .z(atan2(dy, dx)))
            }
            x += width(c)
        }
        let e = b.entity()
        e.scale = .init(repeating: size)
        return e
    }

    private static func ring(open: Float) -> [SIMD4<Float>] {
        let n = 14, sweep = 2 * (Float.pi - open)
        func point(_ i: Int) -> SIMD2<Float> {
            let a = open + sweep * Float(i) / Float(n)
            return [cos(a) * 0.45, 0.5 + sin(a) * 0.5]
        }
        return (0..<n).map { i in SIMD4(point(i).x, point(i).y, point(i + 1).x, point(i + 1).y) }
    }

    func update(_ t: Float, calm: Bool) -> Shot {
        let gust = Self.gustTime, since = t - gust
        // The bare stem gives way to the wind, and the word lying on the floor is lifted by it.
        stem.orientation = .z(-1.5 * ease((since - 1.2) / 1.4))
        let rise = ease((since - 0.5) / 1.5)
        title.orientation = .x(-.pi / 2 * (1 - rise))
        title.position = [0, 0.1 + 2 * rise, -5]
        for (i, g) in gears.enumerated() { g.orientation = .z(t * (i.isMultiple(of: 2) ? 0.35 : -0.28)) }
        for s in seeds {
            let k = max(since - s.delay * 1.6, 0), far = k * min(k, 1.4), sway = min(k, 1) * 0.25, d = s.delay
            s.entity.isEnabled = k < 6
            s.entity.position = s.home + [(1.5 + d * 2.4) * far + sin(k * 2 + d * 20) * sway,
                                          (0.35 + sin(d * 40) * 0.5) * far + cos(k * 1.6 + d * 30) * sway, (2.1 - d * 2.6) * far]
            s.entity.orientation = simd_slerp(s.turn, .z(sin(k + d * 9) * 0.5), min(k / 1.2, 1))
        }
        // The little plane rides the gust, loops once and settles above the title.
        let h = ease((since - 0.3) / 3.4), loop = h * 2 * .pi, bob = sin(t * 1.7) * 0.12
        hero.root.isEnabled = since > 0.2
        hero.root.position = [-8 + 10.6 * h + sin(loop) * 1.6, 4.9 + (1 - cos(loop)) * 0.9 + bob, 2.4 - 7.2 * h]
        hero.root.orientation = .y(-0.3) * .z(sin(loop) * 0.8 + bob) * .x(0.3 + sin(t * 1.3) * 0.12)
        hero.propeller.orientation = .x(t * 30)

        let a = calm ? 1 : ease(t / gust), b = calm ? 1 : ease(since / 3.6)
        var eye = simd_mix([-1.5, 10.8, 9.5], [-1.2, 3.3, 4.2], .init(repeating: a))
        eye = simd_mix(eye, [0.4, 3.2, 6.8], .init(repeating: b))
        if !calm { eye.x += sin(t * 0.4) * 0.35 }
        return Shot(eye: eye, target: simd_mix([0, 3, 0], [0, 2.8, -5], .init(repeating: b)), wind: since > 0 ? max(1 - since / 1.6, 0) : 0)
    }
}
