import AvioncitoCore
import CoreMotion
import UIKit
#if targetEnvironment(simulator)
import GameController
#endif

/// Tilting the phone is the only way to fly: left and right to steer, top edge away from you to dive.
@MainActor
final class Tilt {
    private let motion = CMMotionManager()
    /// How far the phone leans back when the player holds it at rest.
    private var neutral: Double?
    private let settings: Settings

    init(settings: Settings) { self.settings = settings }

    private static let deadZone = 0.03
    private static let diveAngle = 0.35

    func start() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1 / 60
        motion.startDeviceMotionUpdates()
    }

    func stop() { motion.stopDeviceMotionUpdates() }

    /// Takes the way the phone is held now as level flight.
    func calibrate() { neutral = nil }

    var controls: Controls {
        #if targetEnvironment(simulator)
        if let keys = GCKeyboard.coalesced?.keyboardInput {
            func down(_ code: GCKeyCode) -> Bool { keys.button(forKeyCode: code)?.isPressed ?? false }
            return Controls(lean: (down(.rightArrow) ? 1 : 0) - (down(.leftArrow) ? 1 : 0), dive: down(.downArrow))
        }
        #endif
        guard let g = motion.deviceMotion?.gravity else { return Controls() }
        let flipped = orientation == .landscapeLeft
        // Towards the right edge and the bottom edge of the screen, whichever way it is turned.
        let right = flipped ? g.y : -g.y, down = flipped ? g.x : -g.x
        let pitch = atan2(-g.z, down)
        let level = neutral ?? pitch
        neutral = level
        let push = max(abs(right) - Self.deadZone, 0) / (settings.tilt.fullLean - Self.deadZone)
        return Controls(lean: min(push, 1) * (right < 0 ? -1 : 1), dive: pitch - level > Self.diveAngle)
    }

    private var orientation: UIInterfaceOrientation {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return scene?.effectiveGeometry.interfaceOrientation ?? .landscapeRight
    }
}
