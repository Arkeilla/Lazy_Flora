import SwiftUI

// MARK: - The game screen
// Shows the plant in its pot, a water gauge, and one big button (Water, or Harvest when ripe).
// When the pot is empty it shows the seed choice instead.
//
// It reads everything from GameStore, which the app creates once and shares (see setup steps).
// Replace the contents of your existing GameView.swift with this file.
//
// In Debug builds (while you run from Xcode) there is a small row of time-travel buttons at the
// bottom, because real plants take days to grow. They are left out of a finished build.

// Colours (same as the menu). A function instead of an extension, so it can't clash with your other files.
private func gv(_ hex: UInt32) -> Color {
    Color(red: Double((hex >> 16) & 0xFF) / 255,
          green: Double((hex >> 8) & 0xFF) / 255,
          blue: Double(hex & 0xFF) / 255)
}
private let gvInk = gv(0x4A3B38)
private let gvSage = gv(0x7FA070)
private let gvSageSoft = gv(0xE4EDDA)
private let gvRose = gv(0xD99AA3)
private let gvRoseSoft = gv(0xF9E8EA)
private let gvPaper = gv(0xFBFAF7)
// Growth bar: a soft butter yellow, so it reads as different from the sage water bar.
private let gvButter = gv(0xF0CF8E)
private let gvButterSoft = gv(0xFBF1DC)
private let gvButterLine = gv(0xE3B76B)

/// The game's clock. Real time, plus the debug time-travel offset in debug builds only.
/// Every place that plants, waters or harvests must use this, so the dates all agree.
private func gvNow(_ date: Date = Date()) -> Date {
    #if DEBUG
    return date.addingTimeInterval(UserDefaults.standard.double(forKey: "debugHours") * 3600)
    #else
    return date
    #endif
}

struct GameView: View {
    @EnvironmentObject var game: GameStore
    @Environment(\.scenePhase) private var scenePhase

    // Debug only: pretend this many hours have passed. Saved on the device, so it survives
    // leaving this screen and relaunching. Without that, the saved plant would be "from the future"
    // and look frozen as soon as you left.
    @AppStorage("debugHours") private var debugHours: Double = 0

    private func shifted(_ date: Date = Date()) -> Date {
        gvNow(date)
    }

    var body: some View {
        ZStack {
            gvPaper.ignoresSafeArea()

            if game.needsSeed {
                SeedChoiceView()
            } else {
                // Redraws every 20 seconds so the gauge slowly drains while you watch.
                TimelineView(.periodic(from: Date(), by: 20)) { context in
                    plantScreen(now: shifted(context.date))
                }
            }

            #if DEBUG
            debugPanel
            #endif
        }
        .withBackButton()
        .onAppear { game.refresh(now: shifted()) }
        .onChange(of: scenePhase) { phase in
            if phase == .active { game.refresh(now: shifted()) }
        }
    }

    // MARK: Plant screen

    @ViewBuilder
    private func plantScreen(now: Date) -> some View {
        if let species = game.currentSpecies, let snap = game.snapshot(now: now) {
            VStack(spacing: 16) {
                Spacer(minLength: 64)

                PlantStack(plant: species.id, stage: snap.stageIndex)
                    .saturation(snap.status == .wilted ? 0.45 : 1.0)
                    .animation(.easeInOut(duration: 0.6), value: snap.stageIndex)
                    .animation(.easeInOut(duration: 0.6), value: snap.status == .wilted)
                    .frame(maxWidth: 360)
                    .padding(.horizontal, 24)

                VStack(spacing: 4) {
                    Text(species.name)
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .foregroundColor(gvInk)
                    Text("\(snap.stageName) · \(statusLine(snap.status))")
                        .font(.system(size: 15, weight: .regular, design: .rounded))
                        .foregroundColor(gvInk.opacity(0.6))
                }

                gauge(snap, species)

                Button(action: {
                    if snap.status == .readyToHarvest {
                        game.harvest(now: now)
                    } else {
                        game.water(now: now)
                    }
                }) {
                    Text(snap.status == .readyToHarvest ? "Harvest" : "Water")
                        .frame(maxWidth: 220)
                }
                .buttonStyle(GameButtonStyle(fill: snap.status == .readyToHarvest ? gvRoseSoft : gvSageSoft,
                                             outline: snap.status == .readyToHarvest ? gvRose : gvSage))

                Spacer(minLength: 56)
            }
        }
    }

