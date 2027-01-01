import SwiftUI
import Combine   // for the 20-second timer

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
// Water drops: a soft pastel blue
private let gvDrop = gv(0xA9D3E6)
private let gvDropLine = gv(0x7FB5CE)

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

    // MARK: Settings

    // Turned on from the settings popup. By default the water and growth bars are hidden.
    @AppStorage("showBars") private var showBars = false
    @AppStorage("remindersOn") private var remindersOn = true

    // MARK: Watering can (drag it onto the plant)

    // The can is small in its corner. It swells a little while you drag it, and a lot while it pours.
    private let canW: CGFloat = 56
    private let canAspect: CGFloat = 336.0 / 600.0
    // Where the spout head is inside the can picture (fractions across and down). The can tips around it.
    private let tipAnchor = UnitPoint(x: 0.105, y: 0.209)
    // How far the can sits from the top-right corner.
    private let canMargin = CGPoint(x: 78, y: 14)

    @State private var canPhase: CanPhase = .home
    @State private var canOffset: CGSize = .zero      // how far the can has moved from its corner
    @State private var dragScale: CGFloat = 1         // the plant swells as the can gets closer
    @State private var bounce = false                 // a little hop when the water lands
    @State private var isWatering = false
    @State private var dropsStart: Date? = nil
    @State private var happyStart: Date? = nil        // hearts and sparkles after the water lands
    @State private var squash = CGSize(width: 1, height: 1)   // the plant squishes a little when watered
    @State private var sway: Double = 0                        // and wiggles side to side
    @State private var clock = Date()                 // ticks every 20 seconds so the screen stays current

    // The harvest celebration
    @State private var harvestStart: Date? = nil      // when the petals started
    @State private var isHarvesting = false
    @State private var hop = false                    // the plant hops when you pick it
    @State private var toast: String? = nil           // "Cherry Tomato added to your journal"

    private func startHarvest() {
        guard !isHarvesting else { return }
        isHarvesting = true
        let id = game.currentSpecies?.id ?? ""

        // 1. The plant hops and petals burst out of the pot.
        harvestStart = Date()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { hop = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { hop = false }
        }
        // 2. A note slides up to say it went into the journal.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeOut(duration: 0.3)) { toast = id }
        }
        // 3. The plant is picked: it is saved to the journal and the pot empties (the seed choice fades in).
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.easeInOut(duration: 0.4)) { _ = game.harvest(now: gvNow()) }
            harvestStart = nil
            isHarvesting = false
        }
        // 4. The note fades away.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.6) {
            withAnimation(.easeIn(duration: 0.4)) { toast = nil }
        }
    }

    private var isRipe: Bool {
        game.snapshot(now: shifted())?.status == .readyToHarvest
    }

    private var canAngle: Double {
        switch canPhase {
        case .home: return 0
        case .dragging: return -12
        case .pouring: return -50
        }
    }

    private var canScale: CGFloat {
        switch canPhase {
        case .home: return 1.0
        case .dragging: return 1.3
        case .pouring: return 2.3
        }
    }

    // Where everything is, worked out from the screen size. Because the game places the plant
    // and the can with these same numbers, "is the can over the plant?" is always exact.
    private func plantRect(in size: CGSize) -> CGRect {
        let w = max(100, min(380, size.width - 40))
        let h = w * 1720.0 / 1560.0            // the plant pictures are 1560 x 1720
        let block = h + 16 + 56 + 16 + 52      // plant, name, gap, hint or button
        let top = max(64, (size.height - block) / 2 - 12)
        return CGRect(x: (size.width - w) / 2, y: top, width: w, height: h)
    }

    private func canHomeRect(in size: CGSize) -> CGRect {
        CGRect(x: size.width - canMargin.x - canW, y: canMargin.y,
               width: canW, height: canW * canAspect)
    }

    /// Where the water lands: always on the TOP of the plant, whatever its size. The can rises with
    /// the plant as it grows. (The numbers are measured from the plant pictures: the highest point of
    /// each plant at each stage, as fractions across and down the picture.)
    private func impactPoint(in plant: CGRect) -> CGPoint {
        let stage = game.snapshot(now: shifted())?.stageIndex ?? 0
        let id = game.currentSpecies?.id ?? ""
        let tops = gvPlantTops[id] ?? gvPlantTops["cactus"]!
        let top = tops[min(max(stage, 0), tops.count - 1)]
        // A little below the very top, so the water lands on the plant and not above it.
        return CGPoint(x: plant.minX + plant.width * top.x,
                       y: plant.minY + plant.height * (top.y + 0.03))
    }

    /// Where the spout head must be while pouring: up and to the right of the landing spot, with
    /// enough room for a visible stream, and never so high that it runs into the top buttons.
    private func pourTip(in plant: CGRect) -> CGPoint {
        let impact = impactPoint(in: plant)
        let wanted = impact.y - plant.height * 0.17
        let y = min(max(wanted, 78), impact.y - 44)
        return CGPoint(x: impact.x + plant.width * 0.07, y: y)
    }

    private func canView(home: CGRect, plant: CGRect) -> some View {
        Image("WateringCan")
            .resizable()
            .scaledToFit()
            .frame(width: canW, height: canW * canAspect)
            .scaleEffect(canScale, anchor: tipAnchor)
            .rotationEffect(.degrees(canAngle), anchor: tipAnchor)
            .offset(canOffset)
            .opacity(isRipe ? 0.35 : 1)
            // The gesture sits before .position, so only the can itself can be grabbed.
            .gesture(canDrag(home: home, plant: plant))
            .allowsHitTesting(!isWatering && !isRipe)
            .position(x: home.midX, y: home.midY)
    }

    private func canDrag(home: CGRect, plant: CGRect) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("gameSpace"))
            .onChanged { value in
                if canPhase == .home {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { canPhase = .dragging }
                }
                // The can follows the finger exactly (no animation).
                canOffset = value.translation

                // The plant grows the closer the finger gets to it: 1.0 at the start, 1.08 on top of it.
                let centre = CGPoint(x: plant.midX, y: plant.midY)
                let start = hypot(value.startLocation.x - centre.x, value.startLocation.y - centre.y)
                let dist = hypot(value.location.x - centre.x, value.location.y - centre.y)
                let closeness = start > 1 ? max(0, min(1, 1 - dist / start)) : 0
                dragScale = 1 + 0.08 * closeness
            }
            .onEnded { value in
                // Let go on top of the plant: water it. Anywhere else: the can goes back to its corner.
                if plant.insetBy(dx: -10, dy: -10).contains(value.location) {
                    startPour(home: home, plant: plant)
                } else {
                    returnHome()
                }
            }
    }

    private func returnHome() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) {
            canOffset = .zero
            canPhase = .home
            dragScale = 1
        }
    }

    // The same effect as the old Water button: the water is added (and the gauge refills)
    // at the moment the first drops land.
    private func startPour(home: CGRect, plant: CGRect) {
        guard !isWatering else { return }
        isWatering = true

        // Where the spout head is at home, and how far it must travel to reach the pouring spot.
        let homeTip = CGPoint(x: home.minX + home.width * tipAnchor.x,
                              y: home.minY + home.height * tipAnchor.y)
        let target = pourTip(in: plant)
        let move = CGSize(width: target.x - homeTip.x, height: target.y - homeTip.y)

        // 1. Glide over the pot; the plant settles back to normal size.
        withAnimation(.easeInOut(duration: 0.4)) {
            canOffset = move
            dragScale = 1
        }
        // 2. Tip to pour.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeInOut(duration: 0.3)) { canPhase = .pouring }
        }
        // 3. The stream starts once the can has tipped.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { dropsStart = Date() }
        // 4. The first water lands on the soil: the gauge fills and the plant reacts.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) {
            game.water(now: gvNow())
            happyStart = Date()
            plantReacts()
        }
        // 5. The can tips back and floats home while the last drops are still landing.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeInOut(duration: 0.55)) {
                canPhase = .home
                canOffset = .zero
            }
        }
        // 6. Done: the can can be dragged again.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { isWatering = false }
        // 7. Clean up the water and hearts once they have faded.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.6) {
            dropsStart = nil
            happyStart = nil
        }
    }

    /// Squash, stretch, then a little side-to-side wiggle, like a happy plant drinking.
    private func plantReacts() {
        func step(_ delay: Double, _ animation: Animation, _ change: @escaping () -> Void) {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(animation, change)
            }
        }
        step(0.00, .easeOut(duration: 0.10)) { squash = CGSize(width: 1.06, height: 0.93) }          // squash
        step(0.12, .spring(response: 0.25, dampingFraction: 0.4)) {                                   // stretch up
            squash = CGSize(width: 0.97, height: 1.07); sway = 3
        }
        step(0.32, .spring(response: 0.3, dampingFraction: 0.5)) {
            squash = CGSize(width: 1.02, height: 0.99); sway = -2.5
        }
        step(0.55, .spring(response: 0.4, dampingFraction: 0.6)) { sway = 1.5 }
        step(0.75, .spring(response: 0.45, dampingFraction: 0.7)) {
            squash = CGSize(width: 1, height: 1); sway = 0
        }
    }

    // MARK: Body

    var body: some View {
        ZStack {
            gvPaper.ignoresSafeArea()

            if game.needsSeed {
                SeedChoiceView()
            } else {
                GeometryReader { geo in
                    gameLayer(size: geo.size)
                }
            }

            #if DEBUG
            debugPanel
            #endif

            // The "added to your journal" note. It lives out here so it stays up after the pot empties.
            if let toast = toast {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.85))
                        Circle().stroke(gv(0x5E8A52).opacity(0.5), lineWidth: 1.4)
                        PlantThumb(id: toast, size: CGSize(width: 28, height: 28))
                    }
                    .frame(width: 42, height: 42)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(SpeciesLibrary.species(withID: toast)?.name ?? "Plant")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(gvInk)
                        HStack(spacing: 4) {
                            Text("added to your journal")
                                .font(.system(size: 12, design: .rounded))
                                .foregroundColor(gvInk.opacity(0.6))
                            Image(systemName: "heart.fill")
                                .font(.system(size: 8))
                                .foregroundColor(gvRose)
                        }
                    }
                }
                .padding(.vertical, 8)
                .padding(.leading, 10)
                .padding(.trailing, 20)
                .modifier(GamePatch(top: gv(0xEEF4E6), bottom: gv(0xDCE9D0), line: gvSage, radius: 22))
                // Top of the screen, between the back button and the gear, so it never sits on
                // the Harvest button or the seed cards.
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 4)
                .transition(.move(edge: .top).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .withBackButton()
        .onAppear {
            game.refresh(now: shifted())
            game.updateReminders(now: shifted())   // make sure the right reminders are set up
        }
        // Turning reminders on in settings sets them up straight away.
        .onChange(of: remindersOn) { _ in game.updateReminders(now: shifted()) }
        .onReceive(Timer.publish(every: 20, on: .main, in: .common).autoconnect()) { clock = $0 }
        .onChange(of: scenePhase) { phase in
            if phase == .active { game.refresh(now: shifted()) }
        }
    }

    // The plant, the water drops and the can, all in one space so they line up exactly.
    private func gameLayer(size: CGSize) -> some View {
        let plant = plantRect(in: size)
        let home = canHomeRect(in: size)
        let now = shifted(max(clock, Date()))   // always "now"; reading clock makes it refresh every 20 s

        return ZStack(alignment: .top) {
            plantScreen(now: now, plant: plant)
            DropsLayer(tip: pourTip(in: plant), impact: impactPoint(in: plant), plantFrame: plant, dropsStart: dropsStart)
            HappyBurst(plantFrame: plant, start: happyStart)
            HarvestBurst(plantFrame: plant, start: harvestStart)
            canView(home: home, plant: plant)
        }
        .frame(width: size.width, height: size.height)
        .coordinateSpace(name: "gameSpace")
    }

    // MARK: Plant screen

    @ViewBuilder
    private func plantScreen(now: Date, plant: CGRect) -> some View {
        if let species = game.currentSpecies, let snap = game.snapshot(now: now) {
            VStack(spacing: 16) {
                PlantStack(plant: species.id, stage: snap.stageIndex)
                    .saturation(snap.status == .wilted ? 0.45 : 1.0)
                    .animation(.easeInOut(duration: 0.6), value: snap.stageIndex)
                    .animation(.easeInOut(duration: 0.6), value: snap.status == .wilted)
                    .frame(width: plant.width, height: plant.height)
                    .scaleEffect(dragScale * (hop ? 1.1 : 1.0), anchor: .bottom)
                    .scaleEffect(x: squash.width, y: squash.height, anchor: .bottom)
                    .rotationEffect(.degrees(sway), anchor: .bottom)

                VStack(spacing: 4) {
                    Text(species.name)
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .foregroundColor(gvInk)
                    Text("\(snap.stageName) · \(statusLine(snap.status))")
                        .font(.system(size: 15, weight: .regular, design: .rounded))
                        .foregroundColor(gvInk.opacity(0.6))
                }

                // Hidden unless turned on in settings.
                if showBars {
                    gauge(snap, species)
                }

                if snap.status == .readyToHarvest {
                    Button(action: { startHarvest() }) {
                        HStack(spacing: 10) {
                            GameBadge(systemImage: "basket.fill", tint: gv(0xC98A93))
                            Text("Harvest")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 28)
                        .frame(maxWidth: 260)
                    }
                    .buttonStyle(GamePatchStyle(top: gv(0xFCF1F3), bottom: gv(0xF7E1E5), line: gvRose))
                    .disabled(isHarvesting)
                } else {
                    // Watering is done with the can in the top-right corner.
                    Text("Drag the watering can onto your plant")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundColor(gvInk.opacity(0.5))
                        .frame(height: 52)
                }
            }
            .padding(.top, plant.minY)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
                Button("Test reminder") { Reminders.sendTest(plantName: game.currentSpecies?.name ?? "plant") }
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

            HStack(spacing: 14) {   // space between the cards
                if game.isFirstRun {
                    ForEach(starter, id: \.self) { id in
                        seedCard(id: id, mystery: false, caption: nil)
                    }
                } else {
                    if let id = offer.knownID { seedCard(id: id, mystery: false, caption: "A plant you know") }
                    if let id = offer.mysteryID { seedCard(id: id, mystery: true, caption: "Mystery seed") }
                }
            }
            .padding(.horizontal, 24)   // space between the cards and the sides of the screen
            Spacer()
        }
        .onAppear {
            if starter.isEmpty && offer.knownID == nil && offer.mysteryID == nil {
                loadOffer()
            }
        }
    }

    // Use the saved seeds only if they are still right for THIS moment, otherwise roll new ones.
    // The saved text is tagged with how many harvests exist, so an offer left over from an earlier
    // harvest can never come back. For the "next" offer it is also checked against what you have
    // discovered: the known seed must be one you have, the mystery seed one you don't.
    private func loadOffer() {
        let tag = "\(mode)\(game.data.harvests.count)"
        let parts = savedOffer.components(separatedBy: ":")
        if parts.count == 2, parts[0] == tag {
            let ids = parts[1].components(separatedBy: ",")
            let valid = ids.allSatisfy { $0 == "-" || SpeciesLibrary.species(withID: $0) != nil }
            if valid {
                if mode == "first" {
                    starter = ids
                    return
                } else if ids.count == 2 {
                    let known = ids[0] == "-" ? nil : ids[0]
                    let mystery = ids[1] == "-" ? nil : ids[1]
                    let mysteryOK = mystery == nil || !game.data.discovered.contains(mystery!)
                    let knownOK = known == nil || game.data.discovered.isEmpty || game.data.discovered.contains(known!)
                    if mysteryOK && knownOK {
                        offer = SeedChoices.Offer(knownID: known, mysteryID: mystery)
                        return
                    }
                }
            }
        }
        starter = SeedChoices.starterIDs()
        offer = SeedChoices.offer(discovered: game.data.discovered)
        savedOffer = mode == "first"
            ? "\(tag):" + starter.joined(separator: ",")
            : "\(tag):\(offer.knownID ?? "-"),\(offer.mysteryID ?? "-")"
    }

    private func seedCard(id: String, mystery: Bool, caption: String?) -> some View {
        let name = SpeciesLibrary.species(withID: id)?.name ?? ""
        return Button(action: {
            savedOffer = ""   // this choice is used up, so the next pick rolls fresh seeds
            game.plant(id, now: gvNow())
        }) {
            VStack(spacing: 8) {
                // Three cards share the width on the first pick, so the pictures are smaller then.
                let thumb: CGFloat = game.isFirstRun ? 78 : 110
                PlantThumb(id: id, silhouette: mystery, size: CGSize(width: thumb, height: thumb * 1.05))
                Text(mystery ? "???" : name)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(gvInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if let caption = caption {
                    Text(caption)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundColor(gvInk.opacity(0.55))
                }
            }
            .frame(maxWidth: 170)
            .padding(.vertical, 14)
            .padding(.horizontal, 10)
            .background(RoundedRectangle(cornerRadius: 22).fill(mystery ? gvRoseSoft : gvSageSoft))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(mystery ? gvRose : gvSage, lineWidth: 1.8))
        }
        .buttonStyle(PlainPressStyle())
    }
}

