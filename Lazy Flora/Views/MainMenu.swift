import SwiftUI

// MARK: - Main menu
// Watercolor-and-ink style: a cream paper background, a jade plant in a grey pot that sways
// in the wind, and a little scenery. Play opens GameView (which must exist in your project).
// Notebook and Plant Index still just print to the console.

struct MainMenuView: View {
    // When this becomes true, GameView slides in. Going back sets it to false again.
    @State private var showGame = false
    // True while the menu is fading out after Play is tapped.
    @State private var leaving = false

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer(minLength: 8)

                    PlantScene()
                        .aspectRatio(300.0 / 340.0, contentMode: .fit)
                        .frame(maxHeight: 370)
                        .padding(.horizontal, 24)

                    // Title: a soft green copy behind it, like a wash that slipped a little.
                    ZStack {
                        Text("Sprout") // placeholder name, change anytime
                            .foregroundColor(Palette.leafA)
                            .offset(x: 2, y: 3)
                        Text("Sprout")
                            .foregroundColor(Palette.ink)
                    }
                    .font(.system(size: 54, weight: .bold, design: .rounded))
                    .padding(.top, 2)

                    Text("Water it. Watch it grow.")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundColor(Palette.ink.opacity(0.6))
                        .padding(.top, 2)

                    Spacer(minLength: 16)

