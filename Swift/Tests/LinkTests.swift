import Foundation

@main
struct LinkTests {
    @MainActor static func main() async throws {
        try checkReleases()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        func db(_ name: String) throws -> History {
            let folder = root.appendingPathComponent(name)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            return History(folder: folder)
        }
        try checkAlerts(try db("alerts"))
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
    precondition(events(150).isEmpty)
    precondition(events(300) == [.door])
    precondition(events(300).isEmpty)
    door.active = false
    precondition(events(450).isEmpty)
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
    print("Alert thresholds + duration + recovery + preference OK")
}