// The grown plant, cropped close. A silhouette (mystery) is the same picture painted one flat colour.
// MARK: - Watering: drops and measuring

private enum CanPhase { case home, dragging, pouring }

// Where the soil is, as a fraction of the plant picture (measured from Pot.png).
// Where the top of each plant is at each of its 5 growth stages: (across, down) as fractions of
// the picture. Measured from the art, so the water always lands on the top of the plant.
private let gvPlantTops: [String: [(x: CGFloat, y: CGFloat)]] = [
    "strawberry": [(0.523, 0.583), (0.535, 0.451), (0.584, 0.322), (0.456, 0.252), (0.534, 0.211)],
    "tomato":     [(0.522, 0.583), (0.510, 0.503), (0.557, 0.327), (0.500, 0.215), (0.451, 0.147)],
    "basil":      [(0.523, 0.583), (0.511, 0.490), (0.521, 0.375), (0.517, 0.273), (0.484, 0.242)],
    "sunflower":  [(0.520, 0.583), (0.529, 0.493), (0.518, 0.353), (0.498, 0.237), (0.523, 0.094)],
    "cactus":     [(0.523, 0.583), (0.504, 0.470), (0.510, 0.385), (0.499, 0.199), (0.521, 0.127)]
]

private let gvSoilX: CGFloat = 0.508
private let gvSoilY: CGFloat = 0.626

