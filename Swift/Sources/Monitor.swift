import AppKit
import Foundation
import CryptoKit
import UserNotifications

struct Room: Identifiable, Codable {
    let id: String
    let name: String
    var temperature: Double
    var humidity: Double?
    var temperatureTrend: Double
    var humidityTrend: Double
    var battery: Int?
    var low: Bool
    var online: Bool
}

enum Kind: String, Codable {
    case door, window, drawer, water, motion, vibration
}

struct Sensor: Identifiable, Codable {
    let id: String
    let name: String
    var kind: Kind
    var active: Bool?
    var today: Int
    var battery: Int?
    var low: Bool
    var online: Bool

    var stateText: String {
        guard let active else { return "—" }
        switch kind {
        case .motion: return L.t(active ? "Movimiento" : "En reposo")
        case .vibration: return L.t(active ? "Vibración" : "En reposo")
        case .water: return L.t(active ? "¡AGUA!" : "Seco")
        case .door, .window: return L.t(active ? "Abierta" : "Cerrada")
        case .drawer: return L.t(active ? "Abierto" : "Cerrado")
        }
    }

    var symbol: String {
        switch kind {
        case .door: return "door.left.hand.closed"
        case .window: return "window.vertical.closed"
        case .drawer: return "archivebox"
        case .water: return "drop.fill"
        case .motion: return "figure.walk.motion"
        case .vibration: return "waveform.path"
        }
    }
}

@MainActor
final class Monitor: ObservableObject {
    @Published private(set) var inventory: [TuyaDevice] = []
    private var parents = [String: String]()
    private var nextGatewayCheck = Date.distantPast
    @Published var rooms: [Room] = []
    @Published var sensors: [Sensor] = []
    @Published var updated: Date?
    @Published var nextPoll: Date?
    @Published var cached = false
    private var backfill: Task<Void, Never>?
    private var cache: ReadingCache?
    @Published var error: String?
    @Published var report: [String] = []
    @Published var newVersion: Updates.Release?
    @Published var updating = false
    @Published var updateError: String?

    let history = History()
    @Published private(set) var daily = DailyLog()
    @Published private(set) var clock = Date()
    enum Panel: String, Identifiable {
        case keys, phone, link, diagnostic
        var id: String { rawValue }
    }
    @Published var panel: Panel?
    var mood: OwlMood {
        let value = OwlMood.at(clock, alert: hasAlert)
        return value == .asleep && UserDefaults.standard.bool(forKey: "keepOwlAwake") ? .awake : value
    }
    let launched = Date()
    var onNewReading: (() -> Void)?
    lazy var link = BuhoLink(history: history, preferred: UserDefaults.standard.bool(forKey: "preferredMac"))
    @Published private(set) var alerts = AlertEngine()
    @Published private(set) var rules = AlertSettings.load()

    // MenuBarExtra uses a native menu, even when the dashboard is closed.
    static func isOwlMenu(_ menu: NSMenu) -> Bool {
        menu.items.contains { $0.title == L.t("Abrir panel") }
    }

    @objc private func menuOpened(_ notification: Notification) {
        guard alerts.unread, let menu = notification.object as? NSMenu,
              Self.isOwlMenu(menu) else { return }
        markAlertsRead()
    }

    func markAlertsRead() {
        if alerts.unread { alerts.markRead() }
    }

    func saveRules(_ value: AlertSettings) {
        rules = value
        UserDefaults.standard.set(try? JSONEncoder().encode(value), forKey: "alertSettings")
        evaluateAlerts()
    }

