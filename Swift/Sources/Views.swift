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
            .modifier(PanelSurface())
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(alert ? Color.red : Color.secondary.opacity(0.15)))
            .contentShape(Rectangle())
    }
}

private struct SpeechBubble: Shape {
    let tip: CGFloat

    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height - 16
        let x = min(max(tip, 18), w - 18)
        let base = min(max(x - 24, 37), w - 37)
        var path = Path()
        path.move(to: CGPoint(x: 23, y: 0))
        path.addLine(to: CGPoint(x: w - 23, y: 0))
        path.addQuadCurve(to: CGPoint(x: w, y: 23), control: CGPoint(x: w, y: 0))
        path.addLine(to: CGPoint(x: w, y: h - 23))
        path.addQuadCurve(to: CGPoint(x: w - 23, y: h), control: CGPoint(x: w, y: h))
        path.addLine(to: CGPoint(x: base + 12, y: h))
        path.addQuadCurve(to: CGPoint(x: x, y: h + 16), control: CGPoint(x: base + 14, y: h + 10))
        path.addQuadCurve(to: CGPoint(x: base - 12, y: h), control: CGPoint(x: base, y: h + 15))
        path.addLine(to: CGPoint(x: 23, y: h))
        path.addQuadCurve(to: CGPoint(x: 0, y: h - 23), control: CGPoint(x: 0, y: h))
        path.addLine(to: CGPoint(x: 0, y: 23))
        path.addQuadCurve(to: CGPoint(x: 23, y: 0), control: .zero)
        path.closeSubpath()
        return path
    }
}

struct RoomExtremes: View {
    let name: String
    let values: History.DailyExtremes

    var above = true
    var tip: CGFloat = 125
    private let blue = Color(red: 0.04, green: 0.36, blue: 0.79)
    private let red = Color(red: 0.8, green: 0.18, blue: 0.21)
    private let ink = Color(red: 0.065, green: 0.10, blue: 0.19)

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(name).font(.system(size: 16, weight: .heavy, design: .rounded)).italic().frame(maxWidth: 145, alignment: .leading).lineLimit(1)
                Spacer()
                Text(L.t("Hoy")).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            }
            Divider()
            if values.temperature == nil && values.humidity == nil {
                Text(L.t("todavía no hay datos")).foregroundStyle(.secondary)
            } else {
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 5) {
                    GridRow {
                        Color.clear.frame(width: 1, height: 1)
                        Text("↓ " + L.t("Mínima")).foregroundStyle(blue)
                        Text("↑ " + L.t("Máxima")).foregroundStyle(red)
                    }.font(.system(size: 11, weight: .semibold))
                    metric("thermometer.medium", ink, "Temperatura", values.temperature, " °C")
                    metric("drop.fill", ink, "Humedad", values.humidity, " %")
                }
            }
        }
        .foregroundStyle(ink)
        .environment(\.colorScheme, .light)
        .padding(.horizontal, 14)
        .padding(.top, above ? 9 : 25)
        .padding(.bottom, above ? 27 : 11)
        .fixedSize()
        .background(SpeechBubble(tip: tip).fill(Color(red: 0.97, green: 0.982, blue: 1))
            .scaleEffect(x: 1, y: above ? 1 : -1))
        .overlay(SpeechBubble(tip: tip).stroke(ink, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            .scaleEffect(x: 1, y: above ? 1 : -1))
        .padding(2)
    }

    private func metric(_ icon: String, _ color: Color, _ title: String,
                        _ range: History.Extremes?, _ unit: String) -> some View {
        GridRow {
            HStack(spacing: 3) {
                Image(systemName: icon).foregroundStyle(color).frame(width: 11)
                Text(L.t(title)).font(.system(size: 12, weight: .semibold, design: .rounded)).fixedSize()
            }
            reading(range?.low, unit, blue)
            reading(range?.high, unit, red)
        }
    }

    private func reading(_ sample: History.Sample?, _ unit: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let sample {
                Text((unit == " %" && sample.value.rounded() == sample.value ? String(Int(sample.value)) : number(sample.value)) + unit)
                    .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(color)
                let time = Calendar.current.dateComponents([.hour, .minute], from: sample.date)
                Text(String(format: "%02d:%02d", time.hour ?? 0, time.minute ?? 0))
                    .font(.system(size: 11)).foregroundStyle(ink.opacity(0.72))
            } else { Text("—").foregroundStyle(.secondary) }
        }.monospacedDigit()
    }
}