// Petals and sparkles that burst out of the pot when you harvest.
// Every number is derived from the particle's position in the list, so it looks random but repeats.
private struct HarvestBurst: View {
    let plantFrame: CGRect
    let start: Date?

    var body: some View {
        if let start = start {
            TimelineView(.animation) { timeline in
                Canvas { context, _ in
                    draw(&context, age: timeline.date.timeIntervalSince(start))
                }
            }
            .allowsHitTesting(false)
        }
    }

    // A repeatable "random" number between 0 and 1.
    private func rnd(_ i: Int, _ k: Double) -> Double {
        let x = sin(Double(i) * 12.9898 + k * 78.233) * 43758.5453
        return x - floor(x)
    }

    private func draw(_ context: inout GraphicsContext, age: Double) {
        let scale = plantFrame.width / 360
        // Where they leave from: the middle of the soil.
        let originX = plantFrame.minX + plantFrame.width * gvSoilX
        let originY = plantFrame.minY + plantFrame.height * (gvSoilY - 0.02)
        let colours = [gvRose, gvButter, gvSage, gvRoseSoft, gvDrop]
        let life = 1.0

        for i in 0..<22 {
            let t = age - rnd(i, 1) * 0.3           // each one leaves a moment apart
            if t < 0 || t > life { continue }
            let u = CGFloat(t / life)

            let vx = (rnd(i, 2) - 0.5) * 220        // sideways speed (points per second)
            let vy = -(140 + rnd(i, 3) * 120)       // upward speed
            let gravity = 170.0
            let x = originX + CGFloat(vx * t) * scale
            let y = originY + CGFloat(vy * t + 0.5 * gravity * t * t) * scale

            let size = (4 + CGFloat(rnd(i, 4)) * 4) * scale
            let angle = rnd(i, 5) * 6.28 + t * (rnd(i, 6) - 0.5) * 8
            let opacity = Double(1 - u * u)
            let colour = colours[i % colours.count]

            var c = context
            c.translateBy(x: x, y: y)
            c.rotate(by: .radians(angle))
            if i % 3 == 0 {
                // A little four-point sparkle
                var star = Path()
                let r = size * 1.1
                let n = r * 0.28
                star.move(to: CGPoint(x: 0, y: -r))
                star.addLine(to: CGPoint(x: n, y: -n))
                star.addLine(to: CGPoint(x: r, y: 0))
                star.addLine(to: CGPoint(x: n, y: n))
                star.addLine(to: CGPoint(x: 0, y: r))
                star.addLine(to: CGPoint(x: -n, y: n))
                star.addLine(to: CGPoint(x: -r, y: 0))
                star.addLine(to: CGPoint(x: -n, y: -n))
                star.closeSubpath()
                c.fill(star, with: .color(colour.opacity(opacity)))
            } else {
                // A soft petal
                let petal = Path(ellipseIn: CGRect(x: -size, y: -size * 0.55, width: size * 2, height: size * 1.1))
                c.fill(petal, with: .color(colour.opacity(opacity)))
            }
        }
    }
}

