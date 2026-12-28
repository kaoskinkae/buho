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
        return Release(number: number, url: url, digest: digest)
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
