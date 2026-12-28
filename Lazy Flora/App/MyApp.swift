import SwiftUI

@main
struct Lazy_FloraApp: App {
    @StateObject private var game = GameStore()

    init() {
        Reminders.start()
        #if DEBUG
        GrowthEngineChecks.runAll()
        SaveChecks.runAll()
        SeedChoiceChecks.runAll()
        RemindersChecks.runAll()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .withSettingsButton()
                .environmentObject(game)
                .onAppear {
                                    MusicManager.shared.start(fileName: "music", fileExtension: "mp3")
                                }
        }
    }
}
