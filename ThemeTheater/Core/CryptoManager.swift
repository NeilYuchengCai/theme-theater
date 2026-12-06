import Foundation
import CryptoKit

enum CryptoError: Error {
    case invalidHeader
    case unsupportedVersion
    case decryptionFailed
    case ioFailed
    case missingKey
}

/// Streaming, chunked AES-256-GCM encryption.
///
/// On-disk format (all integers little-endian unless noted):
///   magic     4 bytes   = "TJEN"
///   version   1 byte    = 1
///   nonceBase 12 bytes
///   chunkSize 4 bytes   (UInt32)
///   plainLen  8 bytes   (UInt64)
///   chunks...  ciphertext || 16-byte GCM tag
///
/// Each chunk is sealed independently with AES-256-GCM. Nonce for chunk i is
/// nonceBase with its last 4 bytes XOR'd with big-endian(i). This gives
/// random access decryption (needed by the AVAssetResourceLoader) while
/// reusing a single symmetric key per album.
final class CryptoManager {

    static let shared = CryptoManager()
    private let keychain = KeychainManager.shared

    private let magic: [UInt8] = [0x54, 0x4A, 0x45, 0x4E] // "TJEN"
    private let version: UInt8 = 1
    private let nonceBaseLength = 12
    private let tagLength = 16
    private let headerLength = 4 + 1 + 12 + 4 + 8
    let defaultChunkSize: UInt32 = 1024 * 1024 // 1 MiB

    private init() {}

    // MARK: - Key hierarchy

    /// Master key, generated once and kept non-migratable in the Keychain.
    func masterKey() throws -> SymmetricKey {
        let tag = "master.key"
        if let d = try keychain.load(tag), d.count == 32 {
            return SymmetricKey(data: d)
        }
        let key = SymmetricKey(size: .bits256)
        try keychain.save(key.withUnsafeBytes { Data($0) }, for: tag)
        return key
    }

    /// Per-album data key. Deleting this key crypto-shreds the entire album.
    func albumKey(for albumID: String, create: Bool = true) throws -> SymmetricKey? {
        let tag = "album.key.\(albumID)"
        if let d = try keychain.load(tag), d.count == 32 {
            return SymmetricKey(data: d)
        }
        guard create else { return nil }
        let key = SymmetricKey(size: .bits256)
        try keychain.save(key.withUnsafeBytes { Data($0) }, for: tag)
        return key
    }

    func destroyAlbumKey(_ albumID: String) throws {
        try keychain.delete("album.key.\(albumID)")
    }

    /// Wraps an album key with the master key (for backup/export of the key blob).
    func wrapAlbumKey(_ albumID: String) throws -> Data? {
        guard let album = try albumKey(for: albumID, create: false),
              let masterData = try keychain.load("master.key") else { return nil }
        let master = SymmetricKey(data: masterData)
        let albumData = album.withUnsafeBytes { Data($0) }
        let box = try AES.GCM.seal(albumData, using: master)
        return box.combined
    }

    // MARK: - Nonce derivation

    private func nonce(for index: UInt32, base: Data) throws -> AES.GCM.Nonce {
        guard base.count == nonceBaseLength else { throw CryptoError.invalidHeader }
        var bytes = [UInt8](base)
        let be = [
            UInt8((index >> 24) & 0xFF), UInt8((index >> 16) & 0xFF),
            UInt8((index >> 8) & 0xFF), UInt8(index & 0xFF),
        ]
        for i in 0..<4 { bytes[8 + i] ^= be[i] }
        return try AES.GCM.Nonce(data: Data(bytes))
    }

    // MARK: - Header

    private struct Header {
        let nonceBase: Data
        let chunkSize: UInt32
        let plainLength: UInt64
    }

    private func readHeader(_ handle: FileHandle) throws -> Header {
        guard let data = try handle.read(upToCount: headerLength), data.count == headerLength else {
            throw CryptoError.invalidHeader
        }
        let b = [UInt8](data)
        guard Array(b[0..<4]) == magic else { throw CryptoError.invalidHeader }
        guard b[4] == version else { throw CryptoError.unsupportedVersion }
        let nonceBase = data[5..<17]
        let chunkSize = UInt32(b[17]) | (UInt32(b[18]) << 8) | (UInt32(b[19]) << 16) | (UInt32(b[20]) << 24)
        var pl: UInt64 = 0
        for i in 0..<8 { pl |= UInt64(b[21 + i]) << UInt64(8 * i) }
        return Header(nonceBase: Data(nonceBase), chunkSize: chunkSize, plainLength: pl)
    }

    private func makeHeader(nonceBase: Data, chunkSize: UInt32, plainLength: UInt64) -> Data {
        var d = Data()
        d.append(contentsOf: magic)
        d.append(version)
        d.append(nonceBase)
        for i in 0..<4 { d.append(UInt8((chunkSize >> UInt32(8 * i)) & 0xFF)) }
        for i in 0..<8 { d.append(UInt8((plainLength >> UInt64(8 * i)) & 0xFF)) }
        return d
    }

    // MARK: - Streaming encrypt