    private func evaluateAlerts() {
        for i in rooms.indices { rooms[i].low = rules.low(rooms[i].battery) }
        for i in sensors.indices { sensors[i].low = rules.low(sensors[i].battery) }
        guard !cached, error == nil, let updated else { return }
        let interval = nextPoll?.timeIntervalSince(updated) ?? 150
        guard Date().timeIntervalSince(updated) <= max(90, interval * 2 + 30) else { return }
        let fresh = alerts.evaluate(rooms: rooms, sensors: sensors, at: updated, interval: interval,
                                    settings: rules, history: history, mayNotify: !rules.leaderOnly || link.direct)
        daily.record(alerts, at: updated, interval: interval)
        cache?.saveDaily(daily)
        for item in fresh {
            let content = UNMutableNotificationContent()
            content.title = "Búho · " + item.name
            content.body = [item.rule.title, item.detail].filter { !$0.isEmpty }.joined(separator: " · ")
            if rules.sound { content.sound = .default }
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: item.id, content: content, trigger: nil))
        }
    }
    private var configuredProject: String?
    private var discovering = false
    private var client: Tuya?
    private var usedKeys = ""
    private var scales: [String: Double] = [:]
    private var imported: Set<String> = []
    private var lastLog: [String: Date] = [:]
    private var notified: Set<String> = []
    private var loop: Task<Void, Never>?

    private let temperatureCodes = ["va_temperature", "temp_current"]
    private let humidityCodes = ["va_humidity", "humidity_value"]
    private let contactCodes = ["doorcontact_state", "contact_state", "door_contact_state"]
    private let waterCodes = ["watersensor_state", "water_sensor_state", "waterleak_state"]
    private let batteryCodes = ["battery_percentage", "va_battery", "battery"]
    private let motionCodes = ["pir", "shock_state"]

    @Published private(set) var checking = false
    @Published private(set) var checkFailed = false

    var presentUpdate: (() -> Void)?

    func deferRelease(_ number: Int, skip: Bool) {
        let defaults = UserDefaults.standard
        defaults.set(number, forKey: "deferredVersion")
        defaults.set(skip ? Date.distantFuture : Date().addingTimeInterval(86400), forKey: "deferredUntil")
        newVersion = nil
    }

    private func deferred(_ number: Int) -> Bool {
        let defaults = UserDefaults.standard
        return defaults.integer(forKey: "deferredVersion") == number &&
            (defaults.object(forKey: "deferredUntil") as? Date ?? .distantPast) > Date()
    }

    func checkUpdates(manual: Bool) async {
        guard !checking, !updating else { return }
        checking = true
        checkFailed = false
        if manual { updateError = nil }
        defer { checking = false }
        do {
            let previous = newVersion?.number
            let latest = try await Updates.newer()
            if !manual, let latest, deferred(latest.number) {
                newVersion = nil
                return
            }
            newVersion = latest
            if !manual, let release = latest, previous != release.number {
                if UserDefaults.standard.bool(forKey: "automaticUpdates"), updateError == nil {
                    install()
                    return
                }
                presentUpdate?()
                notify("upd\(release.number)", true, L.t("Nueva versión disponible") + ": v\(release.number)")
            }
        } catch {
            newVersion = nil
            checkFailed = true
        }
    }

    func install() {
        guard let release = newVersion, !updating else { return }
        updating = true
        updateError = nil
        Task {
            do {
                try await Updates.install(release)
            } catch {
                updateError = L.t("No se pudo actualizar.") + " " + error.localizedDescription
                presentUpdate?()
            }
            updating = false
        }
    }

    var hasKeys: Bool { Storage.keys != nil }

    var hasAlert: Bool {
        error != nil || !alerts.current.isEmpty
    }

    init() {
        NotificationCenter.default.addObserver(self, selector: #selector(menuOpened(_:)),
                                               name: NSMenu.didBeginTrackingNotification, object: nil)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        link.onRoleChange = { [weak self] in self?.start() }
        link.onSnapshot = { [weak self] snapshot in
            guard let self else { return }
            let isNew = snapshot.updated > (self.updated ?? .distantPast)
            self.inventory = snapshot.inventory ?? []
            self.rooms = snapshot.rooms
            self.sensors = snapshot.sensors
            self.updated = snapshot.updated
            self.cached = false
            self.nextPoll = snapshot.nextPoll
            self.cache?.save(snapshot)
            self.error = nil
            self.evaluateAlerts()
            if isNew && (!snapshot.rooms.isEmpty || !snapshot.sensors.isEmpty) {
                self.onNewReading?()
            }
        }
        Task { [weak self] in
            while let delay = Calendar.current.dateInterval(of: .minute, for: Date())?.end.timeIntervalSinceNow {
                do { try await Task.sleep(for: .seconds(max(0.1, delay))) } catch { return }
                guard let self else { return }
                self.clock = Date()
            }
        }
        configureLink(UserDefaults.standard.bool(forKey: "buhoLink"))
        Task {
            while !Task.isCancelled {
                await checkUpdates(manual: false)
                try? await Task.sleep(nanoseconds: 3_600_000_000_000)
            }
        }
    }

    func configureLink(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: "buhoLink")
        let keys = Storage.keys
        let project = keys.map { $0.apiKey + "/" + ($0.apiRegion ?? "eu") }
        if project != configuredProject {
            rooms = []
            sensors = []
            updated = nil
            inventory = []
            parents = [:]
            nextGatewayCheck = .distantPast
            report = []
            imported.removeAll()
            scales.removeAll()
            lastLog.removeAll()
            notified.removeAll()
            alerts = AlertEngine()
            configuredProject = project
            cache = project.map { ReadingCache(project: $0, folder: Storage.folder) }
            cached = false
            daily = cache?.loadDaily() ?? DailyLog()
            if let saved = cache?.load() {
                inventory = saved.inventory ?? []
                rooms = saved.rooms
                sensors = saved.sensors
                updated = saved.updated
                cached = true
                evaluateAlerts()
            }
        }
        error = nil
        client = nil
        link.local = nil
        link.configure(enabled ? keys : nil)
        link.healthy = true
        discovering = link.enabled
        start()
    }

    /// The follower keeps the latest snapshot until a new leader supplies one.
    func start() {
        loop?.cancel()
        backfill?.cancel()
        backfill = nil
        guard link.direct else {
            if report.first?.hasPrefix("Búho Link") != true { nextPoll = nil }
            if updated == nil { error = L.t("Sincronizando…") }
            report = ["Búho Link · " + (link.peers[link.leader] ?? "Mac")]
            return
        }
        nextPoll = nil
        loop = Task {
            if discovering {
                discovering = false
                try? await Task.sleep(for: .seconds(2))
            }
            while !Task.isCancelled {
                var seconds = 5
                if let keys = Storage.keys {
                    seconds = max(60, keys.segundos ?? 150)
                    if client == nil || usedKeys != keys.apiKey + keys.apiSecret {
                        client = Tuya(keys: keys)
                        usedKeys = keys.apiKey + keys.apiSecret
                    }
                    do {
                        try await poll()
                        try Task.checkCancellation()
                        error = nil
                        cached = false
                        nextPoll = Date().addingTimeInterval(Double(seconds))
                        broadcast()
                        if !rooms.isEmpty || !sensors.isEmpty { onNewReading?() }
                        link.healthy = true
                    } catch {
                        if !Task.isCancelled {
                            self.error = L.t("No se pudo leer SmartLife") + ": " + error.localizedDescription
                            client = nil
                            nextPoll = Date().addingTimeInterval(Double(seconds))
                            link.healthy = false
                        }
                    }
                }
                guard !Task.isCancelled else { return }
                let delay = nextPoll?.timeIntervalSinceNow ?? Double(seconds)
                try? await Task.sleep(for: .seconds(max(0, delay)))
            }
        }
    }

    private func text(_ value: Any?) -> String {
        guard let value else { return "" }
        if let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() {
            return number.boolValue ? "true" : "false"
        }
        return "\(value)"
    }

    private func isActive(_ value: Any?) -> Bool {
        ["true", "1", "alarm", "pir"].contains(text(value).lowercased())
    }

    private func notify(_ key: String, _ on: Bool, _ message: String) {
        guard on else {
            notified.remove(key)
            return
        }
        guard notified.insert(key).inserted else { return }
        let content = UNMutableNotificationContent()
        content.title = "Buho"
        content.body = message
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: key, content: content, trigger: nil))
    }

    private func scale(_ client: Tuya, _ id: String, _ code: String) async -> Double {
        if let known = scales[id + code] { return known }
        guard let result = try? await client.get("/v1.0/devices/\(id)/specification") as? [String: Any],
              let status = result["status"] as? [[String: Any]] else { return 10 }
        for entry in status {
            guard let name = entry["code"] as? String, let values = entry["values"] as? String,
                  let json = try? JSONSerialization.jsonObject(with: Data(values.utf8)) as? [String: Any],
                  let exponent = json["scale"] as? Int else { continue }
            scales[id + name] = pow(10, Double(exponent))
        }
        return scales[id + code] ?? 10
    }

    private func humidity(_ value: Double) -> Double { value > 100 ? value / 10 : value }

    /// Imports the device log so quick openings between polls are not lost.
    private func importLog(_ client: Tuya, _ id: String, days: Int, temperatureScale: Double) async {
        let end = Int64(Date().timeIntervalSince1970 * 1000)
        var query = ["type": "7", "size": "100", "query_type": "1",
                     "start_time": String(end - Int64(days) * 86_400_000), "end_time": String(end)]
        for _ in 0..<10 {
            guard let result = try? await client.get("/v1.0/devices/\(id)/logs", query: query) as? [String: Any],
                  let logs = result["logs"] as? [[String: Any]] else { return }
            guard !Task.isCancelled else { return }
            for log in logs {
                guard let code = log["code"] as? String,
                      let time = (log["event_time"] as? NSNumber)?.int64Value else { continue }
                let value = text(log["value"])
                if code == "shock_state" {
                    history.event(id, time, true)
                    history.event(id, time + 1, false)
                } else if (contactCodes + waterCodes + motionCodes).contains(code) {
                    history.event(id, time, isActive(value))
                } else if batteryCodes.contains(code), let level = Double(value) {
                    history.battery(id, time, level)
                } else if temperatureCodes.contains(code), let number = Double(value) {
                    history.reading(id, time, "t", number / temperatureScale)
                } else if humidityCodes.contains(code), let number = Double(value) {
                    history.reading(id, time, "h", humidity(number))
                }
            }
            guard result["has_next"] as? Bool == true, let next = result["next_row_key"] as? String else { return }
            query["start_row_key"] = next
        }
    }

    private func poll() async throws {
        guard let client else { return }
        var devices: [[String: Any]] = []
        var query = ["size": "50"]
        while true {
            let result = try await client.get("/v1.0/iot-01/associated-users/devices", query: query) as? [String: Any]
            try Task.checkCancellation()
            devices += result?["devices"] as? [[String: Any]] ?? []
            guard result?["has_more"] as? Bool == true, let last = result?["last_row_key"] as? String else { break }
            query["last_row_key"] = last
        }

        let ids = Set(devices.compactMap { $0["id"] as? String })
        if Date() >= nextGatewayCheck || Set(inventory.map(\.id)) != ids {
            var found = [String: String]()
            var complete = true
            for gateway in devices where TuyaDevice.isGateway(gateway) {
                guard let id = gateway["id"] as? String else { continue }
                if let children = try? await client.get("/v1.0/devices/\(id)/sub-devices") as? [[String: Any]] {
                    for child in children {
                        if let childID = child["id"] as? String { found[childID] = id }
                    }
                } else {
                    complete = false
                    found.merge(parents.filter { $0.value == id }) { current, _ in current }
                }
            }
            try Task.checkCancellation()
            parents = found
            nextGatewayCheck = Date().addingTimeInterval(complete ? 3600 : 600)
        }
        var pending: [(String, Double)] = []
        var newRooms: [Room] = []
        var newSensors: [Sensor] = []
        var lines: [String] = []
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        let midnight = Int64(Calendar.current.startOfDay(for: Date()).timeIntervalSince1970 * 1000)

        for device in devices {
            try Task.checkCancellation()
            guard let id = device["id"] as? String else { continue }
            let name = device["name"] as? String ?? id
            let category = device["category"] as? String ?? "?"
            var status = device["status"] as? [[String: Any]] ?? []
            if status.isEmpty {
                status = (try? await client.get("/v1.0/devices/\(id)/status") as? [[String: Any]]) ?? []
            }
            var values: [String: Any] = [:]
            for entry in status {
                if let code = entry["code"] as? String { values[code] = entry["value"] }
            }
            lines.append("\(name) [\(category)] " + values.map { "\($0.key)=\(text($0.value))" }.sorted().joined(separator: ", "))

            var battery: Int?
            var low = false
            let measured = batteryCodes.lazy.compactMap { Double(self.text(values[$0])) }
                .first { (0...100).contains($0) && $0.rounded() == $0 }
            if let level = measured {
                let percent = NSNumber(value: level)
                battery = percent.intValue
                low = percent.intValue <= 20
            } else if let level = values["battery_state"] as? String {
                battery = ["low": 10, "middle": 50, "high": 100][level]
                low = level == "low"
            }
            let online = device["online"] as? Bool ?? device["isOnline"] as? Bool ?? true

            let temperatureCode = temperatureCodes.first { values[$0] != nil }
            let stateCode = (contactCodes + waterCodes + motionCodes).first { values[$0] != nil }
            guard temperatureCode != nil || stateCode != nil || category == "mcs" || category == "sj" else { continue }

            var temperatureScale = 10.0
            if let temperatureCode {
                temperatureScale = await scale(client, id, temperatureCode)
            }
            try Task.checkCancellation()
            let initial = !imported.contains(id)
            if initial { pending.append((id, temperatureScale)) }

            if let temperatureCode, let raw = values[temperatureCode] as? NSNumber {
                let temperature = raw.doubleValue / temperatureScale
                let damp = humidityCodes.lazy.compactMap { values[$0] as? NSNumber }.first
                    .map { self.humidity($0.doubleValue) }
                if online {
                    if let measured { history.battery(id, now, measured) }
                    history.reading(id, now, "t", temperature)
                    if let damp { history.reading(id, now, "h", damp) }
                }
                newRooms.append(Room(
                    id: id, name: name, temperature: temperature, humidity: damp,
                    temperatureTrend: history.trend(id, "t", temperature, now, minimum: 0.3),
                    humidityTrend: damp.map { history.trend(id, "h", $0, now, minimum: 2) } ?? 0,
                    battery: battery, low: low, online: online))
            } else {
                let lower = name.lowercased()
                var kind: Kind = category == "sj" ? .water : .door
                var active: Bool?
                if let code = stateCode {
                    let age = Date().timeIntervalSince(lastLog[id] ?? .distantPast)
                    if code == "shock_state" {
                        kind = .vibration
                        if !initial && age >= 900 {
                            await importLog(client, id, days: 1, temperatureScale: 10)
                            lastLog[id] = Date()
                        }
                        active = history.lastActive(id).map { now - $0 < 900_000 } ?? false
                    } else {
                        let value = isActive(values[code])
                        if waterCodes.contains(code) {
                            kind = .water
                        } else if code == "pir" {
                            kind = .motion
                        } else if lower.contains("ventana") || lower.contains("window") {
                            kind = .window
                        } else if lower.contains("caj") || lower.contains("drawer") {
                            kind = .drawer
                        }
                        if !initial && (history.lastState(id) != value || age > (code == "pir" ? 900 : 3600)) {
                            await importLog(client, id, days: 1, temperatureScale: 10)
                            lastLog[id] = Date()
                            if history.lastState(id) != value { history.event(id, now, value) }
                        }
                        active = value
                    }
                }
                newSensors.append(Sensor(
                    id: id, name: name, kind: kind, active: active,
                    today: history.activations(id, since: midnight).count,
                    battery: battery, low: low, online: online))
                try Task.checkCancellation()
            }
        }

        try Task.checkCancellation()
        rooms = newRooms.sorted { $0.name < $1.name }
        sensors = newSensors
        inventory = TuyaDevice.inventory(devices, parents: parents)
        report = lines
        updated = Date()
        // The dashboard no longer waits for up to ten log pages per sensor.
        if !pending.isEmpty && backfill == nil {
            backfill = Task { [weak self] in
                guard let self else { return }
                for (id, scale) in pending {
                    guard !Task.isCancelled else { return }
                    await self.importLog(client, id, days: 7, temperatureScale: scale)
                    guard !Task.isCancelled else { return }
                    self.imported.insert(id)
                    self.lastLog[id] = Date()
                    self.recalculate(id)
                }
                self.broadcast()
                self.backfill = nil
            }
        }
    }

    private func recalculate(_ id: String) {
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        if let index = rooms.firstIndex(where: { $0.id == id }) {
            var room = rooms[index]
            room.temperatureTrend = history.trend(id, "t", room.temperature, now, minimum: 0.3)
            room.humidityTrend = room.humidity.map { history.trend(id, "h", $0, now, minimum: 2) } ?? 0
            rooms[index] = room
        }
        if let index = sensors.firstIndex(where: { $0.id == id }) {
            var sensor = sensors[index]
            if sensor.kind == .vibration {
                sensor.active = history.lastActive(id).map { now - $0 < 900_000 } ?? false
            } else if let value = sensor.active, history.lastState(id) != value {
                history.event(id, now, value)
            }
            let midnight = Int64(Calendar.current.startOfDay(for: Date()).timeIntervalSince1970 * 1000)
            sensor.today = history.activations(id, since: midnight).count
            sensors[index] = sensor
        }
    }

    private func broadcast() {
        guard link.direct, let updated else { return }
        evaluateAlerts()
        let snap = LinkSnapshot(rooms: rooms, sensors: sensors, updated: updated,
                                nextPoll: nextPoll, revision: Date(), inventory: inventory)
        link.local = snap
        cache?.save(snap)
    }
}

