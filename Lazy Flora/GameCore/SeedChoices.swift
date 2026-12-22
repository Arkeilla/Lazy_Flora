//
//  SeedChoices.swift
//  Lazy Flora
//
//  Created by JIMI HUANG on 12/21/26.
//

import Foundation

// MARK: - Which seeds to offer
// Pure logic, no screens. The seed-choice screen asks this file what to show.
//
// First ever seed:  3 different random plants out of the five.
// After a harvest:  two options
//   1. knownID   - a random plant you have already discovered (may be the one you just grew)
//   2. mysteryID - a random plant you have NOT discovered yet, shown as a silhouette.
//                  nil once you have discovered everything (then only option 1 is offered).

enum SeedChoices {

    struct Offer: Equatable {
        var knownID: String?
        var mysteryID: String?
    }

    static func starterIDs(count: Int = 3) -> [String] {
        Array(SpeciesLibrary.all.map { $0.id }.shuffled().prefix(count))
    }

    static func offer(discovered: [String]) -> Offer {
        let all = SpeciesLibrary.all.map { $0.id }
        let known = discovered.filter { all.contains($0) }
        let undiscovered = all.filter { !known.contains($0) }
        return Offer(knownID: (known.isEmpty ? all : known).randomElement(),
                     mysteryID: undiscovered.randomElement())
    }
}

// MARK: - Self-checks (call SeedChoiceChecks.runAll() at launch, like the others)
// Randomness is repeated 200 times, so a rule that only fails sometimes still gets caught.

enum SeedChoiceChecks {

    static func runAll() {
        var total = 0
        var failures = 0
        func check(_ name: String, _ ok: Bool) {
            total += 1
            if ok { print("✅ \(name)") } else { failures += 1; print("❌ \(name)") }
        }

        let all = SpeciesLibrary.all.map { $0.id }
        var starterOK = true
        var knownOK = true
        var mysteryOK = true
        var firstTimeOK = true
        var allFoundOK = true

        for _ in 0..<200 {
            let s = SeedChoices.starterIDs()
            if s.count != 3 || Set(s).count != 3 || !s.allSatisfy({ all.contains($0) }) { starterOK = false }

            let o = SeedChoices.offer(discovered: ["strawberry", "cactus"])
            if !["strawberry", "cactus"].contains(o.knownID ?? "") { knownOK = false }
            if let m = o.mysteryID, ["strawberry", "cactus"].contains(m) || !all.contains(m) { mysteryOK = false }
            if o.mysteryID == nil { mysteryOK = false }

            let first = SeedChoices.offer(discovered: [])
            if !all.contains(first.knownID ?? "") { firstTimeOK = false }

            let done = SeedChoices.offer(discovered: all)
            if done.mysteryID != nil || !all.contains(done.knownID ?? "") { allFoundOK = false }
        }

        check("The first seed offer is 3 different plants", starterOK)
        check("The known option is always a plant you have discovered", knownOK)
        check("The mystery option is never a plant you already have", mysteryOK)
        check("With nothing discovered yet, a known option still exists", firstTimeOK)
        check("With everything discovered there is no mystery option", allFoundOK)

        if failures == 0 {
            print("🌱 Seed choices: all \(total) checks passed")
        } else {
            print("⚠️ Seed choices: \(failures) of \(total) checks FAILED")
        }
    }
}
