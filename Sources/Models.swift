import Foundation

// MARK: - Prayer times

/// One prayer in the strip. A struct (not a tuple) so SwiftUI can use it in ForEach.
struct PrayerEntry: Codable, Hashable, Identifiable {
    var key: String
    var label: String
    var time: String

    var id: String { key }
}

struct PrayerTimes: Codable, Hashable {
    var fajr: String
    var sunrise: String
    var dhuhr: String
    var asr: String
    var maghrib: String
    var isha: String
    var method: String?
    var source: String?
    var fetchedAt: String?

    /// Ordered list used by the prayer strip.
    var ordered: [PrayerEntry] {
        [
            PrayerEntry(key: "fajr", label: "Fajr", time: fajr),
            PrayerEntry(key: "sunrise", label: "Sunrise", time: sunrise),
            PrayerEntry(key: "dhuhr", label: "Dhuhr", time: dhuhr),
            PrayerEntry(key: "asr", label: "Asr", time: asr),
            PrayerEntry(key: "maghrib", label: "Maghrib", time: maghrib),
            PrayerEntry(key: "isha", label: "Isha", time: isha)
        ]
    }
}

// MARK: - Free window

struct Suggestion: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var minutes: Int
}

struct FreeWindow: Codable, Hashable {
    var start: String
    var end: String
    var label: String
    var suggestions: [Suggestion]?
}

// MARK: - Blocks

struct DayBlock: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var start: String
    var end: String
    var durationMin: Int
    var category: String
    var movable: Bool
    var status: String
    var note: String?
    var originalStart: String?
    var originalEnd: String?
    var movedReason: String?
    var completedAt: String?
    var missedAt: String?
    var carriedTo: String?

    var isDone: Bool { status == "done" }
    var isMoved: Bool { status == "moved" }
    var isMissed: Bool { status == "missed" }
}

// MARK: - Move log

struct MoveEntry: Codable, Hashable, Identifiable {
    var at: String
    var title: String
    var action: String
    var from: String?
    var to: String?
    var reason: String
    var itemId: String?
    var undone: Bool?

    var id: String { "\(at)|\(title)|\(action)|\(to ?? "-")" }

    var actionLabel: String {
        switch action {
        case "moved": return "moved"
        case "carried": return "carried to tomorrow"
        case "missed-fixed": return "missed (fixed item)"
        default: return action
        }
    }
}

// MARK: - Carry queue

struct CarryEntry: Codable, Hashable, Identifiable {
    var title: String
    var durationMin: Int
    var note: String?
    var fromDate: String
    var reason: String
    var carriedAt: String
    var placedAt: String?
    var placed: Bool?
    var carriedBlockId: String?

    var id: String { "\(fromDate)|\(title)|\(carriedAt)" }
}

// MARK: - Day record

struct DayRecord: Codable, Hashable {
    var date: String
    var dayName: String
    var dayType: String
    var dayLabel: String
    var prayerTimes: PrayerTimes
    var freeWindow: FreeWindow?
    var blocks: [DayBlock]
    var moves: [MoveEntry]
    var carryQueue: [CarryEntry]
    var notes: String

    var isFreeDay: Bool { dayType == "free" }
}

// MARK: - Whole state

struct LocationInfo: Codable, Hashable {
    var name: String
    var city: String?
    var country: String?
    var latitude: Double?
    var longitude: Double?
    var timezone: String
    var utcOffset: String?
}

struct DaySettings: Codable, Hashable {
    var autoMoveOverdue: Bool?
    var minSlotMinutes: Int?
    var slotRoundingMinutes: Int?
}

struct AppState: Codable, Hashable {
    var version: Int?
    var location: LocationInfo
    var days: [String: DayRecord]?
    var freeDays: [String]?
    var settings: DaySettings?
}

// MARK: - API responses

struct StateResponse: Codable {
    var state: AppState
    var today: String
    var record: DayRecord
    var current: DayBlock?
    var next: DayBlock?
    var now: String
}

struct ActionResponse: Codable {
    var ok: Bool?
    var record: DayRecord
    var current: DayBlock?
    var next: DayBlock?
    var moves: [MoveEntry]?
    var restored: [String]?
    var clearedCarryOver: [String]?
    var prayerTimes: PrayerTimes?
}

// MARK: - Small helpers

enum TimeUtil {
    /// "HH:MM" -> minutes since midnight, nil when malformed.
    static func minutes(_ hhmm: String?) -> Int? {
        guard let hhmm else { return nil }
        let parts = hhmm.split(separator: ":")
        guard parts.count >= 2,
              let h = Int(parts[0]),
              let m = Int(parts[1]) else { return nil }
        return h * 60 + m
    }

    /// Pull "HH:MM" out of an ISO-ish timestamp such as 2026-12-02T19:33:41+03:00.
    static func hhmm(fromISO stamp: String) -> String {
        guard let t = stamp.split(separator: "T").last else { return "" }
        let clock = t.split(separator: "+").first.map(String.init) ?? String(t)
        return String(clock.prefix(5))
    }

    /// Qatar calendar, used for "tomorrow" lookups.
    static var qatarCalendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Qatar") ?? TimeZone(secondsFromGMT: 0)!
        return cal
    }()

    static let isoDayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = qatarCalendar
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = qatarCalendar.timeZone
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    /// Next calendar day after an ISO "yyyy-MM-dd" date string.
    static func nextDay(afterISO iso: String) -> String? {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var comps = DateComponents()
        comps.year = parts[0]
        comps.month = parts[1]
        comps.day = parts[2]
        guard let date = qatarCalendar.date(from: comps),
              let next = qatarCalendar.date(byAdding: .day, value: 1, to: date) else { return nil }
        return isoDayFormatter.string(from: next)
    }
}
