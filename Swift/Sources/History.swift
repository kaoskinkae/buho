import Foundation
import SQLite3

private let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

/// Readings and events in historial.db (same tables as the Python version).
final class History {
    private var db: OpaquePointer?

    init(folder: URL = Storage.folder) {
        sqlite3_open(folder.appendingPathComponent("historial.db").path, &db)
        sqlite3_busy_timeout(db, 2000)
        run("create table if not exists lect(id text, ts integer, campo text, v real, primary key(id,ts,campo))")
        run("create table if not exists ev(id text, ts integer, activo integer, primary key(id,ts))")
    }

    deinit { sqlite3_close(db) }

    @discardableResult
    private func run(_ sql: String, _ values: [Any] = []) -> [[Double?]] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(statement) }
        for (offset, value) in values.enumerated() {
            let index = Int32(offset + 1)
            switch value {
            case let text as String: sqlite3_bind_text(statement, index, text, -1, transient)
            case let number as Int64: sqlite3_bind_int64(statement, index, number)
            case let number as Double: sqlite3_bind_double(statement, index, number)
            default: sqlite3_bind_null(statement, index)
            }
        }
        var rows: [[Double?]] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            rows.append((0..<sqlite3_column_count(statement)).map { column in
                sqlite3_column_type(statement, column) == SQLITE_NULL ? nil : sqlite3_column_double(statement, column)
            })
        }
        return rows
    }

    func reading(_ id: String, _ time: Int64, _ field: String, _ value: Double) {
        run("insert or ignore into lect values(?,?,?,?)", [id, time, field, value])
    }

    func battery(_ id: String, _ time: Int64, _ value: Double) {
        guard (0...100).contains(value), value.rounded() == value else { return }
        reading(id, time, "b", value)
    }

    // SQLite returns the value from the row with the latest timestamp in each bucket.
    func batterySeries(_ id: String, since: Int64, step: Int64) -> [(Date, Double)] {
        run("select max(ts),v from lect where id=? and campo='b' and ts>=? group by ts/? order by 1",
            [id, since, step]).compactMap { row in
            guard let time = row[0], let value = row[1] else { return nil }
            return (Date(timeIntervalSince1970: time / 1000), value)
        }
    }

    struct Sample {
        let date: Date
        let value: Double
    }

    struct Extremes {
        var low: Sample
        var high: Sample
    }

    struct DailyExtremes {
        var temperature: Extremes?
        var humidity: Extremes?
    }

    func dailyExtremes(_ id: String, on date: Date) -> DailyExtremes {
        guard let day = Calendar.current.dateInterval(of: .day, for: date) else { return DailyExtremes() }
        let bounds: [Any] = [id, Int64(day.start.timeIntervalSince1970 * 1000), Int64(day.end.timeIntervalSince1970 * 1000)]
        func range(_ field: String) -> Extremes? {
            // Keep the first occurrence of ties, before chart averaging.
            let rows = run("select ts,v from lect where id=? and ts>=? and ts<? and campo=? order by ts",
                           bounds + [field])
            var result: Extremes?
            for row in rows {
                guard let time = row[0], let value = row[1] else { continue }
                let sample = Sample(date: Date(timeIntervalSince1970: time / 1000), value: value)
                if var pair = result {
                    if value < pair.low.value { pair.low = sample }
                    if value > pair.high.value { pair.high = sample }
                    result = pair
                } else { result = Extremes(low: sample, high: sample) }
            }
            return result
        }
        return DailyExtremes(temperature: range("t"), humidity: range("h"))
    }

    func temperatureRange(_ id: String, on date: Date) -> (Double, Double)? {
        guard let day = Calendar.current.dateInterval(of: .day, for: date),
              let row = run("select min(v),max(v) from lect where id=? and campo='t' and ts>=? and ts<?",
                            [id, Int64(day.start.timeIntervalSince1970 * 1000), Int64(day.end.timeIntervalSince1970 * 1000)]).first,
              let low = row[0], let high = row[1] else { return nil }
        return (low, high)
    }

    func event(_ id: String, _ time: Int64, _ active: Bool) {
        run("insert or ignore into ev values(?,?,?)", [id, time, Int64(active ? 1 : 0)])
    }

    func lastState(_ id: String) -> Bool? {
        run("select activo from ev where id=? order by ts desc limit 1", [id]).first?.first.flatMap { $0 }.map { $0 == 1 }
    }

    func lastActive(_ id: String) -> Int64? {
        run("select max(ts) from ev where id=? and activo=1", [id]).first?.first.flatMap { $0 }.map { Int64($0) }
    }

    /// Moments when a sensor goes from idle to active.
    func activations(_ id: String, since: Int64) -> [Date] {
        var previous = run("select activo from ev where id=? and ts<? order by ts desc limit 1", [id, since])
            .first?.first.flatMap { $0 } ?? 0
        var result: [Date] = []
        for row in run("select ts,activo from ev where id=? and ts>=? order by ts", [id, since]) {
            guard let time = row[0], let active = row[1] else { continue }
            if active == 1 && previous == 0 {
                result.append(Date(timeIntervalSince1970: time / 1000))
            }
            previous = active
        }
        return result
    }

    /// Last 20 state changes as [time, active].
    func events(_ id: String, since: Int64) -> [[Int64]] {
        run("select ts,activo from ev where id=? and ts>=? order by ts desc limit 20", [id, since])
            .reversed().compactMap { row in
                guard let time = row[0], let active = row[1] else { return nil }
                return [Int64(time), Int64(active)]
            }
    }

    /// Change compared with one hour ago; 0 when it barely moved.
    func trend(_ id: String, _ field: String, _ value: Double, _ now: Int64, minimum: Double) -> Double {
        let old = run("select v from lect where id=? and campo=? and ts<=? and ts>? order by ts desc limit 1",
                      [id, field, now - 3_600_000, now - 10_800_000]).first
            ?? run("select v from lect where id=? and campo=? and ts>? and ts<=? order by ts limit 1",
                   [id, field, now - 3_600_000, now - 600_000]).first
        guard let previous = old?.first.flatMap({ $0 }) else { return 0 }
        let difference = ((value - previous) * 10).rounded() / 10
        return abs(difference) >= minimum ? difference : 0
    }

    func series(_ id: String, _ field: String, since: Int64, step: Int64) -> [(Date, Double)] {
        run("select (ts/?)*?, avg(v) from lect where id=? and campo=? and ts>=? group by ts/? order by 1",
            [step, step, id, field, since, step]).compactMap { row in
            guard let time = row[0], let value = row[1] else { return nil }
            return (Date(timeIntervalSince1970: time / 1000), value)
        }
    }
}

