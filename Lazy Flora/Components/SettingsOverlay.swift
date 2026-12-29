import SwiftUI

/// Adds the top-right settings gear (and the settings card it opens)
/// to whatever view it's attached to.
/// Attach it once at the top of the app (in MyApp.swift) and it shows on every screen.
struct SettingsOverlay: ViewModifier {
    @State private var showSettings = false

    func body(content: Content) -> some View {
        // ZStack turns everything inside ContentView into ONE view, so the gear is added once.
        ZStack { content }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Paper color behind everything.
            .background(Palette.paper.ignoresSafeArea())
            // The gear, pinned to the top-right corner. It sits level with the back button
            // (top-left), and no bottom strip is reserved any more, so screens can use the
            // full height.
            .overlay(alignment: .topTrailing) {
                SettingsButton {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        showSettings = true
                    }
                }
                .padding(.trailing, 16)
                .padding(.top, 8)
                .opacity(showSettings ? 0 : 1)   // fade out while the card is open
            }
            // The settings card, drawn above everything else.
            .overlay {
                if showSettings {
                    SettingsView(isPresented: $showSettings)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }
            }
    }
}

extension View {
    /// Usage: ContentView().withSettingsButton()
    func withSettingsButton() -> some View {
        modifier(SettingsOverlay())
    }
}

