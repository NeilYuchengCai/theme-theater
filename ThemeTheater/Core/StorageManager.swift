import Foundation
import CryptoKit

enum StorageError: Error {
    case directoryMissing
    case keyMissing
}

/// All persistent state lives inside the app sandbox, encrypted at rest.
/// Decrypted bytes exist only in memory for the minimum time needed.
final class StorageManager {

    static let shared = StorageManager()
    private let crypto = CryptoManager.shared
    private let fm = FileManager.default

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private init() { createDirectories() }

    // MARK: - Directories

    private var root: URL {
        let paths = fm.urls(for: .documentDirectory, in: .userDomainMask)
        return paths[0].appendingPathComponent("vault", isDirectory: true)
    }
    private var mediaDir: URL { root.appendingPathComponent("media", isDirectory: true) }
    private var indexDir: URL { root.appendingPathComponent("index", isDirectory: true) }
    private var tmpDir: URL { root.appendingPathComponent("tmp", isDirectory: true) }

    private func createDirectories() {
        for url in [root, mediaDir, indexDir, tmpDir] {
            try? fm.createDirectory(at: url, withIntermediateDirectories: true)
            var attributes = [FileAttributeKey: Any]()
            attributes[.protectionKey] = FileProtectionType.completeUnlessOpen
            try? fm.setAttributes(attributes, ofItemAtPath: url.path)
        }
    }

    func mediaURL(for fileName: String) -> URL { mediaDir.appendingPathComponent(fileName) }
    func tempURL(for name: String) -> URL { tmpDir.appendingPathComponent(name) }

    // MARK: - Generic encrypted Codable store

    private func indexURL(_ name: String) -> URL { indexDir.appendingPathComponent("\(name).idx") }

    func saveCodable<T: Codable>(_ value: T, as name: String, albumID: String? = nil) throws {
        let key: SymmetricKey
        if let aid = albumID {
            key = try crypto.albumKey(for: aid) ?? crypto.masterKey()
        } else {
            key = try crypto.masterKey()
        }
        let plain = try encoder.encode(value)
        let sealed = try crypto.seal(plain, using: key)
        try sealed.write(to: indexURL(name), options: .atomic)
    }

    func loadCodable<T: Codable>(_ type: T.Type, name: String, albumID: String? = nil) throws -> T? {
        let url = indexURL(name)
        guard fm.fileExists(atPath: url.path) else { return nil }
        let key: SymmetricKey
        if let aid = albumID {
            key = try crypto.albumKey(for: aid, create: false) ?? crypto.masterKey()
        } else {
            key = try crypto.masterKey()
        }
        let sealed = try Data(contentsOf: url)
        let plain = try crypto.open(sealed, using: key)
        return try decoder.decode(type, from: plain)
    }

    func deleteIndex(_ name: String) {
        try? fm.removeItem(at: indexURL(name))
    }

    // MARK: - Media file helpers

    func encryptedMediaURL(for asset: MediaAsset) -> URL { mediaURL(for: asset.encryptedFileName) }
    func encryptedThumbURL(for asset: MediaAsset) -> URL? {
        guard let n = asset.thumbFileName else { return nil }
        return mediaURL(for: n)
    }

    /// Decrypts a media file into a short-lived temp file. Callers must delete it.
    func temporaryPlainURL(for asset: MediaAsset) throws -> URL {
        guard let key = try crypto.albumKey(for: asset.albumID, create: false) else { throw StorageError.keyMissing }
        let out = tempURL(for: "play-\(asset.id)-\(UUID().uuidString).tmp")
        try crypto.decryptFile(at: encryptedMediaURL(for: asset), to: out, key: key)
        return out
    }

    func temporaryPlainThumb(for asset: MediaAsset) throws -> Data? {
        guard let key = try crypto.albumKey(for: asset.albumID, create: false),
              let u = encryptedThumbURL(for: asset), fm.fileExists(atPath: u.path) else { return nil }
        return try crypto.open(Data(contentsOf: u), using: key)
    }

    func secureDelete(asset: MediaAsset) {
        if let t = encryptedThumbURL(for: asset) { crypto.secureWipe(t) }
        crypto.secureWipe(encryptedMediaURL(for: asset))
    }

    func purgeTempDirectory() {
        guard let items = try? fm.contentsOfDirectory(at: tmpDir, includingPropertiesForKeys: nil) else { return }
        for item in items { crypto.secureWipe(item) }
    }
}
