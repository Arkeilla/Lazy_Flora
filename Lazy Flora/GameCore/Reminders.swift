import Foundation
import UserNotifications

// MARK: - Reminders (notifications)
// Three kinds, each sent at most once per watering:
//   thirsty - the water bar dropped below 25%. Rotates between 3 different messages.
//   wilting - a gentle last call, 2 hours before the plant would start to wilt.
//   ready   - the plant will be fully grown. Only this one is sent if the plant finishes growing
//             before its water runs out (it no longer needs water, so no thirsty or wilting nags).
// Nothing is sent between 10 PM and 8 AM: a reminder due in that window waits until 8 AM.
// Turning "Reminders" off in settings cancels everything.
//
// The deciding part (plan) is plain data with no notification system involved, so the checks at
// the bottom can test it. Only update(...) talks to iOS.

struct PlannedReminder: Equatable {
    enum Kind: String, CaseIterable {
        case thirsty, wilting, ready
    }
    let kind: Kind
    let at: Date          // in game time, the same clock as the plant's dates
}

enum Reminders {

    static let lowWaterFraction = 0.25        // remind when the water bar falls below this
    static let wiltWarningHoursBefore = 2.0   // the "droop" warning comes this long before wilting
    static let quietStartHour = 22            // 10 PM
    static let quietEndHour = 8               // 8 AM

    private static let enabledKey = "remindersOn"
    private static let counterKey = "reminderCount"

    /// Settings switch. On unless the player turned it off.
    static var enabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    // MARK: Deciding what to send (pure)

    static func plan(plant: PlantInstance, species: PlantSpecies) -> [PlannedReminder] {
        let hour: TimeInterval = 3600
        // Already fully grown: nothing to remind about, it just waits to be harvested.
        if plant.growthHours >= species.matureHours { return [] }

        // When will it be fully grown, if the water lasts? (Same rule as GrowthEngine.settle.)
        let waterEnds = plant.lastWatered.addingTimeInterval(species.gaugeHours * hour)
        let from = max(plant.lastUpdated, plant.lastWatered)
        let remaining = species.matureHours - plant.growthHours
        let readyAt = from.addingTimeInterval(remaining * hour)
        if readyAt <= waterEnds {
            return [PlannedReminder(kind: .ready, at: readyAt)]
        }

        // Otherwise: remind when the bar drops below 25% (plus a minute, so it really is below).
        let thirstyAt = plant.lastWatered.addingTimeInterval(
            species.gaugeHours * (1 - lowWaterFraction) * hour + 60)
        var result = [PlannedReminder(kind: .thirsty, at: thirstyAt)]

        let wiltWarnAt = plant.lastWatered.addingTimeInterval(
            (species.wiltHours - wiltWarningHoursBefore) * hour)
        if wiltWarnAt > thirstyAt {
            result.append(PlannedReminder(kind: .wilting, at: wiltWarnAt))
        }
        return result
    }

    /// Pushes a time out of the quiet hours: after 10 PM or before 8 AM becomes 8 AM.
    static func quietAdjusted(_ date: Date, calendar: Calendar = .current) -> Date {
        let hour = calendar.component(.hour, from: date)
        if hour >= quietEndHour && hour < quietStartHour { return date }
        var day = date
        if hour >= quietStartHour {
            day = calendar.date(byAdding: .day, value: 1, to: date) ?? date
        }
        return calendar.date(bySettingHour: quietEndHour, minute: 0, second: 0, of: day) ?? date
    }

    /// The words. Every message starts "Your <plant> ...", with the plant's name in lowercase
    /// ("Your cherry tomato is getting thirsty"). The thirsty reminder rotates through three versions.
    static func message(kind: PlannedReminder.Kind, name: String, index: Int) -> (title: String, body: String) {
        let plant = name.lowercased()
        switch kind {
        case .thirsty:
            switch ((index % 3) + 3) % 3 {
            case 0:
                return ("Your \(plant) is getting thirsty 💧",
                        "Its water is running low. A little drink keeps it growing.")
            case 1:
                return ("Your \(plant) is asking for a drink",
                        "The water bar is almost empty. Drag the can over when you have a moment.")
            default:
                return ("Your \(plant) could use some water 🌱",
                        "It is running low. Top it up so it keeps growing.")
            }
        case .wilting:
            return ("Your \(plant) is starting to droop",
                    "It has been a while since its last drink. Water it soon so it can perk back up.")
        case .ready:
            return ("Your \(plant) is ready to harvest 🌸",
                    "It is fully grown. Come and pick it, then choose your next seed.")
        }
    }

