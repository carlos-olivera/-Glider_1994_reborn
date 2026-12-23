import AvioncitoCore
import Foundation
import Observation

/// What the screen shows, and the bridge between tilt, rules, sound and the 3D stage.
@MainActor @Observable
final class Game {
    enum Phase: Equatable { case intro, title, playing, paused, lost, won }

    private(set) var phase = Phase.intro
    private(set) var session: Session
    /// Changes when a new run starts, so that the stage knows to rebuild.
    private(set) var runNumber = 0
    var shakeEnabled: Bool {
        didSet { UserDefaults.standard.set(!shakeEnabled, forKey: "shakeOff") }
    }
    @ObservationIgnored private(set) var introTime = 0.0
    @ObservationIgnored private let tilt = Tilt()
    @ObservationIgnored private let sound = Sound()
    /// Set by launch argument `-demo <room>`, to capture screenshots and check rooms by eye.
    @ObservationIgnored private var pilot: Pilot?
    @ObservationIgnored private var restTime = 0.0
    @ObservationIgnored private var levelTime = 0.0
    @ObservationIgnored private var arcWasLive = false

    init() {
        let rooms: [Room]
        do { rooms = try RoomLibrary.load() } catch { fatalError("rooms.json is missing or invalid: \(error)") }
        shakeEnabled = !UserDefaults.standard.bool(forKey: "shakeOff")
        let demo = UserDefaults.standard.string(forKey: "demo").flatMap(Int.init)
        let first = demo.flatMap { rooms.indices.contains($0) ? $0 : nil }
        session = Session(rooms: rooms, startAt: first ?? 0)
        if first != nil {
            pilot = Pilot()
            phase = .playing
        }
        tilt.start()
    }

    /// One frame. Returns what happened so that the stage can react.
    func advance(by dt: Double) -> [Flight.Event] {
        switch phase {
        case .intro, .title:
            advanceIntro(by: dt)
            return []
        case .playing:
            return advanceFlight(by: dt)
        case .paused, .lost, .won:
            return []
        }
    }

    private func advanceIntro(by dt: Double) {
        let gust = Double(IntroModel.gustTime), before = introTime
        introTime += dt
        sound.music("music-title")
        if before < gust, introTime >= gust { sound.play("gust") }
        if phase == .intro {
            if introTime >= IntroModel.length { showTitle() }
            return
        }
        // Holding the phone level and then tilting it takes off, with no need to touch the screen.
        let lean = abs(tilt.controls.lean)
        if lean < 0.2 { levelTime += dt }
        if levelTime > 0.4, lean > 0.7 { takeOff() }
    }

    private func showTitle() {
        introTime = max(introTime, IntroModel.length)
        levelTime = 0
        phase = .title
    }

    private func advanceFlight(by dt: Double) -> [Flight.Event] {
        sound.music("music-flight")
        if session.flight.status == .crashed {
            restTime += dt
            guard restTime > 1.1 else { return [] }
            restTime = 0
            session.proceed()
            tilt.calibrate()
            if pilot != nil { pilot = Pilot() }
            return []
        }
        let controls = pilot?.controls(for: session.flight) ?? tilt.controls
        let events = session.advance(by: dt, controls: controls)
        events.forEach(sound.react)
        soundTheArc()
        if session.flight.status == .escaped {
            // The next room starts in the same frame: no cut and no pause.
            session.proceed()
            if pilot != nil { pilot = Pilot() }
        }
        if session.isWon { phase = .won } else if session.lives == 0 { phase = .lost }
        return events
    }

    private func soundTheArc() {
        let flight = session.flight
        let live = flight.room.obstacles.contains { $0.kind == .arc && $0.isLive(at: flight.time) }
        if live, !arcWasLive { sound.play("zap", volume: 0.3) }
        arcWasLive = live
    }

    private func takeOff() {
        session = Session(rooms: session.rooms)
        runNumber += 1
        restTime = 0
        tilt.calibrate()
        phase = .playing
    }

    func tap() {
        switch phase {
        case .intro: showTitle()
        case .title, .lost, .won: takeOff()
        case .paused:
            tilt.calibrate()
            phase = .playing
        case .playing: break
        }
    }

    func pause() {
        guard phase == .playing else { return }
        phase = .paused
        sound.music(nil)
    }
}