    func encryptFile(at source: URL, to destination: URL, key: SymmetricKey) throws {
        let attrs = try FileManager.default.attributesOfItem(atPath: source.path)
        let plainLength = UInt64(attrs[.size] as? Int ?? 0)
        let nonceBase = Data((0..<nonceBaseLength).map { _ in UInt8.random(in: 0...255) })
        let chunkSize = defaultChunkSize

        FileManager.default.createFile(atPath: destination.path, contents: nil)
        let src = try FileHandle(forReadingFrom: source)
        defer { try? src.close() }
        let dst = try FileHandle(forWritingTo: destination)
        defer { try? dst.close() }

        try dst.write(contentsOf: makeHeader(nonceBase: nonceBase, chunkSize: chunkSize, plainLength: plainLength))

        var index: UInt32 = 0
        while true {
            guard let chunk = try src.read(upToCount: Int(chunkSize)), !chunk.isEmpty else { break }
            let n = try nonce(for: index, base: nonceBase)
            let sealed = try AES.GCM.seal(chunk, using: key, nonce: n)
            var out = Data()
            out.append(sealed.ciphertext)
            out.append(sealed.tag)
            try dst.write(contentsOf: out)
            index &+= 1
        }
        try dst.synchronize()

        // Best-effort secure overwrite of source after successful encryption.
        secureWipe(source)
    }

    // MARK: - Streaming decrypt to file (temporary playback only)

    func decryptFile(at source: URL, to destination: URL, key: SymmetricKey) throws {
        let src = try FileHandle(forReadingFrom: source)
        defer { try? src.close() }
        let h = try readHeader(src)

        FileManager.default.createFile(atPath: destination.path, contents: nil)
        let dst = try FileHandle(forWritingTo: destination)
        defer { try? dst.close() }

        var index: UInt32 = 0
        var remaining = h.plainLength
        while remaining > 0 {
            let expected = Int(min(UInt64(h.chunkSize), remaining))
            guard let stored = try src.read(upToCount: expected + tagLength), stored.count >= tagLength else {
                throw CryptoError.decryptionFailed
            }
            let ciphertext = stored.dropLast(tagLength)
            let tag = stored.suffix(tagLength)
            let n = try nonce(for: index, base: h.nonceBase)
            let box = try AES.GCM.SealedBox(nonce: n, ciphertext: ciphertext, tag: tag)
            let plain = try AES.GCM.open(box, using: key)
            try dst.write(contentsOf: plain)
            remaining -= UInt64(plain.count)
            index &+= 1
        }
        try dst.synchronize()
    }

    // MARK: - Random-access decrypt (AVAssetResourceLoader)

    func metadata(for url: URL) throws -> (chunkSize: UInt32, plainLength: UInt64, nonceBase: Data) {
        let h = try FileHandle(forReadingFrom: url)
        defer { try? h.close() }
        let header = try readHeader(h)
        return (header.chunkSize, header.plainLength, header.nonceBase)
    }

    func decryptRange(of url: URL, offset: Int, length: Int, key: SymmetricKey) throws -> Data {
        let h = try FileHandle(forReadingFrom: url)
        defer { try? h.close() }
        let header = try readHeader(h)

        guard offset >= 0, length > 0,
              UInt64(offset) < header.plainLength else { return Data() }
        let end = min(UInt64(offset + length), header.plainLength)

        let firstChunk = UInt32(offset / Int(header.chunkSize))
        let lastChunk = UInt32((end - 1) / UInt64(header.chunkSize))

        var result = Data()
        for i in firstChunk...lastChunk {
            let chunkStart = UInt64(i) * UInt64(header.chunkSize)
            let storedOffset = Int(headerLength) + Int(chunkStart) + Int(i) * tagLength
            try h.seek(toOffset: UInt64(storedOffset))
            let chunkPlainLen = min(UInt64(header.chunkSize), header.plainLength - chunkStart)
            guard let stored = try h.read(upToCount: Int(chunkPlainLen) + tagLength), stored.count >= tagLength else {
                throw CryptoError.decryptionFailed
            }
            let n = try nonce(for: i, base: header.nonceBase)
            let box = try AES.GCM.SealedBox(
                nonce: n, ciphertext: stored.dropLast(tagLength), tag: stored.suffix(tagLength)
            )
            let plain = try AES.GCM.open(box, using: key)

            let absStart = UInt64(offset)
            let absEnd = end
            let thisStart = chunkStart
            let thisEnd = chunkStart + UInt64(plain.count)
            let lo = max(absStart, thisStart)
            let hi = min(absEnd, thisEnd)
            if lo < hi {
                let from = Int(lo - thisStart)
                let count = Int(hi - lo)
                result.append(plain[from..<(from + count)])
            }
        }
        return result
    }

    // MARK: - Small blobs (metadata, thumbnails, reports, signatures)

    func seal(_ plaintext: Data, using key: SymmetricKey) throws -> Data {
        let box = try AES.GCM.seal(plaintext, using: key)
        return box.combined ?? Data()
    }

    func open(_ sealed: Data, using key: SymmetricKey) throws -> Data {
        let box = try AES.GCM.SealedBox(combined: sealed)
        return try AES.GCM.open(box, using: key)
    }

    // MARK: - Secure wipe

    /// Overwrites a file with random bytes, then fsyncs, then removes it.
    /// On APFS this is best-effort (copy-on-write), but combined with
    /// crypto-shredding (key deletion) plaintext is unrecoverable.
    func secureWipe(_ url: URL) {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        guard let handle = try? FileHandle(forWritingTo: url) else { return }
        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        let size = attrs?[.size] as? Int ?? 0
        let passes = 3
        for _ in 0..<passes {
            try? handle.seek(toOffset: 0)
            var remaining = size
            while remaining > 0 {
                let n = min(remaining, 1 << 20)
                var buf = [UInt8](repeating: 0, count: n)
                let result = buf.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, n, $0.baseAddress!) }
                if result != errSecSuccess { break }
                try? handle.write(contentsOf: Data(buf))
                remaining -= n
            }
            try? handle.synchronize()
        }
        try? handle.close()
        try? FileManager.default.removeItem(at: url)
    }
}
