import AppKit
import Foundation

@main
struct LinkTests {
    @MainActor static func main() async throws {
        let cycle = (0...24).map(WingCycle.lift)
        precondition(cycle.indices.filter { cycle[$0] == 1 } == [6, 18])
        precondition(cycle.indices.filter { cycle[$0] == 0 } == [0, 12, 24])
        let menu = NSMenu()
        menu.addItem(withTitle: L.t("Opciones"), action: nil, keyEquivalent: "")
        precondition(!Monitor.isOwlMenu(menu))
        menu.addItem(withTitle: L.t("Abrir panel"), action: nil, keyEquivalent: "")
        precondition(Monitor.isOwlMenu(menu))
        let devices = TuyaDevice.inventory([
            ["id":"g", "category":"wg2", "name":"Hub", "sub":true],
            ["id":"d", "sub":true, "product_name":"Vibration sensor-zigbee"],
            ["id":"w", "sub":false, "ip":"192.0.2.1", "local_key":"private-test"],
            ["id":"u", "sub":true],
            ["id":"b", "protocol":"ble"],
            ["id":"x", "sub":false, "product_name":"Wi-Fi sensor"]
        ], parents:["d":"g"])
        precondition(devices.first { $0.id == "g" }?.route == .gateway)
        precondition(devices.first { $0.id == "d" }?.gateway == "Hub")
        precondition(devices.first { $0.id == "d" }?.route == .zigbee)
        precondition(devices.first { $0.id == "w" }?.estimated == true)
        precondition(devices.first { $0.id == "x" }?.estimated == false)
        precondition(devices.first { $0.id == "u" }?.route == .indirect)
        precondition(devices.first { $0.id == "b" }?.route == .bluetooth)
        let encoded = String(decoding: try JSONEncoder().encode(devices), as: UTF8.self)
        precondition(!encoded.contains("private-test") && !encoded.contains("192.0.2.1"))
        print("Device routes, gateway names and safe inventory fields OK")
        try checkReleases()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        func db(_ name: String) throws -> History {
            let folder = root.appendingPathComponent(name)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            return History(folder: folder)
        }
        let climate = try db("extremes")
        let day = Calendar.current.dateInterval(of: .day, for: Date())!
        let midnightMS = Int64(day.start.timeIntervalSince1970 * 1000)
        climate.reading("A", midnightMS - 1, "t", -20)
        climate.reading("A", Int64(day.end.timeIntervalSince1970 * 1000), "t", 55)
        climate.reading("B", midnightMS, "t", 70)
        climate.reading("A", midnightMS, "t", 18)
        climate.reading("A", midnightMS + 120000, "t", 18)
        climate.reading("A", midnightMS + 30000, "t", 23)
        climate.reading("A", midnightMS + 60000, "h", 64)
        let extremes = climate.dailyExtremes("A", on: day.start)
        precondition(extremes.temperature?.low.date == day.start && extremes.temperature?.low.value == 18)
        precondition(extremes.temperature?.high.date == day.start.addingTimeInterval(30))
        precondition(extremes.temperature?.high.value == 23 && extremes.humidity?.low.value == 64)
        precondition(extremes.humidity?.high.date == day.start.addingTimeInterval(60))
        precondition(climate.dailyExtremes("B", on: day.start).humidity == nil)
        print("Daily extremes, timestamps, ties and day boundaries OK")
        let source = try db("cells"), target = try db("copy")
        _ = target.linkIdentity()
        let now = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1800014400)).addingTimeInterval(43200)
        for i in 0...30 {
            let time = Int64(now.timeIntervalSince1970 - Double(30 - i) * 86400) * 1000
            source.battery("room", time, Double(60 - i))
            source.battery("other", time, 90)
            source.battery("room", time + 1, 101)
        }
        let cells = source.page(after: LinkCursor(), devices: ["room"])
        precondition(cells.rows.isEmpty && cells.batteries?.count == 31)
        precondition(target.merge(cells, from: "peer"))
        var samples = target.batterySeries("room", since: 0, step: 3600000)
        precondition(samples.count == 31 && target.batterySeries("other", since: 0, step: 1).isEmpty)
        samples = samples.flatMap { [($0.0.addingTimeInterval(-3600), $0.1), $0] }
        let stats = BatteryStats(samples, now: now)
        precondition(stats.week == 7 && stats.month == 30 && stats.days == 30)
        precondition(BatteryStats(Array(samples.suffix(4)), now: now).days == nil)
        samples.append((now.addingTimeInterval(60), 99))
        precondition(BatteryStats(samples, now: now.addingTimeInterval(60)).replacement == nil)
        for offset in [86400.0, 172800.0] {
            samples.append((now.addingTimeInterval(offset - 3600), 99))
            samples.append((now.addingTimeInterval(offset), 99))
        }
        let reset = BatteryStats(samples, now: now.addingTimeInterval(172800))
        precondition(reset.replacement != nil && reset.days == nil && reset.month == nil && reset.week == nil)
        print("Battery history, room isolation, sync, estimates and replacement OK")
        try checkAlerts(try db("alerts"))
        try checkPersonality(try db("owl"), folder: root)
        let a = try db("a"), b = try db("b")
        let first = BuhoLink(history: a), second = BuhoLink(history: b)
        precondition(first.id == a.linkIdentity())
        precondition(BuhoLink.choose(["b":true,"a":true]) == "a")
        precondition(BuhoLink.choose(["b":true,"a":false]) == "b")
        for i in 1...700 { a.reading("room", Int64(i), "t", 20) }
        a.event("door", 100, true)
        let page = a.page(after: LinkCursor(), devices: ["room","door"])
        precondition(page.more && page.rows.count == 513)
        precondition(b.merge(page, from: first.id))
        precondition(b.merge(page, from: first.id))
        precondition(b.lastActive("door") == 100)
        precondition(b.checkpoint(first.id) == page.cursor)
        precondition(b.series("room", "t", since: 0, step: 1).count == 512)
        let bad = LinkBatch(cursor: LinkCursor(), rows: [
            LinkRow(id: "door", time: 200, field: "event", value: 0),
            LinkRow(id: "door", time: 300, field: "invalid", value: 1)])
        precondition(!b.merge(bad, from: first.id) && b.lastState("door") == true)
        let password = "test export 2026"
        let archive = try KeyArchive.pack(Keys(apiKey:"A", apiSecret:"B"), password:password)
        let restored = try KeyArchive.unpack(archive, password:password)
        precondition(restored.apiKey == "A" && restored.apiSecret == "B")
        precondition((try? KeyArchive.unpack(archive, password:"Wrong password")) == nil)
        precondition((try? KeyArchive.unpack(archive.dropLast(), password:password)) == nil)
        print("SQLite + archive OK")

        let keys = Keys(apiKey: "test", apiSecret: UUID().uuidString)
        let room = Room(id:"room", name:"Demo", temperature:20, humidity:nil, temperatureTrend:0,
                        humidityTrend:0, battery:nil, low:false, online:true)
        let start = Date()
        let deadline = start.addingTimeInterval(150)
        precondition(PollClock.digits(until:deadline, now:start) == "02:30")
        precondition(PollClock.digits(until:deadline, now:start.addingTimeInterval(149.1)) == "00:01")
        precondition(PollClock.digits(until:deadline, now:deadline) == nil)
        let cache = ReadingCache(project:"A", folder:root)
        cache.save(LinkSnapshot(rooms:[room], sensors:[], updated:start, nextPoll:deadline))
        precondition(cache.load()?.rooms.first?.temperature == 20)
        precondition(ReadingCache(project:"B", folder:root).load() == nil)
        print("Clock + cache OK")
        guard CommandLine.arguments.contains("--network") else { return }
        let primary = first.id < second.id ? first : second
        let other = primary === first ? second : first
        var received = false
        other.onSnapshot = { received = $0.rooms.first?.name == "Demo" }
        b.reading("room", 800, "t", 21)
        primary.local = LinkSnapshot(rooms:[room], sensors:[], updated:Date())
        let outsider = BuhoLink(history: try db("other"))
        outsider.configure(Keys(apiKey:"test", apiSecret:UUID().uuidString))
        first.configure(keys)
        second.configure(keys)
        for _ in 0..<25 {
            try await Task.sleep(for:.seconds(1))
            if received && b.series("room","t",since:0,step:1).count == 701 &&
                a.series("room","t",since:0,step:1).count == 701 { break }
        }
        print("Peers",first.peers.count,second.peers.count,first.failure ?? "-",second.failure ?? "-")
        guard received && !other.direct && primary.direct,
              a.series("room","t",since:0,step:1).count == 701,
              b.series("room","t",since:0,step:1).count == 701 else { exit(1) }
        try await Task.sleep(for:.seconds(3))
        guard outsider.peers.isEmpty && primary.peers.count == 1 && other.peers.count == 1 else { exit(3) }
        outsider.configure(nil)
        primary.healthy = false
        try await Task.sleep(for:.seconds(6))
        guard other.direct && !primary.direct else { exit(4) }
        primary.healthy = true
        try await Task.sleep(for:.seconds(6))
        guard primary.direct && !other.direct else { exit(5) }
        primary.configure(nil)
        try await Task.sleep(for:.seconds(3))
        guard other.direct else { exit(2) }
        a.reading("room", 901, "t", 22)
        b.reading("room", 902, "t", 23)
        primary.local = LinkSnapshot(rooms:[room], sensors:[], updated:Date())
        primary.configure(keys)
        for _ in 0..<25 {
            try await Task.sleep(for:.seconds(1))
            if a.series("room","t",since:0,step:1).count == 703 &&
                b.series("room","t",since:0,step:1).count == 703 { break }
        }
        guard !other.direct && primary.direct,
              a.series("room","t",since:0,step:1).count == 703,
              b.series("room","t",since:0,step:1).count == 703 else { exit(6) }
        print("Reconnection OK (703 rows)")
        primary.configure(nil)
        other.configure(nil)
        print("Bonjour + TLS + failover OK")
        let group = try [db("one"), db("two"), db("three")].sorted { $0.linkIdentity() < $1.linkIdentity() }
        let trio = group.enumerated().map { BuhoLink(history: $0.element, preferred: $0.offset == 2) }

        var deliveries = Set<String>()
        for item in trio {
            let id = item.id
            item.onSnapshot = { if $0.nextPoll != nil { deliveries.insert(id) } }
            item.local = LinkSnapshot(rooms:[room], sensors:[], updated:Date(), nextPoll:deadline)
            item.configure(keys)
        }
        for _ in 0..<25 {
            try await Task.sleep(for:.seconds(1))
            if trio.allSatisfy({ $0.peers.count == 2 && $0.leader == trio[2].id }) &&
               deliveries.contains(trio[1].id) && deliveries.contains(trio[0].id) { break }
        }
        guard trio.allSatisfy({ $0.peers.count == 2 && $0.leader == trio[2].id }),
              deliveries.contains(trio[1].id), deliveries.contains(trio[0].id) else { exit(7) }
        trio[2].configure(nil)
        try await Task.sleep(for:.seconds(4))
        guard trio[0].direct && trio[1].leader == trio[0].id else { exit(8) }
        trio[2].configure(keys)
        for _ in 0..<20 {
            try await Task.sleep(for:.seconds(1))
            if trio.allSatisfy({ $0.leader == trio[2].id }) { break }
        }
        guard trio.allSatisfy({ $0.leader == trio[2].id }) else { exit(9) }
        for item in trio { item.configure(nil) }
        print("Three Macs + clock + two handovers OK")
    }
}

