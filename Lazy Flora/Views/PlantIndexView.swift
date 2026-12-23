//
//  PlantIndexView.swift
//  Lazy Flora
//
//  Created by JIMI HUANG on 12/22/26.
//

import SwiftUI

// MARK: - Plant Index
// A clean 2-column collection page. Every plant starts LOCKED (a dark soft silhouette and "???").
// A plant unlocks the first time you fully grow it and harvest it. Then its full picture,
// in the usual pot, and its name appear. The unlocked list comes straight from the harvest log
// in the save file, so it is remembered between launches.
//
// Needs: GameStore (as an environment object), SpeciesLibrary, PlantStack, and .withBackButton().

struct PlantIndexView: View {
    @EnvironmentObject var game: GameStore

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    /// Ids of plants that have been grown and harvested at least once.
    private var unlockedIDs: Set<String> {
        Set(game.data.harvests.map { $0.speciesID })
    }

    var body: some View {
        let unlocked = unlockedIDs
        let all = SpeciesLibrary.all
        let unlockedCount = all.filter { unlocked.contains($0.id) }.count

        ZStack {
            pi(0xFBFAF7).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    header(unlocked: unlockedCount, total: all.count)

                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(all) { species in
                            IndexCard(species: species,
                                      isUnlocked: unlocked.contains(species.id))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 70)       // keeps the title clear of the back arrow
                .padding(.bottom, 90)    // keeps the last row clear of the settings gear
            }
            .scrollIndicators(.hidden)
        }
        .withBackButton()
    }

    private func header(unlocked: Int, total: Int) -> some View {
        VStack(spacing: 10) {
            Text("Plant Index")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundColor(pi(0x4A3B38))

            Text("\(unlocked) of \(total) unlocked")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundColor(pi(0x4A3B38).opacity(0.55))

            // A slim progress bar
            ZStack(alignment: .leading) {
                Capsule().fill(pi(0xF9E8EA))
                GeometryReader { geo in
                    Capsule()
                        .fill(pi(0xD99AA3))
                        .frame(width: geo.size.width * CGFloat(total == 0 ? 0 : Double(unlocked) / Double(total)))
                }
            }
            .frame(width: 140, height: 8)
        }
    }
}

// MARK: - One card

private struct IndexCard: View {
    let species: PlantSpecies
    let isUnlocked: Bool

    var body: some View {
        VStack(spacing: 12) {
            // The picture area
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isUnlocked ? pi(0xE4EDDA).opacity(0.55) : pi(0xEFEBE5))

                PlantStack(plant: species.id, stage: species.stageCount - 1)
                    .padding(14)
                    // Locked: turn everything black, then fade it to a soft grey silhouette.
                    .colorMultiply(isUnlocked ? .white : .black)
                    .opacity(isUnlocked ? 1 : 0.14)

                if !isUnlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(pi(0x4A3B38).opacity(0.35))
                }
            }
            .aspectRatio(1, contentMode: .fit)

            // The words
            VStack(spacing: 4) {
                Text(isUnlocked ? species.name : "???")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(pi(0x4A3B38).opacity(isUnlocked ? 1 : 0.4))

                Text(isUnlocked ? species.note : "Grow and harvest it to unlock")
                    .font(.system(.caption, design: .rounded))
                    .foregroundColor(pi(0x4A3B38).opacity(0.55))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(minHeight: 32, alignment: .top)
            }
            .padding(.horizontal, 4)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.white.opacity(isUnlocked ? 1 : 0.6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(isUnlocked ? pi(0x7FA070) : pi(0xE3DDD5), lineWidth: 1.8)
        )
    }
}

// MARK: - Color helper (private to this file)

private func pi(_ hex: UInt32) -> Color {
    Color(.sRGB,
          red: Double((hex >> 16) & 0xFF) / 255.0,
          green: Double((hex >> 8) & 0xFF) / 255.0,
          blue: Double(hex & 0xFF) / 255.0,
          opacity: 1)
}
