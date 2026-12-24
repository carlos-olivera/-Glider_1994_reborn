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
    let settings: Settings
    /// The options are open over the title. In flight, `paused` shows them.
    private(set) var titleMenuIsOpen = false
    /// What is wrong with the player's level file. Empty when it can be flown.
    private(set) var levelProblems: [String] = []
    private(set) var usesOwnLevels = false
    /// The room where the next run starts, to try one room without flying the ones before.
    private(set) var firstRoom = 0
    @ObservationIgnored private var rooms: [Room]
    @ObservationIgnored private(set) var introTime = 0.0
    @ObservationIgnored private let tilt: Tilt
    @ObservationIgnored private let sound: Sound
    /// Set by launch argument `-demo <room>`, to capture screenshots and check rooms by eye.
    @ObservationIgnored private var pilot: Pilot?
    @ObservationIgnored private var restTime = 0.0
    @ObservationIgnored private var levelTime = 0.0
    /// The hint on the screen, how often to show it again, and how far the phone leans for it.
    private(set) var hint: Guide.Hint?
    private(set) var hintReplays = 0
    private(set) var lean = 0.0
    @ObservationIgnored private var guide: Guide
    @ObservationIgnored private var cues: [Room.Obstacle.Cue] = []
    @ObservationIgnored private var bellowsWereBlowing = false

    init() {
        let rooms = Levels.builtIn()
        Levels.shareOriginal()
        self.rooms = rooms
        let settings = Settings()
        self.settings = settings
        guide = Guide(teachSteering: !settings.knowsSteering)
        tilt = Tilt(settings: settings)
        sound = Sound(settings: settings)
        let demo = UserDefaults.standard.string(forKey: "demo").flatMap(Int.init)
        let first = demo.flatMap { rooms.indices.contains($0) ? $0 : nil }
        session = Session(rooms: rooms, startAt: first ?? 0)
        if first != nil {
            pilot = Pilot()
            phase = .playing
        }
        tilt.start()
        if first == nil { reloadLevels() }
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
        guard !titleMenuIsOpen, levelProblems.isEmpty else { return levelTime = 0 }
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
        soundTheHazards()
        if guide.advance(by: dt, controls: controls, session: session) { sound.confirm() }
        if guide.hasLearned, !settings.knowsSteering, pilot == nil { settings.knowsSteering = true }
        show(guide, controls)
        if session.flight.status == .escaped {
            // The next room starts in the same frame: no cut and no pause.
            session.proceed()
            if pilot != nil { pilot = Pilot() }
        }
        if session.isWon { phase = .won } else if session.lives == 0 { phase = .lost }
        if phase != .playing { hushHazards() }
        return events
    }

    /// Changes only what is different, so that the overlay is not drawn again for nothing.
    private func show(_ guide: Guide, _ controls: Controls) {
        if hint != guide.hint { hint = guide.hint }
        if hintReplays != guide.replays { hintReplays = guide.replays }
        let rounded = (controls.lean * 20).rounded() / 20
        if hint != nil, lean != rounded { lean = rounded }
    }

    /// Every coil hums while it hurts, and each of the first two in a room has its own pitch.
    private func soundTheHazards() {
        let flight = session.flight, arcs = flight.room.obstacles.filter { $0.kind == .arc }
        let now = arcs.map { $0.cue(at: flight.time) }
        if cues.count != now.count { cues = Array(repeating: .quiet, count: now.count) }
        for voice in 1...2 {
            let i = voice - 1
            guard flight.status == .flying, arcs.indices.contains(i) else { sound.loop("hum-\(voice)", volume: 0); continue }
            let near = Float(max(0, 1 - abs(arcs[i].x - flight.position.x) / 10))
            sound.loop("hum-\(voice)", volume: now[i] == .live ? near * 0.22 : 0)
            guard near > 0 else { continue }
            switch (cues[i], now[i]) {
            case (.live, .ending): sound.play("fade-\(voice)", volume: near * 0.4)
            case (.quiet, .charging): sound.play("charge-\(voice)", volume: near * 0.35)
            case (.charging, .live): sound.play("zap", volume: near * 0.35)
            default: break
            }
        }
        cues = now
        let blowing = flight.room.lifts.contains { $0.kind == .bellows && abs($0.x - flight.position.x) < 7 && $0.isBlowing(at: flight.time) }
        if blowing, !bellowsWereBlowing { sound.play("bellows", volume: 0.35) }
        bellowsWereBlowing = blowing
    }

    private func hushHazards() {
        sound.loop("hum-1", volume: 0)
        sound.loop("hum-2", volume: 0)
    }

    private func takeOff() {
        reloadLevels()
        guard levelProblems.isEmpty else { return showTitle() }
        fly()
    }

    /// Reads the player's level file again, or the built-in levels if there is none.
    private func reloadLevels() {
        do {
            rooms = try Levels.load()
            usesOwnLevels = Levels.hasOwnFile
            levelProblems = []
        } catch let error as LevelFile.Invalid {
            levelProblems = error.problems
        } catch {
            levelProblems = ["Cannot read \(Levels.fileName): \(error.localizedDescription)"]
        }
        if !rooms.indices.contains(firstRoom) { firstRoom = 0 }
    }

    private func fly(practice room: Int? = nil) {
        titleMenuIsOpen = false
        session = Session(rooms: rooms, startAt: room ?? firstRoom, practice: room != nil)
        guide = Guide(teachSteering: !settings.knowsSteering)
        hint = nil
        cues = []
        runNumber += 1
        restTime = 0
        tilt.calibrate()
        phase = .playing
    }

    /// A tap outside every button.
    func tapScreen() {
        switch phase {
        case .intro: showTitle()
        case .title: if !titleMenuIsOpen, levelProblems.isEmpty { takeOff() }
        case .playing, .paused, .lost, .won: break
        }
    }

    func openMenu() {
        switch phase {
        case .playing:
            phase = .paused
            hushHazards()
            sound.music(nil)
        case .title: titleMenuIsOpen = true
        case .intro, .paused, .lost, .won: break
        }
    }

    func closeMenu() {
        levelTime = 0
        titleMenuIsOpen = false
        guard phase == .paused else { return }
        tilt.calibrate()
        phase = .playing
    }

    /// Takes the way the phone is held now as level flight.
    func calibrate() { tilt.calibrate() }

    func restart() { takeOff() }

    func quitToTitle() { showTitle() }

    /// One room again, with no planes to lose and no points.
    func practice(_ room: Int) { fly(practice: room) }

    /// Shows the steering lesson again, from the first room.
    func repeatGuide() {
        settings.knowsSteering = false
        firstRoom = 0
        restart()
    }

    var firstRoomName: String { rooms[firstRoom].name }

    func chooseNextFirstRoom() { firstRoom = (firstRoom + 1) % rooms.count }

    /// Flies the built-in levels when the player's file has mistakes.
    func flyBuiltInLevels() {
        rooms = Levels.builtIn()
        usesOwnLevels = false
        levelProblems = []
        firstRoom = 0
        fly()
    }
}
