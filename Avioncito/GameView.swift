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
        case .won: result("You crossed the observatory")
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
        HStack(alignment: .top, spacing: 0) {
            Plate { Text(game.session.flight.room.name) }.allowsHitTesting(false)
            Plate {
                Text(String(repeating: "●", count: game.session.lives) + String(repeating: "○", count: Session.livesPerRun - game.session.lives))
                    .accessibilityLabel("\(game.session.lives) planes left")
            }
            .allowsHitTesting(false)
            Spacer()
            Plate { Text("\(game.session.score)") }.allowsHitTesting(false)
            menuButton
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func result(_ title: String) -> some View {
        Plate {
            VStack(spacing: 10) {
                Text(title).font(.pixel(28))
                Text("Score \(game.session.score)")
                HStack(spacing: 10) {
                    MenuItem("Fly again") { game.restart() }
                    MenuItem("Quit to title") { game.quitToTitle() }
                }
            }
            .frame(width: 400)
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

/// Options, and the way out of a flight.
private struct OptionsMenu: View {
    let game: Game
    @State private var justCalibrated = false

    var body: some View {
        let settings = game.settings, inFlight = game.phase == .paused
        Plate {
            VStack(spacing: 5) {
                Text(inFlight ? "Paused" : "Options").font(.pixel(22))
                Grid(horizontalSpacing: 6, verticalSpacing: 5) {
                    GridRow {
                        MenuItem("Music: \(word(settings.music))") { settings.music.toggle() }
                        MenuItem("Sound: \(word(settings.effects))") { settings.effects.toggle() }
                    }
                    GridRow {
                        MenuItem("Vibration: \(word(settings.vibration))") { settings.vibration.toggle() }
                        MenuItem("Screen shake: \(word(settings.shake))") { settings.shake.toggle() }
                    }
                    GridRow {
                        MenuItem("Tilt: \(settings.tilt.rawValue)") { settings.tilt = settings.tilt.next }
                        MenuItem(justCalibrated ? "Level set" : "Set level now") {
                            game.calibrate()
                            justCalibrated = true
                        }
                    }
                    GridRow {
                        MenuItem("Start in: \(game.firstRoomName)") { game.chooseNextFirstRoom() }.gridCellColumns(2)
                    }
                    if inFlight {
                        GridRow {
                            MenuItem("Restart") { game.restart() }
                            MenuItem("Quit to title") { game.quitToTitle() }
                        }
                    }
                }
                MenuItem(inFlight ? "Keep flying" : "Back", inverted: true) { game.closeMenu() }
            }
            .frame(width: 440)
        }
    }

    private func word(_ on: Bool) -> String { on ? "on" : "off" }
}

/// A square button in the style of the plates.
private struct MenuItem: View {
    let label: String
    let inverted: Bool
    let action: () -> Void

    init(_ label: String, inverted: Bool = false, action: @escaping () -> Void) {
        self.label = label
        self.inverted = inverted
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.pixel(18))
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
