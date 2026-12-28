import Charts
import ServiceManagement
import SwiftUI

enum Period: String, CaseIterable, Identifiable {
    case day = "Hoy", week = "Semana", month = "Mes", year = "Año en curso"
    var id: String { rawValue }

    var since: Date {
        let calendar = Calendar.current
        switch self {
        case .day: return calendar.startOfDay(for: Date())
        case .week: return Date().addingTimeInterval(-7 * 86_400)
        case .month: return Date().addingTimeInterval(-30 * 86_400)
        case .year: return calendar.date(from: calendar.dateComponents([.year], from: Date())) ?? Date()
        }
    }

    var step: Int64 {
        switch self {
        case .day: return 600_000
        case .week: return 3_600_000
        case .month: return 21_600_000
        case .year: return 86_400_000
        }
    }

    var unit: Calendar.Component { self == .day ? .hour : self == .year ? .month : .day }
}

struct Selection: Identifiable {
    let id: String
    var period: Period
}

private func number(_ value: Double) -> String {
    value.formatted(.number.precision(.fractionLength(1)).locale(L.locale))
}

struct Trend: View {
    let value: Double
    let unit: String

    var body: some View {
        if value != 0 {
            Text("\(value > 0 ? "▲" : "▼") \(number(abs(value)))\(unit)")
                .font(.caption.bold())
                .foregroundStyle(value > 0 ? Color.orange : Color.blue)
        }
    }
}

struct Battery: View {
    let level: Int?
    let low: Bool
    let online: Bool

    var body: some View {
        let title = L.t(low ? "BATERÍA BAJA" : "Batería")
        let percent = level.map { "\($0)%" } ?? "—"
        Label("\(title) \(percent)\(online ? "" : " · " + L.t("sin conexión"))",
              systemImage: low ? "battery.25percent" : "battery.100percent")
            .font(.caption.weight(low ? .bold : .regular))
            .foregroundStyle(low ? Color.red : Color.secondary)
    }
}

struct Card<Content: View>: View {
    let alert: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 3) { content }
            .frame(maxWidth: .infinity, minHeight: 86, alignment: .topLeading)
            .padding(10)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(alert ? Color.red : Color.secondary.opacity(0.2)))
            .contentShape(Rectangle())
    }
}