struct BatteryStats {
    var week: Int?
    var month: Int?
    var days: Int?
    var replacement: Date?

    init(_ samples: [(Date, Double)], now: Date = Date()) {
        let day = 86400.0
        let calendar = Calendar.current
        guard let latest = samples.last, now.timeIntervalSince(latest.0) <= day else { return }
        // A single low or high report can be a transient voltage reading.
        let groups = Dictionary(grouping: samples) { calendar.startOfDay(for: $0.0) }
        let daily: [(Date, Double)] = groups.keys.sorted().compactMap { date in
            guard let group = groups[date], group.count >= 2 else { return nil }
            let values = group.map { $0.1 }.sorted()
            return (date, (values[(values.count - 1) / 2] + values[values.count / 2]) / 2)
        }
        guard let last = daily.last, now.timeIntervalSince(last.0) < 2 * day else { return }
        var start = 0
        for i in daily.indices.dropFirst() {
            let previous = daily[i - 1].1
            if daily[i].1 >= 80 && daily[i].1 - previous >= 20 {
                start = i
                if i + 1 < daily.count && daily[i + 1].1 >= 80 && daily[i + 1].1 - previous >= 15 {
                    replacement = daily[i].0
                }
            }
        }
        let cycle = daily[start...]
        func loss(_ n: Int) -> Int? {
            guard let target = calendar.date(byAdding: .day, value: -n, to: last.0) else { return nil }
            guard let old = cycle.last(where: { $0.0 <= target }),
                  target.timeIntervalSince(old.0) <= day, old.1 >= last.1 else { return nil }
            return Int((old.1 - last.1).rounded())
        }
        week = loss(7)
        month = loss(30)
        let recent = cycle.filter { last.0.timeIntervalSince($0.0) <= 31 * day }
        guard let first = recent.first, first.1 - last.1 >= 3,
              recent.count >= 5 else { return }
        let span = Double(calendar.dateComponents([.day], from: first.0, to: last.0).day ?? 0)
        guard span >= 7 else { return }
        days = Int((last.1 * span / (first.1 - last.1)).rounded())
    }
}

struct LinkCursor: Codable, Equatable {
    var readings: Int64 = 0
    var events: Int64 = 0
}

