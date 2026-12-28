import CryptoKit
import Foundation

struct Keys: Codable {
    var apiKey = ""
    var apiSecret = ""
    var apiRegion: String? = "eu"
    var segundos: Int? = 150
}

/// The same folder the Python version uses, so keys and history are shared.
enum Storage {
    static let folder: URL = {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Buho")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    static var keys: Keys? {
        guard let data = try? Data(contentsOf: folder.appendingPathComponent("config.json")),
              let keys = try? JSONDecoder().decode(Keys.self, from: data),
              !keys.apiKey.isEmpty, !keys.apiSecret.isEmpty else { return nil }
        return keys
    }

    static func save(_ keys: Keys) throws {
        let url = folder.appendingPathComponent("config.json")
        try JSONEncoder().encode(keys).write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}

struct TuyaError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// Minimal Tuya Cloud client (HMAC-SHA256 request signing).
actor Tuya {
    private let keys: Keys
    private var token: String?
    private var expires = Date.distantPast

    init(keys: Keys) { self.keys = keys }

    private var host: String {
        switch keys.apiRegion ?? "eu" {
        case "us": return "openapi.tuyaus.com"
        case "cn": return "openapi.tuyacn.com"
        case "in": return "openapi.tuyain.com"
        default: return "openapi.tuyaeu.com"
        }
    }

    private func request(_ path: String, query: [String: String], token: String?) async throws -> Any {
        let sorted = query.sorted { $0.key < $1.key }
        var signedPath = path
        if !sorted.isEmpty {
            signedPath += "?" + sorted.map { "\($0.key)=\($0.value)" }.joined(separator: "&")
        }
        let time = String(Int64(Date().timeIntervalSince1970 * 1000))
        let emptyHash = SHA256.hash(data: Data()).map { String(format: "%02x", $0) }.joined()
        let payload = keys.apiKey + (token ?? "") + time + "GET\n" + emptyHash + "\n\n" + signedPath
        let key = SymmetricKey(data: Data(keys.apiSecret.utf8))
        let signature = HMAC<SHA256>.authenticationCode(for: Data(payload.utf8), using: key)
            .map { String(format: "%02X", $0) }.joined()

        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = path
        if !sorted.isEmpty {
            components.queryItems = sorted.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else { throw TuyaError(message: "URL") }
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.setValue(keys.apiKey, forHTTPHeaderField: "client_id")
        request.setValue(signature, forHTTPHeaderField: "sign")
        request.setValue(time, forHTTPHeaderField: "t")
        request.setValue("HMAC-SHA256", forHTTPHeaderField: "sign_method")
        if let token {
            request.setValue(token, forHTTPHeaderField: "access_token")
        }
        let (data, _) = try await URLSession.shared.data(for: request)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["success"] as? Bool == true, let result = json["result"] else {
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw TuyaError(message: json?["msg"] as? String ?? "Tuya")
        }
        return result
    }

    func get(_ path: String, query: [String: String] = [:]) async throws -> Any {
        if token == nil || Date() > expires {
            let result = try await request("/v1.0/token", query: ["grant_type": "1"], token: nil) as? [String: Any]
            guard let access = result?["access_token"] as? String else { throw TuyaError(message: "token") }
            token = access
            expires = Date().addingTimeInterval((result?["expire_time"] as? Double ?? 3600) - 60)
        }
        return try await request(path, query: query, token: token)
    }
}
