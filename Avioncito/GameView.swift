import AvioncitoCore
import CoreText
import RealityKit
import SwiftUI

struct GameView: View {
    @Bindable var game: Game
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
            // Tapping only starts, resumes or skips. It never steers.
            Color.clear.contentShape(Rectangle()).ignoresSafeArea()
                .onTapGesture { if game.phase != .paused { game.tap() } }
            overlay
            // Hides the grey frames before the dot effect starts.
            if !isReady { Color.black.ignoresSafeArea() }
        }
        .background(.black)
        .onChange(of: scenePhase) { _, phase in if phase != .active { game.pause() } }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
    }

    @ViewBuilder private var overlay: some View {
        switch game.phase {
        case .intro: EmptyView()
        case .title: title
        case .playing: hud
        case .paused: pauseMenu
        case .lost: result("The wind won")
        case .won: result("You crossed the observatory")
        }
    }

    private var title: some View {
        VStack(spacing: 0) {
            Spacer()
            Plate { Text("Tilt to take off") }
            Plate(size: 13) {
                Text("A free, open-source, unofficial tribute, inspired by Glider 4.0 by John Calhoun. Not for sale, not in any app store.")
                    .multilineTextAlignment(.center)
            }
        }
        .allowsHitTesting(false)
    }

    private var hud: some View {
        HStack(alignment: .top, spacing: 0) {
            Plate { Text(game.session.flight.room.name(language: "en")) }.allowsHitTesting(false)
            Plate {
                Text(String(repeating: "●", count: game.session.lives) + String(repeating: "○", count: Session.livesPerRun - game.session.lives))
                    .accessibilityLabel("\(game.session.lives) planes left")
            }
            .allowsHitTesting(false)
            Spacer()
            Plate { Text("\(game.session.score)") }.allowsHitTesting(false)
            Button { game.pause() } label: { Plate { Image(systemName: "pause.fill") } }
                .accessibilityLabel("Pause")
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var pauseMenu: some View {
        Plate {
            VStack(spacing: 14) {
                Text("Paused").font(.pixel(28))
                Button("Screen shake: \(game.shakeEnabled ? "on" : "off")") { game.shakeEnabled.toggle() }
                    .frame(minHeight: 44)
                Button("Keep flying") { game.tap() }
                    .frame(minHeight: 44)
            }
            .frame(width: 260)
        }
    }

    private func result(_ title: String) -> some View {
        Plate {
            VStack(spacing: 8) {
                Text(title).font(.pixel(28))
                Text("Score \(game.session.score)")
                Text("Tap to fly again")
            }
        }
        .allowsHitTesting(false)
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
