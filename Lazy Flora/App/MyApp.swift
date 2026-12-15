import SwiftUI

@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .withSettingsButton()
                .onAppear {
                    MusicManager.shared.start(fileName: "music", fileExtension: "mp3")
                }
        }
    }
}