// The water, in a chunky cartoon style: a fat, wobbly, see-through stream that pours out of the
// spout onto the plant, bursts into a splash where it lands, and throws off round droplets.
// It is drawn BELOW the can, so it looks like it comes out of the spout.
private struct DropsLayer: View {
    let tip: CGPoint            // where the spout head is while pouring
    let impact: CGPoint         // where the water lands on the plant
    let plantFrame: CGRect
    let dropsStart: Date?

    // Tunable numbers (points, for a 360-wide plant; everything scales with the plant).
    private let spoutOffset = CGPoint(x: -9, y: 6)   // where the water leaves, from the spout head
    private let reachTime = 0.22                      // seconds for the stream to reach the plant
    private let runFor = 1.0                          // seconds the pouring lasts
    private let thickness: CGFloat = 7                // how fat the stream is at the spout (it widens)

    var body: some View {
        if let start = dropsStart {
            TimelineView(.animation) { timeline in
                Canvas { context, _ in
                    draw(&context, age: timeline.date.timeIntervalSince(start))
                }
            }
            .allowsHitTesting(false)
        }
    }

    private func draw(_ context: inout GraphicsContext, age: Double) {
        let s = plantFrame.width / 360
        let soil = CGPoint(x: plantFrame.minX + plantFrame.width * gvSoilX,
                           y: plantFrame.minY + plantFrame.height * gvSoilY)
        drawWetSoil(&context, centre: soil, age: age, s: s)

        // 0 while pouring, 1 once it has stopped. Everything shrinks and fades as it goes 0 -> 1.
        let off = min(1, max(0, (age - (runFor - 0.3)) / 0.3))
        if off >= 1 { return }
        let keep = 1 - off
        let origin = CGPoint(x: tip.x + spoutOffset.x * s, y: tip.y + spoutOffset.y * s)

        drawStream(&context, from: origin, s: s, age: age, keep: keep)
        if age > reachTime {
            drawSplash(&context, s: s, age: age - reachTime, keep: keep)
        }
    }

