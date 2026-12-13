import SwiftUI

// MARK: - Saving which plants are discovered
// Discovered plant ids are saved as one comma-separated string in UserDefaults.
// When the player harvests a plant for the first time, the game calls, for example:
//     NotebookStore.discover("strawberry")
// and the notebook updates by itself.

enum NotebookStore {
    static let key = "discoveredPlants"

    static func discovered() -> Set<String> {
        let raw = UserDefaults.standard.string(forKey: key) ?? ""
        return Set(raw.split(separator: ",").map { String($0) })
    }

    static func discover(_ id: String) {
        var found = discovered()
        guard !found.contains(id) else { return }
        found.insert(id)
        UserDefaults.standard.set(found.sorted().joined(separator: ","), forKey: key)
    }

    static func reset() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

// MARK: - The plants in the index
// To add a plant, add one line here. "id" is what you pass to NotebookStore.discover.

private struct PlantEntry: Identifiable {
    let id: String
    let name: String
    let emoji: String   // placeholder picture until you have real art
    let note: String
}

private let plantEntries: [PlantEntry] = [
    PlantEntry(id: "strawberry", name: "Strawberry",    emoji: "🍓", note: "Sweet little berries. Likes a steady drink."),
    PlantEntry(id: "tomato",     name: "Cherry Tomato", emoji: "🍅", note: "Thirsty every 12 hours, but worth it."),
    PlantEntry(id: "basil",      name: "Basil",         emoji: "🌿", note: "A quick grower. Water it daily."),
    PlantEntry(id: "sunflower",  name: "Sunflower",     emoji: "🌻", note: "Tall, sunny and cheerful."),
    PlantEntry(id: "cactus",     name: "Cactus",        emoji: "🌵", note: "Very relaxed. Water it now and then.")
]

// MARK: - Notebook screen

struct NotebookView: View {
    @AppStorage(NotebookStore.key) private var discoveredRaw: String = ""
    // Drives the gentle pulse of the "?" marks.
    @State private var pulse = false

    private var found: Set<String> {
        Set(discoveredRaw.split(separator: ",").map { String($0) })
    }

    var body: some View {
        ZStack {
            NB.paper.ignoresSafeArea()

            NotebookBackground()
                .padding(.horizontal, 22)
                .padding(.top, 72)
                .padding(.bottom, 14)
                .overlay {
                    pageContent
                }
        }
        .navigationTitle("")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .withBackButton()
        .onAppear {
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        
    }

    // Everything written on the page (the page itself is drawn by NotebookBackground).
    private var pageContent: some View {
        let foundSet = found
        return ScrollView {
            VStack(spacing: 0) {
                header(foundCount: foundSet.count)

                ForEach(Array(plantEntries.enumerated()), id: \.element.id) { index, entry in
                    PlantRow(number: index + 1,
                             entry: entry,
                             isFound: foundSet.contains(entry.id),
                             pulse: pulse)
                    if index < plantEntries.count - 1 {
                        DashedDivider()
                    }
                }

                #if DEBUG
                debugButtons
                #endif
            }
            .padding(.top, 4)
        }
        .scrollIndicators(.hidden)
        .padding(.leading, 56)   // leaves room for the binding on the left
        .padding(.trailing, 32)
        .padding(.top, 34)       // leaves room for the tape at the top
        .padding(.bottom, 28)
    }

    private func header(foundCount: Int) -> some View {
        VStack(spacing: 8) {
            Text("\(foundCount) of \(plantEntries.count) discovered")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundColor(NB.ink.opacity(0.65))
            HStack(spacing: 7) {
                ForEach(0..<plantEntries.count, id: \.self) { i in
                    Image(systemName: i < foundCount ? "heart.fill" : "heart")
                        .font(.system(size: 13))
                        .foregroundColor(NB.rose)
                }
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 14)
    }

    #if DEBUG
    // Only exists while you are testing (it is left out of the App Store version).
    private var debugButtons: some View {
        HStack(spacing: 18) {
            Button("Unlock next (test)") { unlockNext() }
            Button("Reset") { NotebookStore.reset() }
        }
        .font(.system(.caption, design: .rounded).weight(.semibold))
        .foregroundColor(NB.rose)
        .padding(.top, 14)
    }

    private func unlockNext() {
        if let next = plantEntries.first(where: { !found.contains($0.id) }) {
            NotebookStore.discover(next.id)
        }
    }
    #endif
}

// MARK: - One line in the index
// Discovered: a pastel circle with the plant, its name and a note.
// Not discovered yet: a dashed circle with a pulsing "?".

private struct PlantRow: View {
    let number: Int
    let entry: PlantEntry
    let isFound: Bool
    let pulse: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(String(format: "%02d", number))
                .font(.system(.footnote, design: .rounded).weight(.bold))
                .foregroundColor(NB.ink.opacity(0.35))
                .frame(width: 22)

            thumbnail

            VStack(alignment: .leading, spacing: 3) {
                Text(isFound ? entry.name : "???")
                    .font(.system(.headline, design: .rounded))
                    .foregroundColor(NB.ink.opacity(isFound ? 1 : 0.5))
                Text(isFound ? entry.note : "Keep growing to find me!")
                    .font(.system(.caption, design: .rounded))
                    .foregroundColor(NB.ink.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Image(systemName: isFound ? "heart.fill" : "lock.fill")
                .font(.system(size: 13))
                .foregroundColor(NB.rose.opacity(isFound ? 1 : 0.5))
        }
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if isFound {
            let warm = number % 2 == 0
            ZStack {
                Circle().fill(warm ? NB.roseSoft : NB.sageSoft)
                Circle().stroke(warm ? NB.rose : NB.sage, lineWidth: 1.8)
                Text(entry.emoji).font(.system(size: 28))
            }
            .frame(width: 56, height: 56)
        } else {
            ZStack {
                Circle().fill(Color.white.opacity(0.7))
                Circle().strokeBorder(NB.rose.opacity(0.8),
                                      style: StrokeStyle(lineWidth: 1.8, dash: [4, 4]))
                Text("?")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(NB.rose)
                    .scaleEffect(pulse ? 1.12 : 0.92)
            }
            .frame(width: 56, height: 56)
        }
    }
}

private struct DashedDivider: View {
    var body: some View {
        HLine()
            .stroke(NB.rose.opacity(0.45),
                    style: StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: [4, 6]))
            .frame(height: 1)
    }
}

private struct HLine: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return p
    }
}

