//
//  GrowthEngine.swift
//  Lazy Flora
//
//  Created by JIMI HUANG on 12/19/26.
//

import Foundation

// MARK: - The game rules
// No screens in here. Every function takes "now" as an input, so you can test any situation
// ("watered 13 hours ago") by passing a made-up date instead of waiting.
//
// The rules:
//  - Watering fills the gauge to full (it does not add up), so pressing it again early gains nothing.
//  - The plant grows one hour for every hour the gauge has water in it.
//  - When the gauge is empty the plant is thirsty: growth pauses, nothing is lost.
//  - wiltHours after watering, the plant wilts: still paused, and it perks up when watered.
//  - A fully grown plant stops growing and its fruit waits until you harvest it.
//  - If the phone's clock goes backwards, that time is ignored.

enum GrowthEngine {

    // Adds up growth from lastUpdated until now. Safe to call as often as you like.
    static func settle(_ plant: PlantInstance, species: PlantSpecies, now: Date) -> PlantInstance {
        var p = plant
        let t = max(now, plant.lastUpdated)              // ignore a clock that moved backwards

        if p.growthHours < species.matureHours {
            // The stretch of time in which the gauge had water in it:
            let waterEnds = p.lastWatered.addingTimeInterval(species.gaugeHours * 3600)
            // ...overlapping the stretch we haven't counted yet:
            let from = max(p.lastUpdated, p.lastWatered)
            let to = min(t, waterEnds)
            if to > from {
                let gained = to.timeIntervalSince(from) / 3600
                p.growthHours = min(p.growthHours + gained, species.matureHours)
            }
        }
        p.lastUpdated = t
        return p
    }

    // The Water button. Counts the growth so far first, then refills the gauge.
    static func water(_ plant: PlantInstance, species: PlantSpecies, now: Date) -> PlantInstance {
        var p = settle(plant, species: species, now: now)
        p.lastWatered = p.lastUpdated
        return p
    }

    // What the screens ask for.
    static func snapshot(of plant: PlantInstance, species: PlantSpecies, now: Date) -> PlantSnapshot {
        let p = settle(plant, species: species, now: now)
        let sinceWater = max(0, p.lastUpdated.timeIntervalSince(p.lastWatered) / 3600)

        let status: PlantStatus
        if p.growthHours >= species.matureHours {
            status = .readyToHarvest
        } else if sinceWater >= species.wiltHours {
            status = .wilted
        } else if sinceWater >= species.gaugeHours {
            status = .thirsty
        } else {
            status = .growing
        }

        let stage = species.stageStartHours.lastIndex(where: { p.growthHours >= $0 }) ?? 0
        let nextStage = stage + 1
        let toNext: Double? = nextStage < species.stageCount
            ? species.stageStartHours[nextStage] - p.growthHours
            : nil

        return PlantSnapshot(
            status: status,
            stageIndex: stage,
            stageName: species.stageNames[stage],
            growthHours: p.growthHours,
            progress: species.matureHours > 0 ? min(1, p.growthHours / species.matureHours) : 1,
            gaugeFraction: min(1, max(0, 1 - sinceWater / species.gaugeHours)),
            hoursUntilThirsty: max(0, species.gaugeHours - sinceWater),
            hoursUntilWilt: max(0, species.wiltHours - sinceWater),
            hoursToNextStage: toNext
        )
    }

    // When the gauge runs dry. The thirsty notification will be scheduled for this moment.
    static func thirstyDate(_ plant: PlantInstance, species: PlantSpecies) -> Date {
        plant.lastWatered.addingTimeInterval(species.gaugeHours * 3600)
    }

    static func wiltDate(_ plant: PlantInstance, species: PlantSpecies) -> Date {
        plant.lastWatered.addingTimeInterval(species.wiltHours * 3600)
    }
}
