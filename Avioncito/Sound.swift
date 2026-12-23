import AVFoundation
import AvioncitoCore
import UIKit

/// Plays the 8-bit effects and music, and the taps that go with them.
@MainActor
final class Sound {
    private var players: [String: AVAudioPlayer] = [:]
    private var track: String?
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)

    init() {
        // Ambient follows the silent switch and leaves other audio playing.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        for name in ["gust", "bellows", "dew", "spark", "instrument", "crash", "exit", "zap", "music-title", "music-flight"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { continue }
            players[name] = try? AVAudioPlayer(contentsOf: url)
            players[name]?.prepareToPlay()
        }
    }

    func music(_ name: String?) {
        guard name != track else { return }
        if let track { players[track]?.stop() }
        track = name
        guard let name, let player = players[name] else { return }
        player.numberOfLoops = -1
        player.volume = 0.4
        player.currentTime = 0
        player.play()
    }

    func play(_ name: String, volume: Float = 0.5) {
        guard let player = players[name] else { return }
        player.volume = volume
        player.currentTime = 0
        player.play()
    }

    func react(to event: Flight.Event) {
        switch event {
        case .gust: play("gust", volume: 0.25); light.impactOccurred(intensity: 0.5)
        case .dew: play("dew"); light.impactOccurred()
        case .spark: play("spark"); light.impactOccurred()
        case .instrumentLit: play("instrument"); heavy.impactOccurred(intensity: 0.6)
        case .crashed: play("crash", volume: 0.7); heavy.impactOccurred()
        case .escaped: play("exit"); light.impactOccurred()
        }
    }
}