    // The stream: a soft ribbon from the spout to the plant, thicker at the bottom, with wobbly edges.
    private func drawStream(_ context: inout GraphicsContext, from o: CGPoint, s: CGFloat, age: Double, keep: Double) {
        let reach = CGFloat(min(1, age / reachTime))          // how much of the way down the front has got
        let steps = 20
        var centre: [CGPoint] = []
        var half: [CGFloat] = []
        for k in 0...steps {
            let u = reach * CGFloat(k) / CGFloat(steps)
            // Slightly curved: the water arcs, then falls.
            let x = o.x + (impact.x - o.x) * u
            let y = o.y + (impact.y - o.y) * u * u
            centre.append(CGPoint(x: x, y: y))
            let wobble = 1 + 0.18 * CGFloat(sin(Double(u) * 13 - age * 16))
            let base: CGFloat = (thickness * 0.5 + 3.2 * u) * s
            half.append(base * wobble * CGFloat(keep))
        }
        var left: [CGPoint] = []
        var right: [CGPoint] = []
        for k in 0...steps {
            let a = centre[max(k - 1, 0)], b = centre[min(k + 1, steps)]
            let dx = b.x - a.x, dy = b.y - a.y
            let len = max(hypot(dx, dy), 0.001)
            let nx = -dy / len, ny = dx / len
            left.append(CGPoint(x: centre[k].x + nx * half[k], y: centre[k].y + ny * half[k]))
            right.append(CGPoint(x: centre[k].x - nx * half[k], y: centre[k].y - ny * half[k]))
        }
        var body = Path()
        body.move(to: left[0])
        for pt in left.dropFirst() { body.addLine(to: pt) }
        for pt in right.reversed() { body.addLine(to: pt) }
        body.closeSubpath()
        context.fill(body, with: .color(gvDrop.opacity(0.62)))
        context.stroke(body, with: .color(gvDropLine.opacity(0.55)), style: StrokeStyle(lineWidth: 1.4 * s, lineJoin: .round))

        // A pale highlight streak down one side, so it looks glossy and wet.
        var shine = Path()
        for (k, pt) in left.enumerated() {
            let inward = CGPoint(x: pt.x + (centre[k].x - pt.x) * 0.45, y: pt.y + (centre[k].y - pt.y) * 0.45)
            if k == 0 { shine.move(to: inward) } else { shine.addLine(to: inward) }
        }
        context.stroke(shine, with: .color(Color.white.opacity(0.75)),
                       style: StrokeStyle(lineWidth: 1.6 * s * CGFloat(keep), lineCap: .round))
    }