private func checkReleases() throws {
    let url = "https://github.com/kaoskinkae/buho/releases/download/v14/Buho-Swift.zip"
    let digest = "sha256:" + String(repeating: "a", count: 64)
    let asset = ["name": "Buho-Swift.zip", "digest": digest, "browser_download_url": url]
    func release(_ assets: [[String: String]]) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["tag_name": "v14", "assets": assets])
    }
    let body = ["body": "### Español\n- **Historial**\n### English\n- [History](https://example.org)"]
    precondition(Updates.notes(body, language: "es") == "• Historial")
    precondition(Updates.notes(body, language: "fr") == "• History")
    precondition(Updates.notes([:]) == L.t("Sin notas de versión."))
    precondition(Set(8...29).isSubset(of: Updates.history.keys))
    let valid = try release([asset])
    let upgrade = try Updates.parse(valid, installed: 13)
    let current = try Updates.parse(valid, installed: 14)
    let older = try Updates.parse(valid, installed: 15)
    precondition(upgrade?.number == 14 && upgrade?.url.absoluteString == url)
    precondition(current == nil && older == nil)
    var invalid = asset
    invalid["digest"] = "sha256:bad"
    for data in [try release([]), try release([invalid]), Data("{}".utf8)] {
        do {
            _ = try Updates.parse(data, installed: 13)
            preconditionFailure("An invalid response must not be interpreted as up to date")
        } catch is URLError {}
    }
    print("Release checks OK")
}

