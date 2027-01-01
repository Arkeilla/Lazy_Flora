import Foundation
import Combine

// MARK: - The game's one source of truth
// Screens ask this object what is going on ("how is the plant?") and tell it what the player did
// ("watered", "harvested"). Every change is saved to disk right away.
//
// It is an ObservableObject, so SwiftUI screens that use it redraw by themselves when it changes.
//
// How to create it once, at the top of your app (see the setup steps):
//     @StateObject private var game = GameStore()
//     ... ContentView().environmentObject(game)
// and in any screen:
//     @EnvironmentObject var game: GameStore

final class GameStore: ObservableObject {

    @Published private(set) var data: SaveData
    private let url: URL

    /// Pass a different url only for tests. The real game uses the default file.
    init(url: URL = SaveStore.defaultURL) {
        self.url = url
        self.data = SaveStore.load(from: url)
    }

    // MARK: Reading

    var currentSpecies: PlantSpecies? {
        guard let plant = data.currentPlant else { return nil }
        return SpeciesLibrary.species(withID: plant.speciesID)
    }

    /// Empty pot: show the seed choice instead of a plant.
    var needsSeed: Bool { data.currentPlant == nil }

    /// Nothing planted yet, ever: offer the 3 starter seeds.
    var isFirstRun: Bool { data.isFirstRun }

    /// How the plant looks at this moment (status, stage, gauge...). nil if the pot is empty.
    /// This does not change or save anything, so it is safe to call as often as you like.
    func snapshot(now: Date = Date()) -> PlantSnapshot? {
        guard let plant = data.currentPlant, let species = currentSpecies else { return nil }
        return GrowthEngine.snapshot(of: plant, species: species, now: now)
    }

    // MARK: Reminders

    /// Only the real game (its own save file) sends notifications. Self-checks that use a temporary
    /// file must not schedule anything on the player's device.
    private var sendsReminders: Bool { url == SaveStore.defaultURL }

    /// Sets up (or clears) the notifications for the plant in the pot. Safe to call as often as you like.
    func updateReminders(now: Date = Date(), advance: Bool = false) {
        guard sendsReminders else { return }
        Reminders.update(plant: data.currentPlant, species: currentSpecies, now: now, advance: advance)
    }

    // MARK: Actions

    /// Call when the app opens or comes back to the front. Brings the saved plant up to date.
    func refresh(now: Date = Date()) {
        guard let plant = data.currentPlant, let species = currentSpecies else { return }
        let settled = GrowthEngine.settle(plant, species: species, now: now)
        if settled != plant {
            data.currentPlant = settled
            persist()
        }
    }

    /// The Water button.
    func water(now: Date = Date()) {
        guard let plant = data.currentPlant, let species = currentSpecies else { return }
        // A fully grown plant is just waiting to be picked. Watering it would do nothing.
        if snapshot(now: now)?.status == .readyToHarvest { return }
        data.currentPlant = GrowthEngine.water(plant, species: species, now: now)
        persist()
        updateReminders(now: now, advance: true)
    }

    /// Puts a seed in the pot. Refused (returns false) if the pot is taken or the id is unknown.
    /// Planting also "discovers" the plant, so it shows up in the notebook index.
    @discardableResult
    func plant(_ speciesID: String, now: Date = Date()) -> Bool {
        guard data.currentPlant == nil,
              let species = SpeciesLibrary.species(withID: speciesID) else { return false }
        data.currentPlant = PlantInstance.planting(species, at: now)
        data.discover(speciesID)
        persist()
        updateReminders(now: now, advance: true)
        return true
    }

    /// The Harvest button. Only works on a fully grown plant. Logs it and empties the pot.
    @discardableResult
    func harvest(now: Date = Date()) -> Bool {
        guard let plant = data.currentPlant,
              snapshot(now: now)?.status == .readyToHarvest else { return false }
        data.harvests.append(HarvestRecord(speciesID: plant.speciesID, harvestedAt: now, plantedAt: plant.plantedAt))
        data.currentPlant = nil
        persist()
        updateReminders(now: now)
        return true
    }

    /// Wipes the save. For a debug button only.
    func resetEverything() {
        SaveStore.deleteBackup(for: url)   // so the old game can't come back from the backup
        data = SaveData()
        persist()
        updateReminders()
    }

    private func persist() {
        SaveStore.save(data, to: url)
    }
}

