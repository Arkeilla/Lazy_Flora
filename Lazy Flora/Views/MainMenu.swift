import SwiftUI

// MARK: - Main menu
// A soft watercolor menu built around your plant picture. The picture is two transparent PNGs
// that line up exactly: "PlantLeaves" (leaves and stem) and "PlantPot" (pot, soil and shadow).
// Only the leaves sway, so the pot stays still. Play opens GameView, which must exist in your project.
// Notebook (the journal) and Plant Index open with the same fade as Play.

struct MainMenuView: View {
    // When this becomes true, GameView slides in. Going back sets it to false again.
    @State private var showGame = false
    // Same idea for the notebook (journal) page and the plant index page.
    @State private var showNotebook = false
    @State private var showIndex = false
    // True while the menu is fading out after Play is tapped.
    @State private var leaving = false

    var body: some View {
        NavigationStack {
            ZStack {
                MenuPalette.paper.ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer(minLength: 8)

                    SwayingPlant()
                        .frame(maxHeight: 400)
                        .padding(.horizontal, 28)

                    Text("Sprout") // placeholder name, change anytime
                        .font(.system(size: 50, weight: .bold, design: .rounded))
                        .foregroundColor(MenuPalette.ink)
                        .padding(.top, 2)

                    Text("Water it. Watch it grow.")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundColor(MenuPalette.ink.opacity(0.55))
                        .padding(.top, 2)

                    // A tiny dash-heart-dash, like the doodles in the picture
                    HStack(spacing: 7) {
                        Capsule().fill(MenuPalette.rose).frame(width: 14, height: 2.5)
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11))
                            .foregroundColor(MenuPalette.rose)
                        Capsule().fill(MenuPalette.rose).frame(width: 14, height: 2.5)
                    }
                    .padding(.top, 12)

                    Spacer(minLength: 16)

                    VStack(spacing: 14) {
                        // Play: the big one
                        Button {
                            go { showGame = true }
                        } label: {
                            HStack(spacing: 12) {
                                MenuBadge(systemImage: "leaf.fill", tint: MenuPalette.sageDeep)
                                Text("Play")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                        }
                        .buttonStyle(PatchButtonStyle(primary: true))

                        // The other two sit side by side, smaller
                        HStack(spacing: 14) {
                            menuTile("Notebook", systemImage: "book.closed.fill") {
                                go { showNotebook = true }
                            }
                            menuTile("Plant Index", systemImage: "square.grid.2x2.fill") {
                                go { showIndex = true }
                            }
                        }
                    }
                    .padding(.horizontal, 36)
                    // The settings gear floats in the bottom-right corner (about 44pt tall plus its
                    // margin). This bottom padding lifts the buttons clear above it.
                    .padding(.bottom, 20)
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
            .navigationDestination(isPresented: $showIndex) {
                PlantIndexView()
            }
            // When you come back from the game, fade the menu back in.
            .onAppear {
                withAnimation(.easeOut(duration: 0.3)) {
                    leaving = false
                }
            }
        }
    }

    // Every button uses this: fade the menu out first, then open the screen it asked for.
    private func go(_ open: @escaping () -> Void) {
        guard !leaving else { return }
        withAnimation(.easeInOut(duration: 0.35)) {
            leaving = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            open()
            // The new screen now covers the menu, so quietly make the menu visible again
            // underneath. That way it's already there when Back reveals it.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                leaving = false
            }
        }
    }

    // A small square button: round icon badge on top, the name underneath.
    private func menuTile(
        _ title: String,
        systemImage: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                MenuBadge(systemImage: systemImage, tint: MenuPalette.roseDeep)
                Text(title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        }
        .buttonStyle(PatchButtonStyle(primary: false))
    }
}

// A little round "sticker" that holds an icon.
private struct MenuBadge: View {
    let systemImage: String
    let tint: Color

    var body: some View {
        ZStack {
            Circle().fill(Color.white.opacity(0.8))
            Circle().stroke(tint.opacity(0.55), lineWidth: 1.5)
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(tint)
        }
        .frame(width: 36, height: 36)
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

private enum MenuPalette {
    static let paper      = Color(menuHex: 0xFBFAF7)
    static let ink        = Color(menuHex: 0x4A3B38) // text, same brown as the pot's eyes

    static let sage       = Color(menuHex: 0x7FA070)
    static let sageSoft   = Color(menuHex: 0xE4EDDA)
    static let rose       = Color(menuHex: 0xD99AA3)
    static let roseSoft   = Color(menuHex: 0xF9E8EA)
    static let sageDeep   = Color(menuHex: 0x5E8A52) // icons and accents on the sage button
    static let roseDeep   = Color(menuHex: 0xC98A93) // icons and accents on the rose buttons
}

fileprivate extension Color {
    init(menuHex: UInt32) {
        let r = Double((menuHex >> 16) & 0xFF) / 255.0
        let g = Double((menuHex >> 8) & 0xFF) / 255.0
        let b = Double(menuHex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

// MARK: - Button style
// Soft "stitched patch" buttons: a gentle top-to-bottom wash of colour, a thin outline,
// and a dashed seam just inside the edge, like a patch sewn onto paper. No shadows.
// Pressing shrinks it very slightly.

private struct PatchButtonStyle: ButtonStyle {
    var primary: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        let line = primary ? MenuPalette.sage : MenuPalette.rose
        let top = primary ? Color(menuHex: 0xEEF4E6) : Color(menuHex: 0xFCF1F3)
        let bottom = primary ? Color(menuHex: 0xDCE9D0) : Color(menuHex: 0xF7E1E5)
        let pressed = configuration.isPressed

        return configuration.label
            .foregroundColor(MenuPalette.ink)
            .background(shape.fill(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)))
            .overlay(shape.stroke(line, lineWidth: 1.8))
            .overlay(
                shape.inset(by: 6)
                    .stroke(line.opacity(0.55),
                            style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [5, 5]))
            )
            .scaleEffect(pressed ? 0.97 : 1)
            .opacity(pressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}

struct MainMenuView_Previews: PreviewProvider {
    static var previews: some View {
        MainMenuView()
    }
}
