import SwiftUI

struct AppActions: View {
    @ObservedObject var monitor: Monitor
    var body: some View {
        Button(L.t("Acerca de Búho")) { BuboPanel.about.show(AboutView()) }
        Button(L.t("Actualizar Búho…")) {
            BuboPanel.checkUpdates(monitor)
        }
        .disabled(monitor.updating)
        if let latest = monitor.newVersion {
            Button(L.t("Novedades") + " v\(latest.number)") {
                BuboPanel.updates.show(UpdateView(monitor: monitor))
            }
            .disabled(monitor.updating || monitor.checking)
        }
    }
}

@MainActor
final class BuboPanel: NSPanel {
    static let about = BuboPanel()
    static let alerts = BuboPanel()
    static let settings = BuboPanel()
    static let daily = BuboPanel()
    static let reports = BuboPanel()
    static let updates = BuboPanel()

    static func checkUpdates(_ monitor: Monitor) {
        guard !monitor.updating else {
            updates.show(UpdateView(monitor: monitor))
            return
        }
        let progress = HStack(spacing: 12) {
            ProgressView().controlSize(.small)
            Text(L.t("Buscando…"))
        }.padding(24).padding(.top, 12).frame(minWidth: 240)
        updates.show(progress)
        let activeView = updates.contentView
        Task {
            if monitor.checking {
                while monitor.checking {
                    try await Task.sleep(for: .milliseconds(100))
                }
            } else {
                await monitor.checkUpdates(manual: true)
            }
            guard updates.isVisible, updates.contentView === activeView else { return }
            updates.close()
            if monitor.checkFailed || monitor.newVersion != nil {
                updates.show(UpdateView(monitor: monitor))
                return
            }
            let alert = NSAlert()
            alert.icon = NSApp.applicationIconImage
            alert.messageText = L.t("¡Estás al día!")
            alert.informativeText = "Búho v\(Updates.version) " + L.t("es la versión más reciente disponible.")
            alert.addButton(withTitle: L.t("Aceptar"))
            alert.addButton(withTitle: L.t("Historial"))
            if alert.runModal() == .alertSecondButtonReturn {
                updates.show(UpdateView(monitor: monitor, showHistory: true))
            }
        }
    }

    private convenience init() {
        self.init(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView],
                  backing: .buffered, defer: false)
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
    }

    func show<V: View>(_ root: V) {
        let host = NSHostingView(rootView: root)
        contentView = host
        setContentSize(host.fittingSize)
        if !isVisible { center() }
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
    }

    override func close() {
        super.close()
        contentView = nil
    }

    override func cancelOperation(_ sender: Any?) { close() }
}

private struct ReleaseOffer: View {
    @ObservedObject var monitor: Monitor
    let release: Updates.Release
    let entries: [Int: String]
    @AppStorage("automaticUpdates") private var automatic = false

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 5) {
                    Text(L.t("¡Hay una nueva versión de Búho!")).font(.headline)
                    Text(String(format: L.t("Búho v%d está disponible. Tienes la v%d. ¿Quieres instalarla ahora?"),
                                release.number, Updates.version)).fixedSize(horizontal: false, vertical: true)
                }
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(entries.keys.sorted(by: >), id: \.self) { number in
                        VStack(alignment: .leading, spacing: 7) {
                            Text(L.t("Novedades de Búho") + " v" + String(number)).font(.title3.bold())
                            Text(verbatim: entries[number] ?? "").lineSpacing(3).textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true).padding(.leading, 12)
                        }
                    }
                }.padding(12)
            }
            .background(.black.opacity(0.055), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.secondary.opacity(0.35)))
            if let error = monitor.updateError { Text(error).foregroundStyle(.orange) }
            Toggle(L.t("Descargar e instalar actualizaciones automáticamente"), isOn: $automatic)
                .toggleStyle(.checkbox).disabled(monitor.updating)
            if monitor.updating {
                HStack {
                    ProgressView().controlSize(.small)
                    Text(L.t("Actualizando. La app se cierra y se abre sola."))
                }
            } else {
                HStack {
                    Button(L.t("No instalar esta versión")) {
                        monitor.deferRelease(release.number, skip: true)
                        BuboPanel.updates.close()
                    }
                    Spacer()
                    Button(L.t("Recordármelo")) {
                        monitor.deferRelease(release.number, skip: false)
                        BuboPanel.updates.close()
                    }
                    Button(L.t("Instalar actualización")) { monitor.install() }
                        .buttonStyle(.borderedProminent)
                }.disabled(monitor.checking)
            }
        }
        .padding(20).padding(.top, 14).frame(width: 610, height: 570)
    }
}