    // MARK: Talking to iOS

    /// Call once when the app starts (MyApp.swift). Lets a reminder show as a banner even while
    /// the app is in front. Without this, iOS and macOS silently hide notifications for the app you are using.
    static func start() {
        UNUserNotificationCenter.current().delegate = ReminderDelegate.shared
    }

    private static func id(for kind: PlannedReminder.Kind) -> String { "lazyflora.\(kind.rawValue)" }
    private static var allIDs: [String] { PlannedReminder.Kind.allCases.map { id(for: $0) } }

    /// Call whenever the plant changes (planted, watered, harvested, reset) or the switch changes.
    /// Throws away the old reminders and schedules the right ones for this plant.
    /// "now" is the game's clock. "advance" moves the thirsty message on to the next of the three.
    static func update(plant: PlantInstance?, species: PlantSpecies?, now: Date, advance: Bool = false) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allIDs)
        guard enabled, let plant = plant, let species = species else { return }

        if advance {
            UserDefaults.standard.set(UserDefaults.standard.integer(forKey: counterKey) + 1, forKey: counterKey)
        }
        let index = UserDefaults.standard.integer(forKey: counterKey)
        let planned = plan(plant: plant, species: species)
        let name = species.name

        withPermission {
            Reminders.schedule(planned, name: name, index: index, now: now)
        }
    }

    static func cancelAll() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allIDs)
    }

    /// Debug only: a test notification a few seconds from now, for the plant in the pot. Switch to another app to see it,
    /// because iOS and macOS don't show a banner for the app you are looking at.
    static func sendTest(plantName: String, afterSeconds seconds: TimeInterval = 3) {
        withPermission {
            let words = message(kind: .thirsty, name: plantName, index: Int.random(in: 0..<3))
            let content = UNMutableNotificationContent()
            content.title = words.title
            content.body = words.body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
            UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: "lazyflora.test", content: content, trigger: trigger))
        }
    }

    // Runs "work" if notifications are allowed. Asks the player the first time.
    private static func withPermission(_ work: @escaping () -> Void) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional:
                work()
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    if granted { work() }
                }
            default:
                break   // the player said no; stay quiet
            }
        }
    }

    private static func schedule(_ planned: [PlannedReminder], name: String, index: Int, now: Date) {
        let center = UNUserNotificationCenter.current()
        for item in planned {
            // How long from now (in game time) until it is due, then that same wait on the real clock.
            let secondsAway = item.at.timeIntervalSince(now)
            if secondsAway <= 0 { continue }
            let fire = quietAdjusted(Date().addingTimeInterval(secondsAway))

            let words = message(kind: item.kind, name: name, index: index)
            let content = UNMutableNotificationContent()
            content.title = words.title
            content.body = words.body
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(1, fire.timeIntervalSinceNow), repeats: false)
            center.add(UNNotificationRequest(identifier: id(for: item.kind), content: content, trigger: trigger))
        }
    }
}

// Decides how a notification is shown when it arrives while the app is open.
final class ReminderDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

// MARK: - Self-checks (run once in Debug builds, see MyApp.swift)

