import Foundation

// One kind of plant. This is pure data: adding a new plant means adding one entry
// in SpeciesLibrary.swift (plus its art), with no new game logic.

struct PlantSpecies: Identifiable, Equatable {
    let id: String        // saved in the notebook, so don't change it once players have the plant
    let name: String
    let emoji: String     // placeholder picture until you have real art
    let note: String      // the line shown in the notebook

    // Thirst
    let gaugeHours: Double    // one watering lasts this long. The plant only grows while it lasts.
    let wiltHours: Double     // this many hours after watering, the plant wilts

    // Growth. stageStartHours[i] is the growth (in hours) at which stage i begins.
    // The first number must be 0. The LAST number is when the plant is fully grown and ripe.
    let stageNames: [String]
    let stageStartHours: [Double]

    var stageCount: Int { stageStartHours.count }
    var matureHours: Double { stageStartHours.last ?? 0 }

    // Used by the self-checks to catch typos when you add a plant.
    var isValid: Bool {
        guard !stageStartHours.isEmpty,
              stageNames.count == stageStartHours.count,
              stageStartHours.first == 0,
              wiltHours > gaugeHours,
              gaugeHours > 0 else { return false }
        for i in 1..<max(stageStartHours.count, 1) where stageStartHours[i] <= stageStartHours[i - 1] {
            return false
        }
        return true
    }
}
