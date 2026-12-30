import Foundation

enum AlertRule: String, CaseIterable, Codable, Identifiable {
    case heat, humidity, drop, door, doorClosed, window, windowClosed, vibration, offline, battery, water, activity
    var id: String { rawValue }
    var title: String {
        switch self {
        case .heat: return L.t("Temperatura alta")
        case .humidity: return L.t("Humedad alta")
        case .drop: return L.t("Descenso en una hora")
        case .door: return L.t("Puerta abierta")
        case .doorClosed: return L.t("Puerta cerrada")
        case .window: return L.t("Ventana abierta")
        case .windowClosed: return L.t("Ventana cerrada")
        case .vibration: return L.t("Vibración")
        case .offline: return L.t("Sensor sin conexión")
        case .battery: return L.t("Batería baja")
        case .water: return L.t("Agua detectada")
        case .activity: return L.t("Movimiento y cajones")
        }
    }

    var symbol: String {
        switch self {
        case .heat: return "thermometer.sun"
        case .humidity: return "humidity"
        case .drop: return "thermometer.low"
        case .door: return "door.left.hand.open"
        case .doorClosed: return "door.left.hand.closed"
        case .window: return "window.vertical.open"
        case .windowClosed: return "window.vertical.closed"
        case .vibration: return "waveform.path"
        case .offline: return "wifi.slash"
        case .battery: return "battery.25percent"
        case .water: return "drop.triangle"
        case .activity: return "figure.walk"
        }
    }

    var range: ClosedRange<Int>? {
        switch self {
        case .heat: return -10...55
        case .humidity: return 10...100
        case .drop: return 1...20
        case .door, .window: return 0...120
        case .offline: return 1...180
        case .battery: return 1...50
        default: return nil
        }
    }

    var standard: Int {
        switch self {
        case .heat: return 28
        case .humidity: return 75
        case .drop: return 3
        case .offline: return 30
        case .battery: return 20
        default: return 0
        }
    }

    func label(_ value: Int) -> String {
        switch self {
        case .heat: return "≥ \(value) °C"
        case .humidity: return "≥ \(value) %"
        case .drop: return "↓ \(value) °C"
        case .door, .window, .offline: return value == 0 ? L.t("Al abrir") : "\(value) min"
        case .battery: return "≤ \(value) %"
        default: return ""
        }
    }
}

struct AlertSettings: Codable, Equatable {
    var enabled: Set<AlertRule> = [.water, .activity, .battery, .door, .window, .vibration]
    private var separateContacts: Bool? = true
    var limits: [AlertRule: Int] = [:]
    var leaderOnly = true
    var sound = true

    func limit(_ rule: AlertRule) -> Int { limits[rule] ?? rule.standard }

    func low(_ battery: Int?) -> Bool {
        enabled.contains(.battery) && battery.map { $0 <= limit(.battery) } == true
    }

    static func load() -> Self {
        guard let data = UserDefaults.standard.data(forKey: "alertSettings"),
              let settings = try? decode(data) else { return Self() }
        return settings
    }

    static func decode(_ data: Data) throws -> Self {
        var settings = try JSONDecoder().decode(Self.self, from: data)
        if settings.separateContacts == nil {
            if settings.enabled.contains(.door) { settings.enabled.insert(.window) }
            settings.limits[.window] = settings.limits[.door]
            if settings.enabled.contains(.activity) { settings.enabled.insert(.vibration) }
            settings.separateContacts = true
        }
        return settings
    }
}

struct AlertItem: Identifiable {
    let rule: AlertRule
    let device: String
    let name: String
    let detail: String
    let since: Date
    var id: String { rule.rawValue + "/" + device }
    var message: String { [name, rule.title, detail].filter { !$0.isEmpty }.joined(separator: " · ") }
}

struct AlertEngine {
    private var started: [String: Date] = [:]
    private var openContacts: [String: Kind] = [:]
    private var previous: Date?
    private(set) var current: [AlertItem] = []
    private(set) var recent: [AlertItem] = []
    private(set) var closures: [AlertItem] = []
    private(set) var unread = false
    mutating func markRead() { unread = false }

    private var announced = Set<String>()