// MARK: - The open notebook (drawn in code, so it fits every screen)
// A cream page with a dot grid, pastel binding rings on the left, a few pages peeking out
// underneath, a bookmark ribbon, and a piece of washi tape holding the title.

private struct NotebookBackground: View {
    private let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Pages underneath, peeking out on the right and bottom
            ForEach(1..<4) { i in
                shape.fill(NB.page)
                    .overlay(shape.stroke(NB.ink.opacity(0.25), lineWidth: 1.4))
                    .padding(.trailing, 14)
                    .padding(.bottom, 14)
                    .offset(x: CGFloat(i) * 4, y: CGFloat(i) * 4)
            }

            // The top page
            ZStack(alignment: .topLeading) {
                shape.fill(NB.page)
                DotGrid().clipShape(shape)
                shape.stroke(NB.ink.opacity(0.5), lineWidth: 1.8)
                BindingRings()
            }
            .padding(.trailing, 14)
            .padding(.bottom, 14)

            // Bookmark ribbon at the top right
            Ribbon()
                .fill(NB.rose)
                .overlay(Ribbon().stroke(NB.ink.opacity(0.45), lineWidth: 1.4))
                .frame(width: 22, height: 64)
                .padding(.trailing, 14 + 34)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .offset(y: -6)

            // Washi tape with the title
            Tape()
                .padding(.trailing, 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .offset(y: -18)
        }
    }
}

private struct DotGrid: View {
    var body: some View {
        Canvas { context, size in
            let step: CGFloat = 22
            var y: CGFloat = 22
            while y < size.height - 8 {
                var x: CGFloat = 58
                while x < size.width - 8 {
                    let dot = Path(ellipseIn: CGRect(x: x - 1.1, y: y - 1.1, width: 2.2, height: 2.2))
                    context.fill(dot, with: .color(NB.sage.opacity(0.35)))
                    x += step
                }
                y += step
            }
        }
    }
}

// Pastel coil rings going through punched holes along the left edge
private struct BindingRings: View {
    var body: some View {
        GeometryReader { geo in
            let count = max(0, Int((geo.size.height - 60) / 38))
            ForEach(0..<count, id: \.self) { i in
                let y = 46 + CGFloat(i) * 38
                ZStack {
                    Circle()
                        .fill(NB.paper)
                        .overlay(Circle().stroke(NB.ink.opacity(0.3), lineWidth: 1))
                        .frame(width: 10, height: 10)
                        .position(x: 20, y: y)
                    Capsule()
                        .fill(NB.roseSoft)
                        .overlay(Capsule().stroke(NB.rose, lineWidth: 2))
                        .frame(width: 38, height: 11)
                        .position(x: 8, y: y)
                }
            }
        }
    }
}

private struct Ribbon: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - rect.width * 0.35))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

private struct Tape: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5, style: .continuous).fill(NB.tape)
            Canvas { context, size in
                var stripes = Path()
                var x = -size.height
                while x < size.width {
                    stripes.move(to: CGPoint(x: x, y: size.height))
                    stripes.addLine(to: CGPoint(x: x + size.height, y: 0))
                    x += 11
                }
                context.stroke(stripes, with: .color(Color.white.opacity(0.5)), lineWidth: 3)
            }
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))

            Text("Plant Index")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(NB.ink)
        }
        .frame(width: 190, height: 38)
        .rotationEffect(.degrees(-2))
    }
}

// MARK: - Colors (the same soft palette as the main menu)

private enum NB {
    static let paper    = Color(hex: 0xFBFAF7)
    static let page     = Color(hex: 0xFFFEFA)
    static let ink      = Color(hex: 0x4A3B38)
    static let sage     = Color(hex: 0x7FA070)
    static let sageSoft = Color(hex: 0xE4EDDA)
    static let rose     = Color(hex: 0xD99AA3)
    static let roseSoft = Color(hex: 0xF9E8EA)
    static let tape     = Color(hex: 0xF6D3D8)
}

fileprivate extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

struct NotebookView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            NotebookView()
        }
    }
}
