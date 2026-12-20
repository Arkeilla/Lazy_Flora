import SwiftUI

@main struct MyApp: App {
    init() {
        #if DEBUG
        GrowthEngineChecks.runAll()
        SaveChecks.runAll()
        #endif
    }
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