@MainActor
private func checkAlerts(_ history: History) throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    history.reading("r", Int64(now.timeIntervalSince1970 - 3600) * 1000, "t", 32)
    let room = Room(id:"r", name:"Room", temperature:29, humidity:75, temperatureTrend:0,
                    humidityTrend:0, battery:20, low:false, online:true)
    var door = Sensor(id:"d", name:"Door", kind:.door, active:true, today:0, battery:nil, low:false, online:true)
    var config = AlertSettings()
    config.enabled = Set(AlertRule.allCases)
    config.limits[.door] = 5
    config.limits[.offline] = 5
    var engine = AlertEngine()
    func events(_ seconds: Double, notify: Bool = true) -> Set<AlertRule> {
        Set(engine.evaluate(rooms:[room], sensors:[door], at:now.addingTimeInterval(seconds),
                            interval:150, settings:config, history:history, mayNotify:notify).map(\.rule))
    }
    precondition(events(0,notify:false).isEmpty)
    precondition(events(0) == [.heat,.humidity,.drop,.battery])
    precondition(engine.unread)
    engine.markRead()
    precondition(!engine.unread && !engine.current.isEmpty && !engine.recent.isEmpty)
    precondition(events(150).isEmpty && !engine.unread)
    precondition(events(300) == [.door])
    precondition(engine.unread)
    engine.markRead()
    precondition(events(300).isEmpty && !engine.unread)
    door.active = false
    precondition(events(450) == [.doorClosed] && engine.unread)
    precondition(events(450).isEmpty && !engine.current.contains { $0.rule == .doorClosed })
    door.active = true
    precondition(events(600).isEmpty)
    precondition(events(1500).isEmpty)
    door.online = false
    precondition(events(1650).isEmpty)
    precondition(events(1950) == [.offline])
    door.online = true
    door.kind = .water
    precondition(events(2100) == [.water])
    config.enabled = []
    precondition(events(2250).isEmpty && engine.current.isEmpty)
    precondition(BuhoLink.choose(["a":true, "z":true], preferred:["z"]) == "z")
    precondition(BuhoLink.choose(["a":true, "z":false], preferred:["z"]) == "a")
    let legacy = Data(#"{"enabled":["door","activity"],"limits":["door",7],"leaderOnly":false,"sound":true}"#.utf8)
    var migrated = try AlertSettings.decode(legacy)
    precondition(migrated.enabled == [.door,.window,.activity,.vibration] && migrated.limit(.window) == 7)
    migrated.enabled.remove(.window)
    let saved = try AlertSettings.decode(JSONEncoder().encode(migrated))
    precondition(saved == migrated)
    var window = Sensor(id:"w", name:"Window", kind:.window, active:false, today:0, battery:nil, low:false, online:true)
    door.kind = .door
    door.active = false
    config.enabled = [.doorClosed,.window]
    func contacts(_ time: Double) -> [AlertRule] {
        engine.evaluate(rooms:[], sensors:[door,window], at:now.addingTimeInterval(time),
                        interval:150, settings:config, history:history, mayNotify:true).map(\.rule)
    }
    precondition(contacts(2400).isEmpty)
    window.active = true
    door.active = true
    precondition(contacts(2550) == [.window])
    window.active = false
    door.active = false
    precondition(contacts(2700) == [.doorClosed] && engine.current.isEmpty)
    precondition(contacts(2700).isEmpty)
    config.enabled = [.windowClosed,.doorClosed]
    window.active = true
    door.active = true
    precondition(contacts(2850).isEmpty)
    door.online = false
    window.active = false
    precondition(contacts(3000) == [.windowClosed])
    door.online = true
    door.active = false
    precondition(contacts(3150).isEmpty)
    door.active = true
    precondition(contacts(3300).isEmpty)
    door.active = false
    precondition(contacts(4200).isEmpty)
    door.kind = .vibration
    door.active = true
    config.enabled = [.activity]
    precondition(contacts(4350).isEmpty)
    config.enabled = [.vibration]
    precondition(contacts(4500) == [.vibration])
    print("Independent contacts, closure events, gaps, vibration and migration OK")
    print("Alert thresholds + duration + recovery + preference OK")
}

