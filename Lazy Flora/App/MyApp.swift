import SwiftUI

@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            MainMenuView()
                .onAppear { MusicPlayer.shared.play() }
        }
    }
}

