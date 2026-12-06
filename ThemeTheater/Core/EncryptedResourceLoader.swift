import Foundation
import AVFoundation
import CryptoKit

/// Streams decrypted video bytes directly into AVFoundation without ever
/// writing plaintext to disk. The custom scheme routes requests here; each
/// request is satisfied by decrypting only the requested AES-GCM chunks.
final class EncryptedResourceLoader: NSObject, AVAssetResourceLoaderDelegate {

    static let scheme = "tijianenc"
    private static var assocKey: UInt8 = 0

    private let crypto = CryptoManager.shared
    private let encURL: URL
    private let key: SymmetricKey
    private let plainLength: Int

    init?(asset: MediaAsset) {
        guard let key = try? CryptoManager.shared.albumKey(for: asset.albumID, create: false),
              let meta = try? CryptoManager.shared.metadata(
                for: StorageManager.shared.mediaURL(for: asset.encryptedFileName)
              ) else { return nil }
        self.key = key
        self.encURL = StorageManager.shared.mediaURL(for: asset.encryptedFileName)
        self.plainLength = Int(meta.plainLength)
        super.init()
    }

    static func url(for asset: MediaAsset) -> URL {
        var c = URLComponents()
        c.scheme = scheme
        c.host = asset.id
        c.queryItems = [URLQueryItem(name: "album", value: asset.albumID)]
        return c.url!
    }

    static func playerItem(for asset: MediaAsset) -> AVPlayerItem? {
        let url = url(for: asset)
        let urlAsset = AVURLAsset(url: url)
        guard let loader = EncryptedResourceLoader(asset: asset) else { return nil }
        urlAsset.resourceLoader.setDelegate(loader, queue: DispatchQueue(label: "enc.loader.\(asset.id)"))
        let item = AVPlayerItem(asset: urlAsset)
        objc_setAssociatedObject(item, &EncryptedResourceLoader.assocKey, loader, .OBJC_ASSOCIATION_RETAIN)
        return item
    }

    func resourceLoader(
        _ resourceLoader: AVAssetResourceLoader,
        shouldWaitForLoadingOfRequestedResource loadingRequest: AVAssetResourceLoadingRequest
    ) -> Bool {
        guard let url = loadingRequest.request.url, url.scheme == Self.scheme else { return false }

        if let info = loadingRequest.contentInformationRequest {
            info.isByteRangeAccessSupported = true
            info.contentLength = Int64(plainLength)
            info.contentType = "public.mp4"
        }

        if let data = loadingRequest.dataRequest {
            let offset = Int(data.requestedOffset)
            let length: Int
            if data.requestsAllDataToEndOfResource {
                length = plainLength - offset
            } else {
                length = Int(data.requestedLength)
            }
            if length <= 0 || offset < 0 || offset >= plainLength {
                loadingRequest.finishLoading()
                return true
            }
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let clear = try self.crypto.decryptRange(
                        of: self.encURL, offset: offset, length: length, key: self.key
                    )
                    data.respond(with: clear)
                    loadingRequest.finishLoading()
                } catch {
                    loadingRequest.finishLoading(with: error)
                }
            }
            return true
        }
        loadingRequest.finishLoading()
        return true
    }

    func resourceLoader(
        _ resourceLoader: AVAssetResourceLoader,
        didCancel loadingRequest: AVAssetResourceLoadingRequest
    ) {}
}
