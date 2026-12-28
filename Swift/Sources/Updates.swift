import Foundation

/// Looks at version.txt in the repository; installing is up to the user.
enum Updates {
    static let version = 11
    static let download = URL(string: "https://github.com/kaoskinkae/buho/releases/latest")!

    static func newer() async -> String? {
        let url = URL(string: "https://raw.githubusercontent.com/kaoskinkae/buho/main/version.txt")!
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
              let number = Int(text.dropFirst()), number > version else { return nil }
        return text
    }
}