enum RemindersChecks {
    static func runAll() {
        var total = 0
        var failed = 0
        func check(_ name: String, _ ok: Bool) {
            total += 1
            if !ok { failed += 1; print("❌ Reminders: \(name)") }
        }

        let hour: TimeInterval = 3600
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        func plant(_ id: String, growth: Double = 0) -> (PlantInstance, PlantSpecies) {
            let species = SpeciesLibrary.species(withID: id)!
            return (PlantInstance(speciesID: id, plantedAt: t0, lastWatered: t0,
                                  lastUpdated: t0, growthHours: growth), species)
        }

        // Freshly watered basil (24h gauge, 36h wilt): thirsty at 18h, droop warning at 34h.
        let (basil, basilSpecies) = plant("basil")
        let basilPlan = Reminders.plan(plant: basil, species: basilSpecies)
        check("basil has 2 reminders", basilPlan.count == 2)
        check("basil thirsty at 18h + 1 min",
              basilPlan.first { $0.kind == .thirsty }?.at == t0.addingTimeInterval(18 * hour + 60))
        check("basil droop warning at 34h",
              basilPlan.first { $0.kind == .wilting }?.at == t0.addingTimeInterval(34 * hour))

        // Tomato has a short gauge (12h): thirsty at 9h.
        let (tomato, tomatoSpecies) = plant("tomato")
        check("tomato thirsty at 9h + 1 min",
              Reminders.plan(plant: tomato, species: tomatoSpecies).first { $0.kind == .thirsty }?.at
                == t0.addingTimeInterval(9 * hour + 60))

        // Cactus has a long gauge (48h): thirsty at 36h.
        let (cactus, cactusSpecies) = plant("cactus")
        check("cactus thirsty at 36h + 1 min",
              Reminders.plan(plant: cactus, species: cactusSpecies).first { $0.kind == .thirsty }?.at
                == t0.addingTimeInterval(36 * hour + 60))

        // The bar is below 25% only after 75% of the gauge has passed.
        check("thirsty is never before 75% of the gauge",
              basilPlan.first { $0.kind == .thirsty }!.at.timeIntervalSince(t0) > 0.75 * 24 * hour)

        // Basil with 80 of 84 growth hours: it ripens in 4h, within the 24h of water. Only "ready".
        let (nearlyRipe, _) = plant("basil", growth: 80)
        let nearPlan = Reminders.plan(plant: nearlyRipe, species: basilSpecies)
        check("nearly ripe: one reminder", nearPlan.count == 1)
        check("nearly ripe: it is the ready one", nearPlan.first?.kind == .ready)
        check("nearly ripe: ready in 4h", nearPlan.first?.at == t0.addingTimeInterval(4 * hour))

        // 50 of 84 growth hours: 34h to go but only 24h of water. Not ready before it runs dry.
        let (midway, _) = plant("basil", growth: 50)
        check("midway: thirsty and droop warnings, no ready",
              Reminders.plan(plant: midway, species: basilSpecies).map { $0.kind } == [.thirsty, .wilting])

        // Already fully grown: nothing.
        let (ripe, _) = plant("basil", growth: 84)
        check("fully grown: no reminders", Reminders.plan(plant: ripe, species: basilSpecies).isEmpty)

        // Quiet hours (10 PM to 8 AM).
        let cal = Calendar.current
        func at(_ day: Int, _ hour: Int) -> Date {
            cal.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: 30))!
        }
        func hourAndDay(_ d: Date) -> (Int, Int) {
            (cal.component(.day, from: d), cal.component(.hour, from: d))
        }
        check("noon stays noon", Reminders.quietAdjusted(at(5, 12)) == at(5, 12))
        check("8:30 AM stays", Reminders.quietAdjusted(at(5, 8)) == at(5, 8))
        check("11:30 PM waits until 8 AM next day", hourAndDay(Reminders.quietAdjusted(at(5, 23))) == (6, 8))
        check("3:30 AM waits until 8 AM the same day", hourAndDay(Reminders.quietAdjusted(at(5, 3))) == (5, 8))
        check("10:30 PM waits until 8 AM next day", hourAndDay(Reminders.quietAdjusted(at(5, 22))) == (6, 8))

        // The three thirsty messages differ, and then repeat.
        let m0 = Reminders.message(kind: .thirsty, name: "Basil", index: 0)
        let m1 = Reminders.message(kind: .thirsty, name: "Basil", index: 1)
        let m2 = Reminders.message(kind: .thirsty, name: "Basil", index: 2)
        check("three different thirsty messages", m0.title != m1.title && m1.title != m2.title && m0.title != m2.title)
        check("messages repeat after three", Reminders.message(kind: .thirsty, name: "Basil", index: 3).title == m0.title)

        if failed == 0 {
            print("🔔 Reminders: all \(total) checks passed")
        } else {
            print("⚠️ Reminders: \(failed) of \(total) checks FAILED")
        }
    }
}

