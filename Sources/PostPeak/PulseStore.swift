import AppKit
import Observation
import ServiceManagement

enum TimeFormat: String, CaseIterable, Identifiable {
    case system, h24, h12
    var id: String { rawValue }
    var name: String {
        switch self {
        case .system: "System"
        case .h24: "24h"
        case .h12: "12h"
        }
    }
}

@Observable
final class PulseStore {
    var now = Date()
    var platform: Platform = .all
    var previewDay: Date?
    var showSettings = false

    var menuBarMode: Platform {
        didSet {
            UserDefaults.standard.set(menuBarMode.rawValue, forKey: "menuBarMode")
            onUpdate?()
        }
    }

    var timeFormat: TimeFormat {
        didSet { UserDefaults.standard.set(timeFormat.rawValue, forKey: "timeFormat") }
    }

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            try? newValue ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
            now = Date()
        }
    }

    @ObservationIgnored var onUpdate: (() -> Void)?
    @ObservationIgnored private var timer: Timer?

    init() {
        menuBarMode = Platform(rawValue: UserDefaults.standard.string(forKey: "menuBarMode") ?? "") ?? .all
        timeFormat = TimeFormat(rawValue: UserDefaults.standard.string(forKey: "timeFormat") ?? "") ?? .system

        let nc = NotificationCenter.default
        for name in [Notification.Name.NSSystemTimeZoneDidChange, .NSCalendarDayChanged, .NSSystemClockDidChange] {
            nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refresh()
        }
        scheduleTick()
    }

    func refresh() {
        NSTimeZone.resetSystemTimeZone()
        now = Date()
        onUpdate?()
        scheduleTick()
    }

    private func scheduleTick() {
        timer?.invalidate()
        let next = (Date().timeIntervalSince1970 / 60).rounded(.down) * 60 + 60
        let t = Timer(fire: Date(timeIntervalSince1970: next), interval: 60, repeats: true) { [weak self] _ in
            self?.now = Date()
            self?.onUpdate?()
        }
        t.tolerance = 2
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func time(_ date: Date, in tz: TimeZone = .current, weekday: Bool = false) -> String {
        let f = DateFormatter()
        f.timeZone = tz
        switch timeFormat {
        case .system: f.setLocalizedDateFormatFromTemplate(weekday ? "EEE jmm" : "jmm")
        case .h24: f.dateFormat = weekday ? "EEE HH:mm" : "HH:mm"
        case .h12: f.dateFormat = weekday ? "EEE h:mm a" : "h:mm a"
        }
        return f.string(from: date)
    }

    func zone(_ tz: TimeZone = .current, at date: Date) -> String {
        let abbr = tz.abbreviation(for: date) ?? ""
        let seconds = tz.secondsFromGMT(for: date)
        let offset = "UTC" + (seconds >= 0 ? "+" : "-") + String(abs(seconds) / 3600)
            + (abs(seconds) % 3600 == 0 ? "" : String(format: ":%02d", abs(seconds) % 3600 / 60))
        return abbr.hasPrefix("GMT") || abbr.hasPrefix("UTC") ? offset : "\(abbr) (\(offset))"
    }

    func shortZone(_ tz: TimeZone = .current, at date: Date) -> String {
        let abbr = tz.abbreviation(for: date) ?? ""
        return abbr.hasPrefix("GMT") ? zone(tz, at: date) : abbr
    }

    func isSameLocalDay(_ a: Date, _ b: Date) -> Bool { Calendar.current.isDate(a, inSameDayAs: b) }

    func at(_ date: Date) -> String {
        time(date, weekday: !isSameLocalDay(date, now))
    }
}

func duration(_ interval: TimeInterval) -> String {
    let minutes = max(0, Int(interval / 60))
    let h = minutes / 60, m = minutes % 60
    if h >= 24 { return "\(h / 24)d \(h % 24)h" }
    return h > 0 ? "\(h)h \(m)m" : "\(m)m"
}