struct LinkRow: Codable {
    let id: String
    let time: Int64
    let field: String
    let value: Double
}

struct LinkBatch: Codable {
    var cursor: LinkCursor
    var rows: [LinkRow] = []
    // Older Macs ignore this optional field and still import climate readings.
    var batteries: [LinkRow]?
    var more = false
}

extension History {
    // The database identity and checkpoints survive a restart, but not a fresh database.
    func linkIdentity() -> String {
        run("create table if not exists link_identity(id text primary key)")
        run("create table if not exists link_cursor(peer text primary key, r integer, e integer)")
        if run("select count(*) from link_identity").first?.first == 0 {
            run("insert into link_identity values(?)", [UUID().uuidString])
        }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, "select id from link_identity", -1, &stmt, nil) == SQLITE_OK,
              sqlite3_step(stmt) == SQLITE_ROW, let id = sqlite3_column_text(stmt, 0) else { return UUID().uuidString }
        return String(cString: id)
    }

    func checkpoint(_ peer: String) -> LinkCursor {
        guard let row = run("select r,e from link_cursor where peer=?", [peer]).first,
              let r = row[0], let e = row[1] else { return LinkCursor() }
        return LinkCursor(readings: Int64(r), events: Int64(e))
    }

    // Scan insertion order, including Tuya logs inserted later with older timestamps.
    func page(after cursor: LinkCursor, devices: Set<String>) -> LinkBatch {
        var batch = LinkBatch(cursor: cursor)
        guard !devices.isEmpty else { return batch }
        for events in [false, true] {
            let sql = events ? "select rowid,id,ts,'event',activo from ev" : "select rowid,id,ts,campo,v from lect"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql + " where rowid>? order by rowid limit 512", -1, &stmt, nil) == SQLITE_OK else { continue }
            sqlite3_bind_int64(stmt, 1, events ? cursor.events : cursor.readings)
            var count = 0
            while sqlite3_step(stmt) == SQLITE_ROW {
                count += 1
                let index = sqlite3_column_int64(stmt, 0)
                if events { batch.cursor.events = index } else { batch.cursor.readings = index }
                guard let raw = sqlite3_column_text(stmt, 1), let field = sqlite3_column_text(stmt, 3) else { continue }
                let id = String(cString: raw)
                guard devices.contains(id) else { continue }
                let row = LinkRow(id: id, time: sqlite3_column_int64(stmt, 2),
                                  field: String(cString: field), value: sqlite3_column_double(stmt, 4))
                if row.field == "b" {
                    if batch.batteries == nil { batch.batteries = [] }
                    batch.batteries?.append(row)
                } else { batch.rows.append(row) }
            }
            if count == 512 { batch.more = true }
        }
        return batch
    }

    func merge(_ batch: LinkBatch, from peer: String) -> Bool {
        guard batch.rows.count + (batch.batteries?.count ?? 0) <= 1024, sqlite3_exec(db, "begin immediate", nil, nil, nil) == SQLITE_OK else { return false }
        var committed = false
        defer { if !committed { run("rollback") } }
        for row in batch.batteries ?? [] {
            guard row.field == "b", row.time > 0, row.id.utf8.count <= 256,
                  (0...100).contains(row.value), row.value.rounded() == row.value else { return false }
            battery(row.id, row.time, row.value)
            guard sqlite3_errcode(db) == SQLITE_OK else { return false }
        }
        for row in batch.rows {
            guard row.time > 0, row.id.utf8.count <= 256, row.value.isFinite else { return false }
            switch row.field {
            case "event": event(row.id, row.time, row.value == 1)
            case "t", "h": reading(row.id, row.time, row.field, row.value)
            default: return false
            }
            guard sqlite3_errcode(db) == SQLITE_OK else { return false }
        }
        run("insert or replace into link_cursor values(?,?,?)", [peer, batch.cursor.readings, batch.cursor.events])
        guard sqlite3_errcode(db) == SQLITE_OK else { return false }
        committed = sqlite3_exec(db, "commit", nil, nil, nil) == SQLITE_OK
        return committed
    }
}

extension History {
    /// Compare against a nearby sample, not the dashboard's wider trend fallback.
    func temperatureHourAgo(_ id: String, at date: Date) -> Double? {
        let target = Int64(date.timeIntervalSince1970 * 1000) - 3_600_000
        return run("select v from lect where id=? and campo='t' and ts between ? and ? order by abs(ts-?) limit 1",
                   [id, target - 300_000, target + 300_000, target]).first?.first ?? nil
    }
}
