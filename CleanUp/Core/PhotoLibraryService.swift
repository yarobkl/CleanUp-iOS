import AVFoundation
import Foundation
import Photos
import UIKit

struct MediaItem: Identifiable {
    let asset: PHAsset
    let category: MediaCategory
    let bytes: Int64
    var reference: PHAsset? = nil
    var id: String { asset.localIdentifier }
    var date: Date? { asset.creationDate }
}

enum LibraryFailure: LocalizedError {
    case noPermission, photoChangeFailed, selectionChanged

    var errorDescription: String? {
        switch self {
        case .noPermission: "Autorisez l’accès aux photos dans Réglages."
        case .photoChangeFailed: "La suppression n’a pas été confirmée par Photos."
        case .selectionChanged: "La photothèque a changé. Relancez le tri avant de supprimer."
        }
    }
}

/// All indexing uses public APIs and local media only; no personal media is uploaded, copied or persisted.
struct PhotoLibraryService {
    func currentPermission() -> PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    private func checkPermission() throws {
        let status = currentPermission()
        guard status == .authorized || status == .limited else { throw LibraryFailure.noPermission }
    }

    func requestPermission() async -> PHAuthorizationStatus {
        await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }

    func catalog(_ category: MediaCategory) async throws -> [MediaItem] {
        try checkPermission()
        let candidates: [MediaItem]
        switch category {
        case .screenshots: candidates = screenshots()
        case .similar: candidates = try similarPhotos()
        case .largeVideos: candidates = try await largeVideos()
        }
        try checkPermission()
        var ids = Set<String>()
        return candidates.filter { ids.insert($0.id).inserted }
    }

    private func estimatedImageBytes(_ asset: PHAsset) -> Int64 {
        // PhotoKit does not expose a public byte size on PHAsset.
        max(70_000, min(15_000_000, Int64(asset.pixelWidth) * Int64(asset.pixelHeight) / 3))
    }

    private func screenshots() -> [MediaItem] {
        let album = PHAssetCollection.fetchAssetCollections(with: .smartAlbum,
            subtype: .smartAlbumScreenshots, options: nil)
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        var result: [MediaItem] = []
        func appendScreenshot(_ asset: PHAsset) {
            guard asset.mediaType == .image else { return }
            result.append(MediaItem(asset: asset, category: .screenshots, bytes: estimatedImageBytes(asset)))
        }
        if currentPermission() == .authorized, let screenshotsAlbum = album.firstObject {
            PHAsset.fetchAssets(in: screenshotsAlbum, options: options).enumerateObjects { asset, _, _ in
                appendScreenshot(asset)
            }
        }
        if currentPermission() == .limited || result.isEmpty {
            PHAsset.fetchAssets(with: .image, options: options).enumerateObjects { asset, _, _ in
                if asset.mediaSubtypes.contains(.photoScreenshot) { appendScreenshot(asset) }
            }
        }
        return result
    }

    private func similarPhotos() throws -> [MediaItem] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let images = PHAsset.fetchAssets(with: .image, options: options)
        var recent: [PHAsset] = []
        images.enumerateObjects { asset, _, stop in
            guard asset.creationDate != nil, asset.pixelWidth > 0, asset.pixelHeight > 0,
                  !asset.mediaSubtypes.contains(.photoScreenshot), !asset.mediaSubtypes.contains(.photoLive),
                  !asset.representsBurst else { return }
            recent.append(asset)
            if recent.count == MediaRules.maxSimilarityPhotos { stop.pointee = true }
        }
        guard recent.count > 1 else { return [] }
        var used = Set<String>()
        var unavailable = Set<String>()
        var cached: [String: MediaRules.Fingerprint] = [:]
        func fingerprint(_ asset: PHAsset) -> MediaRules.Fingerprint? {
            let id = asset.localIdentifier
            if let value = cached[id] { return value }
            if unavailable.contains(id) { return nil }
            guard let value = photoFingerprint(asset) else { unavailable.insert(id); return nil }
            cached[id] = value
            return value
        }