struct ContentView: View {
    @EnvironmentObject var monitor: Monitor
    @AppStorage("idioma") private var language = L.code
    @EnvironmentObject var phone: Phone
    @State private var showLink = false
    @State private var showPhone = false
    @State private var atLogin = SMAppService.mainApp.status == .enabled
    @State private var tab = 0
    @State private var selection: Selection?
    @State private var showKeys = false
    @State private var showReport = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            HStack(spacing: 8) {
                Picker("", selection: $tab) {
                    Text(L.t("Temperatura y humedad")).tag(0)
                    Text(L.t("Puertas y agua")).tag(1)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Spacer()
                if monitor.hasKeys {
                    ReadingCountdown(deadline: monitor.nextPoll, retry: monitor.error != nil,
                                     linked: !monitor.link.direct)
                }
            }
            warnings
            if !monitor.hasKeys {
                Button("⚙️ " + L.t("Claves de Tuya")) { showKeys = true }
            }
            LazyVGrid(columns: columns, spacing: 8) {
                if tab == 0 {
                    ForEach(monitor.rooms) { room in roomCard(room) }
                } else {
                    ForEach(monitor.sensors) { sensor in sensorCard(sensor) }
                }
            }
            HStack {
                LinkButton(link: monitor.link) { showLink = true }
                Spacer()
                Toggle(L.t("Abrir al iniciar sesión"), isOn: Binding(
                    get: { atLogin },
                    set: { wanted in
                        try? wanted ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                        atLogin = SMAppService.mainApp.status == .enabled
                    }))
                    .font(.caption)
            }
        }
        .padding(12)
        .frame(width: 680)
        .fixedSize(horizontal: false, vertical: true)
        .id(language)
        .sheet(isPresented: $showLink) { LinkView(link: monitor.link).environmentObject(monitor) }
        .sheet(isPresented: $showPhone) { PhoneView().environmentObject(phone) }
        .sheet(item: $selection) { DetailView(selection: $0).environmentObject(monitor) }
        .sheet(isPresented: $showKeys) { KeysView().environmentObject(monitor) }
        .sheet(isPresented: $showReport) { ReportView(lines: monitor.report) }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Búho").font(.headline)
                    Text("v\(Updates.version)")
                        .font(.system(size: 13, weight: .bold))
                        .padding(.horizontal, 7)
                        .background(Color.orange, in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.white)
                }
                if let updated = monitor.updated {
                    let status = monitor.cached ? "Última lectura guardada" : (monitor.error == nil ? "En vivo" : "actualizado")
                    Text(L.t(status) + " · " + updated.formatted(.dateTime.day().month().hour().minute().locale(L.locale)))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Picker("", selection: $language) {
                ForEach(L.codes, id: \.self) { Text($0.uppercased()).tag($0) }
            }
            .labelsHidden()
            .frame(width: 70)
            Button("📱 iPhone") { showPhone = true }
            Button("⚙️ " + L.t("Claves")) { showKeys = true }
            Button(L.t("Informe")) { showReport = true }
            Button { monitor.start() } label: { Image(systemName: "arrow.clockwise").font(.title2) }
                .help(L.t("Actualizar"))
                .disabled(!monitor.link.direct)
        }
    }

    @ViewBuilder private var warnings: some View {
        if let version = monitor.newVersion {
            HStack {
                Text("🦉 " + L.t("Nueva versión disponible") + ": v\(version.number)")
                Spacer()
                if monitor.updating { ProgressView().controlSize(.small) }
                Button(L.t("Instalar")) { monitor.install() }
                    .buttonStyle(.borderedProminent)
                    .disabled(monitor.updating)
            }
        }
        if let error = monitor.updateError {
            Text(error).foregroundStyle(.red)
        }
        if let error = monitor.error {
            Text(error).foregroundStyle(.red)
        }
        let low = monitor.rooms.filter { $0.low }.map { $0.name } + monitor.sensors.filter { $0.low }.map { $0.name }
        if !low.isEmpty {
            Text("🪫 " + L.t("Batería baja") + ": " + low.joined(separator: ", ")).foregroundStyle(.red)
        }
    }

    private func periodMenu(_ id: String) -> some View {
        ForEach(Period.allCases) { period in
            Button(L.t(period.rawValue)) { selection = Selection(id: id, period: period) }
        }
    }

    private func roomCard(_ room: Room) -> some View {
        Card(alert: room.low) {
            Text(room.name).font(.subheadline)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(number(room.temperature) + " °C").font(.title2.bold())
                Trend(value: room.temperatureTrend, unit: "°")
            }
            HStack(spacing: 4) {
                Text("💧 " + (room.humidity.map { "\(Int($0.rounded())) %" } ?? "—")).foregroundStyle(.blue)
                Trend(value: room.humidityTrend, unit: "%")
            }
            Battery(level: room.battery, low: room.low, online: room.online)
        }
        .onTapGesture { selection = Selection(id: room.id, period: .day) }
        .contextMenu { periodMenu(room.id) }
    }

    private func sensorCard(_ sensor: Sensor) -> some View {
        let water = sensor.kind == .water && sensor.active == true
        return Card(alert: sensor.low || water) {
            Label(sensor.name, systemImage: sensor.symbol).font(.subheadline).lineLimit(2)
            Text(sensor.stateText).font(.title3.bold()).foregroundStyle(sensor.active == true ? Color.orange : Color.green)
            Text(sensor.today > 0 ? L.t("Activado hoy") + ": \(sensor.today) ×" : L.t("Sin actividad hoy"))
                .font(.caption).foregroundStyle(.secondary)
            Battery(level: sensor.battery, low: sensor.low, online: sensor.online)
        }
        .onTapGesture { selection = Selection(id: sensor.id, period: .day) }
        .contextMenu { periodMenu(sensor.id) }
    }
}

struct Point: Identifiable {
    let date: Date
    let value: Double
    var id: Date { date }
}

struct DetailView: View {
    @EnvironmentObject var monitor: Monitor
    @Environment(\.dismiss) private var dismiss
    @State var selection: Selection

    var body: some View {
        let room = monitor.rooms.first { $0.id == selection.id }
        let sensor = monitor.sensors.first { $0.id == selection.id }
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(room?.name ?? sensor?.name ?? "").font(.title2.bold())
                Spacer()
                Button(L.t("Cerrar")) { dismiss() }.keyboardShortcut(.cancelAction)
            }
            Picker("", selection: $selection.period) {
                ForEach(Period.allCases) { Text(L.t($0.rawValue)).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            if let room {
                Text(number(room.temperature) + " °C · 💧 " + (room.humidity.map { "\(Int($0.rounded())) %" } ?? "—"))
                    .font(.title3)
                line(L.t("Temperatura") + " (°C)", "t", .orange)
                line(L.t("Humedad") + " (%)", "h", .blue)
            } else if let sensor {
                Text(sensor.stateText).font(.title3)
                activations
            }
        }
        .padding(16)
        .frame(width: 640)
    }

