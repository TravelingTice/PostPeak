import AppKit
import SwiftUI

enum Platform: String, CaseIterable, Identifiable {
    case all, x, reddit
    var id: String { rawValue }
    var name: String {
        switch self {
        case .all: "All"
        case .x: "X"
        case .reddit: "Reddit"
        }
    }
}

enum HeatTier: Equatable {
    case cold, warm, hot

    init(score: Int) {
        self = score >= 70 ? .hot : score >= 40 ? .warm : .cold
    }

    var nsColor: NSColor {
        switch self {
        case .cold: NSColor(srgbRed: 0x34 / 255, green: 0xC7 / 255, blue: 0x59 / 255, alpha: 1)
        case .warm: NSColor(srgbRed: 0xFF / 255, green: 0x95 / 255, blue: 0x00 / 255, alpha: 1)
        case .hot: NSColor(srgbRed: 0xFF / 255, green: 0x3B / 255, blue: 0x30 / 255, alpha: 1)
        }
    }

    var color: Color { Color(nsColor: nsColor) }

    var label: String {
        switch self {
        case .cold: "Cold"
        case .warm: "Warm"
        case .hot: "Hot"
        }
    }

    var badge: String { self == .hot ? "Hot · Golden Window" : label }
}

enum EngagementModel {
    static let eastern = TimeZone(identifier: "America/New_York")!
    static let hotThreshold = 70
    static let warmThreshold = 40

    // Rows Mon...Sun, columns ET hours 00...23
    static let x: [[Double]] = [
        [15, 12, 12, 15, 20, 25, 35, 50, 68, 78, 82, 76, 78, 75, 68, 60, 52, 45, 40, 38, 35, 30, 24, 18],
        [16, 14, 14, 18, 24, 30, 42, 60, 82, 100, 96, 86, 90, 86, 78, 68, 58, 50, 44, 40, 36, 30, 24, 18],
        [16, 14, 14, 18, 24, 30, 42, 58, 80, 96, 94, 84, 88, 84, 76, 66, 56, 48, 42, 38, 34, 28, 22, 18],
        [16, 14, 14, 18, 24, 30, 40, 56, 76, 92, 90, 82, 88, 86, 80, 72, 62, 52, 44, 38, 34, 28, 22, 18],
        [15, 12, 12, 16, 22, 28, 38, 52, 70, 80, 78, 68, 60, 50, 42, 34, 28, 24, 22, 20, 18, 16, 15, 14],
        [12, 10, 10, 12, 15, 18, 22, 26, 32, 36, 38, 36, 34, 32, 30, 28, 25, 22, 20, 20, 18, 16, 14, 12],
        [12, 10, 10, 12, 15, 18, 22, 26, 32, 36, 38, 38, 38, 38, 38, 40, 42, 45, 48, 50, 48, 40, 30, 20],
    ]

    static let reddit: [[Double]] = [
        [15, 14, 16, 22, 32, 48, 74, 88, 92, 84, 74, 78, 76, 68, 58, 48, 40, 34, 30, 28, 25, 22, 18, 16],
        [16, 15, 18, 24, 35, 54, 82, 96, 100, 90, 78, 82, 80, 72, 60, 50, 42, 36, 32, 28, 25, 22, 18, 16],
        [16, 15, 18, 24, 35, 54, 80, 94, 98, 88, 76, 80, 78, 70, 58, 48, 40, 34, 30, 28, 24, 20, 18, 16],
        [16, 15, 18, 24, 34, 50, 76, 90, 94, 86, 74, 78, 76, 68, 56, 48, 40, 34, 30, 26, 22, 18, 16, 15],
        [14, 12, 15, 20, 30, 44, 66, 78, 80, 72, 62, 60, 54, 44, 36, 28, 24, 20, 18, 16, 15, 14, 12, 12],
        [12, 10, 12, 14, 18, 22, 28, 36, 42, 44, 42, 38, 34, 30, 26, 24, 22, 20, 18, 16, 14, 12, 12, 12],
        [12, 10, 12, 15, 20, 28, 40, 52, 62, 66, 64, 58, 52, 46, 42, 40, 38, 36, 34, 30, 26, 22, 18, 14],
    ]

