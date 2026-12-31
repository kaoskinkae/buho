import UniformTypeIdentifiers
import ServiceManagement
import UserNotifications
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let hidden = UserDefaults.standard.object(forKey: "hideDock") as? Bool ?? true
        Self.applyDockPreference(hidden)
    }

    @MainActor
    static func applyDockPreference(_ hidden: Bool) {
        let policy: NSApplication.ActivationPolicy = hidden ? .accessory : .regular
        guard NSApp.activationPolicy() != policy else { return }
        let window = NSApp.keyWindow
        guard NSApp.setActivationPolicy(policy) else { return }
        if let window, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
        willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        notification.request.content.sound == nil ? [.banner, .list] : [.banner, .list, .sound]
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

/// White owl for the menu bar, with a red dot when something needs attention.
func owlImage(_ mood: OwlMood, size: Double = 18, lift: Double = 0, unread: Bool = false) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { _ in
        let scale = size / 512.0
        func oval(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> NSBezierPath {
            NSBezierPath(ovalIn: NSRect(x: x * scale, y: y * scale, width: width * scale, height: height * scale))
        }
        func triangle(_ points: [(Double, Double)]) -> NSBezierPath {
            let path = NSBezierPath()
            path.move(to: NSPoint(x: points[0].0 * scale, y: points[0].1 * scale))
            points.dropFirst().forEach { path.line(to: NSPoint(x: $0.0 * scale, y: $0.1 * scale)) }
            path.close()
            return path
        }
        NSColor.white.setFill()
        if lift > 0 {
            // The wing tips sweep upward while the head and eyes stay still.
            for side in [1.0, -1.0] {
                func point(_ x: Double, _ y: Double) -> NSPoint {
                    NSPoint(x: (256 + side * (x - 256)) * scale, y: y * scale)
                }
                let tip = point(70 - 64 * lift, 386 - 275 * lift)
                let wing = NSBezierPath()
                wing.move(to: point(119, 277))
                wing.curve(to: tip, controlPoint1: point(66, 234), controlPoint2: point(49, 310 - 150 * lift))
                wing.curve(to: point(138, 426), controlPoint1: point(14, 403 - 96 * lift), controlPoint2: point(57, 442))
                wing.close()
                wing.fill()
            }
        }
        triangle([(60, 20), (200, 100), (70, 230)]).fill()
        triangle([(452, 20), (312, 100), (442, 230)]).fill()
        oval(56, 70, 400, 430).fill()
        NSGraphicsContext.current?.compositingOperation = .clear
        if lift > 0 {
            for x in [102.0, 410.0] {
                let seam = NSBezierPath()
                let sign = x < 256 ? 1.0 : -1.0
                seam.move(to: NSPoint(x: x * scale, y: 297 * scale))
                seam.curve(to: NSPoint(x: (x + sign * 44) * scale, y: 430 * scale),
                           controlPoint1: NSPoint(x: (x - sign * 22) * scale, y: 336 * scale),
                           controlPoint2: NSPoint(x: (x + sign * 5) * scale, y: 396 * scale))
                seam.lineWidth = 27 * scale * lift
                seam.stroke()
            }
        }
        for x in [172.0, 340.0] {
            if mood == .asleep {
                let lid = NSBezierPath()
                lid.move(to: NSPoint(x: (x - 55) * scale, y: 212 * scale))
                lid.curve(to: NSPoint(x: (x + 55) * scale, y: 212 * scale),
                          controlPoint1: NSPoint(x: (x - 35) * scale, y: 270 * scale),
                          controlPoint2: NSPoint(x: (x + 35) * scale, y: 270 * scale))
                lid.lineCapStyle = .round
                lid.lineWidth = 34 * scale
                lid.stroke()
            } else {
                let radius = mood == .alert ? 82.0 : 70.0
                oval(x - radius, 222 - radius, radius * 2, radius * 2).fill()
            }
        }
        triangle([(214, 310), (298, 310), (256, 382)]).fill()
        NSGraphicsContext.current?.compositingOperation = .sourceOver
        if mood != .asleep {
            let radius = mood == .alert ? 22.0 : 33.0
            if mood == .alert { NSColor.systemOrange.setFill() }
            for x in [172.0, 340.0] { oval(x - radius, 222 - radius, radius * 2, radius * 2).fill() }
        }
        if unread {
            NSColor.systemRed.setFill()
            oval(322, 310, 182, 182).fill()
        }
        return true
    }
    image.isTemplate = false
    return image
}

@MainActor
private final class WingMotion: ObservableObject {
    @Published private(set) var lift = 0.0
    private var animation: Task<Void, Never>?

    func play() {
        animation?.cancel()
        lift = 0
        guard enabled else { return }
        animation = Task { [weak self] in
            let start = ContinuousClock.now
            for frame in 1...24 {
                do { try await Task.sleep(until: start + .milliseconds(frame * 40), clock: .continuous) }
                catch { return }
                guard let self, !Task.isCancelled else { return }
                guard self.enabled else { self.lift = 0; return }
                self.lift = WingCycle.lift(frame)
            }
        }
    }

    private var enabled: Bool {
        !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion &&
        (UserDefaults.standard.object(forKey: "wingBeats") as? Bool ?? true)
    }
}

struct MenuView: View {
    @EnvironmentObject var phone: Phone
    @EnvironmentObject var monitor: Monitor
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button(L.t("Abrir panel")) {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        Menu(L.t("Informes")) { ReportCommands(monitor: monitor) }
        Button(L.t("Opciones") + "…") { SettingsWindow.show(monitor, phone) }
        Divider()
        AppActions(monitor: monitor)
        Divider()
        Button(L.t("Salir")) { NSApp.terminate(nil) }
    }
}

@main
struct BuhoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @AppStorage("idioma") private var language = L.code
    @AppStorage("keepOwlAwake") private var awake = false
    @StateObject private var monitor: Monitor
    @StateObject private var phone: Phone
    @StateObject private var wings: WingMotion

    init() {
        let monitor = Monitor()
        let motion = WingMotion()
        _wings = StateObject(wrappedValue: motion)
        monitor.presentUpdate = { [weak monitor] in
            guard let monitor else { return }
            BuboPanel.updates.show(UpdateView(monitor: monitor))
        }
        monitor.onNewReading = { [weak motion] in motion?.play() }
        _monitor = StateObject(wrappedValue: monitor)
        _phone = StateObject(wrappedValue: Phone(monitor: monitor))
    }

    var body: some Scene {
        Window("Buho", id: "main") {
            ContentView().environmentObject(monitor).environmentObject(phone)
        }
        .windowResizability(.contentSize)
        .commands {
            CommandMenu(L.t("Informes")) { ReportCommands(monitor: monitor) }
            CommandMenu(L.t("Opciones")) {
                Button(L.t("Opciones") + "…") { SettingsWindow.show(monitor, phone) }
                    .keyboardShortcut(",", modifiers: .command)
            }
            CommandGroup(replacing: .appInfo) {
                AppActions(monitor: monitor)
            }
        }

        MenuBarExtra {
            MenuView().environmentObject(monitor).environmentObject(phone).id(language)
        } label: {
            Image(nsImage: owlImage(monitor.mood, lift: wings.lift, unread: monitor.alerts.unread))
        }
    }
}