    @ViewBuilder private func line(_ title: String, _ field: String, _ color: Color) -> some View {
        let points = monitor.history
            .series(selection.id, field, since: Int64(selection.period.since.timeIntervalSince1970 * 1000), step: selection.period.step)
            .map { Point(date: $0.0, value: $0.1) }
        Text(title).font(.headline)
        if points.isEmpty {
            Text(L.t("todavía no hay datos")).foregroundStyle(.secondary).frame(height: 130)
        } else {
            Chart(points) { point in
                LineMark(x: .value("t", point.date), y: .value(title, point.value)).foregroundStyle(color)
                if points.count < 2 {
                    PointMark(x: .value("t", point.date), y: .value(title, point.value)).foregroundStyle(color)
                }
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .frame(height: 130)
        }
    }

    @ViewBuilder private var activations: some View {
        let dates = monitor.history.activations(selection.id, since: Int64(selection.period.since.timeIntervalSince1970 * 1000))
        Text(L.t("Activaciones") + ": \(dates.count)").font(.headline)
        Chart(dates.map { Point(date: $0, value: 1) }) { point in
            BarMark(x: .value("t", point.date, unit: selection.period.unit), y: .value("n", point.value))
        }
        .chartXScale(domain: selection.period.since...Date())
        .frame(height: 160)
        ForEach(dates.suffix(6).reversed(), id: \.self) { date in
            Text(date.formatted(.dateTime.day().month().hour().minute().locale(L.locale))).font(.caption)
        }
    }
}

struct KeysView: View {
    @EnvironmentObject var monitor: Monitor
    @Environment(\.dismiss) private var dismiss
    @State private var key = ""
    @State private var secret = ""
    @State private var message = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L.t("Claves de Tuya")).font(.headline)
            Text(L.t("Están en platform.tuya.com, en Overview de tu proyecto.")).font(.caption)
            TextField("Access ID", text: $key)
            SecureField("Access Secret", text: $secret)
            Text(message).foregroundStyle(.red)
            HStack {
                Button(L.t("Cancelar")) { dismiss() }
                Spacer()
                Button(L.t("Guardar")) { save() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        .frame(width: 360)
    }

    private func save() {
        let id = key.trimmingCharacters(in: .whitespacesAndNewlines)
        let hidden = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty, !hidden.isEmpty, (id + hidden).allSatisfy({ $0.isLetter || $0.isNumber }) else {
            message = L.t("Revisa las claves: solo letras y números, sin espacios ni comillas.")
            return
        }
        do {
            try Storage.save(Keys(apiKey: id, apiSecret: hidden))
            monitor.configureLink(UserDefaults.standard.bool(forKey: "buhoLink"))
            dismiss()
        } catch {
            message = error.localizedDescription
        }
    }
}

struct ReportView: View {
    let lines: [String]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading) {
            Text(L.t("Recibido de Tuya") + ": \(lines.count)").font(.headline)
            ScrollView {
                Text(lines.isEmpty ? L.t("Todavía nada.") : lines.joined(separator: "\n\n"))
                    .font(.system(size: 11, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button(L.t("Cerrar")) { dismiss() }
        }
        .padding(16)
        .frame(width: 520, height: 360)
    }
}

struct PhoneView: View {
    @EnvironmentObject var phone: Phone
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L.t("Ver desde el iPhone (wifi de casa)")).font(.headline)
            if let access = phone.access {
                Text(L.t("En el iPhone, con el wifi de casa, abre Safari y escribe:"))
                Text(phone.address).font(.title3.bold()).textSelection(.enabled)
                Text("PIN: \(access.pin)").font(.title2.bold())
            }
            if let failure = phone.failure {
                Text(failure).foregroundStyle(.red)
            }
            HStack {
                if phone.access == nil {
                    Button(L.t("Activar")) { phone.enable() }.buttonStyle(.borderedProminent)
                } else {
                    Button(L.t("Desactivar")) { phone.disable() }
                }
                Spacer()
                Button(L.t("Cerrar")) { dismiss() }.keyboardShortcut(.cancelAction)
            }
        }
        .padding(16)
        .frame(width: 360)
    }
}

private struct ReadingCountdown: View {
    let deadline: Date?
    let retry: Bool
    let linked: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { tick in
            HStack(spacing: 5) {
                Image(systemName: "timer")
                if let deadline, let digits = PollClock.digits(until: deadline, now: tick.date) {
                    Text(L.t(retry ? "Reintento en" : "Próxima lectura en"))
                    Text(digits).monospacedDigit().bold()
                } else {
                    Text(L.t(linked ? "Sincronizando…" : "Actualizando…"))
                }
            }
            .font(.callout)
            .foregroundStyle(retry ? Color.orange : Color.blue)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background((retry ? Color.orange : Color.blue).opacity(0.10), in: Capsule())
            .accessibilityElement(children: .combine)
        }
    }
}
