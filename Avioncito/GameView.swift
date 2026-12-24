import AvioncitoCore
import CoreText
import RealityKit
import SwiftUI

struct GameView: View {
    let game: Game
    @State private var stage = Stage()
    @State private var subscription: EventSubscription?
    @State private var framesUntilEffect = 3
    @State private var isReady = false
    /// Launch argument `-plain YES` shows the scene as RealityKit lights it.
    private let isPlain = UserDefaults.standard.bool(forKey: "plain")
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            RealityView { content in
                content.camera = .virtual
                content.add(stage.root)
                subscription = content.subscribe(to: SceneEvents.Update.self) { event in
                    MainActor.assumeIsolated {
                        let events = game.advance(by: event.deltaTime)
                        stage.update(game: game, events: events, dt: event.deltaTime, calm: reduceMotion)
                        if framesUntilEffect > 0 { framesUntilEffect -= 1 }
                        if !isReady { isReady = isPlain || stage.dots.hasDrawn }
                    }
                }
            } update: { content in
                // RealityKit stops the app if an effect is set before the view has drawn.
                if framesUntilEffect == 0, !isPlain {
                    // With antialiasing on, RealityKit drops the depth that the blur and outlines need.
                    content.renderingEffects.antialiasing = .none
                    content.renderingEffects.customPostProcessing = .effect(stage.dots)
                }
            }
            .ignoresSafeArea()
            // Tapping only skips the intro or takes off. It never steers.
            Color.clear.contentShape(Rectangle()).ignoresSafeArea()
                .onTapGesture { game.tapScreen() }
            overlay
            // Hides the grey frames before the dot effect starts.
            if !isReady { Color.black.ignoresSafeArea() }
        }
        .background(.black)
        .onChange(of: scenePhase) { _, phase in if phase != .active { game.openMenu() } }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
    }

    @ViewBuilder private var overlay: some View {
        switch game.phase {
        case .intro: EmptyView()
        case .title: if !game.levelProblems.isEmpty { LevelProblems(game: game) } else if game.titleMenuIsOpen { OptionsMenu(game: game) } else { title }
        case .playing: hud
        case .paused: OptionsMenu(game: game)
        case .lost: result("The wind won")
        case .won: Late { result(game.session.isPractice ? "Room cleared" : "You crossed the observatory") }
        }
    }

    private var title: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                menuButton
            }
            Spacer()
            Plate { Text(game.usesOwnLevels ? "Your levels: tilt to take off" : "Tilt to take off") }.allowsHitTesting(false)
            Plate(size: 13) {
                Text("A free, open-source, unofficial tribute, inspired by Glider 4.0 by John Calhoun. Not for sale, not in any app store.")
                    .multilineTextAlignment(.center)
            }
            .allowsHitTesting(false)
        }
    }

    private var menuButton: some View {
        Button { game.openMenu() } label: {
            Plate { Text("Menu").frame(minWidth: 60, minHeight: 34) }.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var hud: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                Plate { Text(game.session.flight.room.name) }.allowsHitTesting(false)
                Plate { planes }.allowsHitTesting(false)
                Spacer(minLength: 0)
                // At the top, because the lamps that it talks about are on the floor.
                if let hint = game.hint { HintPlate(hint: hint, lean: game.lean, replays: game.hintReplays).allowsHitTesting(false) }
                Spacer(minLength: 0)
                score.allowsHitTesting(false)
                menuButton
            }
            Spacer()
        }
    }

    @ViewBuilder private var planes: some View {
        let session = game.session
        if session.isPractice {
            Text("Practice")
        } else if session.flight.room.freeRetries {
            Text("Free tries")
        } else {
            Text(String(repeating: "●", count: session.lives) + String(repeating: "○", count: Session.livesPerRun - session.lives))
                .accessibilityLabel("\(session.lives) planes left")
        }
    }

    /// The score, and below it one mark for each drop that weighs the plane down.
    private var score: some View {
        let drops = game.session.flight.collectedDew.count
        return VStack(alignment: .trailing, spacing: 0) {
            Plate { Text("\(game.session.score)") }
            if drops > 0 {
                Plate(size: 13) { Text("Weight " + String(repeating: "●", count: drops)) }
                    .accessibilityLabel("\(drops) drops make the plane heavier")
            }
        }
    }

    private func result(_ title: String) -> some View {
        let session = game.session, room = session.roomIndex, left = session.dewLeftBehind
        return Plate {
            VStack(spacing: 7) {
                Text(title).font(.pixel(26))
                if !session.isPractice { Text("Score \(session.score)") }
                if game.phase == .won, !session.isPractice, !left.isEmpty {
                    Text("Dew left behind. Practice a room:").font(.pixel(15))
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                        ForEach(left, id: \.room) { spot in
                            MenuItem("\(session.rooms[spot.room].name) \(spot.count)", size: 14) { game.practice(spot.room) }
                        }
                    }
                }
                if game.phase == .lost || session.isPractice {
                    MenuItem("Practice \(session.rooms[room].name)") { game.practice(room) }
                }
                HStack(spacing: 6) {
                    MenuItem("Fly again") { game.restart() }
                    MenuItem("Quit to title") { game.quitToTitle() }
                }
            }
            .frame(width: 520)
        }
    }
}

/// Leaves a moment to watch the end of the flight before anything covers it.
private struct Late<Content: View>: View {
    @ViewBuilder let content: Content
    @State private var isShown = false

    var body: some View {
        Group { if isShown { content } else { Color.clear.allowsHitTesting(false) } }
            .task {
                try? await Task.sleep(for: .seconds(2.5))
                isShown = true
            }
    }
}