struct UpdateView: View {
    @ObservedObject var monitor: Monitor
    @State private var history = false
    @State private var intermediate = [Int: String]()

    init(monitor: Monitor, showHistory: Bool = false) {
        self.monitor = monitor
        _history = State(initialValue: showHistory)
    }

    private var entries: [Int: String] {
        var items = Updates.history.mapValues { L.t($0) }
        if let latest = monitor.newVersion {
            items.merge(intermediate) { old, _ in old }
            items[latest.number] = latest.notes
        }
        return items
    }

    var body: some View {
        Group {
            if let latest = monitor.newVersion, !monitor.checkFailed {
                ReleaseOffer(monitor: monitor, release: latest, entries: entries)
            } else {
                historyPanel
            }
        }
        .task(id: monitor.newVersion?.number) {
            intermediate = [:]
            if let number = monitor.newVersion?.number,
               let notes = try? await Updates.intermediate(before: number), !Task.isCancelled {
                intermediate = notes
            }
        }
    }

    private var historyPanel: some View {
        let items = entries
        let newest = Updates.version
        return VStack(spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 58, height: 58)
                VStack(alignment: .leading, spacing: 5) {
                    Text(L.t("Actualizaciones") + " · Búho v\(Updates.version)").font(.title2.bold())
                    if monitor.updating || monitor.checking {
                        Text(L.t(monitor.updating ? "Actualizando. La app se cierra y se abre sola." : "Buscando…"))
                    } else if monitor.checkFailed {
                        Text(L.t("No se pudo consultar GitHub.")).foregroundStyle(.orange)
                    } else if let latest = monitor.newVersion {
                        Text(L.t("Nueva versión disponible") + " · v\(latest.number)").foregroundStyle(.cyan)
                    } else {
                        Label(L.t("Ya tienes la última versión."), systemImage: "checkmark.circle.fill").foregroundStyle(.mint)
                    }
                }
                Spacer()
                if monitor.updating || monitor.checking { ProgressView().controlSize(.small) }
            }
            Picker("", selection: $history) {
                Text(L.t("Novedades")).tag(false)
                Text(L.t("Historial")).tag(true)
            }.labelsHidden().pickerStyle(.segmented)
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(history ? items.keys.sorted(by: >) : [newest], id: \.self) { number in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Búho v\(number)").font(.headline)
                                Spacer()
                                if number == Updates.version {
                                    Text(L.t("Instalada")).font(.caption.bold()).foregroundStyle(.mint)
                                }
                            }
                            Text(verbatim: items[number] ?? L.t("Sin notas de versión."))
                                .lineSpacing(4).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                        }.padding(15).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 13))
                    }
                }.padding(.trailing, 6)
            }.id(history)
            if let error = monitor.updateError { Text(error).foregroundStyle(.orange) }
            HStack {
                Link(L.t("Ver en GitHub"), destination: URL(string: "https://github.com/kaoskinkae/buho/releases")!)
                Spacer()
                Button(L.t("Cerrar")) { BuboPanel.updates.close() }
                if !monitor.checking && !monitor.updating {
                    if monitor.checkFailed {
                        Button(L.t("Buscar actualizaciones…")) { Task { await monitor.checkUpdates(manual: true) } }
                    } else if let latest = monitor.newVersion {
                        Button(L.t("Instalar") + " v\(latest.number)") { monitor.install() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
        .padding(22).padding(.top, 12).frame(width: 510, height: 490).background(PanelSky())

    }
}

struct AboutView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start: Date?
    @State private var playing = false

    var body: some View {
        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !playing || reduceMotion)) { tick in
                NightSky(time: start.map { playing && !reduceMotion ? max(0, tick.date.timeIntervalSince($0)) : 8 } ?? -1)
            }
            VStack(spacing: 5) {
                Button {
                    start = Date()
                    playing = !reduceMotion
                } label: {
                    ZStack {
                        Color.clear
                        if start == nil {
                            Image(nsImage: NSApp.applicationIconImage)
                                .resizable().frame(width: 114, height: 114)
                                .shadow(color: .cyan.opacity(0.35), radius: 25)
                        }
                    }.frame(width: 230, height: 205).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Búho")
                Text("Búho").font(.system(size: 36, weight: .bold, design: .rounded))
                Text("v\(Updates.version)  ·  macOS").font(.callout.weight(.medium)).foregroundStyle(.cyan)
                Link("kaoskinkae", destination: URL(string: "https://github.com/kaoskinkae/buho")!)
                    .font(.callout).padding(.top, 10).tint(.white.opacity(0.8))
            }.foregroundStyle(.white)
        }
        .frame(width: 460, height: 350)
        .task(id: start) {
            guard playing else { return }
            do { try await Task.sleep(for: .seconds(8)); playing = false } catch {}
        }
    }
}

