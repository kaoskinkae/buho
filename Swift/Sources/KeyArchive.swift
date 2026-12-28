import Foundation
import CryptoKit
import CommonCrypto

/// Portable, password-encrypted Tuya settings. Never includes the web session or Link identity.
enum KeyArchive {
    private static let magic = Data("BuhoKeys1".utf8)
    private static func derive(_ password: String, salt: Data) throws -> SymmetricKey {
        var bytes = [UInt8](repeating: 0, count: 32)
        let result = password.withCString { text in
            salt.withUnsafeBytes { raw in
                CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), text, password.utf8.count,
                    raw.bindMemory(to: UInt8.self).baseAddress, salt.count,
                    CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 600_000, &bytes, 32)
            }
        }
        guard result == kCCSuccess else { throw CocoaError(.fileWriteUnknown) }
        return SymmetricKey(data: bytes)
    }

    static func pack(_ keys: Keys, password: String) throws -> Data {
        guard password.count >= 12 else { throw CocoaError(.fileWriteInvalidFileName) }
        let salt = SymmetricKey(size: .bits128).withUnsafeBytes { Data($0) }
        let key = try derive(password, salt: salt)
        let payload = try AES.GCM.seal(JSONEncoder().encode(keys), using: key, authenticating: magic)
        guard let combined = payload.combined else { throw CocoaError(.fileWriteUnknown) }
        return magic + salt + combined
    }

    static func unpack(_ data: Data, password: String) throws -> Keys {
        guard data.starts(with: magic), data.count > magic.count + 44, data.count < 65536 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let key = try derive(password, salt: Data(data.dropFirst(magic.count).prefix(16)))
        let box = try AES.GCM.SealedBox(combined: data.dropFirst(magic.count + 16))
        let plain = try AES.GCM.open(box, using: key, authenticating: magic)
        let keys = try JSONDecoder().decode(Keys.self, from: plain)
        guard !keys.apiKey.isEmpty, !keys.apiSecret.isEmpty, (60...86400).contains(keys.segundos ?? 150)
            else { throw CocoaError(.fileReadCorruptFile) }
        return keys
    }
}
