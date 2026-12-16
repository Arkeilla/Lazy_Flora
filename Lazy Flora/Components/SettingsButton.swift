import SwiftUI

/// Plain gear icon (no circle) for the bottom-right corner.
struct SettingsButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundColor(Palette.sageDark)
                .frame(width: 44, height: 44)      // big enough to tap easily, even without a circle
                .contentShape(Rectangle())         // the whole 44x44 area is tappable, not just the gear's pixels
        }
        .buttonStyle(SettingsPressStyle())
        .clickSound()
        .accessibilityLabel("Settings")
    }
}

/// Gentle squish when pressed.
struct SettingsPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