struct ReadingCache {
    let url: URL

    init(project: String, folder: URL) {
        let id = SHA256.hash(data: Data(project.utf8)).map { String(format: "%02x", $0) }.joined()
        url = folder.appendingPathComponent("readings-" + id + ".json")
    }

    func load() -> LinkSnapshot? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(LinkSnapshot.self, from: data)
    }

    func save(_ snapshot: LinkSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        write(data, to: url)
    }

    private var dailyURL: URL { url.appendingPathExtension("daily") }

    func loadDaily() -> DailyLog? {
        guard let data = try? Data(contentsOf: dailyURL) else { return nil }
        return try? JSONDecoder().decode(DailyLog.self, from: data)
    }

    func saveDaily(_ log: DailyLog) {
        guard let data = try? JSONEncoder().encode(log) else { return }
        write(data, to: dailyURL)
    }

    private func write(_ data: Data, to url: URL) {
        let temp = url.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
        let fm = FileManager.default
        guard fm.createFile(atPath: temp.path, contents: data, attributes: [.posixPermissions: 0o600]) else { return }
        if rename(temp.path, url.path) != 0 { try? fm.removeItem(at: temp) }
    }
}

enum PollClock {
    static func digits(until date: Date, now: Date) -> String? {
        let remaining = date.timeIntervalSince(now).rounded(.up)
        guard remaining > 0, remaining <= 86400 else { return nil }
        let n = Int(remaining)
        return String(format: "%02d:%02d", n / 60, n % 60)
    }
}
