import SwiftUI

// The main menu. This file is fully self-contained: it needs no other screens to build.
// The button actions are empty for now (they only print to the console).
struct MainMenuView: View {
    // Drives the gentle swaying animation of the plant.
    @State private var sway = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [MenuColors.white, MenuColors.white],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 32) {
                Spacer()

                // Title area
                VStack(spacing: 12) {
                    Text("🪴")
                        .font(.system(size: 110))
                        .rotationEffect(.degrees(sway ? 3 : -3), anchor: .bottom)

                    Text("Sprout") // placeholder name, change anytime
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundColor(MenuColors.darkGreen)

                    Text("Water it. Watch it grow.")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundColor(MenuColors.darkGreen.opacity(0.7))
                }

                Spacer()

                // Buttons
                VStack(spacing: 14) {
                    menuButton("Play", systemImage: "leaf.fill", primary: true) {
                        print("Play tapped") // TODO: open the game screen
                    }
                    menuButton("Notebook", systemImage: "book.closed.fill") {
                        print("Notebook tapped") // TODO: open the notebook
                    }
                    menuButton("Plant Index", systemImage: "square.grid.2x2.fill") {
                        print("Plant Index tapped") // TODO: open the index
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                sway = true
            }
        }
    }

    // One reusable builder so all three buttons look identical.
    private func menuButton(
        _ title: String,
        systemImage: String,
        primary: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
        }
        .buttonStyle(MenuButtonStyle(primary: primary))
    }
}

// Colors used by the menu, kept in one place so they are easy to change.
private enum MenuColors {
    static let darkGreen = Color(red: 0.18, green: 0.38, blue: 0.22)
    static let skyTop    = Color(red: 0.89, green: 0.96, blue: 0.86)
    static let skyBottom = Color(red: 0.74, green: 0.88, blue: 0.74)
    static let white = Color(red: 1, green: 1, blue: 1)
}

// The look of a menu button, with a small "press" shrink effect.
private struct MenuButtonStyle: ButtonStyle {
    var primary: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(primary ? .white : MenuColors.darkGreen)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(primary ? MenuColors.darkGreen : Color.white.opacity(0.7))
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct MainMenuView_Previews: PreviewProvider {
    static var previews: some View {
        MainMenuView()
    }
}

