import Foundation
import Observation

/// What the player can change in the menu. Kept between runs of the app.
@MainActor @Observable
final class Settings {
    enum TiltFeel: String, CaseIterable {
        case gentle, normal, quick

        /// How far to tilt for full speed, as a share of gravity. 0.36 is about 21 degrees.
        var fullLean: Double {
            switch self {
            case .gentle: 0.5
            case .normal: 0.36
            case .quick: 0.24
            }
        }

        var next: TiltFeel {
            let all = Self.allCases
            return all[(all.firstIndex(of: self)! + 1) % all.count]
        }
    }

    var music = stored("music") { didSet { UserDefaults.standard.set(music, forKey: "music") } }
    var effects = stored("effects") { didSet { UserDefaults.standard.set(effects, forKey: "effects") } }
    var vibration = stored("vibration") { didSet { UserDefaults.standard.set(vibration, forKey: "vibration") } }
    var shake = stored("shake") { didSet { UserDefaults.standard.set(shake, forKey: "shake") } }
    /// Keeps the scenery behind the flight still.
    var calmBackground = UserDefaults.standard.bool(forKey: "calmBackground") { didSet { UserDefaults.standard.set(calmBackground, forKey: "calmBackground") } }
    /// The player has already flown through the steering lesson.
    var knowsSteering = UserDefaults.standard.bool(forKey: "knowsSteering") { didSet { UserDefaults.standard.set(knowsSteering, forKey: "knowsSteering") } }
    var tilt = UserDefaults.standard.string(forKey: "tilt").flatMap(TiltFeel.init) ?? .normal {
        didSet { UserDefaults.standard.set(tilt.rawValue, forKey: "tilt") }
    }

    /// Everything is on until the player turns it off.
    private static func stored(_ key: String) -> Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }
}
