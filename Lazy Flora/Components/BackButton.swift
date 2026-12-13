import SwiftUI

// A soft round back button for the top-left corner.
//
// Use it on any screen with ONE line:
//     .withBackButton()
// It hides the system's own back button and adds this one, in the same soft style as the menu.

// MARK: - The button itself

struct BackButton: View {
    // "dismiss" is a tool SwiftUI gives every screen. Calling it closes the current screen,
    // which takes you back to the one underneath (here, the main menu).
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "arrow.left")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(BackColors.ink)
                .frame(width: 44, height: 44)   // 44 points is the comfortable minimum for a thumb
                .background(Circle().fill(BackColors.roseSoft))
                .overlay(Circle().stroke(BackColors.rose, lineWidth: 1.8))
        }
        .buttonStyle(BackPressStyle())
        .accessibilityLabel("Back")
    }
}

// Pressing the button shrinks it very slightly, like the menu buttons.
private struct BackPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - The one-line version: .withBackButton()

private struct BackButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            // Hide the system back button so there aren't two.
            .navigationBarBackButtonHidden(true)
            #if os(iOS)
            // Hide the empty strip at the top where the system bar sat.
            .toolbar(.hidden, for: .navigationBar)
            #endif
            // Put our button in the top-left corner, on top of everything else.
            // Change .topLeading to .topTrailing (and .leading to .trailing below) to move it.
            .overlay(alignment: .topLeading) {
                BackButton()
                    .padding(.leading, 20)
                    .padding(.top, 8)
            }
    }
}

extension View {
    func withBackButton() -> some View {
        modifier(BackButtonModifier())
    }
}

// MARK: - Colors (the same soft palette as the menu)

private enum BackColors {
    static let ink      = Color(hex: 0x4A3B38)
    static let rose     = Color(hex: 0xD99AA3)
    static let roseSoft = Color(hex: 0xF9E8EA)
}

fileprivate extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

struct BackButton_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            Color(red: 0.984, green: 0.980, blue: 0.969)
                .ignoresSafeArea()
                .withBackButton()
        }
    }
}
