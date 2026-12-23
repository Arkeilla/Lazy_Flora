import Foundation

// MARK: - Everything the game remembers
// This is the whole save file in one struct. It is plain data (no screens, no logic about growing),
// so it is easy to read, easy to test, and easy to extend later.
//
// The file on disk looks like this (readable JSON):
//   { "version": 1, "currentPlant": {...}, "discovered": ["strawberry"], "harvests": [...] }

/// One line in the harvest log: which plant, and when you picked it.
struct HarvestRecord: Codable, Equatable, Identifiable {
    var id = UUID()
    let speciesID: String
    let harvestedAt: Date
    /// When this plant was first planted. Optional so older saves (without it) still open.
    var plantedAt: Date? = nil
}

struct SaveData: Codable, Equatable {
    var version = 1

    /// The plant in the pot right now. nil means the pot is empty and the player needs a new seed.
    var currentPlant: PlantInstance?

    /// Species ids the player has seen (planted at least once), in the order they were found.
    /// The notebook index shows these and hides the rest behind question marks.
    var discovered: [String] = []

    /// Every fully grown plant the player has harvested, oldest first.
    var harvests: [HarvestRecord] = []

    init() {}

    /// True before the very first seed is planted. The game uses this to offer the 3 starter seeds.
    var isFirstRun: Bool {
        currentPlant == nil && discovered.isEmpty && harvests.isEmpty
    }

    mutating func discover(_ speciesID: String) {
        if !discovered.contains(speciesID) { discovered.append(speciesID) }
    }

    // Reading is forgiving: a missing field falls back to its default instead of failing.
    // That way a save from an older version of the app (before you added a field) still opens.
    enum CodingKeys: String, CodingKey { case version, currentPlant, discovered, harvests }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        currentPlant = try c.decodeIfPresent(PlantInstance.self, forKey: .currentPlant)
        discovered = try c.decodeIfPresent([String].self, forKey: .discovered) ?? []
        harvests = try c.decodeIfPresent([HarvestRecord].self, forKey: .harvests) ?? []
    }
}