    // Where the water hits: a wobbly wave of water over the plant, a crown of round blobs, and
    // droplets flying out and falling back.
    private func drawSplash(_ context: inout GraphicsContext, s: CGFloat, age: Double, keep: Double) {
        let k = CGFloat(keep)
        let grow = CGFloat(min(1, age / 0.18))
        let c = impact

        // A glossy cap of water sitting on the top of the plant: a soft blob that wobbles.
        var cap = Path()
        let pts = 14
        for i in 0...pts {
            let th = Double(i) / Double(pts) * 2 * .pi
            let wob: CGFloat = 2.2 * CGFloat(sin(age * 10 + Double(i) * 1.7))
            let rr: CGFloat = (15 + wob) * s * grow * k
            let x: CGFloat = c.x + CGFloat(cos(th)) * rr * 1.15
            let y: CGFloat = c.y - 2 * s + CGFloat(sin(th)) * rr * 0.62
            if i == 0 { cap.move(to: CGPoint(x: x, y: y)) } else { cap.addLine(to: CGPoint(x: x, y: y)) }
        }
        cap.closeSubpath()
        context.fill(cap, with: .color(gvDrop.opacity(0.55)))
        context.stroke(cap, with: .color(gvDropLine.opacity(0.6)), style: StrokeStyle(lineWidth: 1.4 * s, lineJoin: .round))
        let gloss = CGRect(x: c.x - 9 * s * grow * k, y: c.y - 9 * s * grow * k, width: 9 * s * grow * k, height: 4 * s * grow * k)
        context.fill(Path(ellipseIn: gloss), with: .color(Color.white.opacity(0.7)))

        // Drips running down the plant from the top, one after another.
        let dripX: [CGFloat] = [-11, 1, 10]
        for i in 0..<3 {
            let period = 0.85
            let a = (age - Double(i) * 0.28).truncatingRemainder(dividingBy: period)
            if age < Double(i) * 0.28 || a < 0 { continue }
            let u = CGFloat(a / period)
            let x: CGFloat = c.x + dripX[i] * s
            let y: CGFloat = c.y + 6 * s + u * u * plantFrame.height * 0.13
            let r: CGFloat = 3.4 * s * k
            let alpha = Double(1 - u) * 0.95
            let rect = CGRect(x: x - r, y: y - r * 1.5, width: r * 2, height: r * 3)
            context.fill(Path(ellipseIn: rect), with: .color(gvDrop.opacity(alpha)))
            context.stroke(Path(ellipseIn: rect), with: .color(gvDropLine.opacity(alpha * 0.7)), lineWidth: 1.1 * s)
        }

        // Droplets thrown out and pulled back down, over and over.
        let vxs: [CGFloat] = [-95, -62, -36, -14, 14, 36, 62, 95]
        for i in 0..<8 {
            let period = 0.55
            let a = (age - Double(i) * 0.07).truncatingRemainder(dividingBy: period)
            if age < Double(i) * 0.07 || a < 0 { continue }
            let t = CGFloat(a)
            let vy: CGFloat = -(120 + CGFloat((i * 17) % 40)) * s
            let x: CGFloat = c.x + vxs[i] * s * t
            let fall: CGFloat = 0.5 * 420 * s * t * t
            let y: CGFloat = c.y + vy * t + fall
            let life = CGFloat(a / period)
            let r: CGFloat = (3.2 + CGFloat(i % 3)) * s * (1 - 0.45 * life) * k
            bead(&context, x: x, y: y, r: r, alpha: Double(1 - life * 0.8) * 0.9)
        }
    }