private struct RoomAnchor: NSViewRepresentable {
    let view: NSView
    func makeNSView(context: Context) -> NSView { view }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

private struct RoomHover: ViewModifier {
    let room: Room
    let history: History
    @State private var anchor = NSView()
    @State private var hovering = false
    @State private var panel: NSPanel?
    @Environment(\.accessibilityReduceMotion) private var reduced

    func body(content: Content) -> some View {
        content.background(RoomAnchor(view: anchor).frame(maxWidth: .infinity, maxHeight: .infinity).allowsHitTesting(false)).onHover { inside in
            hovering = inside
            if !inside { hide() }
        }
        .task(id: hovering) {
            guard hovering else { return }
            do { try await Task.sleep(for: .milliseconds(500)) } catch { return }
            guard hovering, !Task.isCancelled, NSApp.isActive, NSApp.modalWindow == nil,
                  NSApp.keyWindow?.attachedSheet == nil else { return }
            show()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in hide() }
        .onReceive(NotificationCenter.default.publisher(for: NSMenu.didBeginTrackingNotification)) { _ in hide() }
        .onDisappear { hovering = false; hide() }
    }

    private func hide() {
        panel?.orderOut(nil)
        panel = nil
    }

    private func show() {
        guard let parent = anchor.window, let screen = parent.screen else { return }
        let card = parent.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        guard card.contains(NSEvent.mouseLocation) else { return }
        let bounds = screen.visibleFrame.insetBy(dx: 6, dy: 6)
        var bubble = RoomExtremes(name: room.name, values: history.dailyExtremes(room.id, on: Date()))
        let host = NSHostingView(rootView: bubble)
        let size = host.fittingSize
        let x = min(max(bounds.minX, card.midX - size.width / 2), bounds.maxX - size.width)
        bubble.above = card.maxY + size.height + 5 <= bounds.maxY
        bubble.tip = card.midX - x - 2
        host.rootView = bubble
        let y = bubble.above ? card.maxY + 5 : max(bounds.minY, card.minY - size.height - 5)
        let window = NSPanel(contentRect: NSRect(origin: NSPoint(x: x, y: y), size: size),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.contentView = host
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = true
        window.ignoresMouseEvents = true
        window.hidesOnDeactivate = true
        window.level = .popUpMenu
        window.alphaValue = reduced ? 1 : 0
        panel = window
        window.orderFront(nil)
        if !reduced {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.13
                window.animator().alphaValue = 1
            }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var monitor: Monitor
    @AppStorage("idioma") private var language = L.code
    @EnvironmentObject var phone: Phone
    @State private var tab = 0
    @State private var selection: Selection?
    @AppStorage("keepOwlAwake") private var awake = false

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
                Button("⚙️ " + L.t("Claves de Tuya")) { monitor.panel = .keys }
            }
            LazyVGrid(columns: columns, spacing: 8) {
                if tab == 0 {
                    ForEach(monitor.rooms) { room in roomCard(room) }
                } else {
                    ForEach(monitor.sensors) { sensor in sensorCard(sensor) }
                }
            }
            HStack {
                Button { BuboPanel.daily.show(DailyView(monitor: monitor)) } label: {
                    Label(L.t("Resumen diario"), systemImage: "calendar")
                }
                Spacer()
                Button {
                    BuboPanel.alerts.show(AlertCenter(monitor: monitor))
                } label: {
                    Label(L.t("Alertas") + " · " + String(monitor.alerts.current.count),
                          systemImage: !monitor.alerts.unread ? "bell" : "bell.badge.fill")
                }
                .tint(!monitor.alerts.unread ? Color.accentColor : .orange)
            }
        }
        .padding(12)
        .frame(width: 680)
        .background(PanelSky())
        .fixedSize(horizontal: false, vertical: true)
        .id(language)
        .sheet(item: $selection) { DetailView(selection: $0).environmentObject(monitor) }
        .sheet(item: $monitor.panel) { panel in
            switch panel {
            case .link: LinkView(link: monitor.link).environmentObject(monitor)
            case .phone: PhoneView().environmentObject(phone)
            case .keys: KeysView().environmentObject(monitor)
            case .diagnostic: ReportView(lines: monitor.report)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button {
                BuboPanel.daily.show(DailyView(monitor: monitor))
            } label: {
                WelcomeOwl(mood: monitor.mood, unread: monitor.alerts.unread, launch: monitor.launched)
            }.buttonStyle(.plain).help(L.t("Resumen diario")).accessibilityLabel(L.t("Resumen diario"))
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
            Button {
                SettingsWindow.show(monitor, phone)
            } label: {
                Image(systemName: "gearshape")
                    .resizable().scaledToFit()
                    .frame(width: 20, height: 20)
                    .frame(width: 44, height: 40)
                    .background(.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 10))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(L.t("Opciones"))
            .accessibilityLabel(L.t("Opciones"))
            .padding(.trailing, 8)
            LinkButton(link: monitor.link) { monitor.panel = .link }
            Button { monitor.start() } label: { Image(systemName: "arrow.clockwise").font(.title2) }
                .accessibilityLabel(L.t("Actualizar sensores"))
                .help(L.t("Actualizar sensores"))
                .disabled(!monitor.link.direct)
        }
    }

