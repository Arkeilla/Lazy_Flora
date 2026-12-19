//
//  SpeciesLibrary.swift
//  Lazy Flora
//
//  Created by JIMI HUANG on 12/19/26.
//

import Foundation

// The five starter plants. The numbers are first guesses: change them and play.
//
// "Fastest possible" = matureHours, because the plant grows one hour per hour while watered
// (strawberry: 150 hours, so about 6 days if you never let the gauge run dry).
// In practice it takes longer, because nobody waters at the exact moment the gauge empties.
//
// The ids match the ones in the notebook ("strawberry", "tomato", and so on).

enum SpeciesLibrary {

    static let all: [PlantSpecies] = [
        PlantSpecies(
            id: "strawberry", name: "Strawberry", emoji: "🍓",
            note: "Sweet little berries. Likes a steady drink.",
            gaugeHours: 24, wiltHours: 36,
            stageNames: ["Seed", "Sprout", "Flowering", "Flowering", "Ripe berries"],
            stageStartHours: [0, 24, 60, 100, 150]
        ),
        PlantSpecies(
            id: "tomato", name: "Cherry Tomato", emoji: "🍅",
            note: "Thirsty every 12 hours, but worth it.",
            gaugeHours: 12, wiltHours: 18,
            stageNames: ["Seed", "Sprout", "Vine", "Flowering", "Ripe tomatoes"],
            stageStartHours: [0, 30, 70, 120, 180]
        ),
        PlantSpecies(
            id: "basil", name: "Basil", emoji: "🌿",
            note: "A quick grower. Water it daily.",
            gaugeHours: 24, wiltHours: 36,
            stageNames: ["Seed", "Sprout", "Seedling", "Bushy", "Lush"],
            stageStartHours: [0, 12, 30, 54, 84]
        ),
        PlantSpecies(
            id: "sunflower", name: "Sunflower", emoji: "🌻",
            note: "Tall, sunny and cheerful.",
            gaugeHours: 18, wiltHours: 30,
            stageNames: ["Seed", "Sprout", "Seedling", "Budding", "In bloom"],
            stageStartHours: [0, 24, 60, 110, 160]
        ),
        PlantSpecies(
            id: "cactus", name: "Cactus", emoji: "🌵",
            note: "Very relaxed. Water it now and then.",
            gaugeHours: 48, wiltHours: 72,
            stageNames: ["Seed", "Sprout", "Small cactus", "Tall cactus", "In bloom"],
            stageStartHours: [0, 48, 120, 200, 300]
        )
    ]

    static func species(withID id: String) -> PlantSpecies? {
        all.first { $0.id == id }
    }
}
