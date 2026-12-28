import Foundation
import Network
import SystemConfiguration

/// Small web server so the panel can be seen from an iPhone on the home Wi-Fi.
@MainActor
final class Phone: ObservableObject {
    struct Access: Codable {
        let pin: String
        let token: String
    }

    static let port: UInt16 = 8766   // the Python version uses 8765

    @Published private(set) var access: Access?
    @Published private(set) var failure: String?

    private weak var monitor: Monitor?
    private var listener: NWListener?
    private var failures: [Date] = []
    private let file = Storage.folder.appendingPathComponent("movil.json")

    init(monitor: Monitor) {
        self.monitor = monitor
        if let data = try? Data(contentsOf: file) {
            access = try? JSONDecoder().decode(Access.self, from: data)
        }
        if access != nil { start() }
    }

    var address: String {
        let name = SCDynamicStoreCopyLocalHostName(nil) as String?
        return "http://\(name ?? "mac").local:\(Self.port)"
    }

    func enable() {
        var generator = SystemRandomNumberGenerator()
        let pin = String(format: "%06d", Int.random(in: 0..<1_000_000, using: &generator))
        let token = (0..<32).map { _ in String(format: "%02x", UInt8.random(in: 0...255, using: &generator)) }.joined()
        let new = Access(pin: pin, token: token)
        do {
            try JSONEncoder().encode(new).write(to: file, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
            access = new
            start()
        } catch {
            failure = error.localizedDescription
        }
    }

    func disable() {
        listener?.cancel()
        listener = nil
        access = nil
        try? FileManager.default.removeItem(at: file)
    }

    private func start() {
        listener?.cancel()
        failure = nil
        do {
            let new = try NWListener(using: .tcp, on: NWEndpoint.Port(rawValue: Self.port)!)
            new.newConnectionHandler = { [weak self] connection in
                MainActor.assumeIsolated {
                    connection.start(queue: .main)
                    self?.receive(connection, Data())
                    DispatchQueue.main.asyncAfter(deadline: .now() + 15) { connection.cancel() }
                }
            }
            new.stateUpdateHandler = { [weak self] state in
                if case .failed(let error) = state {
                    MainActor.assumeIsolated { self?.failure = error.localizedDescription }
                }
            }
            new.start(queue: .main)
            listener = new
        } catch {
            failure = error.localizedDescription
        }
    }

    private func receive(_ connection: NWConnection, _ buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] data, _, complete, error in
            MainActor.assumeIsolated {
                var buffer = buffer
                buffer.append(data ?? Data())
                if let request = Request(buffer) {
                    self?.answer(connection, request)
                } else if complete || error != nil || buffer.count > 16_384 {
                    connection.cancel()
                } else {
                    self?.receive(connection, buffer)
                }
            }
        }
    }

    private struct Request {
        let method: String
        let path: String
        let query: [String: String]
        let headers: [String: String]
        let body: String

        init?(_ data: Data) {
            guard let end = data.range(of: Data("\r\n\r\n".utf8)) else { return nil }
            var lines = String(decoding: data[data.startIndex..<end.lowerBound], as: UTF8.self)
                .components(separatedBy: "\r\n")
            let first = lines.removeFirst().split(separator: " ")
            guard first.count >= 2 else { return nil }
            var headers: [String: String] = [:]
            for line in lines {
                let parts = line.split(separator: ":", maxSplits: 1)
                if parts.count == 2 {
                    headers[parts[0].lowercased()] = parts[1].trimmingCharacters(in: .whitespaces)
                }
            }
            let length = Int(headers["content-length"] ?? "") ?? 0
            let rest = data[end.upperBound...]
            guard rest.count >= length else { return nil }
            let components = URLComponents(string: String(first[1]))
            method = String(first[0])
            path = components?.path ?? "/"
            query = Dictionary((components?.queryItems ?? []).map { ($0.name, $0.value ?? "") },
                               uniquingKeysWith: { first, _ in first })
            self.headers = headers
            body = String(decoding: rest.prefix(max(0, length)), as: UTF8.self)
        }
    }

    /// Only devices on the home network, using an IP or a .local name.
    private func isHome(_ connection: NWConnection, _ request: Request) -> Bool {
        guard case .hostPort(let remote, _) = connection.endpoint else { return false }
        var name = request.headers["host"] ?? ""
        if let colon = name.lastIndex(of: ":") { name = String(name[..<colon]) }
        guard name.hasSuffix(".local") || IPv4Address(name) != nil || name == "localhost" else { return false }

        func privateV4(_ bytes: [UInt8]) -> Bool {
            bytes[0] == 10 || bytes[0] == 127 || (bytes[0] == 192 && bytes[1] == 168)
                || (bytes[0] == 172 && (16...31).contains(bytes[1])) || (bytes[0] == 169 && bytes[1] == 254)
        }
        switch remote {
        case .ipv4(let address):
            return privateV4([UInt8](address.rawValue))
        case .ipv6(let address):
            let bytes = [UInt8](address.rawValue)
            if address.isIPv4Mapped { return privateV4(Array(bytes.suffix(4))) }
            return address.isLoopback || address.isLinkLocal || bytes[0] & 0xfe == 0xfc
        default:
            return false
        }
    }

    private func send(_ connection: NWConnection, _ status: Int, _ type: String, _ body: Data, extra: String = "") {
        let head = "HTTP/1.1 \(status) OK\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\n"
            + "Cache-Control: no-store\r\nConnection: close\r\n\(extra)\r\n"
        connection.send(content: Data(head.utf8) + body, completion: .contentProcessed { _ in connection.cancel() })
    }

    private func send(_ connection: NWConnection, _ status: Int, _ text: String) {
        send(connection, status, "text/plain; charset=utf-8", Data(text.utf8))
    }

    private func resource(_ name: String, _ type: String) -> Data {
        Bundle.main.url(forResource: name, withExtension: type).flatMap { try? Data(contentsOf: $0) } ?? Data()
    }

    private func answer(_ connection: NWConnection, _ request: Request) {
        guard let access, let monitor, isHome(connection, request) else { return send(connection, 403, "no") }
        let allowed = (request.headers["cookie"] ?? "").split(separator: ";")
            .contains { $0.trimmingCharacters(in: .whitespaces) == "buho=\(access.token)" }

        if request.method == "POST" {
            guard request.path == "/entrar" else { return send(connection, 403, "no") }
            failures.removeAll { Date().timeIntervalSince($0) > 900 }
            guard failures.count < 5 else { return send(connection, 429, L.t("Demasiados intentos. Espera 15 minutos.")) }
            var extra = "Location: /\r\n"
            if request.body == "pin=\(access.pin)" {
                extra += "Set-Cookie: buho=\(access.token); Max-Age=31536000; HttpOnly; SameSite=Strict; Path=/\r\n"
            } else {
                failures.append(Date())
            }
            return send(connection, 303, "text/plain", Data(), extra: extra)
        }
        if request.path == "/icono.png" {
            return send(connection, 200, "image/png", resource("icono", "png"))
        }
        if request.path == "/api/version" {
            return send(connection, 200, "v\(Updates.version)")
        }
        guard allowed else {
            let page = """
            <!DOCTYPE html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
            <meta name="apple-mobile-web-app-capable" content="yes"><link rel="apple-touch-icon" href="/icono.png"><title>Búho</title>
            <body style="font-family:-apple-system;text-align:center;background:#06163f;color:#fff;padding-top:60px">
            <img src="/icono.png" width="96" alt=""><form method="post" action="/entrar"><p>PIN</p>
            <input name="pin" inputmode="numeric" maxlength="6" autofocus style="font-size:24px;width:150px;text-align:center;border-radius:8px;border:0;padding:8px">
            <p><button style="font-size:18px;padding:8px 24px;border-radius:8px;border:0">\(L.t("Entrar"))</button></p></form>
            """
            return send(connection, request.path == "/" ? 200 : 401, "text/html; charset=utf-8", Data(page.utf8))
        }
        switch request.path {
        case "/":
            let page = String(decoding: resource("index", "html"), as: UTF8.self)
                .replacingOccurrences(of: "<span class=\"ver\">v11</span>", with: "<span class=\"ver\">v\(Updates.version)</span>")
            send(connection, 200, "text/html; charset=utf-8", Data(page.utf8))
        case "/api/data":
            json(connection, monitor.hasKeys ? monitor.snapshot : ["mode": "demo"])
        case "/api/history" where monitor.hasKeys:
            json(connection, monitor.historyData(request.query["id"] ?? "", request.query["range"] ?? "day"))
        default:
            send(connection, 404, "no")
        }
    }

    private func json(_ connection: NWConnection, _ object: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: object) else { return send(connection, 500, "no") }
        send(connection, 200, "application/json", data)
    }
}
