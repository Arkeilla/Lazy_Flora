import SwiftUI

/// Adds the bottom-right settings gear (and the settings card it opens)
/// to whatever view it's attached to.
/// Attach it once at the top of the app (in MyApp.swift) and it shows on every screen.
struct SettingsOverlay: ViewModifier {
    @State private var showSettings = false

    /// How much the screen's content is nudged up to make room for the gear.
    /// Bigger = more gap under the bottom button. Smaller = tighter (gear may touch buttons if too small).
    private let reservedSpace: CGFloat = 24

    func body(content: Content) -> some View {
        // ZStack turns everything inside ContentView into ONE view, so the gear is added once.
        ZStack { content }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Reserve a small strip at the bottom. The gear uses this strip PLUS
            // the empty margin the screens already have under their last button.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Color.clear.frame(height: reservedSpace)
            }
            // Paper color behind everything, including the reserved strip.
            .background(Palette.paper.ignoresSafeArea())
            // The gear, pinned to the bottom-right corner.
            .overlay(alignment: .bottomTrailing) {
                SettingsButton {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        showSettings = true
                    }
                }
                .padding(.trailing, 16)
                .padding(.bottom, 10)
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