                    VStack(spacing: 14) {
                        menuButton("Play", systemImage: "leaf.fill", primary: true) {
                            startGame()
                        }
                        menuButton("Notebook", systemImage: "book.closed.fill") {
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

// MARK: - Colors
// Every color lives here, so re-theming the whole menu is a one-place change.
// The names ending in "Deep" are the darker pigment used for patches and edges.

private enum Palette {
    static let paper      = Color(hex: 0xFFFCF4) // the cream "paper"
    static let ink        = Color(hex: 0x2F3B34) // thin outlines and text

    // Jade leaves: yellow-green washes with darker green pigment
    static let leafA      = Color(hex: 0xC5DA7C)
    static let leafADeep  = Color(hex: 0x6F9F45)
    static let leafB      = Color(hex: 0xB4D26B)
    static let leafBDeep  = Color(hex: 0x5E9242)
    static let leafC      = Color(hex: 0xD6E59E)
    static let leafCDeep  = Color(hex: 0x86B455)

    // Woody branches
    static let bark       = Color(hex: 0xB68562)
    static let barkDeep   = Color(hex: 0x7C5640)
    static let barkLight  = Color(hex: 0xD9B393)

    // Pot and soil
    static let pot        = Color(hex: 0x7F888D)
    static let potDeep    = Color(hex: 0x4F595F)
    static let rim        = Color(hex: 0xA9B1B4)
    static let soil       = Color(hex: 0x8B7B69)
    static let soilDeep   = Color(hex: 0x5E5246)

    // Scenery
    static let hillA      = Color(hex: 0xE3EDCF)
    static let hillB      = Color(hex: 0xD5E5C4)
    static let island     = Color(hex: 0xEAF1DA)
    static let sceneryDeep = Color(hex: 0xA7C58F)
    static let sun        = Color(hex: 0xFBE7B6)
    static let sunDeep    = Color(hex: 0xF2C987)
    static let cloud      = Color(hex: 0xEEF3F4)
    static let cloudDeep  = Color(hex: 0xCBD9DE)
    static let pink       = Color(hex: 0xF3B7C0)
    static let pinkDeep   = Color(hex: 0xE58FA0)
    static let yellow     = Color(hex: 0xF7DE96)
    static let pebble     = Color(hex: 0xE6E0D3)
    static let pebbleDeep = Color(hex: 0xB5AC9C)
    static let grass      = Color(hex: 0x8FB86A)

    // Buttons
    static let buttonLeaf  = Color(hex: 0xDDE9B5)
    static let buttonPaper = Color.white.opacity(0.7)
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
// Simple and soft: a pale wash color with one thin outline. No shadows.
// Pressing it shrinks it very slightly.

private struct MenuButtonStyle: ButtonStyle {
    var primary: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let pressed = configuration.isPressed
        return configuration.label
            .foregroundColor(Palette.ink)
            .background(shape.fill(primary ? Palette.buttonLeaf : Palette.buttonPaper))
            .overlay(shape.stroke(Palette.ink.opacity(0.55), lineWidth: 1.8))
            .scaleEffect(pressed ? 0.97 : 1)
            .opacity(pressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}

// MARK: - The animated scene
// Everything is drawn with code (no image files). The drawing area is 300 x 340 "units"
// and is scaled to fit. Time drives a wind value that sways the plant, grass, flowers and birds.

// One branch of the jade plant and the cluster of leaves at its tip.
private struct BranchSpec {
    let startU: CGFloat   // where it leaves the trunk (0 = soil, 1 = top of trunk)
    let control: CGPoint  // how the branch bends
    let end: CGPoint      // where its leaf cluster sits when there is no wind
    let sway: CGFloat     // how strongly the wind moves the tip
    let scale: CGFloat    // size of the leaf cluster
    let leaves: Int       // number of leaves in the cluster
    let spin: CGFloat     // starting rotation of the cluster
    let phase: CGFloat    // offset so clusters don't flutter in sync
}

private struct PlantScene: View {
    var body: some View {
        // 30 frames per second is plenty for a gentle sway. If it feels slow on your Mac,
        // change 30.0 to 20.0.
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            Canvas { context, size in
                let t = CGFloat(timeline.date.timeIntervalSinceReferenceDate)
                let k = min(size.width / 300, size.height / 340)
                context.translateBy(x: (size.width - 300 * k) / 2, y: (size.height - 340 * k) / 2)
                context.scaleBy(x: k, y: k)
                drawScene(&context, t: t)
            }
        }
    }

    // MARK: Whole scene, back to front

    private func drawScene(_ c: inout GraphicsContext, t: CGFloat) {
        // Wind: two slow waves added together so the motion feels natural. Range about -1...1.
        let waveA: CGFloat = sin(t * 1.1)
        let waveB: CGFloat = sin(t * 0.47 + 1.3)
        let gust: CGFloat = waveA * 0.6 + waveB * 0.4

        // Sky
        drawWash(&c, Path(ellipseIn: CGRect(x: 234, y: 28, width: 40, height: 40)),
                 base: Palette.sun, deep: Palette.sunDeep, detail: false)
        drawCloud(&c, x: 18 + sin(t * 0.20) * 6, y: 64, scale: 1.0)
        drawCloud(&c, x: 60 + sin(t * 0.16 + 2) * 6, y: 18, scale: 0.7)

        drawBird(&c, x: 34 + sin(t * 0.30) * 6, y: 112, t: t, phase: 0)
        drawBird(&c, x: 56 + sin(t * 0.30 + 1) * 6, y: 100, t: t, phase: 1.5)

        // Hills
        var hillL = Path()
        hillL.move(to: CGPoint(x: 54, y: 292))
        hillL.addQuadCurve(to: CGPoint(x: 176, y: 292), control: CGPoint(x: 110, y: 230))
        hillL.closeSubpath()
        drawWash(&c, hillL, base: Palette.hillA, deep: Palette.sceneryDeep, line: 1.4, detail: false)

        var hillR = Path()
        hillR.move(to: CGPoint(x: 124, y: 292))
        hillR.addQuadCurve(to: CGPoint(x: 254, y: 292), control: CGPoint(x: 196, y: 222))
        hillR.closeSubpath()
        drawWash(&c, hillR, base: Palette.hillB, deep: Palette.sceneryDeep, line: 1.4, detail: false)

        // Ground the pot sits on
        drawWash(&c, Path(ellipseIn: CGRect(x: 18, y: 270, width: 264, height: 56)),
                 base: Palette.island, deep: Palette.sceneryDeep, line: 1.4, detail: false)

        // Little details on the ground
        drawTuft(&c, x: 40, y: 298, h: 22, sway: gust * 3)
        drawTuft(&c, x: 92, y: 307, h: 16, sway: gust * 2.5)
        drawTuft(&c, x: 204, y: 307, h: 18, sway: gust * 2.5)
        drawTuft(&c, x: 262, y: 298, h: 24, sway: gust * 3)

        drawFlower(&c, x: 66, y: 300, height: 30, sway: gust * 3,
                   color: Palette.pink, deep: Palette.pinkDeep)
        drawFlower(&c, x: 236, y: 300, height: 36, sway: gust * 3.5,
                   color: Palette.yellow, deep: Palette.sunDeep)

        drawWash(&c, Path(ellipseIn: CGRect(x: 214, y: 304, width: 14, height: 9)),
                 base: Palette.pebble, deep: Palette.pebbleDeep, line: 1.3, open: false, detail: false)
        drawWash(&c, Path(ellipseIn: CGRect(x: 230, y: 308, width: 9, height: 6)),
                 base: Palette.pebble, deep: Palette.pebbleDeep, line: 1.3, open: false, detail: false)

        drawPot(&c)
        drawPlant(&c, t: t, gust: gust)
    }

    // MARK: Pot (grey, with a lighter rim and soil on top)

    private func drawPot(_ c: inout GraphicsContext) {
        var body = Path()
        body.move(to: CGPoint(x: 94, y: 224))
        body.addLine(to: CGPoint(x: 206, y: 224))
        body.addLine(to: CGPoint(x: 194, y: 284))
        body.addQuadCurve(to: CGPoint(x: 106, y: 284), control: CGPoint(x: 150, y: 308))
        body.closeSubpath()
        drawWash(&c, body, base: Palette.pot, deep: Palette.potDeep,
                 blotch: CGPoint(x: 0.45, y: 0.6), line: 2, open: false)

        // The thin band line just under the rim
        var band = Path()
        band.move(to: CGPoint(x: 100, y: 246))
        band.addQuadCurve(to: CGPoint(x: 200, y: 246), control: CGPoint(x: 150, y: 256))
        c.stroke(band, with: .color(Palette.ink.opacity(0.7)),
                 style: StrokeStyle(lineWidth: 1.4, lineCap: .round))

        // A few short pen strokes for shading on the right side
        var ticks = Path()
        for i in 0..<3 {
            let y = 262 + CGFloat(i) * 6
            ticks.move(to: CGPoint(x: 168, y: y))
            ticks.addLine(to: CGPoint(x: 182 - CGFloat(i) * 2, y: y))
        }
        c.stroke(ticks, with: .color(Palette.ink.opacity(0.6)),
                 style: StrokeStyle(lineWidth: 1.2, lineCap: .round))

        // Rim and soil, seen from slightly above
        drawWash(&c, Path(ellipseIn: CGRect(x: 90, y: 210, width: 120, height: 26)),
                 base: Palette.rim, deep: Palette.potDeep,
                 blotch: CGPoint(x: 0.3, y: 0.7), line: 2, open: false)
        drawWash(&c, Path(ellipseIn: CGRect(x: 98, y: 213, width: 104, height: 18)),
                 base: Palette.soil, deep: Palette.soilDeep, line: 1.6, open: false)

        // Little stones on the soil
        let stones: [CGRect] = [
            CGRect(x: 114, y: 220, width: 8, height: 4),
            CGRect(x: 128, y: 225, width: 6, height: 3),
            CGRect(x: 170, y: 223, width: 8, height: 4),
            CGRect(x: 184, y: 220, width: 6, height: 3)
        ]
        for rect in stones {
            drawWash(&c, Path(ellipseIn: rect), base: Palette.pebble, deep: Palette.soilDeep,
                     line: 1.1, open: false, detail: false)
        }
    }

    // MARK: Plant (this is the part that moves)

    private func drawPlant(_ c: inout GraphicsContext, t: CGFloat, gust: CGFloat) {
        // The trunk is one curve from the soil (p0) to the top (p2). The wind bends it a little.
        let p0 = CGPoint(x: 150, y: 224)
        let p1 = CGPoint(x: 146 + 2 * gust, y: 180)
        let p2 = CGPoint(x: 152 + 5 * gust, y: 138)

        func trunkPoint(_ u: CGFloat) -> CGPoint {
            let a = (1 - u) * (1 - u)
            let b = 2 * (1 - u) * u
            let d = u * u
            return CGPoint(x: a * p0.x + b * p1.x + d * p2.x,
                           y: a * p0.y + b * p1.y + d * p2.y)
        }

        // Trunk
        var trunk = Path()
        trunk.move(to: p0)
        trunk.addQuadCurve(to: p2, control: p1)
        strokeWood(&c, trunk, width: 9.5)

        // A few small marks on the bark
        var marks = Path()
        for u in [0.2, 0.38, 0.55, 0.72] as [CGFloat] {
            let m = trunkPoint(u)
            marks.move(to: CGPoint(x: m.x - 2, y: m.y))
            marks.addLine(to: CGPoint(x: m.x + 2, y: m.y + 3))
        }
        c.stroke(marks, with: .color(Palette.barkDeep),
                 style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

        // Lower branches first, so the higher ones overlap them.
        let branches: [BranchSpec] = [
            BranchSpec(startU: 0.55, control: CGPoint(x: 126, y: 162), end: CGPoint(x: 98, y: 138),
                       sway: 6, scale: 1.0, leaves: 5, spin: 0.3, phase: 0.0),
            BranchSpec(startU: 0.38, control: CGPoint(x: 172, y: 176), end: CGPoint(x: 198, y: 158),
                       sway: 6, scale: 0.85, leaves: 5, spin: 1.0, phase: 1.2),
            BranchSpec(startU: 1.0, control: CGPoint(x: 138, y: 116), end: CGPoint(x: 118, y: 86),
                       sway: 10, scale: 1.1, leaves: 6, spin: 0.8, phase: 2.1),
            BranchSpec(startU: 1.0, control: CGPoint(x: 182, y: 126), end: CGPoint(x: 212, y: 104),
                       sway: 10, scale: 1.0, leaves: 5, spin: 0.2, phase: 0.7),
            BranchSpec(startU: 1.0, control: CGPoint(x: 160, y: 110), end: CGPoint(x: 166, y: 62),
                       sway: 12, scale: 1.1, leaves: 6, spin: 1.5, phase: 1.7)
        ]

        for b in branches {
            let start = trunkPoint(b.startU)
            let flutter = sin(t * 1.3 + b.phase) * 1.5
            let end = CGPoint(x: b.end.x + gust * b.sway + flutter,
                              y: b.end.y - abs(gust) * 1.5)
            let ctrl = CGPoint(x: b.control.x + gust * b.sway * 0.5, y: b.control.y)

            var branch = Path()
            branch.move(to: start)
            branch.addQuadCurve(to: end, control: ctrl)
            strokeWood(&c, branch, width: 5)

            drawCluster(&c, center: end, scale: b.scale, count: b.leaves,
                        spin: b.spin, t: t, phase: b.phase, gust: gust)
        }
    }

    // A ring of plump leaves around a small bud, like the tips of a jade plant.
    private func drawCluster(_ c: inout GraphicsContext, center: CGPoint, scale: CGFloat,
                             count: Int, spin: CGFloat, t: CGFloat, phase: CGFloat, gust: CGFloat) {
        let bases: [Color] = [Palette.leafA, Palette.leafB, Palette.leafC]
        let deeps: [Color] = [Palette.leafADeep, Palette.leafBDeep, Palette.leafCDeep]

        for i in 0..<count {
            let step = 2 * CGFloat.pi / CGFloat(count)
            let flutter = sin(t * 1.4 + phase + CGFloat(i)) * 0.05
            let angle = spin + CGFloat(i) * step + gust * 0.06 + flutter
            let len = (22 + CGFloat((i * 5) % 7)) * scale
            let half = (10 + CGFloat((i * 3) % 4)) * scale

            let move = CGAffineTransform(translationX: center.x, y: center.y).rotated(by: angle)
            let leaf = leafPath(length: len, half: half).applying(move)
            drawWash(&c, leaf, base: bases[i % 3], deep: deeps[i % 3],
                     blotch: CGPoint(x: 0.55, y: 0.55), line: 1.7, gap: 2.5)
        }

        // The little bud in the middle
        let bud = Path(ellipseIn: CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8))
        drawWash(&c, bud, base: Palette.leafC, deep: Palette.leafADeep,
                 line: 1.3, open: false, detail: false)
    }

    // A plump leaf drawn pointing right from (0, 0); it gets rotated into place afterwards.
    private func leafPath(length: CGFloat, half: CGFloat) -> Path {
        var p = Path()
        p.move(to: .zero)
        p.addCurve(to: CGPoint(x: length, y: 0),
                   control1: CGPoint(x: length * 0.1, y: -half * 1.45),
                   control2: CGPoint(x: length * 0.9, y: -half * 1.35))
        p.addCurve(to: .zero,
                   control1: CGPoint(x: length * 0.9, y: half * 1.35),
                   control2: CGPoint(x: length * 0.1, y: half * 1.45))
        p.closeSubpath()
        return p
    }

    // A branch: dark thin outline, brown body, and a light streak for the lit side.
    private func strokeWood(_ c: inout GraphicsContext, _ path: Path, width: CGFloat) {
        c.stroke(path, with: .color(Palette.ink.opacity(0.85)),
                 style: StrokeStyle(lineWidth: width + 2.2, lineCap: .round))
        c.stroke(path, with: .color(Palette.bark),
                 style: StrokeStyle(lineWidth: width, lineCap: .round))
        c.stroke(path.offsetBy(dx: -width * 0.2, dy: 0), with: .color(Palette.barkLight.opacity(0.7)),
                 style: StrokeStyle(lineWidth: width * 0.3, lineCap: .round))
    }

    // MARK: Scenery pieces

    private func drawCloud(_ c: inout GraphicsContext, x: CGFloat, y: CGFloat, scale: CGFloat) {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: 20))
        p.addQuadCurve(to: CGPoint(x: 14, y: 6), control: CGPoint(x: -4, y: 6))
        p.addQuadCurve(to: CGPoint(x: 36, y: 2), control: CGPoint(x: 20, y: -8))
        p.addQuadCurve(to: CGPoint(x: 58, y: 10), control: CGPoint(x: 54, y: -6))
        p.addQuadCurve(to: CGPoint(x: 66, y: 20), control: CGPoint(x: 72, y: 10))
        p.closeSubpath()
        let move = CGAffineTransform(translationX: x, y: y).scaledBy(x: scale, y: scale)
        drawWash(&c, p.applying(move), base: Palette.cloud, deep: Palette.cloudDeep,
                 line: 1.4, detail: false)
    }

    private func drawBird(_ c: inout GraphicsContext, x: CGFloat, y: CGFloat, t: CGFloat, phase: CGFloat) {
        let flap = sin(t * 3.2 + phase) * 3
        var p = Path()
        p.move(to: CGPoint(x: x - 8, y: y))
        p.addQuadCurve(to: CGPoint(x: x, y: y + 3), control: CGPoint(x: x - 4, y: y - 4 - flap))
        p.addQuadCurve(to: CGPoint(x: x + 8, y: y), control: CGPoint(x: x + 4, y: y - 4 - flap))
        c.stroke(p, with: .color(Palette.ink.opacity(0.8)),
                 style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
    }

    private func drawTuft(_ c: inout GraphicsContext, x: CGFloat, y: CGFloat, h: CGFloat, sway: CGFloat) {
        var p = Path()
        let offsets: [CGFloat] = [-7, 0, 7]
        for (i, dx) in offsets.enumerated() {
            let isMiddle = (i == 1)
            let bladeHeight = isMiddle ? h : h * 0.75
            let lean = dx * 0.6 + sway * (isMiddle ? 1.0 : 0.7)
            p.move(to: CGPoint(x: x + dx * 0.4, y: y))
            p.addQuadCurve(to: CGPoint(x: x + dx + lean, y: y - bladeHeight),
                           control: CGPoint(x: x + dx * 0.5, y: y - bladeHeight * 0.55))
        }
        c.stroke(p, with: .color(Palette.ink.opacity(0.85)),
                 style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
        c.stroke(p, with: .color(Palette.grass),
                 style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
    }

    private func drawFlower(_ c: inout GraphicsContext, x: CGFloat, y: CGFloat,
                            height: CGFloat, sway: CGFloat, color: Color, deep: Color) {
        let head = CGPoint(x: x + sway, y: y - height)

        var stem = Path()
        stem.move(to: CGPoint(x: x, y: y))
        stem.addQuadCurve(to: head, control: CGPoint(x: x, y: y - height * 0.5))
        c.stroke(stem, with: .color(Palette.ink.opacity(0.85)),
                 style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
        c.stroke(stem, with: .color(Palette.grass),
                 style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

        for i in 0..<5 {
            let a = CGFloat(i) * 2 * CGFloat.pi / 5
            let cx = head.x + cos(a) * 6
            let cy = head.y + sin(a) * 6
            let petal = Path(ellipseIn: CGRect(x: cx - 5, y: cy - 5, width: 10, height: 10))
            drawWash(&c, petal, base: color, deep: deep, line: 1.2, open: false, detail: false)
        }
        let middle = Path(ellipseIn: CGRect(x: head.x - 4, y: head.y - 4, width: 8, height: 8))
        drawWash(&c, middle, base: Palette.yellow, deep: Palette.sunDeep, line: 1.2, open: false, detail: false)
    }

    // MARK: The watercolor-and-ink look
    // With detail on:
    //  1) the color is shifted a little inside the outline, leaving a thin white gap (a highlight)
    //  2) a darker patch of pigment sits inside the shape
    //  3) the edges are a little darker, like paint pooling
    // Then a thin dark outline goes on top. With open on, the outline stops short of
    // closing, like a quick pen sketch.

    private func drawWash(_ c: inout GraphicsContext, _ path: Path,
                          base: Color, deep: Color,
                          blotch: CGPoint = CGPoint(x: 0.4, y: 0.6),
                          line: CGFloat = 1.8,
                          open: Bool = true,
                          detail: Bool = true,
                          gap: CGFloat = 2) {
        if detail {
            let r = path.boundingRect
            c.drawLayer { layer in
                layer.clip(to: path)
                layer.fill(path.offsetBy(dx: gap, dy: gap), with: .color(base))

                let bw = r.width * 0.75
                let bh = r.height * 0.6
                let blob = Path(ellipseIn: CGRect(x: r.minX + r.width * blotch.x - bw / 2,
                                                  y: r.minY + r.height * blotch.y - bh / 2,
                                                  width: bw, height: bh))
                layer.fill(blob, with: .color(deep.opacity(0.45)))
                layer.stroke(path, with: .color(deep.opacity(0.35)), lineWidth: 4)
            }
        } else {
            c.fill(path, with: .color(base.opacity(0.9)))
        }

        let outline = open ? path.trimmedPath(from: 0.03, to: 0.95) : path
        c.stroke(outline, with: .color(Palette.ink.opacity(0.9)),
                 style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
    }
}

struct MainMenuView_Previews: PreviewProvider {
    static var previews: some View {
        MainMenuView()
    }
}