    @ViewBuilder private var warnings: some View {
        if let version = monitor.newVersion {
            HStack {
                Text("🦉 " + L.t("Nueva versión disponible") + ": v\(version.number)")
                Spacer()
                if monitor.updating { ProgressView().controlSize(.small) }
                Button(L.t("Novedades")) { BuboPanel.updates.show(UpdateView(monitor: monitor)) }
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
        .modifier(RoomHover(room: room, history: monitor.history))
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
                batteryChart
            } else if let sensor {
                Text(sensor.stateText).font(.title3)
                activations
            }
        }
        .padding(16)
        .frame(width: 640)
        .background(PanelSky())
    }

    @ViewBuilder private func line(_ title: String, _ field: String, _ color: Color) -> some View {
        let points = monitor.history
            .series(selection.id, field, since: Int64(selection.period.since.timeIntervalSince1970 * 1000), step: selection.period.step)
            .map { Point(date: $0.0, value: $0.1) }
        Text(title).font(.headline)
        if points.isEmpty {
            Text(L.t("todavía no hay datos")).foregroundStyle(.secondary).frame(height: 105)
        } else {
            Chart(points) { point in
                LineMark(x: .value("t", point.date), y: .value(title, point.value)).foregroundStyle(color)
                if points.count < 2 {
                    PointMark(x: .value("t", point.date), y: .value(title, point.value)).foregroundStyle(color)
                }
            }
            .chartXScale(domain: selection.period.since...Date())
            .chartYScale(domain: .automatic(includesZero: false))
            .frame(height: 105)
        }
    }

    private var batteryChart: some View {
        let history = monitor.history
        let now = Date()
        let samples = history.batterySeries(selection.id, since: Int64(now.timeIntervalSince1970 - 32 * 86400) * 1000, step: 3600000)
        let stats = BatteryStats(samples, now: now)
        let points = history.batterySeries(selection.id, since: Int64(selection.period.since.timeIntervalSince1970 * 1000), step: selection.period.step)
            .map { Point(date: $0.0, value: $0.1) }
        let limit = monitor.rules.limit(.battery)
        return VStack(alignment: .leading, spacing: 6) {
            batteryHeader(level: samples.last?.1, limit: limit, replacement: stats.replacement)
            batteryPlot(points: points, limit: limit)
            batterySummary(stats)
        }
    }

