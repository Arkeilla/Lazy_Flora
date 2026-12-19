import Foundation

// MARK: - Self-checks for the growth rules
// Call GrowthEngineChecks.runAll() once when the app starts (see the setup steps).
// It prints one line per check in Xcode's console at the bottom of the window:
// ✅ means the rule works, ❌ means something is wrong.
// The checks use a made-up test plant (12 hour gauge, 18 hour wilt), so retuning the real
// plants in SpeciesLibrary never breaks them.

enum GrowthEngineChecks {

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

        // A fixed starting moment, and a shortcut for "this many hours later".
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        func at(_ hours: Double) -> Date { start.addingTimeInterval(hours * 3600) }

        let test = PlantSpecies(
            id: "test", name: "Test", emoji: "🌱", note: "",
            gaugeHours: 12, wiltHours: 18,
            stageNames: ["Seed", "Sprout", "Seedling", "Growing", "Ripe"],
            stageStartHours: [0, 24, 60, 100, 150]
        )
        let fresh = PlantInstance.planting(test, at: at(0))

        func snap(_ p: PlantInstance, _ hours: Double) -> PlantSnapshot {
            GrowthEngine.snapshot(of: p, species: test, now: at(hours))
        }

        // 1. A new plant
        var s = snap(fresh, 0)
        check("A new plant is growing with a full gauge, at stage 0",
              s.status == .growing && near(s.gaugeFraction, 1) && s.stageIndex == 0 && near(s.growthHours, 0))

        // 2. Halfway through the gauge
        s = snap(fresh, 6)
        check("After 6 hours: 6 hours of growth, gauge half full, still growing",
              near(s.growthHours, 6) && near(s.gaugeFraction, 0.5) && s.status == .growing)

        // 3. The gauge runs out
        s = snap(fresh, 12)
        check("At 12 hours the gauge is empty and the plant is thirsty (12 hours grown)",
              s.status == .thirsty && near(s.growthHours, 12) && near(s.gaugeFraction, 0))

        // 4. Thirsty: growth pauses
        s = snap(fresh, 15)
        check("At 15 hours it is still thirsty and growth has paused at 12",
              s.status == .thirsty && near(s.growthHours, 12))

        // 5. Wilting
        s = snap(fresh, 18)
        check("At 18 hours it is wilted and growth is still 12",
              s.status == .wilted && near(s.growthHours, 12))

        // 6. A long absence gives nothing extra
        s = snap(fresh, 100)
        check("After a long absence it is wilted and nothing extra has grown",
              s.status == .wilted && near(s.growthHours, 12))

        // 7. Watering a wilted plant
        let rewatered = GrowthEngine.water(fresh, species: test, now: at(18))
        s = snap(rewatered, 18)
        check("Watering a wilted plant fills the gauge and it perks up right away",
              s.status == .growing && near(s.gaugeFraction, 1) && near(s.growthHours, 12))
        s = snap(rewatered, 24)
        check("Six hours after that it has grown 6 more hours (18 total)",
              near(s.growthHours, 18) && near(s.gaugeFraction, 0.5))

        // 8. Watering early refills the gauge, it does not add
        let early = GrowthEngine.water(fresh, species: test, now: at(8))
        s = snap(early, 20)
        check("Watering at 8 hours: grown 8, then 12 more, and the gauge is empty at 20",
              near(s.growthHours, 20) && s.status == .thirsty)

        // 9. Pressing Water again and again gains nothing
        var spam = fresh
        for _ in 0..<10 { spam = GrowthEngine.water(spam, species: test, now: at(1)) }
        s = snap(spam, 13)
        check("Pressing Water 10 times at once is the same as pressing it once (1 + 12 = 13)",
              near(s.growthHours, 13))

        // 10. Opening the app a little at a time gives the same answer as once
        let twoSteps = GrowthEngine.settle(GrowthEngine.settle(fresh, species: test, now: at(5)),
                                           species: test, now: at(20))
        let oneStep = GrowthEngine.settle(fresh, species: test, now: at(20))
        check("Checking at 5 hours and again at 20 hours equals checking once at 20",
              near(twoSteps.growthHours, oneStep.growthHours) && near(oneStep.growthHours, 12))

        // 11. The clock moves backwards
        let ahead = GrowthEngine.settle(fresh, species: test, now: at(10))
        let behind = GrowthEngine.settle(ahead, species: test, now: at(2))
        check("If the phone clock goes backwards, nothing changes and nothing breaks",
              near(behind.growthHours, 10) && behind.lastUpdated == ahead.lastUpdated)

        // 12. Gaps with no water are not counted
        let gap = GrowthEngine.water(fresh, species: test, now: at(200))
        s = snap(gap, 200)
        check("Watering after 200 hours away: only the first 12 hours ever counted",
              near(s.growthHours, 12))

        // 13. Growing all the way up
        var diligent = fresh
        for k in 1...12 { diligent = GrowthEngine.water(diligent, species: test, now: at(Double(k) * 12)) }
        s = snap(diligent, 150)
        check("Watering every 12 hours for 150 hours: fully grown, last stage, ready to harvest",
              s.status == .readyToHarvest && near(s.growthHours, 150) && s.stageIndex == 4)

        // 14. Ripe fruit waits
        s = snap(diligent, 500)
        check("Ripe fruit waits: still ready to harvest long after, growth capped at 150",
              s.status == .readyToHarvest && near(s.growthHours, 150) && near(s.progress, 1))

        // 15. Stage boundaries
        let justBelow = PlantInstance(speciesID: "test", plantedAt: at(0), lastWatered: at(0),
                                      lastUpdated: at(0), growthHours: 23.99)
        let exactly = PlantInstance(speciesID: "test", plantedAt: at(0), lastWatered: at(0),
                                    lastUpdated: at(0), growthHours: 24)
        check("At 23.99 hours of growth it is stage 0, at exactly 24 it is stage 1",
              snap(justBelow, 0).stageIndex == 0 && snap(exactly, 0).stageIndex == 1)

        // 16. The "next stage" countdown
        s = snap(fresh, 6)
        check("After 6 hours of growth, the next stage (24) needs 18 more",
              s.hoursToNextStage != nil && near(s.hoursToNextStage ?? -1, 18))

        // 17. The real plants are set up correctly
        let allValid = SpeciesLibrary.all.allSatisfy { $0.isValid }
        let uniqueIDs = Set(SpeciesLibrary.all.map { $0.id }).count == SpeciesLibrary.all.count
        check("All plants in SpeciesLibrary have valid numbers and unique ids", allValid && uniqueIDs)

        print(failures == 0
              ? "🌱 Growth engine: all \(total) checks passed"
              : "⚠️ Growth engine: \(failures) of \(total) checks FAILED")
    }
}
