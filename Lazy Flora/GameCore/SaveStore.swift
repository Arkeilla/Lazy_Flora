//
//  SaveStore.swift
//  Lazy Flora
//
//  Created by JIMI HUANG on 12/20/26.
//

import Foundation

// MARK: - Reading and writing the save file
// One JSON file in the app's private "Application Support" folder.
// The folder is created the first time we save. Nothing here knows about plants or screens.

enum SaveStore {

    /// .../Application Support/LazyFlora/save.json
    static var defaultURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base
            .appendingPathComponent("LazyFlora", isDirectory: true)
            .appendingPathComponent("save.json")
    }

    /// Loads the save. If there is no file yet, you get an empty game.
    /// If the file exists but can't be read (damaged), it is renamed to save.corrupt.json
    /// so nothing is lost, and you get an empty game instead of a crash.
    static func load(from url: URL = defaultURL) -> SaveData {
        guard let bytes = try? Data(contentsOf: url) else { return SaveData() }
        do {
            return try JSONDecoder().decode(SaveData.self, from: bytes)
        } catch {
            print("⚠️ Save file could not be read, starting fresh: \(error)")
            let backup = url.deletingLastPathComponent().appendingPathComponent("save.corrupt.json")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.moveItem(at: url, to: backup)
            return SaveData()
        }
    }

    /// Writes the save. ".atomic" writes to a temporary file first and then swaps it in,
    /// so if the app is killed halfway through, the old save is still intact.
    @discardableResult
    static func save(_ data: SaveData, to url: URL = defaultURL) -> Bool {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(data).write(to: url, options: .atomic)
            return true
        } catch {
            print("⚠️ Could not save: \(error)")
            return false
        }
    }
}