    private func batteryHeader(level: Double?, limit: Int, replacement: Date?) -> some View {
        HStack {
            Label(L.t("Batería"), systemImage: "battery.75percent").font(.headline)
            if let level {
                Text("\(Int(level)) %").bold().foregroundStyle(level <= Double(limit) ? Color.red : .green)
            }
            Spacer()
            if let date = replacement {
                Text(L.t("Posible cambio de pilas") + " · " + date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private func batteryPlot(points: [Point], limit: Int) -> some View {
        if points.isEmpty {
            Text(L.t("todavía no hay datos")).foregroundStyle(.secondary).frame(height: 90)
        } else {
            Chart {
                ForEach(points) { point in
                    LineMark(x: .value("t", point.date), y: .value("%", point.value))
                        .interpolationMethod(.stepEnd).foregroundStyle(.green)
                    if points.count == 1 || point.date == points.last?.date {
                        PointMark(x: .value("t", point.date), y: .value("%", point.value)).foregroundStyle(.green)
                    }
                }
                RuleMark(y: .value("%", Double(limit))).foregroundStyle(.red.opacity(0.75))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }.chartXScale(domain: selection.period.since...Date())
            .chartYScale(domain: 0.0...100.0).frame(height: 100)
        }
    }

    private func batterySummary(_ stats: BatteryStats) -> some View {
        let week = stats.week.map { String($0) } ?? "—"
        let month = stats.month.map { String($0) } ?? "—"
        let remaining = stats.days.map { "≈ \($0) d" } ?? L.t("Se necesitan más lecturas")
        let usage = L.t("Consumo") + " (pp) · 7 d  \(week)    30 d  \(month)"
        let estimate = L.t("Autonomía estimada") + " · " + remaining
        return HStack {
            Text(usage).help(L.t("puntos porcentuales"))
            Spacer()
            Text(estimate)
        }.font(.caption).foregroundStyle(.secondary)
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

struct PanelSurface: ViewModifier {
    @AppStorage("liquidGlass") var glass = false
    @Environment(\.accessibilityReduceTransparency) private var opaque
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: glass ? 16 : 10, style: .continuous)
        if !glass || opaque {
            content.background(.background.secondary, in: shape)
        } else if #available(macOS 26, *) {
            #if compiler(>=6.2)
            content.background {
                Color.clear.glassEffect(.regular, in: shape)
            }
            #else
            content.background(.regularMaterial, in: shape)
            #endif
        } else {
            content.background(.regularMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.18)))
        }
    }
}

struct PanelSky: View {
    @AppStorage("liquidGlass") private var glass = false
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        if glass && !opaque {
            ZStack {
                LinearGradient(colors: scheme == .dark ?
                    [Color(red:0.045,green:0.11,blue:0.22), Color(red:0.06,green:0.08,blue:0.15)] :
                    [Color(red:0.89,green:0.95,blue:1), Color(red:0.96,green:0.96,blue:1)],
                    startPoint:.topLeading, endPoint:.bottomTrailing)
                RadialGradient(colors:[.cyan.opacity(0.23),.clear], center:.leading,
                               startRadius:0, endRadius:270)
                RadialGradient(colors:[.indigo.opacity(0.18),.clear], center:.bottomTrailing,
                               startRadius:0, endRadius:300)
            }.ignoresSafeArea()
        }
    }
}

struct AlertCenter: View {
    @ObservedObject var monitor: Monitor
    @AppStorage("idioma") private var language = L.code
    @State private var section = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "bell.badge.fill").font(.title2).foregroundStyle(.blue)
                    .frame(width: 42, height: 42).modifier(PanelSurface())
                VStack(alignment: .leading, spacing: 3) {
                    Text(L.t("Centro de alertas")).font(.title2.bold())
                    Text(L.t("Este Mac") + " · " + L.t("En cada lectura")).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(L.t("Cerrar")) { BuboPanel.alerts.close() }
            }
            Picker("", selection: $section) {
                Text(L.t("Alertas") + " · " + String(monitor.alerts.current.count)).tag(1)
                Text(L.t("Esta sesión")).tag(2)
                Text(L.t("Reglas")).tag(0)
            }.pickerStyle(.segmented).labelsHidden()
            if section == 0 {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(AlertRule.allCases.filter { $0 != .doorClosed && $0 != .windowClosed }) { rule in
                            if rule == .door || rule == .window {
                                contactRow(rule)
                            } else {
                                ruleRow(rule)
                                if rule == .vibration {
                                    Text(L.t("Solo con sensor de vibración. No distingue viento de golpes."))
                                        .font(.caption).foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.leading, 34).padding(.bottom, 8)
                                }
                            }
                            if rule != .activity { Divider() }
                        }
                    }.padding(.horizontal, 14).padding(.vertical, 4)
                }.modifier(PanelSurface())
                VStack(alignment: .leading, spacing: 9) {
                    Toggle(L.t("Avisar solo en el Mac que consulta Tuya"), isOn: toggle(\.leaderOnly))
                    Toggle(L.t("Sonido de las alertas"), isOn: toggle(\.sound))
                }.frame(maxWidth: .infinity, alignment: .leading).padding(14).modifier(PanelSurface())
            } else {
                let items = section == 1 ? monitor.alerts.current : monitor.alerts.recent
                if items.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName:"bell").font(.largeTitle).foregroundStyle(.secondary)
                        Text(L.t("Sin alertas")).font(.headline)
                    }.frame(maxWidth:.infinity, maxHeight:.infinity).modifier(PanelSurface())
                } else {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                                HStack(spacing: 12) {
                                    Image(systemName:item.rule.symbol).foregroundStyle(tint(item.rule)).frame(width:26)
                                    VStack(alignment:.leading, spacing:4) {
                                        Text(item.name).bold()
                                        Text(item.rule.title).font(.callout)
                                    }
                                    Spacer()
                                    VStack(alignment:.trailing, spacing:4) {
                                        Text(item.detail).bold()
                                        Text(item.since, style:.time).font(.caption).foregroundStyle(.secondary)
                                    }
                                }.padding(12).modifier(PanelSurface())
                            }
                        }.padding(3)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal,20).padding(.top,30).padding(.bottom,12)
        .frame(width: 540, height: 610, alignment:.top)
        .background(PanelSky())
        .onAppear { monitor.markAlertsRead() }
        .onChange(of: section) { _, value in
            if value != 0 { monitor.markAlertsRead() }
        }
        .onChange(of: monitor.alerts.unread) { _, unread in
            if unread && section != 0 && BuboPanel.alerts.isKeyWindow { monitor.markAlertsRead() }
        }
    }

    private func toggle(_ path: WritableKeyPath<AlertSettings, Bool>) -> Binding<Bool> {
        Binding(get: { monitor.rules[keyPath:path] }, set: { value in
            var rules = monitor.rules
            rules[keyPath:path] = value
            monitor.saveRules(rules)
        })
    }

    private func tint(_ rule: AlertRule) -> Color {
        switch rule {
        case .heat, .battery: return .orange
        case .door, .activity: return .indigo
        case .offline: return .secondary
        case .water: return .red
        default: return .blue
        }
    }

    private func enabledBinding(_ rule: AlertRule) -> Binding<Bool> {
        Binding(get: { monitor.rules.enabled.contains(rule) }, set: { value in
            var next = monitor.rules
            if value { next.enabled.insert(rule) } else { next.enabled.remove(rule) }
            monitor.saveRules(next)
        })
    }

    private func contactRow(_ rule: AlertRule) -> some View {
        let closing: AlertRule = rule == .door ? .doorClosed : .windowClosed
        let name = L.t(rule == .door ? "Puerta" : "Ventana")
        let delay = monitor.rules.limit(rule)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Image(systemName: rule.symbol).foregroundStyle(tint(rule)).frame(width: 24)
                Text(name).font(.callout.bold())
            }
            HStack(spacing: 12) {
                Toggle(L.t("Al abrir"), isOn: enabledBinding(rule)).accessibilityLabel(rule.title)
                HStack(spacing: 4) {
                    Text("\(delay) min").monospacedDigit()
                    Stepper(rule.title, value: Binding(get: { monitor.rules.limit(rule) }, set: { value in
                        var next = monitor.rules
                        next.limits[rule] = value
                        monitor.saveRules(next)
                    }), in: rule.range ?? 0...120).labelsHidden()
                }.disabled(!monitor.rules.enabled.contains(rule))
                Spacer()
                Toggle(L.t("Al cerrar"), isOn: enabledBinding(closing)).accessibilityLabel(closing.title)
            }.toggleStyle(.checkbox).padding(.leading, 34)
        }.padding(.vertical, 9)
    }

    private func ruleRow(_ rule: AlertRule) -> some View {
        let enabled = monitor.rules.enabled.contains(rule)
        let limit = monitor.rules.limit(rule)
        return HStack(spacing: 10) {
            Image(systemName:rule.symbol).foregroundStyle(tint(rule)).frame(width:24)
            Text(rule.title).font(.callout.weight(.medium))
            Spacer()
            if let range = rule.range {
                Text(rule.label(limit)).monospacedDigit().foregroundStyle(enabled ? .primary : .secondary)
                Stepper(rule.title, value:Binding(get:{ monitor.rules.limit(rule) }, set:{ newValue in
                    var next = monitor.rules
                    next.limits[rule] = newValue
                    monitor.saveRules(next)
                }), in:range).labelsHidden()
            }
            Toggle(rule.title, isOn: enabledBinding(rule)).labelsHidden().toggleStyle(.switch).controlSize(.small)
        }.frame(height:43)
    }
}

