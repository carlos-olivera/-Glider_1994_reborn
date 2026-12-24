import Foundation

/// Camera shake: hits add trauma, trauma fades, and the shake grows with its square.
public struct Shake: Sendable {
    public struct Offset: Equatable, Sendable {
        public var x = 0.0, y = 0.0, roll = 0.0
    }
    public private(set) var trauma = 0.0
    /// 0 turns shaking off.
    public var intensity: Double
    private var time = 0.0

    public init(intensity: Double = 1) { self.intensity = intensity }

    public mutating func hit(_ amount: Double) { trauma = min(trauma + amount, 1) }

    public mutating func advance(by dt: Double) -> Offset {
        time += dt
        trauma = max(trauma - dt * 1.4, 0)
        let power = trauma * trauma * intensity
        return Offset(x: wave(37, 23.1) * power * 0.35,
                      y: wave(41, 29.7) * power * 0.35,
                      roll: wave(31, 19.3) * power * 0.05)
    }

    private func wave(_ a: Double, _ b: Double) -> Double {
        (sin(time * a) + sin(time * b + 1.7)) / 2
    }
}
