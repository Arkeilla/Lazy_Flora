//
//  SaveChecks.swift
//  Lazy Flora
//
//  Created by JIMI HUANG on 12/20/26.
//

import Foundation

// MARK: - Self-checks for saving and the game store
// Same idea as GrowthEngineChecks: call SaveChecks.runAll() once at launch while developing.
// It prints one line per check in Xcode's console: ✅ works, ❌ something is wrong.
//
// The checks save into a temporary folder that is deleted at the end,
// so they never touch your real save file.
// They read the real strawberry numbers from SpeciesLibrary, so retuning is fine.

enum SaveChecks {

    static func runAll() {
        var total = 0
        var failures = 0

        func check(_ name: String, _ ok: Bool) {
            total += 1
            if ok {
                print("✅ \(name)")
            } else {
                failures += 1
                print("❌ \(name)")
            }
        }
        func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 0.001 }

        let start = Date(timeIntervalSince1970: 1_700_000_000)
        func at(_ hours: Double) -> Date { start.addingTimeInterval(hours * 3600) }

        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("LazyFloraChecks-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        guard let species = SpeciesLibrary.species(withID: "strawberry") else {
            print("❌ SpeciesLibrary has no strawberry, so the save checks can't run")
            return
        }
        let g = species.gaugeHours
        let w = species.wiltHours
        let m = species.matureHours

        // ---- A brand-new game ----
        let url = folder.appendingPathComponent("save.json")
        let game = GameStore(url: url)
        check("A brand-new game has no plant and needs a first seed",
              game.data.currentPlant == nil && game.needsSeed)
        check("A brand-new game counts as a first run", game.isFirstRun)
        check("Nothing is written to disk until something happens",
              !FileManager.default.fileExists(atPath: url.path))

        // ---- Planting ----
        check("An unknown plant can't be planted",
              game.plant("dragonfruit", now: at(0)) == false && game.data.currentPlant == nil)
        check("Planting a known plant works", game.plant("strawberry", now: at(0)) && game.data.currentPlant != nil)
        check("Planting saves the file", FileManager.default.fileExists(atPath: url.path))
        check("Planting discovers the plant for the notebook", game.data.discovered == ["strawberry"])
        check("After planting it is no longer a first run", !game.isFirstRun && !game.needsSeed)

        let before = game.data.currentPlant
        let again = game.plant("tomato", now: at(5))
        check("Only one pot: planting again is refused and changes nothing",
              again == false && game.data.currentPlant == before && game.data.discovered == ["strawberry"])

        // ---- Closing and reopening the app ----
        let reopened = GameStore(url: url)
        check("Closing and reopening the app keeps the plant exactly as it was",
              reopened.data == game.data)

        // ---- Growing, with saves in between ----
        let mid = g + (w - g) / 2      // after the gauge ran out, before it wilts
        let snapMid = game.snapshot(now: at(mid))
        check("After the gauge empties the plant is thirsty, with one gauge of growth",
              snapMid?.status == .thirsty && near(snapMid?.growthHours ?? -1, g))
        check("Looking at the plant (snapshot) does not change or save anything",
              game.data.currentPlant == before)

        game.refresh(now: at(mid))
        check("Refresh brings the saved plant up to date", near(game.data.currentPlant?.growthHours ?? -1, g))
        check("A refreshed plant survives a restart", GameStore(url: url).data == game.data)

        game.water(now: at(mid))
        let later = game.snapshot(now: at(mid + 6))
        check("Watering refills the gauge: 6 hours later it has grown 6 more hours",
              near(later?.growthHours ?? -1, g + 6))
        check("A watered plant survives a restart", GameStore(url: url).data == game.data)

        // ---- Harvesting too early ----
        check("Harvesting a plant that isn't ready is refused",
              game.harvest(now: at(mid + 6)) == false && game.data.currentPlant != nil && game.data.harvests.isEmpty)

        // ---- Growing all the way up and harvesting ----
        let url2 = folder.appendingPathComponent("second.json")
        let g2 = GameStore(url: url2)
        _ = g2.plant("strawberry", now: at(0))
        var k = 1.0
        while k * g < m {
            g2.water(now: at(k * g))
            k += 1
        }
        let done = at(m + 1)
        check("Watering on time all the way gets the plant ready to harvest",
              g2.snapshot(now: done)?.status == .readyToHarvest)
        check("Watering a ready plant changes nothing", {
            let b = g2.data
            g2.water(now: done)
            return g2.data == b
        }())
        check("Harvesting a ready plant works", g2.harvest(now: done))
        check("After a harvest the pot is empty and a new seed is needed",
              g2.data.currentPlant == nil && g2.needsSeed)
        check("The harvest is logged with the plant and the time",
              g2.data.harvests.count == 1
              && g2.data.harvests[0].speciesID == "strawberry"
              && g2.data.harvests[0].harvestedAt == done)
        check("A harvested plant stays discovered", g2.data.discovered == ["strawberry"])
        check("Harvesting an empty pot does nothing",
              g2.harvest(now: done) == false && g2.data.harvests.count == 1)
        check("A harvest after a harvest is not a first run", !g2.isFirstRun)

        let reopened2 = GameStore(url: url2)
        check("The harvest log survives closing the app", reopened2.data == g2.data)
        check("After a harvest a new plant can be planted, and the index grows",
              reopened2.plant("cactus", now: done) && reopened2.data.discovered == ["strawberry", "cactus"])

        // ---- Bad files ----
        let url3 = folder.appendingPathComponent("third.json")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? Data("this is not json".utf8).write(to: url3)
        let g3 = GameStore(url: url3)
        check("A damaged save file doesn't crash: the game starts fresh", g3.data == SaveData())
        check("The damaged file is kept as a backup",
              FileManager.default.fileExists(atPath: folder.appendingPathComponent("save.corrupt.json").path))

        let url4 = folder.appendingPathComponent("fourth.json")
        try? Data("{\"version\":1}".utf8).write(to: url4)
        check("A save with missing fields still opens", GameStore(url: url4).data == SaveData())

        // ---- Reset ----
        reopened2.resetEverything()
        check("Reset wipes everything, on disk too",
              reopened2.isFirstRun && GameStore(url: url2).isFirstRun)

        if failures == 0 {
            print("🌱 Save system: all \(total) checks passed")
        } else {
            print("⚠️ Save system: \(failures) of \(total) checks FAILED")
        }
    }
}