private struct PanelCommand: View {
    @ObservedObject var monitor: Monitor
    let panel: Monitor.Panel
    let title: String
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(title) {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
            monitor.panel = panel
        }.disabled(monitor.panel != nil)
    }
}

private struct DeviceList: View {
    @ObservedObject var monitor: Monitor
    @State private var selected: TuyaDevice.Route?

    private func details(_ item: TuyaDevice) -> some View {
        let room = monitor.rooms.first { $0.id == item.id }
        let sensor = monitor.sensors.first { $0.id == item.id }
        return VStack(spacing: 5) {
            LabeledContent(L.t("Conexión"), value: L.t(item.route.title) + (item.estimated ? " *" : ""))
            if let parent = item.gateway { LabeledContent(L.t("Pasarela"), value: parent) }
            if let model = item.model, !model.isEmpty { LabeledContent(L.t("Modelo"), value: model) }
            if let category = item.category { LabeledContent(L.t("Tipo"), value: "Tuya · " + category) }
            if let room {
                LabeledContent(L.t("Temperatura"), value: room.temperature.formatted(.number.locale(L.locale)) + " °C")
                if let humidity = room.humidity {
                    LabeledContent(L.t("Humedad"), value: humidity.formatted(.number.locale(L.locale)) + " %")
                }
            }
            if let sensor { LabeledContent(L.t("Estado"), value: sensor.stateText) }
            if let battery = room?.battery ?? sensor?.battery {
                LabeledContent(L.t("Batería"), value: "\(battery) %")
            }
            if let time = monitor.updated {
                LabeledContent(L.t("Última consulta"), value: time.formatted(date: .abbreviated, time: .shortened))
            }
        }.font(.callout).padding(.bottom, 10).padding(.leading, 6)
    }

