import SwiftUI

// MARK: - Main menu
// A soft watercolor menu built around your plant picture. The picture is two transparent PNGs
// that line up exactly: "PlantLeaves" (leaves and stem) and "PlantPot" (pot, soil and shadow).
// Only the leaves sway, so the pot stays still. Play opens GameView, which must exist in your project.
// Notebook and Plant Index still just print to the console.

struct MainMenuView: View {
    // When this becomes true, GameView slides in. Going back sets it to false again.
    @State private var showGame = false
    @State private var showNotebook = false
    // True while the menu is fading out after Play is tapped.
    @State private var leaving = false

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer(minLength: 8)

                    SwayingPlant()
                        .frame(maxHeight: 400)
                        .padding(.horizontal, 28)

                    Text("Sprout") // placeholder name, change anytime
                        .font(.system(size: 50, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                        .padding(.top, 2)

                    Text("Water it. Watch it grow.")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundColor(Palette.ink.opacity(0.55))
                        .padding(.top, 2)

                    // A tiny dash-heart-dash, like the doodles in the picture
                    HStack(spacing: 7) {
                        Capsule().fill(Palette.rose).frame(width: 14, height: 2.5)
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11))
                            .foregroundColor(Palette.rose)
                        Capsule().fill(Palette.rose).frame(width: 14, height: 2.5)
                    }
                    .padding(.top, 12)

                    Spacer(minLength: 16)

                    VStack(spacing: 14) {
                        menuButton("Play", systemImage: "leaf.fill", primary: true) {
                            startGame()
                        }
                        menuButton("Notebook", systemImage: "book.closed.fill") {
                            showNotebook = true
                            print("Notebook tapped") // TODO: open the notebook
                        }
                        menuButton("Plant Index", systemImage: "square.grid.2x2.fill") {
                            print("Plant Index tapped") // TODO: open the index
                        }
                    }
                    .padding(.horizontal, 44)
                    .padding(.bottom, 36)
                }
                // The leaving transition: the whole menu softly fades and drifts toward you.
                .opacity(leaving ? 0 : 1)
                .scaleEffect(leaving ? 1.06 : 1)
            }
            .navigationDestination(isPresented: $showGame) {
                GameView()
            }
            .navigationDestination(isPresented: $showNotebook) {
                NotebookView()
            }
            // When you come back from the game, fade the menu back in.
            .onAppear {
                withAnimation(.easeOut(duration: 0.3)) {
                    leaving = false
                }
            }
        }
    }

    // Play: fade the menu out first, then open the game screen.
    private func startGame() {
        guard !leaving else { return }
        withAnimation(.easeInOut(duration: 0.35)) {
            leaving = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            showGame = true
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
                .padding(.vertical, 14)
        }
        .buttonStyle(MenuButtonStyle(primary: primary))
    }
}

// MARK: - The swaying plant
// Two pictures stacked exactly on top of each other. The leaves layer tilts a little around
// the spot where the stem meets the soil; the pot layer never moves.

private struct SwayingPlant: View {
    // Where the stem meets the soil, as a fraction of the picture
    // ((0, 0) is the top-left corner, (1, 1) the bottom-right).
    private let pivot = UnitPoint(x: 0.506, y: 0.581)
    // How far the leaves lean at full gust, in degrees.
    private let maxLean: Double = 2.0

    var body: some View {
        // 30 frames per second is plenty for a gentle sway.
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            // Two slow waves added together so the wind feels natural. Range about -1...1.
            let waveA = sin(t * 1.1)
            let waveB = sin(t * 0.47 + 1.3)
            let wind = waveA * 0.6 + waveB * 0.4

            ZStack {
                Image("PlantPot")
                    .resizable()
                    .scaledToFit()
                Image("PlantLeaves")
                    .resizable()
                    .scaledToFit()
                    .rotationEffect(.degrees(wind * maxLean), anchor: pivot)
            }
        }
    }
}

// MARK: - Colors
// Taken from the picture: warm white paper, sage greens, dusty rose, and the soft brown of the face.
// Change them here and the whole menu follows.

private enum Palette {
    static let paper      = Color(hex: 0xFBFAF7)
    static let ink        = Color(hex: 0x4A3B38) // text, same brown as the pot's eyes

    static let sage       = Color(hex: 0x7FA070)
    static let sageSoft   = Color(hex: 0xE4EDDA)
    static let rose       = Color(hex: 0xD99AA3)
    static let roseSoft   = Color(hex: 0xF9E8EA)
}

fileprivate extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

// MARK: - Button style
// Simple and soft: a pale fill (sage for Play, rose for the rest) with one thin outline.
// No shadows. Pressing shrinks it very slightly.

private struct MenuButtonStyle: ButtonStyle {
    var primary: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let pressed = configuration.isPressed
        return configuration.label
            .foregroundColor(Palette.ink)
            .background(shape.fill(primary ? Palette.sageSoft : Palette.roseSoft))
            .overlay(shape.stroke(primary ? Palette.sage : Palette.rose, lineWidth: 1.8))
            .scaleEffect(pressed ? 0.97 : 1)
            .opacity(pressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}

struct MainMenuView_Previews: PreviewProvider {
    static var previews: some View {
        MainMenuView()
    }
}