@MainActor
private func checkPersonality(_ history: History, folder: URL) throws {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    let midnight = Date(timeIntervalSince1970: 86400 * 10)
    for (hour, expected) in [(0, OwlMood.asleep), (6,.asleep), (7,.awake), (21,.awake), (22,.asleep)] {
        let date = midnight.addingTimeInterval(Double(hour * 3600))
        precondition(OwlMood.at(date, alert: false, calendar: cal) == expected)
        precondition(OwlMood.at(date, alert: true, calendar: cal) == .alert)
    }
    var log = DailyLog()
    var engine = AlertEngine()
    var config = AlertSettings()
    config.enabled = [.door,.doorClosed]
    var door = Sensor(id:"d", name:"Door", kind:.door, active:true, today:0, battery:nil, low:false, online:true)
    func read(_ seconds: Double) {
        let date = midnight.addingTimeInterval(seconds)
        _ = engine.evaluate(rooms:[], sensors:[door], at:date, interval:150, settings:config,
                            history:history, mayNotify:false)
        log.record(engine, at:date, interval:150, calendar:cal)
    }
    read(-60)
    read(-60)
    let cache = ReadingCache(project:"owl", folder:folder)
    cache.saveDaily(log)
    let restored = cache.loadDaily()
    precondition(restored == log)
    log = restored!
    engine = AlertEngine()
    read(60)
    precondition(log.observed(midnight, calendar:cal) && log.day(midnight, calendar:cal).isEmpty)
    door.active = false
    read(120)
    read(120)
    precondition(log.day(midnight, calendar:cal).map(\.rule) == [.doorClosed])
    precondition(log.entries.count == 2)
    read(86400)
    precondition(log.entries.count == 2)
    read(29 * 86400)
    precondition(log.entries.count == 1)
    read(30 * 86400)
    precondition(log.entries.isEmpty)
    let start = Int64(Calendar.current.startOfDay(for: midnight).timeIntervalSince1970 * 1000)
    history.reading("r", start - 1, "t", 99)
    history.reading("r", start, "t", 12)
    history.reading("r", start + 5000, "t", 24)
    history.reading("r", start + 10000, "h", 82)
    let range = history.temperatureRange("r", on: midnight)
    precondition(range?.0 == 12 && range?.1 == 24 && history.temperatureRange("missing", on: midnight) == nil)
    print("Owl hours, alert priority, daily totals, restart and retention OK")
}
