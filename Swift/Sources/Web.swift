import Foundation

/// The same JSON the web panel receives from the Python version.
extension Monitor {
    var snapshot: [String: Any] {
        let roomList: [[String: Any]] = rooms.map { room in
            ["id": room.id, "name": room.name, "battery": room.battery ?? NSNull(), "low": room.low,
             "online": room.online, "temp": room.temperature,
             "hum": room.humidity.map { Int($0.rounded()) } ?? NSNull(),
             "dt": room.temperatureTrend, "dh": room.humidityTrend]
        }
        let sensorList: [[String: Any]] = sensors.map { sensor in
            var item: [String: Any] = [
                "id": sensor.id, "name": sensor.name, "battery": sensor.battery ?? NSNull(), "low": sensor.low,
                "online": sensor.online, "active": sensor.active ?? NSNull(), "today": sensor.today]
            switch sensor.kind {
            case .door: item["type"] = "door"
            case .window: item["type"] = "window"
            case .drawer: item["type"] = "drawer"
            case .water: item["type"] = "water"
            case .motion: item["type"] = "drawer"; item["sense"] = "mov"
            case .vibration:
                item["type"] = sensor.name.lowercased().contains("puerta") ? "door" : "drawer"
                item["sense"] = "vib"
            }
            return item
        }
        return ["mode": "real", "rooms": roomList, "sensors": sensorList, "report": report,
                "cached": cached,
                "nextPoll": nextPoll.map { Int64($0.timeIntervalSince1970 * 1000) } ?? NSNull(),
                "updated": updated.map { Int64($0.timeIntervalSince1970 * 1000) } ?? NSNull(),
                "error": error ?? NSNull()]
    }

    func historyData(_ id: String, _ range: String) -> [String: Any] {
        let period: Period = ["week": .week, "month": .month, "year": .year][range] ?? .day
        let since = Int64(period.since.timeIntervalSince1970 * 1000)

        var merged: [Date: (Double?, Double?)] = [:]
        for (date, value) in history.series(id, "t", since: since, step: period.step) {
            merged[date, default: (nil, nil)].0 = value
        }
        for (date, value) in history.series(id, "h", since: since, step: period.step) {
            merged[date, default: (nil, nil)].1 = value.rounded()
        }
        let points: [[Any]] = merged.sorted { $0.key < $1.key }.map { entry in
            [Int64(entry.key.timeIntervalSince1970 * 1000), entry.value.0 ?? NSNull(), entry.value.1 ?? NSNull()]
        }

        let calendar = Calendar.current
        let unit: Calendar.Component = period == .day ? .hour : .day
        let size: Calendar.Component = period == .day ? .hour : period == .year ? .month : .day
        var starts: [Date] = []
        var counts: [Date: Int] = [:]
        var moment = period.since
        while moment <= Date() {
            let start = calendar.dateInterval(of: size, for: moment)?.start ?? moment
            if counts[start] == nil {
                counts[start] = 0
                starts.append(start)
            }
            guard let next = calendar.date(byAdding: unit, value: 1, to: moment) else { break }
            moment = next
        }
        let activations = history.activations(id, since: since)
        for date in activations {
            let start = calendar.dateInterval(of: size, for: date)?.start ?? date
            if counts[start] != nil { counts[start]! += 1 }
        }
        let buckets = starts.map { [Int64($0.timeIntervalSince1970 * 1000), Int64(counts[$0] ?? 0)] }
        return ["points": points, "buckets": buckets, "events": history.events(id, since: since)]
    }
}