    // Two small bars: the water (drains with time) and the growth (only ever goes up).
    private func gauge(_ snap: PlantSnapshot, _ species: PlantSpecies) -> some View {
        VStack(spacing: 16) {
            waterBar(snap)
            growthBar(snap, species)
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: 440)
    }

    private func waterBar(_ snap: PlantSnapshot) -> some View {
        let thirsty = snap.status == .thirsty || snap.status == .wilted
        return VStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "drop.fill")
                Text(gaugeText(snap))
                Spacer()
            }
            .font(.system(size: 13, weight: .regular, design: .rounded))
            .foregroundColor(gvInk.opacity(0.6))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(thirsty ? gvRoseSoft : gvSageSoft)
                    Capsule()
                        .fill(thirsty ? gvRose : gvSage)
                        .frame(width: max(0, geo.size.width * CGFloat(snap.gaugeFraction)))
                        .animation(.easeOut(duration: 0.5), value: snap.gaugeFraction)
                }
                .overlay(Capsule().stroke(thirsty ? gvRose : gvSage, lineWidth: 1.5))
            }
            .frame(height: 14)
        }
    }

    // Fill = real growth (growth hours / hours to fully grown). The faint notches mark where
    // each new stage of the picture begins, so you can see how far the next change is.
    private func growthBar(_ snap: PlantSnapshot, _ species: PlantSpecies) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "leaf.fill")
                Text("Growth")
                Spacer()
                Text("\(Int((snap.progress * 100).rounded()))%")
            }
            .font(.system(size: 12, weight: .regular, design: .rounded))
            .foregroundColor(gvInk.opacity(0.6))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(gvButterSoft)
                    Capsule()
                        .fill(gvButter)
                        .frame(width: max(0, geo.size.width * CGFloat(snap.progress)))
                        .animation(.easeOut(duration: 0.5), value: snap.progress)
                    ForEach(Array(species.stageStartHours.dropFirst().dropLast()), id: \.self) { start in
                        Rectangle()
                            .fill(gvInk.opacity(0.15))
                            .frame(width: 1.5)
                            .offset(x: geo.size.width * CGFloat(start / species.matureHours) - 0.75)
                    }
                }
                .clipShape(Capsule())
                .overlay(Capsule().stroke(gvButterLine, lineWidth: 1.5))
            }
            .frame(height: 10)
        }
    }

    private func statusLine(_ status: PlantStatus) -> String {
        switch status {
        case .growing: return "growing"
        case .thirsty: return "thirsty"
        case .wilted: return "wilted"
        case .readyToHarvest: return "ready!"
        }
    }

    private func gaugeText(_ snap: PlantSnapshot) -> String {
        switch snap.status {
        case .growing: return "Water lasts \(hoursText(snap.hoursUntilThirsty))"
        case .thirsty: return "Thirsty, growth paused"
        case .wilted: return "Wilted, please water me"
        case .readyToHarvest: return "Fully grown"
        }
    }

    private func hoursText(_ hours: Double) -> String {
        let minutes = max(0, Int(hours * 60))
        let h = minutes / 60
        let m = minutes % 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }

    // MARK: Debug time travel

    #if DEBUG
    /// Shows the real numbers behind the screen, so you can see time-travel working.
    private var debugLine: String {
        let snap = game.snapshot(now: shifted())
        let grown = String(format: "%.1f", snap?.growthHours ?? 0)
        let total = Int(game.currentSpecies?.matureHours ?? 0)
        return "DEBUG: +\(Int(debugHours))h shifted · growth \(grown)h of \(total)h"
    }

    private var debugPanel: some View {
        VStack {
            Spacer()
            HStack(spacing: 8) {
                ForEach([6.0, 24.0, 72.0], id: \.self) { h in
                    Button("+\(Int(h))h") { debugHours += h; game.refresh(now: shifted()) }
                }
                Button("Reset") { game.resetEverything(); debugHours = 0 }
            }
            .font(.system(size: 12, design: .rounded))
            .buttonStyle(.bordered)
            .padding(.bottom, 6)
            Text(debugLine).font(.system(size: 10)).foregroundColor(gvInk.opacity(0.4))
                .padding(.bottom, 4)
        }
    }
    #endif
}

// MARK: - Seed choice (empty pot)