struct LanguageChoices: View {
    @Binding var language: String

    var body: some View {
        Picker(L.t("Idioma"), selection: Binding(
            get: { language },
            set: { code in
                // AppKit reads the app-specific language when it builds native menus at launch.
                UserDefaults.standard.set([code], forKey: "AppleLanguages")
                language = code
            }
        )) {
            ForEach(L.codes, id: \.self) { code in
                Text("\(L.flags[code] ?? "") \(L.languageName(code))").tag(code)
            }
        }
        .pickerStyle(.inline)
        .labelsHidden()
    }
}

private struct WelcomeOwl: View {
    let mood: OwlMood
    let unread: Bool
    let launch: Date
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var finished = false
    @AppStorage("welcomeOwl") private var welcome = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: finished || reduceMotion || !welcome)) { tick in
            let t = !welcome || reduceMotion || finished ? 2 : max(0, tick.date.timeIntervalSince(launch))
            let wave = t < 2 ? sin(t * .pi) : 0
            let blink = mood == .awake && (0.78...0.93).contains(t)
            ZStack {
                Circle().fill(LinearGradient(colors: mood == .alert ? [.orange, .red] : [.indigo, .black],
                                            startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(nsImage: owlImage(blink ? .asleep : mood, size: 26, unread: unread))
                    .rotationEffect(.degrees(14 * wave))
                    .offset(y: -2 * abs(wave))
                if t < 2 {
                    ForEach(0..<4) { i in
                        Image(systemName: "sparkle").font(.system(size: 8)).foregroundStyle(.yellow)
                            .offset(y: -16 - 4 * abs(wave)).rotationEffect(.degrees(Double(i * 90 + 45)))
                            .opacity(abs(wave))
                    }
                }
            }.frame(width: 34, height: 34)
        }.task {
            let remaining = 2 - Date().timeIntervalSince(launch)
            if remaining > 0 && !reduceMotion { try? await Task.sleep(for: .seconds(remaining)) }
            finished = true
        }
    }
}

