import ServiceManagement
import UserNotifications
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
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
    @State private var atLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Button(L.t("Abrir panel")) {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        AppActions(monitor: monitor)
        Divider()
        Toggle(L.t("Abrir al iniciar sesión"), isOn: Binding(
            get: { atLogin },
            set: { wanted in
                try? wanted ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                atLogin = SMAppService.mainApp.status == .enabled
            }))

        Divider()
        Button(L.t("Salir")) { NSApp.terminate(nil) }
    }
}

@main
struct BuhoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @AppStorage("idioma") private var language = L.code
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