private struct SeedChoiceView: View {
    @EnvironmentObject var game: GameStore
    @State private var starter: [String] = []
    @State private var offer = SeedChoices.Offer(knownID: nil, mysteryID: nil)
    // The seeds currently on offer, saved so leaving the screen (or the app) doesn't re-roll them.
    // Looks like "first:strawberry,basil,cactus" or "next:cactus,basil" ("-" means none).
    @AppStorage("seedOffer") private var savedOffer: String = ""

    private var mode: String { game.isFirstRun ? "first" : "next" }

    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 64)
            Text(game.isFirstRun ? "Pick your first seed" : "Pick your next seed")
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundColor(gvInk)
            Text(game.isFirstRun ? "Three little seeds. Choose one to plant." : "Something you know, or a surprise.")
                .font(.system(size: 15, design: .rounded))
                .foregroundColor(gvInk.opacity(0.6))

            HStack(spacing: 12) {
                if game.isFirstRun {
                    ForEach(starter, id: \.self) { id in
                        seedCard(id: id, mystery: false, caption: nil)
                    }
                } else {
                    if let id = offer.knownID { seedCard(id: id, mystery: false, caption: "A plant you know") }
                    if let id = offer.mysteryID { seedCard(id: id, mystery: true, caption: "Mystery seed") }
                }
            }
            .padding(.horizontal, 16)
            Spacer()
        }
        .onAppear {
            if starter.isEmpty && offer.knownID == nil && offer.mysteryID == nil {
                loadOffer()
            }
        }
    }

    // Use the saved seeds if they are still valid for this moment, otherwise roll new ones.
    private func loadOffer() {
        let parts = savedOffer.components(separatedBy: ":")
        if parts.count == 2, parts[0] == mode {
            let ids = parts[1].components(separatedBy: ",")
            let valid = ids.allSatisfy { $0 == "-" || SpeciesLibrary.species(withID: $0) != nil }
            if valid {
                if mode == "first" {
                    starter = ids
                    return
                } else if ids.count == 2 {
                    offer = SeedChoices.Offer(knownID: ids[0] == "-" ? nil : ids[0],
                                              mysteryID: ids[1] == "-" ? nil : ids[1])
                    return
                }
            }
        }
        starter = SeedChoices.starterIDs()
        offer = SeedChoices.offer(discovered: game.data.discovered)
        savedOffer = mode == "first"
            ? "first:" + starter.joined(separator: ",")
            : "next:\(offer.knownID ?? "-"),\(offer.mysteryID ?? "-")"
    }

    private func seedCard(id: String, mystery: Bool, caption: String?) -> some View {
        let name = SpeciesLibrary.species(withID: id)?.name ?? ""
        return Button(action: {
            savedOffer = ""   // this choice is used up, so the next pick rolls fresh seeds
            game.plant(id, now: gvNow())
        }) {
            VStack(spacing: 8) {
                PlantThumb(id: id, silhouette: mystery)
                Text(mystery ? "???" : name)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(gvInk)
                if let caption = caption {
                    Text(caption)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundColor(gvInk.opacity(0.55))
                }
            }
            .frame(maxWidth: 170)
            .padding(.vertical, 14)
            .padding(.horizontal, 8)
            .background(RoundedRectangle(cornerRadius: 22).fill(mystery ? gvRoseSoft : gvSageSoft))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(mystery ? gvRose : gvSage, lineWidth: 1.8))
        }
        .buttonStyle(PlainPressStyle())
    }
}

// The grown plant, cropped close. A silhouette (mystery) is the same picture painted one flat colour.
private struct PlantThumb: View {
    let id: String
    let silhouette: Bool

    var body: some View {
        Image("\(id)_4")
            .resizable()
            .renderingMode(silhouette ? .template : .original)
            .aspectRatio(contentMode: .fit)
            .foregroundColor(gv(0xD9C2C6))
            .scaleEffect(1.25, anchor: UnitPoint(x: 0.5, y: 0.42))
            .frame(width: 110, height: 120)
            .clipped()
    }
}

// MARK: - Button styles (soft, flat, no shadows, same as the menu)

private struct GameButtonStyle: ButtonStyle {
    let fill: Color
    let outline: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 20, weight: .semibold, design: .rounded))
            .foregroundColor(gvInk)
            .padding(.vertical, 14)
            .padding(.horizontal, 28)
            .background(Capsule().fill(fill))
            .overlay(Capsule().stroke(outline, lineWidth: 1.8))
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private struct PlainPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