    // One round water bead with a white shine.
    private func bead(_ context: inout GraphicsContext, x: CGFloat, y: CGFloat, r: CGFloat, alpha: Double) {
        let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
        context.fill(Path(ellipseIn: rect), with: .color(gvDrop.opacity(alpha)))
        context.stroke(Path(ellipseIn: rect), with: .color(gvDropLine.opacity(alpha * 0.7)), lineWidth: max(1, r * 0.22))
        context.fill(Path(ellipseIn: CGRect(x: x - r * 0.55, y: y - r * 0.6, width: r * 0.5, height: r * 0.5)),
                     with: .color(Color.white.opacity(alpha * 0.9)))
    }

    // The soil darkens while it is being watered and dries back after.
    private func drawWetSoil(_ context: inout GraphicsContext, centre: CGPoint, age: Double, s: CGFloat) {
        let rise = min(1, max(0, (age - 0.3) / 0.9))
        let dry = min(1, max(0, (age - 2.0) / 0.9))
        let strength = rise * (1 - dry)
        if strength <= 0 { return }
        let w = plantFrame.width * 0.30
        let h = plantFrame.height * 0.042
        let rect = CGRect(x: centre.x - w / 2, y: centre.y - h / 2, width: w, height: h)
        context.fill(Path(ellipseIn: rect), with: .color(Color(red: 0.16, green: 0.10, blue: 0.08).opacity(0.28 * strength)))
        let shine = rect.insetBy(dx: w * 0.3, dy: h * 0.3).offsetBy(dx: -w * 0.08, dy: -h * 0.12)
        context.fill(Path(ellipseIn: shine), with: .color(Color.white.opacity(0.22 * strength)))
    }
}