    var body: some View {
        let items = monitor.inventory.filter { selected == nil || selected == $0.route }
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L.t("Dispositivos") + " · " + String(items.count)).font(.headline)
                Spacer()
                if let time = monitor.updated {
                    Text(L.t(monitor.cached || monitor.error != nil ? "Última lectura guardada" : "En vivo"))
                    Text(time, style: .time)
                }
            }.foregroundStyle(.secondary)
            Picker("", selection: $selected) {
                Text(L.t("Todos")).tag(TuyaDevice.Route?.none)
                ForEach(TuyaDevice.Route.allCases.filter { route in monitor.inventory.contains { $0.route == route } }, id: \.self) { route in
                    Text(route == .wifi ? "Wi-Fi" : L.t(route.title)).tag(Optional(route))
                }
            }.labelsHidden().pickerStyle(.segmented)
            if items.isEmpty {
                Spacer()
                Text(L.t("todavía no hay datos")).frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(TuyaDevice.Route.allCases, id: \.self) { route in
                            let group = items.filter { $0.route == route }
                            if !group.isEmpty {
                                Label(L.t(route.title) + " · " + String(group.count), systemImage: route.symbol)
                                    .font(.headline).foregroundStyle(route == .zigbee ? Color.teal : Color.blue)
                                VStack(spacing: 0) {
                                    ForEach(group) { item in
                                        if item.id != group.first?.id { Divider() }
                                        DisclosureGroup {
                                            details(item)
                                        } label: {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(item.name + (item.estimated ? " *" : "")).fontWeight(.medium)
                                                    if let gateway = item.gateway {
                                                        Text(gateway).font(.caption).foregroundStyle(.secondary)
                                                    }
                                                }
                                                Spacer()
                                                if let online = item.online {
                                                    Text(L.t(online ? "En línea" : "sin conexión")).font(.caption)
                                                    Circle().fill(online ? Color.green : Color.orange).frame(width: 8, height: 8)
                                                } else { Text("—") }
                                            }.padding(.vertical, 8)
                                        }
                                    }
                                }.padding(.horizontal, 12).modifier(PanelSurface())
                            }
                        }
                    }.padding(.trailing, 8)
                }
                if items.contains(where: { $0.estimated }) {
                    Text("* " + L.t("Wi-Fi estimado. Tuya indica conexión directa, sin especificar el protocolo."))
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

struct SettingsWindow: View {
    let monitor: Monitor
    let phone: Phone
    @State private var panel: Monitor.Panel?

    static func show(_ monitor: Monitor, _ phone: Phone) {
        let window = BuboPanel.settings
        if window.isVisible {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
        } else {
            window.show(SettingsWindow(monitor: monitor, phone: phone))
        }
    }

    var body: some View {
        SettingsPage(monitor: monitor, open: { destination in
            switch destination {
            case .updates: BuboPanel.checkUpdates(monitor)
            case .alerts: BuboPanel.alerts.show(AlertCenter(monitor: monitor))
            case .link: panel = .link
            case .keys: panel = .keys
            case .phone: panel = .phone
            }
        }, close: { BuboPanel.settings.close() })
        .sheet(item: $panel) { item in
            switch item {
            case .link: LinkView(link: monitor.link).environmentObject(monitor)
            case .keys: KeysView().environmentObject(monitor)
            case .phone: PhoneView().environmentObject(phone)
            case .diagnostic: ReportView(lines: monitor.report)
            }
        }
    }
}

struct SettingsPage: View {
    @ObservedObject var monitor: Monitor
    @State private var devices = false
    @AppStorage("automaticUpdates") private var automatic = false
    enum Destination { case alerts, keys, link, phone, updates }
    let open: (Destination) -> Void
    let close: () -> Void
    @AppStorage("idioma") private var language = L.code
    @AppStorage("liquidGlass") private var glass = false
    @AppStorage("welcomeOwl") private var welcome = true
    @AppStorage("wingBeats") private var wings = true
    @AppStorage("keepOwlAwake") private var awake = false
    @AppStorage("hideDock") private var hideDock = true
    @State private var atLogin = SMAppService.mainApp.status == .enabled
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var dark: Bool { scheme == .dark }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(LinearGradient(colors: [.indigo, .black], startPoint: .top, endPoint: .bottom))
                    Image(nsImage: owlImage(awake ? .awake : OwlMood.at(Date(), alert: false), size: 32))
                }.frame(width: 46, height: 46)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Búho").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    Text(L.t("Opciones")).font(.system(size: 23, weight: .bold, design: .rounded))
                }
                Spacer()
                Picker("", selection: $devices) {
                    Text(L.t("General")).tag(false)
                    Text(L.t("Dispositivos")).tag(true)
                }.labelsHidden().pickerStyle(.segmented).fixedSize()
                Button(L.t("Cerrar"), action: close).keyboardShortcut(.cancelAction)
            }
            ZStack(alignment: .top) {
                settings.opacity(devices ? 0 : 1).allowsHitTesting(!devices).accessibilityHidden(devices)
            }.overlay {
                if devices { DeviceList(monitor: monitor) }
            }
        }
        .toggleStyle(.switch).controlSize(.small).tint(.blue)
        .padding(.horizontal, 24).padding(.bottom, 24).padding(.top, 32)
        .frame(width: 530)
        .background(settingsBackground)
        .id(language)
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 15) {
            group("General") {
                HStack {
                    caption("globe", .blue, "Idioma")
                    Spacer()
                    Menu {
                        LanguageChoices(language: $language)
                    } label: {
                        Text((L.flags[language] ?? "") + "  " + L.languageName(language))
                    }.fixedSize()
                }
                line
                setting("square.on.square", .cyan, "Liquid Glass", $glass)
                line
                setting("dock.rectangle", .indigo, "Ocultar del Dock", Binding(get: { hideDock }, set: { hidden in
                    AppDelegate.applyDockPreference(hidden)
                    hideDock = NSApp.activationPolicy() == .accessory
                }))
                line
                setting("power", .green, "Abrir al iniciar sesión", Binding(get: { atLogin }, set: { wanted in
                    try? wanted ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                    atLogin = SMAppService.mainApp.status == .enabled
                }))
            }
            group("Personalidad del búho") {
                setting("sparkles", .orange, "Animación de bienvenida", $welcome).disabled(reduced)
                line
                setting("bird.fill", .teal, "Aleteo al actualizar", $wings).disabled(reduced)
                line
                setting("moon.stars.fill", .purple, "Cerrar los ojos", Binding(get: { !awake }, set: { awake = !$0 }), note: "22:00 – 07:00")
            }
            group("Conexiones y alertas") {
                HStack(spacing: 8) {
                    shortcut(.alerts, "bell.fill", .orange, "Centro de alertas")
                    shortcut(.keys, "key.fill", .yellow, "Claves de Tuya")
                }
                line
                HStack(spacing: 8) {
                    shortcut(.link, "point.3.connected.trianglepath.dotted", .blue, "Búho Link")
                    shortcut(.phone, "iphone", .mint, "iPhone")
                }
            }
            group("Actualizaciones") {
                HStack {
                    Label("Búho v\(Updates.version)", systemImage: "arrow.down.circle.fill")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(L.t("Buscar actualizaciones…")) { open(.updates) }
                }.frame(minHeight: 34)
                line
                Toggle(L.t("Descargar e instalar actualizaciones automáticamente"), isOn: $automatic)
                    .frame(minHeight: 32)
            }
        }
    }

    private var settingsBackground: some View {
        ZStack {
            LinearGradient(colors: dark ? [Color(red: 0.045, green: 0.11, blue: 0.21), Color(red: 0.085, green: 0.09, blue: 0.15)] : [Color(red: 0.93, green: 0.96, blue: 1), Color(red: 0.96, green: 0.95, blue: 1)], startPoint: .topLeading, endPoint: .bottomTrailing)
            PanelSky()
        }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L.t(title)).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary).padding(.leading, 6)
            VStack(spacing: 0) { content() }
                .padding(.horizontal, 14).padding(.vertical, 4)
                .background(.white.opacity(dark ? 0.065 : 0.85), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(.primary.opacity(0.08)))
        }
    }

    private var line: some View { Divider().opacity(0.55) }

    private func caption(_ symbol: String, _ tint: Color, _ title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold))
                .foregroundStyle(dark ? tint : Color(nsColor: .labelColor))
                .frame(width: 26, height: 26).background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 7))
            Text(L.t(title)).font(.system(size: 13, weight: .medium)).lineLimit(2)
        }.frame(minHeight: 40)
    }

    private func setting(_ symbol: String, _ tint: Color, _ title: String, _ value: Binding<Bool>, note: String = "") -> some View {
        HStack {
            caption(symbol, tint, title)
            Spacer()
            if !note.isEmpty { Text(note).font(.callout.monospacedDigit()).foregroundStyle(.secondary) }
            Toggle(L.t(title), isOn: value).labelsHidden()
        }
    }

    private func shortcut(_ destination: Destination, _ symbol: String, _ tint: Color, _ title: String) -> some View {
        Button { open(destination) } label: {
            HStack {
                caption(symbol, tint, title)
                Spacer()
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
            }.padding(.trailing, 6).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

private struct ReportCommands: View {
    @ObservedObject var monitor: Monitor
    var body: some View {
        Button(L.t("Resumen diario")) { BuboPanel.daily.show(DailyView(monitor: monitor)) }
        ForEach(HomeReport.allCases, id: \.self) { report in
            Button(report.title) { BuboPanel.reports.show(ReportPanel(monitor: monitor, report: report)) }
        }
        PanelCommand(monitor: monitor, panel: .diagnostic, title: L.t("Informe técnico de Tuya"))
        Divider()
        Button(L.t("Exportar") + " PDF…") {
            let date = Date()
            let sections = HomeReport.allCases.map { ($0.title, $0.rows(monitor, date)) }
            ReportPDF.save(sections, date: date)
        }
    }
}

private enum HomeReport: CaseIterable {
    case incidents, temperatures, batteries
    var title: String {
        switch self {
        case .incidents: L.t("Historial de incidencias") + " · " + L.t("Últimos 30 días")
        case .temperatures: L.t("Mínimas y máximas") + " · " + L.t("Hoy")
        case .batteries: L.t("Estado de las baterías")
        }
    }

    @MainActor func rows(_ monitor: Monitor, _ date: Date) -> [(String,String)] {
        switch self {
        case .incidents:
            let cutoff = Calendar.current.date(byAdding: .day, value: -29, to: Calendar.current.startOfDay(for: date)) ?? date
            return monitor.daily.entries.filter { $0.date >= cutoff && $0.date <= date }.map {
                ($0.name + " · " + $0.rule.title, $0.date.formatted(.dateTime.day().month().hour().minute().locale(L.locale)))
            }
        case .temperatures:
            return monitor.rooms.map { room in
                guard let range = monitor.history.temperatureRange(room.id, on: date) else { return (room.name, "—") }
                return (room.name, String(format: "%.1f °C  /  %.1f °C", locale: L.locale, range.0, range.1))
            }
        case .batteries:
            let devices = monitor.rooms.map { ($0.name, $0.battery) } + monitor.sensors.map { ($0.name, $0.battery) }
            return devices.sorted { ($0.1 ?? 101) < ($1.1 ?? 101) }.map { name, battery in
                (name, battery.map { String($0) + " %" } ?? "—")
            }
        }
    }
}

private struct ReportPanel: View {
    @ObservedObject var monitor: Monitor
    let report: HomeReport
    var body: some View {
        let rows = report.rows(monitor, Date())
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text(report.title).font(.headline)
                Spacer()
                Button(L.t("Cerrar")) { BuboPanel.reports.close() }
            }
            if rows.isEmpty {
                ContentUnavailableView(L.t(report == .incidents ? "Sin alertas" : "Sin lecturas registradas"), systemImage: "list.bullet")
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(rows.indices, id: \.self) { index in
                            HStack {
                                Text(rows[index].0)
                                Spacer()
                                Text(rows[index].1).monospacedDigit().bold()
                            }.padding(10).modifier(PanelSurface())
                        }
                    }.padding(4)
                }
            }
            Button(L.t("Exportar") + " PDF…") { ReportPDF.save([(report.title, rows)], date: Date()) }
        }.padding(22).padding(.top, 12).frame(width: 560, height: 480).background(PanelSky())
    }
}

