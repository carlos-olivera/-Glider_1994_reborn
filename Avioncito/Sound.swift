import AVFoundation
import AvioncitoCore
import UIKit

/// Plays the 8-bit effects and music, and the taps that go with them.
@MainActor
final class Sound {
    private var players: [String: AVAudioPlayer] = [:]
    private var track: String?
    private var lastTrack: String?
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)

    private let settings: Settings

    init(settings: Settings) {
        self.settings = settings
        // Ambient follows the silent switch and leaves other audio playing.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        for name in ["gust", "bellows", "dew", "spark", "instrument", "crash", "exit", "zap", "music-title", "music-flight"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { continue }
            players[name] = try? AVAudioPlayer(contentsOf: url)
            players[name]?.prepareToPlay()
        }
    }

    /// Call every frame with the tune that should be heard. A tune that was held carries on from where it was.
    func music(_ name: String?) {
        let wanted = settings.music ? name : nil
        guard wanted != track else { return }
        if let track { players[track]?.pause() }
        if let wanted, wanted != lastTrack { players[wanted]?.currentTime = 0 }
        track = wanted
        guard let wanted, let player = players[wanted] else { return }
        lastTrack = wanted
        player.numberOfLoops = -1
        player.volume = 0.4
        player.play()
    }

    func play(_ name: String, volume: Float = 0.5) {
        guard settings.effects, let player = players[name] else { return }
        player.volume = volume
        player.currentTime = 0
        player.play()
    }

    private func tap(_ generator: UIImpactFeedbackGenerator, _ strength: CGFloat = 1) {
        if settings.vibration { generator.impactOccurred(intensity: strength) }
    }

    func react(to event: Flight.Event) {
        switch event {
        case .gust: play("gust", volume: 0.25); tap(light, 0.5)
        case .dew: play("dew"); tap(light)
        case .spark: play("spark"); tap(light)
        case .instrumentLit: play("instrument"); tap(heavy, 0.6)
        case .crashed: play("crash", volume: 0.7); tap(heavy)
        case .escaped: play("exit"); tap(light)
        }
    }
}