    static var easternCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = eastern
        return cal
    }

    static func rawScore(_ platform: Platform, at date: Date) -> Double {
        switch platform {
        case .all: return max(rawScore(.x, at: date), rawScore(.reddit, at: date))
        case .x, .reddit:
            let table = platform == .x ? x : reddit
            let c = easternCalendar.dateComponents([.weekday, .hour, .minute], from: date)
            let day = (c.weekday! + 5) % 7
            let hour = c.hour!
            let start = table[day][hour]
            let end = hour == 23 ? table[(day + 1) % 7][0] : table[day][hour + 1]
            let mu = (1 - cos(Double(c.minute!) / 60 * .pi)) / 2
            return start * (1 - mu) + end * mu
        }
    }

    static func score(_ platform: Platform, at date: Date) -> Int {
        Int(rawScore(platform, at: date).rounded())
    }

    static func tier(_ platform: Platform, at date: Date) -> HeatTier {
        HeatTier(score: score(platform, at: date))
    }

    // ponytail: 15-min step scan, ≤672 evaluations per call; cheap enough for a 60s refresh
    static func nextTime(_ platform: Platform, from date: Date, limit: TimeInterval = 7 * 86400,
                         where condition: (Int) -> Bool) -> Date? {
        let start = date.addingTimeInterval(-date.timeIntervalSince1970.truncatingRemainder(dividingBy: 900))
        var t = start.addingTimeInterval(900)
        while t.timeIntervalSince(date) <= limit {
            if condition(score(platform, at: t)) { return t }
            t.addTimeInterval(900)
        }
        return nil
    }

    static func nextHot(_ platform: Platform, from date: Date) -> Date? {
        nextTime(platform, from: date) { $0 >= hotThreshold }
    }

    static func nextWarm(_ platform: Platform, from date: Date) -> Date? {
        nextTime(platform, from: date) { $0 >= warmThreshold }
    }

    static func hotEnds(_ platform: Platform, from date: Date) -> Date? {
        nextTime(platform, from: date) { $0 < hotThreshold }
    }

    static func peak(_ platform: Platform, from: Date, to: Date) -> Int {
        Int((series(platform, from: from, to: to).map(\.score).max() ?? 0).rounded())
    }

    struct Point: Identifiable {
        let date: Date
        let score: Double
        var id: Date { date }
    }

    static func series(_ platform: Platform, from: Date, to: Date, step: TimeInterval = 900) -> [Point] {
        stride(from: from.timeIntervalSince1970, through: to.timeIntervalSince1970, by: step).map {
            let d = Date(timeIntervalSince1970: $0)
            return Point(date: d, score: rawScore(platform, at: d))
        }
    }

    static func reason(at date: Date) -> String {
        let c = easternCalendar.dateComponents([.weekday, .hour], from: date)
        let day = easternCalendar.shortWeekdaySymbols[c.weekday! - 1]
        let hour = c.hour!
        if c.weekday == 7 { return "Saturday drop-off" }
        if c.weekday == 1 { return hour >= 8 && hour < 12 ? "Sun morning · Reddit dev subs browsing" : "Weekend drop-off" }
        if c.weekday == 6 && hour >= 14 { return "Friday afternoon drop-off" }
        switch hour {
        case 0..<6: return "\(day) US night · quiet hours"
        case 6..<9: return "\(day) US East early morning · Reddit launch window"
        case 9..<12: return "\(day) US East morning + EU afternoon overlap"
        case 12..<15: return "\(day) US West morning + US East lunch"
        case 15..<19: return "\(day) US afternoon wind-down"
        default: return "\(day) US evening"
        }
    }
}