@MainActor
enum ReportPDF {
    typealias Section = (String, [(String,String)])

    static func save(_ sections: [Section], date: Date) {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "Buho-" + date.ISO8601Format().prefix(10) + ".pdf"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try render(sections, date: date).write(to: url, options: .atomic) }
        catch { NSAlert(error: error).runModal() }
    }

    static func render(_ sections: [Section], date: Date) throws -> Data {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let consumer = CGDataConsumer(data: data),
              let pdf = CGContext(consumer: consumer, mediaBox: &box, nil) else { throw CocoaError(.fileWriteUnknown) }
        let ink = NSColor(red: 0.08, green: 0.14, blue: 0.27, alpha: 1)
        let accent = NSColor(red: 0.12, green: 0.30, blue: 0.64, alpha: 1)
        var page = 0
        var y: CGFloat = 0
        let stamp = date.formatted(.dateTime.year().month().day().hour().minute().locale(L.locale))
        func label(_ text: String, _ x: CGFloat, _ top: CGFloat, _ width: CGFloat,
                   _ size: CGFloat, _ color: NSColor, bold: Bool = false, right: Bool = false) {
            let style = NSMutableParagraphStyle()
            style.lineBreakMode = .byTruncatingTail
            style.alignment = right ? .right : .left
            let font = NSFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular)
            (text.replacingOccurrences(of: "\n", with: " ") as NSString).draw(
                in: CGRect(x: x, y: top, width: width, height: size * 1.4),
                withAttributes: [.font: font, .foregroundColor: color, .paragraphStyle: style])
        }
        func endPage() {
            NSGraphicsContext.restoreGraphicsState()
            pdf.endPDFPage()
        }
        func newPage() {
            if page > 0 { endPage() }
            page += 1
            pdf.beginPDFPage(nil)
            pdf.translateBy(x: 0, y: box.height)
            pdf.scaleBy(x: 1, y: -1)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: pdf, flipped: true)
            ink.setFill()
            NSRect(x: 0, y: 0, width: 595, height: 88).fill()
            label("Búho", 36, 24, 180, 28, .white, bold: true)
            label(L.t("Informes"), 220, 22, 339, 15, .white, bold: true, right: true)
            label(stamp, 220, 47, 339, 11, .white, right: true)
            label("Búho  /  " + L.t("Este Mac"), 36, 805, 340, 10, accent)
            label(String(page), 480, 805, 79, 10, ink, right: true)
            y = 110
        }
        for (title, items) in sections {
            let rows = items.isEmpty ? [(L.t(title.hasPrefix(L.t("Historial de incidencias")) ? "Sin alertas" : "Sin lecturas registradas"), "—")] : items
            for (i, row) in rows.enumerated() {
                let nextPage = page == 0 || y + (i == 0 ? 62 : 28) > 784
                if nextPage { newPage() }
                if nextPage || i == 0 {
                    label(title, 36, y, 523, 14, accent, bold: true)
                    y += 30
                }
                if i.isMultiple(of: 2) {
                    NSColor(red: 0.94, green: 0.96, blue: 1, alpha: 1).setFill()
                    NSRect(x: 36, y: y, width: 523, height: 27).fill()
                }
                label(row.0, 45, y + 6, 335, 11, ink)
                label(row.1, 383, y + 6, 166, 11, ink, bold: true, right: true)
                y += 27
            }
            y += 18
        }
        if page > 0 { endPage() }
        pdf.closePDF()
        return data as Data
    }
}
