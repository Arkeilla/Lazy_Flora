import SwiftUI

// MARK: - Notebook (the journal)
// A small journal. Every time you fully grow and harvest a plant, one line is added, newest on top:
//     "Cactus fully grown"  ·  Dec 22, 2026 at 10:57 PM  ·  Grew for 4 days
// The lines come from the harvest log in the save file, so each player keeps their own history.
//
// This REPLACES the old NotebookView.swift (the old plant list moved to PlantIndexView.swift).

struct NotebookView: View {
    @EnvironmentObject var game: GameStore

    /// Newest first.
    private var entries: [HarvestRecord] {
        game.data.harvests.sorted { $0.harvestedAt > $1.harvestedAt }
    }

    var body: some View {
        let list = entries

        ZStack {
            jn(0xFBFAF7).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    header(count: list.count)

                    if list.isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(list.enumerated()), id: \.element.id) { index, entry in
                                JournalRow(entry: entry, isLast: index == list.count - 1)
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 70)       // keeps the title clear of the back arrow
                .padding(.bottom, 90)    // keeps the last entry clear of the settings gear
            }
            .scrollIndicators(.hidden)
        }
        .withBackButton()
    }

    private func header(count: Int) -> some View {
        VStack(spacing: 8) {
            Text("Journal")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundColor(jn(0x4A3B38))

            Text(count == 1 ? "1 plant grown" : "\(count) plants grown")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundColor(jn(0x4A3B38).opacity(0.55))
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "leaf")
                .font(.system(size: 34, weight: .regular))
                .foregroundColor(jn(0x7FA070))
            Text("Nothing written yet")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundColor(jn(0x4A3B38))
            Text("Grow a plant all the way and harvest it. Its story will be the first page.")
                .font(.system(.subheadline, design: .rounded))
                .foregroundColor(jn(0x4A3B38).opacity(0.55))
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 40)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(jn(0xF0D9DD), style: StrokeStyle(lineWidth: 1.8, dash: [6, 5]))
        )
    }
}

// MARK: - One journal line (dot and thread on the left, card on the right)

private struct JournalRow: View {
    let entry: HarvestRecord
    let isLast: Bool

    private var species: PlantSpecies? { SpeciesLibrary.species(withID: entry.speciesID) }
    private var name: String { species?.name ?? entry.speciesID.capitalized }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            // The timeline: a dot, then a thread down to the next entry.
            VStack(spacing: 0) {
                Circle()
                    .fill(jn(0xD99AA3))
                    .frame(width: 12, height: 12)
                    .padding(.top, 22)
                if !isLast {
                    Rectangle()
                        .fill(jn(0xF0D9DD))
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(width: 12)

            // The entry itself
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(jn(0xE4EDDA))
                    Image("\(entry.speciesID)_4")
                        .resizable()
                        .scaledToFit()
                        .padding(6)
                }
                .frame(width: 54, height: 54)

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(name) fully grown")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundColor(jn(0x4A3B38))

                    Text(entry.harvestedAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundColor(jn(0x4A3B38).opacity(0.6))

                    if let started = entry.plantedAt, let took = duration(from: started, to: entry.harvestedAt) {
                        Text("Grew for \(took)")
                            .font(.system(.caption, design: .rounded).weight(.medium))
                            .foregroundColor(jn(0x7FA070))
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(jn(0xF0D9DD), lineWidth: 1.8)
            )
            .padding(.bottom, 14)
        }
    }

    /// "4 days", "7 hours"... the largest unit only, so it stays short.
    private func duration(from start: Date, to end: Date) -> String? {
        let seconds = end.timeIntervalSince(start)
        guard seconds >= 60 else { return nil }
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.day, .hour, .minute]
        formatter.maximumUnitCount = 1
        formatter.unitsStyle = .full
        return formatter.string(from: seconds)
    }
}

// MARK: - Color helper (private to this file)

private func jn(_ hex: UInt32) -> Color {
    Color(.sRGB,
          red: Double((hex >> 16) & 0xFF) / 255.0,
          green: Double((hex >> 8) & 0xFF) / 255.0,
          blue: Double(hex & 0xFF) / 255.0,
          opacity: 1)
}
