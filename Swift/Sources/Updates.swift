import AppKit
import CryptoKit

/// Installs newer versions published as GitHub releases with a Buho-Swift.zip file.
enum Updates {
    static var version: Int {
        Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "") ?? 0
    }

    struct Release {
        let number: Int
        let url: URL
        let digest: String
        let notes: String
    }

    static let history: [Int: String] = [
        29: "Consulta los dispositivos por conexión en Opciones y revisa las novedades de varias versiones en una sola ventana.",
        28: "Bocadillos más pequeños y aviso compacto cuando Búho está al día.",
        27: "Pasa el ratón sobre una habitación para ver las mínimas y máximas de hoy y sus horas.",
        26: "Gráfica de batería y estimación de autonomía por habitación.",
        25: "El punto rojo desaparece al abrir el menú del búho.",
        24: "Las alertas aparecen primero y el punto rojo desaparece al consultarlas. Busca actualizaciones desde Opciones.",
        23: "Consulta las novedades antes de instalar y revisa los cambios de las versiones anteriores.",
        22: "Nueva ventana de Opciones y dos aleteos al recibir una lectura nueva.",
        21: "Acceso directo a Opciones desde el engranaje junto a Búho Link.",
        20: "Búho permanece en la barra superior y permite ocultar su icono del Dock.",
        19: "Menús Informes y Opciones, historial de 30 días y exportación a PDF.",
        18: "Resumen diario, bienvenida animada y expresiones nocturnas y de alerta.",
        17: "Avisos independientes de apertura, cierre y vibración para puertas y ventanas.",
        16: "Selector de idioma con banderas y nombres en seis idiomas.",
        15: "Centro de alertas, Mac preferente y aspecto Liquid Glass opcional.",
        14: "Inicio más rápido, cuenta atrás y búsqueda de actualizaciones desde el menú.",
        13: "Búho Link comparte lecturas e historial entre los Mac de la red local.",
        12: "Aplicación nativa para Intel y Apple silicon con acceso desde el iPhone.",
        11: "Flechas de tendencia de la última hora y corrección de avisos de batería.",
        10: "Aviso de nueva versión con instalación a tu elección.",
        9: "Búho blanco en la barra superior con un punto rojo para las alertas.",
        8: "Primera versión pública con seis idiomas y actualizaciones desde GitHub.",
    ]

    static func notes(_ json: [String: Any], language: String = L.code) -> String {
        let headings = ["español": "es", "english": "en", "français": "fr",
                        "deutsch": "de", "italiano": "it", "português": "pt"]
        var sections = [String: [String]]()
        var section = ""
        for line in (json["body"] as? String ?? "").components(separatedBy: .newlines) {
            let text = line.trimmingCharacters(in: .whitespaces)
            let title = text.trimmingCharacters(in: CharacterSet(charactersIn: "# *:")).lowercased()
            if let code = headings[title] { section = code; continue }
            guard !text.hasPrefix("<"), text != "---" else { continue }
            let clean = text
                .replacingOccurrences(of: #"!\[[^\]]*\]\([^)]*\)"#, with: "", options: .regularExpression)
                .replacingOccurrences(of: #"\[([^\]]+)\]\([^)]*\)"#, with: "$1", options: .regularExpression)
                .replacingOccurrences(of: #"^#+\s*"#, with: "", options: .regularExpression)
                .replacingOccurrences(of: #"^[-*] "#, with: "• ", options: .regularExpression)
                .replacingOccurrences(of: "**", with: "")
                .replacingOccurrences(of: "`", with: "")
            if !clean.isEmpty { sections[section, default: []].append(clean) }
        }
        let lines = sections[language] ?? sections["en"] ?? sections["es"] ?? sections[""] ?? sections.values.first
        if let lines { return lines.joined(separator: "\n") }
        if let name = json["name"] as? String, !name.isEmpty { return name }
        return L.t("Sin notas de versión.")
    }

    static func intermediate(before latest: Int) async throws -> [Int: String] {
        guard latest > version + 1 else { return [:] }
        let url = URL(string: "https://api.github.com/repos/kaoskinkae/buho/releases?per_page=100")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let items = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] ?? []
        var result = [Int: String]()
        for item in items {
            guard item["draft"] as? Bool == false, item["prerelease"] as? Bool == false,
                  let tag = item["tag_name"] as? String, tag.hasPrefix("v"),
                  let n = Int(tag.dropFirst()), n > version, n < latest else { continue }
            result[n] = notes(item)
        }
        return result
    }

    static func newer() async throws -> Release? {
        let api = URL(string: "https://api.github.com/repos/kaoskinkae/buho/releases/latest")!
        let request = URLRequest(url: api, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try parse(data, installed: version)
    }

    static func parse(_ data: Data, installed: Int) throws -> Release? {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String, tag.hasPrefix("v"),
              let number = Int(tag.dropFirst()), number > 0 else { throw URLError(.cannotParseResponse) }
        guard number > installed else { return nil }
        guard let assets = json["assets"] as? [[String: Any]],
              let asset = assets.first(where: { $0["name"] as? String == "Buho-Swift.zip" }),
              let link = asset["browser_download_url"] as? String,
              link == "https://github.com/kaoskinkae/buho/releases/download/\(tag)/Buho-Swift.zip",
              let url = URL(string: link), let digest = asset["digest"] as? String,
              digest.hasPrefix("sha256:"), digest.count == 71, digest.dropFirst(7).allSatisfy({ $0.isHexDigit })
              else { throw URLError(.cannotParseResponse) }
        return Release(number: number, url: url, digest: digest, notes: notes(json))
    }

    /// Downloads, checks and swaps the app, then opens it again.
    @MainActor
    static func install(_ release: Release) async throws {
        let app = Bundle.main.bundleURL
        if app.path.contains("/AppTranslocation/") {
            throw TuyaError(message: L.t("Mueve la app a Aplicaciones y ábrela desde allí."))
        }
        let (file, _) = try await URLSession.shared.download(from: release.url)
        let data = try Data(contentsOf: file)
        let digest = "sha256:" + SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard digest == release.digest else { throw TuyaError(message: "SHA-256") }

        let manager = FileManager.default
        let folder = try manager.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                     appropriateFor: app, create: true)
        defer { try? manager.removeItem(at: folder) }
        let unzip = Process()
        unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        unzip.arguments = ["-x", "-k", file.path, folder.path]
        try unzip.run()
        unzip.waitUntilExit()

        let new = folder.appendingPathComponent("Buho Swift.app")
        let info = NSDictionary(contentsOf: new.appendingPathComponent("Contents/Info.plist"))
        guard unzip.terminationStatus == 0,
              info?["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier,
              info?["CFBundleVersion"] as? String == String(release.number) else {
            throw TuyaError(message: "Buho-Swift.zip")
        }
        _ = try manager.replaceItemAt(app, withItemAt: new)

        let reopen = Process()
        reopen.executableURL = URL(fileURLWithPath: "/bin/sh")
        reopen.arguments = ["-c", "sleep 2; open \"$1\"", "sh", app.path]
        try reopen.run()
        NSApp.terminate(nil)
    }
}