    mutating func evaluate(rooms: [Room], sensors: [Sensor], at date: Date, interval: TimeInterval,
                           settings: AlertSettings, history: History, mayNotify: Bool) -> [AlertItem] {
        // Count only consecutive observations, never time spent asleep or without readings.
        if let prior = previous, date < prior || date.timeIntervalSince(prior) > max(90, interval * 2 + 30) {
            started.removeAll()
            openContacts.removeAll()
        }
        previous = date
        var live: [AlertItem] = []
        var seen = Set<String>()
        func check(_ rule: AlertRule, _ id: String, _ name: String, _ detail: String, delay: Int = 0) {
            guard settings.enabled.contains(rule) else { return }
            let key = rule.rawValue + "/" + id
            guard seen.insert(key).inserted else { return }
            let start = started[key] ?? date
            started[key] = start
            let minutes = Int(date.timeIntervalSince(start) / 60)
            guard minutes >= delay else { return }
            live.append(AlertItem(rule: rule, device: id, name: name,
                                  detail: delay > 0 ? "\(minutes) min" : detail, since: start))
        }
        func device(_ id: String, _ name: String, _ online: Bool, _ battery: Int?) {
            if !online { check(.offline, id, name, "", delay: settings.limit(.offline)) }
            if let battery, settings.low(battery) { check(.battery, id, name, "\(battery) %") }
        }
        for r in rooms {
            device(r.id, r.name, r.online, r.battery)
            guard r.online else { continue }
            if r.temperature >= Double(settings.limit(.heat)) {
                check(.heat, r.id, r.name, String(format: "%.1f °C", locale: L.locale, r.temperature))
            }
            if let humidity = r.humidity, humidity >= Double(settings.limit(.humidity)) {
                check(.humidity, r.id, r.name, "\(Int(humidity.rounded())) %")
            }
            if settings.enabled.contains(.drop),
               let old = history.temperatureHourAgo(r.id, at: date),
               old - r.temperature >= Double(settings.limit(.drop)) {
                check(.drop, r.id, r.name, String(format: "−%.1f °C", locale: L.locale, old - r.temperature))
            }
        }
        var openNow: [String: Kind] = [:]
        closures.removeAll()
        for s in sensors {
            device(s.id, s.name, s.online, s.battery)
            guard s.online, let active = s.active else { continue }
            if s.kind == .door || s.kind == .window {
                let opening: AlertRule = s.kind == .door ? .door : .window
                let closing: AlertRule = s.kind == .door ? .doorClosed : .windowClosed
                if active {
                    openNow[s.id] = s.kind
                    check(opening, s.id, s.name, "", delay: settings.limit(opening))
                } else if openContacts[s.id] == s.kind, settings.enabled.contains(closing) {
                    // A closure is a one-time event, never an ongoing alarm.
                    closures.append(AlertItem(rule: closing, device: s.id, name: s.name, detail: "", since: date))
                }
                continue
            }
            guard active else { continue }
            switch s.kind {
            case .water: check(.water, s.id, s.name, "")
            case .vibration: check(.vibration, s.id, s.name, "")
            default: check(.activity, s.id, s.name, s.stateText)
            }
        }
        openContacts = openNow
        started = started.filter { seen.contains($0.key) }
        let existing = Set(current.map(\.id))
        let additions = closures + live.filter { !existing.contains($0.id) }
        if !additions.isEmpty { unread = true }
        recent.insert(contentsOf: additions, at: 0)
        recent = Array(recent.prefix(50))
        current = live
        announced.formIntersection(live.map(\.id))
        guard mayNotify else { return [] }
        var fresh = closures
        for item in live where announced.insert(item.id).inserted { fresh.append(item) }
        return fresh
    }
}

enum OwlMood {
    case awake, asleep, alert

    static func at(_ date: Date, alert: Bool, calendar: Calendar = .current) -> Self {
        if alert { return .alert }
        return (7..<22).contains(calendar.component(.hour, from: date)) ? .awake : .asleep
    }
}

/// Separate from notification delivery and the 50-entry session list.
struct DailyLog: Codable, Equatable {
    struct Entry: Codable, Equatable {
        let date: Date
        let rule: AlertRule
        let name: String
    }
    private(set) var entries: [Entry] = []
    private var ongoing = Set<String>()
    private var lastReading: Date?
    private var readingDays: [Date] = []

    func observed(_ date: Date, calendar: Calendar = .current) -> Bool {
        readingDays.contains { calendar.isDate($0, inSameDayAs: date) }
    }

    func day(_ date: Date, calendar: Calendar = .current) -> [Entry] {
        entries.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }

    mutating func record(_ engine: AlertEngine, at date: Date, interval: TimeInterval,
                         calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: date)
        let cutoff = calendar.date(byAdding: .day, value: -29, to: today) ?? today
        entries.removeAll { $0.date < cutoff }
        readingDays.removeAll { $0 < cutoff }
        if !observed(date, calendar: calendar) { readingDays.append(date) }
        if let prior = lastReading, date < prior || date.timeIntervalSince(prior) > max(90, interval * 2 + 30) {
            ongoing.removeAll()
        }
        let newItems = engine.closures + engine.current.filter { !ongoing.contains($0.id) }
        entries.insert(contentsOf: newItems.map { Entry(date: date, rule: $0.rule, name: $0.name) }, at: 0)
        ongoing = Set(engine.current.map(\.id))
        lastReading = date
    }
}

enum WingCycle {
    static func lift(_ frame: Int) -> Double {
        guard frame > 0, frame < 24 else { return 0 }
        return (1 - cos(Double(frame % 12) * .pi / 6)) / 2
    }
}