        var result: [MediaItem] = []
        for i in 0..<(recent.count - 1) {
            try Task.checkCancellation()
            let left = recent[i]
            guard !used.contains(left.localIdentifier), let leftDate = left.creationDate else { continue }
            for j in (i + 1)..<min(recent.count, i + 5) {
                let right = recent[j]
                guard let rightDate = right.creationDate else { continue }
                let seconds = leftDate.timeIntervalSince(rightDate)
                guard seconds <= MediaRules.similarityTimeWindow else { break }
                guard left.localIdentifier != right.localIdentifier, !used.contains(right.localIdentifier),
                      !(left.isFavorite && right.isFavorite) else { continue }
                let ratio = (Double(left.pixelWidth) / Double(left.pixelHeight)) /
                    (Double(right.pixelWidth) / Double(right.pixelHeight))
                guard abs(ratio - 1) <= 0.035,
                      let a = fingerprint(left), let b = fingerprint(right),
                      a.closelyMatches(b, secondsApart: seconds, dimensionsRatio: ratio) else { continue }
                let reference = right.isFavorite ? right : left
                let candidate = right.isFavorite ? left : right
                used.insert(left.localIdentifier)
                used.insert(right.localIdentifier)
                result.append(MediaItem(asset: candidate, category: .similar,
                                        bytes: estimatedImageBytes(candidate), reference: reference))
                break
            }
        }
        return result
    }

    private func photoFingerprint(_ asset: PHAsset) -> MediaRules.Fingerprint? {
        let options = PHImageRequestOptions()
        options.isSynchronous = true
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .exact
        options.isNetworkAccessAllowed = false
        var sample: UIImage?
        PHImageManager.default().requestImage(for: asset, targetSize: CGSize(width: 128, height: 128),
                                              contentMode: .aspectFit, options: options) { image, info in
            guard info?[PHImageErrorKey] == nil, info?[PHImageResultIsDegradedKey] as? Bool != true else { return }
            sample = image
        }
        guard let sample else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: CGSize(width: 9, height: 8), format: format).image { _ in
            sample.draw(in: CGRect(x: 0, y: 0, width: 9, height: 8))
        }
        guard let cgImage = image.cgImage else { return nil }
        var pixels = [UInt8](repeating: 0, count: 9 * 8 * 4)
        return pixels.withUnsafeMutableBytes { raw -> MediaRules.Fingerprint? in
            guard let base = raw.baseAddress,
                  let context = CGContext(data: base, width: 9, height: 8, bitsPerComponent: 8, bytesPerRow: 36,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue |
                                              CGBitmapInfo.byteOrder32Big.rawValue) else { return nil }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: 9, height: 8))
            let channels = raw.bindMemory(to: UInt8.self)
            var colors = [UInt8]()
            colors.reserveCapacity(72 * 3)
            for pixel in 0..<72 {
                let offset: Int = pixel * 4
                colors.append(channels[offset])
                colors.append(channels[offset + 1])
                colors.append(channels[offset + 2])
            }
            return MediaRules.Fingerprint(colors)
        }
    }

    private func largeVideos() async throws -> [MediaItem] {
        let videos = PHAsset.fetchAssets(with: .video, options: nil)
        var result: [MediaItem] = []
        for offset in 0..<videos.count {
            try Task.checkCancellation()
            let asset = videos.object(at: offset)
            guard asset.duration.isFinite, asset.duration > 0,
                  let localVideo = await localVideoAsset(for: asset),
                  let urlAsset = localVideo as? AVURLAsset, urlAsset.url.isFileURL,
                  let values = try? urlAsset.url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
                  values.isRegularFile == true, let size = values.fileSize,
                  MediaRules.isLargeVideo(byteCount: Int64(size)) else { continue }
            result.append(MediaItem(asset: asset, category: .largeVideos, bytes: Int64(size)))
        }
        return result.sorted { $0.bytes == $1.bytes ? $0.id < $1.id : $0.bytes > $1.bytes }
    }

    func localVideoAsset(for asset: PHAsset) async -> AVAsset? {
        guard asset.mediaType == .video else { return nil }
        let options = PHVideoRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = false
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { video, _, info in
                guard info?[PHImageErrorKey] == nil, info?[PHImageCancelledKey] as? Bool != true else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: video)
            }
        }
    }

    func delete(_ items: [MediaItem]) async throws {
        guard !items.isEmpty else { return }
        try checkPermission()
        let ids = Set(items.map(\.id))
        let references = Set(items.compactMap { $0.reference?.localIdentifier })
        guard ids.isDisjoint(with: references) else { throw LibraryFailure.selectionChanged }
        let current = PHAsset.fetchAssets(withLocalIdentifiers: Array(ids.union(references)), options: nil)
        var found: [String: PHAsset] = [:]
        current.enumerateObjects { asset, _, _ in found[asset.localIdentifier] = asset }
        let assets = ids.compactMap { found[$0] }
        let unchanged = items.allSatisfy { item in
            guard let asset = found[item.id],
                  asset.modificationDate == item.asset.modificationDate else { return false }
            guard let reference = item.reference else { return true }
            guard let currentReference = found[reference.localIdentifier] else { return false }
            return currentReference.modificationDate == reference.modificationDate
        }
        // Fail closed on permission changes, vanished references or new favorites.
        guard unchanged, assets.count == ids.count, references.allSatisfy({ found[$0] != nil }),
              assets.allSatisfy({ !$0.isFavorite }) else { throw LibraryFailure.selectionChanged }
        let payload = NSArray(array: assets)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.deleteAssets(payload)
            }, completionHandler: { success, error in
                if success { continuation.resume() }
                else { continuation.resume(throwing: error ?? LibraryFailure.photoChangeFailed) }
            })
        }
    }
}

/// Generates responsive thumbnails without making full-size copies.
@MainActor final class MediaImageLoader: ObservableObject {
    @Published var image: UIImage?
    @Published var isUnavailable = false
    @Published private(set) var hasReviewImage = false
    private var requestID: PHImageRequestID = PHInvalidImageRequestID
    private var generation = UUID()
    private let manager = PHCachingImageManager()

    func load(asset: PHAsset, size: CGSize = CGSize(width: 1100, height: 1400)) {
        cancel()
        let token = generation
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = false
        requestID = manager.requestImage(for: asset, targetSize: size,
                                         contentMode: .aspectFit, options: options) { [weak self] image, info in
            guard info?[PHImageCancelledKey] as? Bool != true else { return }
            let degraded = info?[PHImageResultIsDegradedKey] as? Bool == true
            Task { @MainActor [weak self] in
                guard let self, self.generation == token else { return }
                if let image {
                    // A thumbnail alone is not enough for the mandatory comparison.
                    if !self.hasReviewImage || !degraded { self.image = image }
                    if !degraded { self.hasReviewImage = true }
                }
                if image == nil, !degraded, self.image == nil { self.isUnavailable = true }
            }
        }
    }
    func cancel() {
        generation = UUID()
        if requestID != PHInvalidImageRequestID { manager.cancelImageRequest(requestID) }
        requestID = PHInvalidImageRequestID
        image = nil
        isUnavailable = false
        hasReviewImage = false
    }
}
