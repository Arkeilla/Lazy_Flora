import Foundation

// MARK: - The plant that is currently growing
// Only four things are stored. Everything else (stage, gauge, wilted or not) is worked out
// from them by GrowthEngine every time the app opens. Nothing runs in the background.

struct PlantInstance: Codable, Equatable {
    var speciesID: String
    var plantedAt: Date
    var lastWatered: Date     // when the gauge was last filled
    var lastUpdated: Date     // growth has been added up to this moment
    var growthHours: Double   // total hours of growth so far

    // Planting a seed waters it, so a new plant starts with a full gauge and begins growing.
    static func planting(_ species: PlantSpecies, at now: Date = Date()) -> PlantInstance {
        PlantInstance(speciesID: species.id,
                      plantedAt: now,
                      lastWatered: now,
                      lastUpdated: now,
                      growthHours: 0)
    }
}

// MARK: - How the plant is doing

enum PlantStatus: Equatable {
    case growing          // the gauge has water in it, so the plant is growing
    case thirsty          // the gauge is empty, growth is paused, nothing is lost
    case wilted           // droopy, growth is paused until you water it
    case readyToHarvest   // fully grown. Ripe fruit waits for you, even if the plant is thirsty.
}

// Everything a screen needs to draw the plant. Screens read this and never do the math themselves.
struct PlantSnapshot: Equatable {
    let status: PlantStatus
    let stageIndex: Int            // which picture to show (0 = seed)
    let stageName: String
    let growthHours: Double
    let progress: Double           // 0...1 toward fully grown
    let gaugeFraction: Double      // 1 = just watered, 0 = empty
    let hoursUntilThirsty: Double  // 0 if already thirsty
    let hoursUntilWilt: Double     // 0 if already wilted
    let hoursToNextStage: Double?  // growth hours still needed (nil on the last stage)
}