// Little hearts and sparkles that float up from the plant after a good drink.
private struct HappyBurst: View {
    let plantFrame: CGRect
    let start: Date?

    var body: some View {
        if let start = start {
            TimelineView(.animation) { timeline in
                Canvas { context, _ in
                    draw(&context, age: timeline.date.timeIntervalSince(start))
                }
            }
            .allowsHitTesting(false)
        }
    }

    private func draw(_ context: inout GraphicsContext, age: Double) {
        let life = 1.4
        if age < 0 || age > life { return }
        let s = plantFrame.width / 360
        let cx = plantFrame.minX + plantFrame.width * gvSoilX
        let baseY = plantFrame.minY + plantFrame.height * 0.42
        // Fixed numbers, so it looks the same every time.
        let xs: [CGFloat] = [-70, -35, -5, 30, 62, 85, -55, 48]
        let delays: [Double] = [0, 0.08, 0.03, 0.12, 0.05, 0.15, 0.18, 0.22]
        let rise: [CGFloat] = [70, 90, 110, 80, 100, 65, 60, 75]

        for i in xs.indices {
            let a = age - delays[i]
            if a < 0 { continue }
            let p = CGFloat(min(a / (life - 0.25), 1))
            let x = cx + (xs[i] + 8 * sin(p * 6 + CGFloat(i))) * s
            let y = baseY - rise[i] * p * s
            let alpha = Double(1 - p * p)
            let size = 7 * s * (0.5 + 0.5 * min(p * 4, 1))
            if i % 2 == 0 {
                context.fill(heart(CGPoint(x: x, y: y), size), with: .color(gvRose.opacity(alpha)))
            } else {
                context.fill(sparkle(CGPoint(x: x, y: y), size * 1.2), with: .color(gvButterLine.opacity(alpha)))
            }
        }
    }

    private func heart(_ c: CGPoint, _ r: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y + r * 0.9))
        p.addCurve(to: CGPoint(x: c.x - r, y: c.y - r * 0.1),
                   control1: CGPoint(x: c.x - r * 0.4, y: c.y + r * 0.6),
                   control2: CGPoint(x: c.x - r, y: c.y + r * 0.3))
        p.addCurve(to: CGPoint(x: c.x, y: c.y - r * 0.45),
                   control1: CGPoint(x: c.x - r, y: c.y - r * 0.9),
                   control2: CGPoint(x: c.x - r * 0.2, y: c.y - r * 0.95))
        p.addCurve(to: CGPoint(x: c.x + r, y: c.y - r * 0.1),
                   control1: CGPoint(x: c.x + r * 0.2, y: c.y - r * 0.95),
                   control2: CGPoint(x: c.x + r, y: c.y - r * 0.9))
        p.addCurve(to: CGPoint(x: c.x, y: c.y + r * 0.9),
                   control1: CGPoint(x: c.x + r, y: c.y + r * 0.3),
                   control2: CGPoint(x: c.x + r * 0.4, y: c.y + r * 0.6))
        p.closeSubpath()
        return p
    }

    private func sparkle(_ c: CGPoint, _ r: CGFloat) -> Path {
        var p = Path()
        let inner = r * 0.35
        for k in 0..<8 {
            let angle = Double(k) * .pi / 4 - .pi / 2
            let radius = k % 2 == 0 ? r : inner
            let pt = CGPoint(x: c.x + CGFloat(cos(angle)) * radius, y: c.y + CGFloat(sin(angle)) * radius)
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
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

// The app's "stitched patch" look (same as the main menu): soft colour wash, thin outline and a
// dashed seam just inside the edge.
private struct GamePatch: ViewModifier {
    let top: Color
    let bottom: Color
    let line: Color
    var radius: CGFloat = 26

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(shape.fill(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)))
            .overlay(shape.stroke(line, lineWidth: 1.8))
            .overlay(
                shape.inset(by: 5)
                    .stroke(line.opacity(0.55), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [5, 5]))
            )
    }
}

private struct GamePatchStyle: ButtonStyle {
    let top: Color
    let bottom: Color
    let line: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(gvInk)
            .modifier(GamePatch(top: top, bottom: bottom, line: line, radius: 28))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// A little round "sticker" holding an icon.
private struct GameBadge: View {
    let systemImage: String
    let tint: Color

    var body: some View {
        ZStack {
            Circle().fill(Color.white.opacity(0.8))
            Circle().stroke(tint.opacity(0.55), lineWidth: 1.5)
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(tint)
        }
        .frame(width: 34, height: 34)
    }
}

private struct PlainPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
