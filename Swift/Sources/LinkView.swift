import SwiftUI

struct LinkButton: View {
    @ObservedObject var link: BuhoLink
    let open: () -> Void
    var body: some View {
        Button(action: open) {
            HStack {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                Text("Búho Link")
                if link.enabled {
                    Circle().fill(link.failure != nil ? Color.orange : link.peers.isEmpty ? .secondary : .green)
                        .frame(width: 7, height: 7)
                    Text(link.direct ? "Tuya" : (link.peers[link.leader] ?? "Mac"))
                        .lineLimit(1).foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(.borderless)
    }
}

struct LinkView: View {
    @ObservedObject var link: BuhoLink
    @EnvironmentObject private var monitor: Monitor
    @Environment(\.dismiss) private var dismiss
    @State private var password = ""
    @State private var confirmation = ""
    @State private var exporting = false
    @State private var busy = false
    @State private var message = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "network").font(.largeTitle).foregroundStyle(.blue)
                VStack(alignment: .leading) {
                    Text("Búho Link").font(.title2.bold())
                    Text(L.t("Red local")).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Búho Link", isOn: Binding(get: { link.enabled }, set: monitor.configureLink))
                    .labelsHidden().toggleStyle(.switch).disabled(!monitor.hasKeys || busy)
            }
            Text(L.t("Actívalo en cada Mac con las mismas claves de Tuya para compartir lecturas e historial."))
                .fixedSize(horizontal: false, vertical: true)
            if link.enabled {
                VStack(spacing: 10) {
                    Toggle(L.t("Preferir este Mac para consultar Tuya"), isOn:
                        Binding(get: { link.preferred }, set: link.preferThisMac))
                        .toggleStyle(.switch).controlSize(.small)
                    if link.legacyPeer {
                        Text(L.t("Actualiza todos los Mac a v15 para usar la preferencia."))
                            .foregroundStyle(.orange).font(.caption)
                    }
                    Divider()
                    device(L.t("Este Mac"), link.id)
                    ForEach(link.peers.keys.sorted(), id: \.self) { id in
                        device(link.peers[id] ?? "Mac", id)
                    }
                    if link.peers.isEmpty {
                        Text(L.t("Buscando otros equipos…")).foregroundStyle(.secondary).font(.caption)
                    }
                    if link.syncing { ProgressView(L.t("Sincronizando…")).controlSize(.small) }
                }
                .padding().modifier(PanelSurface())
                if let failure = link.failure { Text(failure).foregroundStyle(.orange) }
            }
            Divider()
            Text(L.t("Claves de Tuya")).font(.headline)
            Picker("", selection: $exporting) {
                Text(L.t("Importar")).tag(false)
                Text(L.t("Exportar")).tag(true)
            }.pickerStyle(.segmented).labelsHidden().disabled(busy)
            if exporting && !monitor.hasKeys {
                Text(L.t("Configura las claves primero."))
            } else {
                if !exporting && monitor.hasKeys {
                    Text(L.t("La importación sustituirá las claves actuales.")).foregroundStyle(.orange)
                }
                SecureField(L.t("Contraseña (mínimo 12 caracteres)"), text: $password)
                if exporting { SecureField(L.t("Repetir contraseña"), text: $confirmation) }
                Button(exporting ? L.t("Exportar") : L.t("Importar")) { transfer() }
                    .disabled(busy || password.count < 12 || (exporting && password != confirmation))
            }
            if busy { ProgressView().controlSize(.small) }
            if !message.isEmpty { Text(message).font(.callout) }
            HStack {
                Spacer()
                Button(L.t("Cerrar")) { dismiss() }.disabled(busy)
            }
        }
        .padding(22).frame(width: 450).background(PanelSky())
        .onChange(of: exporting) { _, _ in password = ""; confirmation = ""; message = "" }
    }

    private func device(_ name: String, _ id: String) -> some View {
        HStack {
            Label(name, systemImage: "desktopcomputer").lineLimit(1)
            Spacer()
            Text(id == link.leader ? L.t("Consulta Tuya") : L.t("Recibe datos"))
                .font(.caption.bold()).foregroundStyle(id == link.leader ? Color.blue : .secondary)
        }
    }

    private func transfer() {
        let panel: NSSavePanel = exporting ? NSSavePanel() : NSOpenPanel()
        if exporting { panel.nameFieldStringValue = "Buho.buhokeys" }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let pass = password
        let write = exporting
        let keys = Storage.keys
        busy = true
        message = ""
        Task {
            defer { busy = false; password = ""; confirmation = "" }
            do {
                let imported: Keys? = try await Task.detached {
                    if write {
                        guard let keys else { throw CocoaError(.fileNoSuchFile) }
                        try KeyArchive.pack(keys, password: pass).write(to: url, options: .atomic)
                        return nil
                    }
                    let file = try FileHandle(forReadingFrom: url)
                    defer { try? file.close() }
                    return try KeyArchive.unpack(file.read(upToCount: 65536) ?? Data(), password: pass)
                }.value
                if let imported {
                    try Storage.save(imported)
                    monitor.configureLink(link.enabled)
                }
                message = L.t("Listo")
            } catch {
                message = write ? error.localizedDescription : L.t("Comprueba el archivo y la contraseña.")
            }
        }
    }
}
