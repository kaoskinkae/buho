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
func owlImage(_ mood: OwlMood, size: Double = 18) -> NSImage {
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
        triangle([(60, 20), (200, 100), (70, 230)]).fill()
        triangle([(452, 20), (312, 100), (442, 230)]).fill()
        oval(56, 70, 400, 430).fill()
        NSGraphicsContext.current?.compositingOperation = .clear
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
        if mood == .alert {
            NSColor.systemRed.setFill()
            oval(322, 310, 182, 182).fill()
        }
        return true
    }
    image.isTemplate = false
    return image
}

struct MenuView: View {
    @EnvironmentObject var monitor: Monitor
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button(L.t("Abrir panel")) {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        Menu(L.t("Informes")) { ReportCommands(monitor: monitor) }
        Menu(L.t("Opciones")) { OptionCommands(monitor: monitor) }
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

    init() {
        let monitor = Monitor()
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
            CommandMenu(L.t("Opciones")) { OptionCommands(monitor: monitor) }
            CommandGroup(replacing: .appInfo) {
                AppActions(monitor: monitor)
            }
        }

        MenuBarExtra {
            MenuView().environmentObject(monitor).id(language)
        } label: {
            Image(nsImage: owlImage(monitor.mood))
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

private struct OptionCommands: View {
    @ObservedObject var monitor: Monitor
    @AppStorage("idioma") private var language = L.code
    @AppStorage("liquidGlass") private var glass = false
    @AppStorage("welcomeOwl") private var welcome = true
    @AppStorage("keepOwlAwake") private var awake = false
    @AppStorage("hideDock") private var hideDock = true
    @State private var atLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Menu(L.t("Idioma")) { LanguageChoices(language: $language) }
        Toggle("Liquid Glass", isOn: $glass)
        Menu(L.t("Personalidad del búho")) {
            Toggle(L.t("Animación de bienvenida"), isOn: $welcome)
            Toggle(L.t("Cerrar los ojos") + " · 22:00–07:00", isOn: Binding(get: { !awake }, set: { awake = !$0 }))
        }
        Divider()
        Button(L.t("Centro de alertas")) { BuboPanel.alerts.show(AlertCenter(monitor: monitor)) }
        PanelCommand(monitor: monitor, panel: .keys, title: L.t("Claves de Tuya"))
        PanelCommand(monitor: monitor, panel: .link, title: "Búho Link")
        PanelCommand(monitor: monitor, panel: .phone, title: "iPhone")
        Divider()
        Toggle(L.t("Ocultar del Dock"), isOn: Binding(get: { hideDock }, set: { hidden in
            AppDelegate.applyDockPreference(hidden)
            hideDock = NSApp.activationPolicy() == .accessory
        }))
        Toggle(L.t("Abrir al iniciar sesión"), isOn: Binding(get: { atLogin }, set: { wanted in
            try? wanted ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
            atLogin = SMAppService.mainApp.status == .enabled
        }))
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
