import SwiftUI

@main
struct AvioncitoApp: App {
    @State private var game = Game()

    init() { Font.registerPixel() }

    var body: some Scene {
        WindowGroup {
            GameView(game: game)
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .all)
                .preferredColorScheme(.dark)
        }
    }
}
