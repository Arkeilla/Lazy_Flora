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

    /// .../Application Support/LazyFlora/save.backup.json
    /// A copy of the last save that was known to be good. See `save` for when it is made.
    static func backupURL(for url: URL = defaultURL) -> URL {
        url.deletingLastPathComponent().appendingPathComponent("save.backup.json")
    }

    /// Loads the save.
    /// 1. Normal case: save.json reads fine, and that's what you get.
    /// 2. save.json is damaged: it is renamed to save.corrupt.json (kept, not deleted), and the
    ///    backup copy is used instead, and put back as the new save.json.
    /// 3. save.json is missing but a backup exists: the backup is restored the same way.
    /// 4. Nothing usable at all (a brand new install): you get an empty game.
    static func load(from url: URL = defaultURL) -> SaveData {
        let fm = FileManager.default

        if let bytes = try? Data(contentsOf: url) {
            do {
                return try JSONDecoder().decode(SaveData.self, from: bytes)
            } catch {
                print("⚠️ Save file could not be read: \(error)")
                let corrupt = url.deletingLastPathComponent().appendingPathComponent("save.corrupt.json")
                try? fm.removeItem(at: corrupt)
                try? fm.moveItem(at: url, to: corrupt)
            }
        }

        // Try the backup copy.
        if let bytes = try? Data(contentsOf: backupURL(for: url)),
           let restored = try? JSONDecoder().decode(SaveData.self, from: bytes) {
            print("♻️ Restored your game from the backup copy")
            save(restored, to: url)
            return restored
        }
        return SaveData()
    }

    /// Writes the save. ".atomic" writes to a temporary file first and then swaps it in,
    /// so if the app is killed halfway through, the old save is still intact.
    ///
    /// Just before overwriting, the current save.json is copied to save.backup.json, but only
    /// if it is readable. That way a damaged file can never replace a good backup.
    @discardableResult
    static func save(_ data: SaveData, to url: URL = defaultURL) -> Bool {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            if let old = try? Data(contentsOf: url),
               (try? JSONDecoder().decode(SaveData.self, from: old)) != nil {
                try? old.write(to: backupURL(for: url), options: .atomic)
            }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(data).write(to: url, options: .atomic)
            return true
        } catch {
            print("⚠️ Could not save: \(error)")
            return false
        }
    }

    /// Deletes the backup copy. Used when you deliberately wipe the game, so the old game
    /// can't come back from the backup.
    static func deleteBackup(for url: URL = defaultURL) {
        try? FileManager.default.removeItem(at: backupURL(for: url))
    }
}

// MARK: - Self-checks for the backup copy
// Call BackupChecks.runAll() at launch while developing, like the other checks.
// They use a temporary folder that is deleted at the end, never your real save.

enum BackupChecks {

    static func runAll() {
        var total = 0
        var failures = 0
        func check(_ name: String, _ ok: Bool) {
            total += 1
            if ok { print("✅ \(name)") } else { failures += 1; print("❌ \(name)") }
        }

        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("LazyFloraBackupChecks-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("save.json")
        let backup = SaveStore.backupURL(for: url)
        let fm = FileManager.default
        let garbage = Data("this is not json {{{".utf8)

        func game(_ ids: [String]) -> SaveData {
            var d = SaveData()
            d.discovered = ids
            return d
        }

        // 1. The first save has nothing to back up yet.
        SaveStore.save(game(["strawberry"]), to: url)
        check("First save makes no backup (nothing to copy yet)", !fm.fileExists(atPath: backup.path))

        // 2. The second save backs up the first.
        SaveStore.save(game(["strawberry", "basil"]), to: url)
        check("Second save backs up the previous one",
              SaveStore.load(from: backup).discovered == ["strawberry"])
        check("The main save has the newest data",
              SaveStore.load(from: url).discovered == ["strawberry", "basil"])

        // 3. A damaged main file is replaced by the backup, and kept as save.corrupt.json.
        try? garbage.write(to: url)
        let recovered = SaveStore.load(from: url)
        check("A damaged save is recovered from the backup", recovered.discovered == ["strawberry"])
        check("The damaged file is kept as save.corrupt.json",
              fm.fileExists(atPath: folder.appendingPathComponent("save.corrupt.json").path))
        check("The recovered game is written back as the main save",
              SaveStore.load(from: url).discovered == ["strawberry"])

        // 4. A missing main file is restored from the backup.
        try? fm.removeItem(at: url)
        check("A missing save is restored from the backup",
              SaveStore.load(from: url).discovered == ["strawberry"])

        // 5. A damaged main file must never overwrite a good backup.
        SaveStore.save(game(["cactus", "tomato"]), to: url)       // backup is now the strawberry game
        try? garbage.write(to: url)                              // main is damaged
        SaveStore.save(game(["sunflower"]), to: url)             // must NOT copy the damaged file
        check("A damaged file never replaces a good backup",
              SaveStore.load(from: backup).discovered == ["strawberry"])

        // 6. Both damaged: an empty game, no crash.
        try? garbage.write(to: url)
        try? garbage.write(to: backup)
        let empty = SaveStore.load(from: url)
        check("With main and backup both damaged you get an empty game, not a crash",
              empty.discovered.isEmpty && empty.harvests.isEmpty)

        // 7. Deleting the backup on purpose.
        SaveStore.save(game(["basil"]), to: url)
        SaveStore.save(game(["basil", "cactus"]), to: url)
        SaveStore.deleteBackup(for: url)
        check("deleteBackup removes the backup file", !fm.fileExists(atPath: backup.path))

        if failures == 0 {
            print("🌱 Backup copy: all \(total) checks passed")
        } else {
            print("⚠️ Backup copy: \(failures) of \(total) checks FAILED")
        }
    }
}