struct DailyView: View {
    @ObservedObject var monitor: Monitor
    @State private var yesterday = false
    @AppStorage("idioma") private var language = L.code

    var body: some View {
        let calendar = Calendar.current
        let date = calendar.date(byAdding: .day, value: yesterday ? -1 : 0, to: monitor.clock) ?? monitor.clock
        let items = monitor.daily.day(date)
        let groups = Dictionary(grouping: items, by: \.rule)
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                WelcomeOwl(mood: monitor.mood, unread: monitor.alerts.unread, launch: .distantPast)
                VStack(alignment: .leading) {
                    Text(L.t("Resumen diario")).font(.title2.bold())
                    Text(L.t("Este Mac") + " · " + date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(L.locale)))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(L.t("Cerrar")) { BuboPanel.daily.close() }
            }
            Picker(L.t("Resumen diario"), selection: $yesterday) {
                Text(L.t("Hoy")).tag(false)
                Text(L.t("Ayer")).tag(true)
            }.labelsHidden().pickerStyle(.segmented)
            HStack {
                Label(L.t("Incidencias"), systemImage: "bell.badge").font(.headline)
                Spacer()
                Text(String(items.count)).font(.title.bold().monospacedDigit())
            }.padding(14).modifier(PanelSurface())
            if items.isEmpty {
                let observed = monitor.daily.observed(date)
                ContentUnavailableView(L.t(observed ? "Sin alertas" : "Sin lecturas registradas"),
                                       systemImage: observed ? "checkmark.circle" : "clock")
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(AlertRule.allCases) { rule in
                            if let group = groups[rule] {
                                HStack {
                                    Label(rule.title, systemImage: rule.symbol).foregroundStyle(.indigo)
                                    Spacer()
                                    Text(String(group.count)).bold()
                                }
                            }
                        }
                        Divider()
                        ForEach(items.indices, id: \.self) { i in
                            let item = items[i]
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(item.name).bold()
                                    Text(item.rule.title).font(.callout).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(item.date, style: .time).monospacedDigit()
                            }.padding(10).modifier(PanelSurface())
                        }
                    }.padding(4)
                }
            }
        }.padding(22).padding(.top, 12).frame(width: 470, height: 520).background(PanelSky())
    }
}