/// Shown instead of the title when the player's level file cannot be flown.
private struct LevelProblems: View {
    let game: Game

    var body: some View {
        Plate(size: 15) {
            VStack(spacing: 8) {
                Text("\(Levels.fileName) has mistakes").font(.pixel(24))
                ScrollView {
                    Text(game.levelProblems.map { "• \($0)" }.joined(separator: "\n"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 170)
                HStack(spacing: 8) {
                    MenuItem("Read it again") { game.restart() }
                    MenuItem("Built-in levels") { game.flyBuiltInLevels() }
                }
            }
            .frame(width: 560)
        }
    }
}

/// What to do with the phone, shown while the plane flies. The little phone leans as the real one does.
private struct HintPlate: View {
    let hint: Guide.Hint
    let lean: Double
    let replays: Int
    @State private var shown = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 14) {
            if arrow < 0 { Text("<") }
            if showsPhone { phone }
            Text(words)
            if arrow > 0 { Text(">") }
        }
        .font(.pixel(18))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .frame(height: 46)
        .background(.black)
        .border(.white, width: 2)
        .padding(3)
        .background(.black)
        .task(id: Demo(hint: hint, replays: replays)) { await demonstrate() }
    }

    private struct Demo: Equatable { var hint: Guide.Hint, replays: Int }

    /// Plays the gesture once on the little phone.
    private func demonstrate() async {
        guard hint == .right, !reduceMotion else { return }
        for angle in [1.0, 0] {
            withAnimation(.linear(duration: 0.45)) { shown = angle }
            try? await Task.sleep(for: .seconds(0.7))
        }
    }

    private var phone: some View {
        ZStack {
            Rectangle().stroke(.white, lineWidth: 2).frame(width: 40, height: 20)
            Rectangle().fill(.white).frame(width: 1, height: 12)
            Rectangle().fill(.white).frame(width: 7, height: 7).offset(x: max(-14, min(14, (lean + shown) * 14)))
        }
        .rotationEffect(.degrees(max(-1, min(1, lean + shown)) * 20))
        .frame(width: 48, height: 40)
    }

    private var showsPhone: Bool {
        switch hint {
        case .center, .right, .level: true
        case .dive, .findSpark, .carrySpark: false
        }
    }

    private var arrow: Int {
        switch hint {
        case .right: 1
        case .findSpark(let way), .carrySpark(let way): way
        case .center, .level, .dive: 0
        }
    }

    private var words: String {
        switch hint {
        case .center: "Hold it level"
        case .right: "Tilt right"
        case .level: "Level off over the light"
        case .dive: "Tip the top edge away to dive"
        case .findSpark: "Get the star"
        case .carrySpark: "Take the star to the planets"
        }
    }
}

/// Options, and the way out of a flight.
private struct OptionsMenu: View {
    let game: Game
    @State private var justCalibrated = false

    var body: some View {
        let settings = game.settings, inFlight = game.phase == .paused
        Plate {
            VStack(spacing: 5) {
                Text(inFlight ? "Paused" : "Options").font(.pixel(22))
                Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                    GridRow {
                        MenuItem("Music: \(word(settings.music))") { settings.music.toggle() }
                        MenuItem("Sound: \(word(settings.effects))") { settings.effects.toggle() }
                        MenuItem("Vibration: \(word(settings.vibration))") { settings.vibration.toggle() }
                    }
                    GridRow {
                        MenuItem("Shake: \(word(settings.shake))") { settings.shake.toggle() }
                        MenuItem("Scenery: \(settings.calmBackground ? "calm" : "full")") { settings.calmBackground.toggle() }
                        MenuItem("Tilt: \(settings.tilt.rawValue)") { settings.tilt = settings.tilt.next }
                    }
                    GridRow {
                        MenuItem(justCalibrated ? "Level set" : "Set level now") {
                            game.calibrate()
                            justCalibrated = true
                        }
                        MenuItem("Repeat guide") { game.repeatGuide() }
                        MenuItem("Start: \(game.firstRoomName)") { game.chooseNextFirstRoom() }
                    }
                    if inFlight {
                        GridRow {
                            MenuItem("Restart") { game.restart() }
                            MenuItem("Quit to title") { game.quitToTitle() }
                            MenuItem("Keep flying", inverted: true) { game.closeMenu() }
                        }
                    }
                }
                if !inFlight { MenuItem("Back", inverted: true) { game.closeMenu() } }
            }
            .frame(width: 620)
        }
    }

    private func word(_ on: Bool) -> String { on ? "on" : "off" }
}

/// A square button in the style of the plates.
private struct MenuItem: View {
    let label: String
    let inverted: Bool
    let size: CGFloat
    let action: () -> Void

    init(_ label: String, inverted: Bool = false, size: CGFloat = 17, action: @escaping () -> Void) {
        self.label = label
        self.inverted = inverted
        self.size = size
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.pixel(size))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(inverted ? .white : .black)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(inverted ? .black : .white)
                .border(.black, width: 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

extension Font {
    static func pixel(_ size: CGFloat) -> Font { .custom("Pixelify Sans", size: size).weight(.semibold) }

    static func registerPixel() {
        guard let url = Bundle.main.url(forResource: "PixelifySans", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

/// A white label with a hard black border, readable over any dot pattern.
private struct Plate<Content: View>: View {
    var size: CGFloat = 19
    @ViewBuilder let content: Content

    var body: some View {
        content
            .font(.pixel(size))
            .foregroundStyle(.black)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(.white)
            .border(.black, width: 3)
            .padding(3)
            .background(.white)
            .padding(6)
    }
}
