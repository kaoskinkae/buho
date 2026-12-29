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
func owlImage(alert: Bool) -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
        let scale = 18.0 / 512.0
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
        oval(98, 160, 148, 148).fill()
        oval(266, 160, 148, 148).fill()
        triangle([(214, 300), (298, 300), (256, 382)]).fill()
        NSGraphicsContext.current?.compositingOperation = .sourceOver
        oval(142, 204, 60, 60).fill()
        oval(310, 204, 60, 60).fill()
        if alert {
            NSColor.systemRed.setFill()
            oval(300, 300, 210, 210).fill()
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
            Image(nsImage: owlImage(alert: monitor.hasAlert))
        }
    }
}