/// Fixed star positions, with all motion derived from elapsed time.
struct NightSky: View {
    let time: Double

    var body: some View {
        Canvas { ctx, size in
            let sky = Path(CGRect(origin: .zero, size: size))
            let midnight = Color(red: 0.012, green: 0.023, blue: 0.084)
            ctx.fill(sky, with: .linearGradient(Gradient(colors: [
                midnight, Color(red: 0.035, green: 0.10, blue: 0.24), midnight
            ]), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            let t = max(0, time)
            func ramp(_ delay: Double, _ duration: Double) -> Double {
                let x = min(1, max(0, (t-delay)/duration))
                return x*x*(3-2*x)
            }
            func glow(_ c: inout GraphicsContext, _ x: Double, _ y: Double, _ r: Double, _ color: Color) {
                c.fill(Path(ellipseIn: CGRect(x:x-r,y:y-r,width:2*r,height:2*r)),
                       with: .radialGradient(Gradient(colors:[color, color.opacity(0)]),
                                             center: CGPoint(x:x,y:y), startRadius:0, endRadius:r))
            }
            func dot(_ c: inout GraphicsContext, _ x: Double, _ y: Double, _ r: Double, _ color: Color) {
                c.fill(Path(ellipseIn: CGRect(x:x-r,y:y-r,width:2*r,height:2*r)), with:.color(color))
            }
            glow(&ctx, 230, 120, 214, .blue.opacity(time < 0 ? 0.38 : ramp(1,3)*0.45))
            for i in 1...158 {
                let x = Double((i*179 + i*i*19) % 457)
                let y = Double((i*113 + i*i*3) % 349)
                let pulse = 0.56 + 0.4*sin(t*2.1 + Double(i))
                let radius = 0.42 + Double(i % 5)*0.17
                if i % 11 == 0 { glow(&ctx,x,y,6,.cyan.opacity(pulse*0.52)) }
                dot(&ctx,x,y,radius,.white.opacity(pulse*(y > 218 ? 0.32 : 1)))
            }
            for delay in [0.1, 4.7] {
                let x = (t-delay)/1.4
                if x > 0 && x < 1 {
                    let head = CGPoint(x: 436-355*x, y: 8+105*x)
                    let tail = CGPoint(x:head.x+84, y:head.y-25)
                    var trail = Path()
                    trail.move(to:tail); trail.addLine(to:head)
                    ctx.stroke(trail, with:.linearGradient(Gradient(colors:[.clear,.white.opacity(sin(x * .pi))]),
                                                          startPoint:tail, endPoint:head), lineWidth:1.6)
                    glow(&ctx,head.x,head.y,8,.cyan.opacity(sin(x * .pi)))
                }
            }
            for layer in 0...2 {
                var ridge = Path()
                ridge.move(to: CGPoint(x:0,y:350))
                for i in stride(from:0, through:460, by:4) {
                    let x = Double(i)
                    let y = 206 + Double(layer)*30 + 35*sin(x/108-0.65) + 10*cos(x/39+Double(layer)*2)
                    ridge.addLine(to:CGPoint(x:x,y:y))
                }
                ridge.addLine(to:CGPoint(x:460,y:350))
                ctx.fill(ridge,with:.color([Color(red:0.06,green:0.18,blue:0.36),
                                             Color(red:0.033,green:0.10,blue:0.23),midnight][layer]))
            }
            guard time >= 0 else { return }
            let lift = ramp(0.3, 3.2)
            let light = ramp(1.45, 2.45)
            let flight = sin(.pi*ramp(0,8))
            ctx.translateBy(x:230,y:114 + 23*(1-lift) + 4*flight*sin(3*t))
            let scale = 0.48 + 0.37*lift
            ctx.scaleBy(x:scale,y:scale)
            glow(&ctx,0,0,146,.cyan.opacity(0.32*light))
            let outline = Color(red:0.65,green:0.97,blue:1)
            func paint(_ path: Path, _ c: inout GraphicsContext, _ colors: [Color]) {
                c.fill(path,with:.color(midnight))
                c.fill(path,with:.linearGradient(Gradient(colors:colors.map { $0.opacity(light) }),
                                                  startPoint:CGPoint(x:0,y:-80), endPoint:CGPoint(x:0,y:100)))
                c.stroke(path,with:.color(outline.opacity(light)),lineWidth:2)
            }
            var body = Path()
            body.move(to:CGPoint(x:-70,y:-74))
            body.addQuadCurve(to:CGPoint(x:70,y:-74),control:CGPoint(x:0,y:-35))
            body.addCurve(to:CGPoint(x:0,y:96),control1:CGPoint(x:99,y:19),control2:CGPoint(x:62,y:96))
            body.addCurve(to:CGPoint(x:-70,y:-74),control1:CGPoint(x:-62,y:96),control2:CGPoint(x:-99,y:19))
            paint(body,&ctx,[outline,.cyan,.blue,.indigo])
            for side in [-1.0,1.0] {
                var wing = ctx
                wing.scaleBy(x:side,y:1)
                wing.translateBy(x:68,y:4)
                wing.rotate(by:.radians(-flight*(0.62+0.58*sin(t*7))))
                var feather = Path()
                feather.move(to:.zero)
                feather.addQuadCurve(to:CGPoint(x:10,y:67),control:CGPoint(x:39,y:26))
                feather.addQuadCurve(to:CGPoint(x:-19,y:41),control:CGPoint(x:0,y:43))
                feather.closeSubpath()
                paint(feather,&wing,[.cyan,.blue,.indigo])
                let x = side*30
                var eye = ctx
                eye.translateBy(x:x,y:-12)
                let blink = max(0,1-abs(t-4.25)*8,1-abs(t-6.55)*9)
                eye.scaleBy(x:1,y:max(0.04,ramp(0.55,0.65)*(1-0.96*blink)))
                eye.opacity = ramp(0.5,0.55)
                dot(&eye,0,0,29,outline)
                let gaze = 5*sin(t*2)*flight
                dot(&eye,gaze,0,17,midnight)
                dot(&eye,gaze+6,-6,5,.white)
            }
            ctx.opacity = light
            var beak = Path()
            beak.move(to:CGPoint(x:-11,y:7)); beak.addLine(to:CGPoint(x:11,y:7))
            beak.addLine(to:CGPoint(x:0,y:29)); beak.closeSubpath()
            ctx.fill(beak,with:.color(.yellow))
            for (i,color) in [Color.pink,.yellow,.mint,.orange,.purple].enumerated() {
                let x = Double(i-2)*18
                dot(&ctx,x,56-x*x/130,6,color)
            }
            var stem = Path()
            stem.move(to:CGPoint(x:63,y:-70))
            stem.addQuadCurve(to:CGPoint(x:94,y:-91),control:CGPoint(x:74,y:-112))
            ctx.stroke(stem,with:.color(outline),lineWidth:3)
            glow(&ctx,94,-91,30+5*sin(4*t),.orange)
            dot(&ctx,94,-91,7,.yellow)
            dot(&ctx,93,-92,4,.white)
        }.allowsHitTesting(false)
    }
}
