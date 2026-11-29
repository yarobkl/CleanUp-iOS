import Foundation
import Photos
import UIKit

struct ScreenshotItem: Identifiable {
    let asset: PHAsset
    let estimatedBytes: Int64
    var id: String { asset.localIdentifier }
    var date: Date? { asset.creationDate }
}

enum LibraryFailure: LocalizedError {
    case noPermission
    case photoChangeFailed

    var errorDescription: String? {
        switch self {
        case .noPermission: return "Autorisez l’accès aux photos dans Réglages."
        case .photoChangeFailed: return "La suppression n’a pas été confirmée par Photos."
        }
    }
}

/// PhotoKit reads the system screenshots Smart Album. Images are never uploaded.
struct PhotoLibraryService {
    func currentPermission() -> PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    func requestPermission() async -> PHAuthorizationStatus {
        await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }

    func screenshots() throws -> [ScreenshotItem] {
        let status = currentPermission()
        guard status == .authorized || status == .limited else { throw LibraryFailure.noPermission }
        let album = PHAssetCollection.fetchAssetCollections(with: .smartAlbum,
            subtype: .smartAlbumScreenshots, options: nil)
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        var result: [ScreenshotItem] = []
        func appendScreenshot(_ asset: PHAsset) {
            guard asset.mediaType == .image else { return }
            // PhotoKit exposes no public byte-size property on PHAsset.
            // Estimated size is approximate and never presented as exact free space.
            let pixels = Int64(asset.pixelWidth) * Int64(asset.pixelHeight)
            let bytes = max(70_000, min(15_000_000, pixels / 3))
            result.append(ScreenshotItem(asset: asset, estimatedBytes: bytes))
        }
        if status == .authorized, let screenshotsAlbum = album.firstObject {
            PHAsset.fetchAssets(in: screenshotsAlbum, options: options).enumerateObjects { asset, _, _ in
                appendScreenshot(asset)
            }
        }
        if status == .limited || result.isEmpty {
            // Limited libraries can omit Smart Albums. Also recover if a full-access
            // Smart Album is empty but individual assets have the screenshot subtype.
            PHAsset.fetchAssets(with: .image, options: options).enumerateObjects { asset, _, _ in
                if asset.mediaSubtypes.contains(.photoScreenshot) { appendScreenshot(asset) }
            }
        }
        return result
    }

    func delete(_ items: [ScreenshotItem]) async throws {
        guard !items.isEmpty else { return }
        guard currentPermission() == .authorized || currentPermission() == .limited else {
            throw LibraryFailure.noPermission
        }
        let assets = NSArray(array: items.map(\.asset))
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.deleteAssets(assets)
            }, completionHandler: { success, error in
                if success { continuation.resume() }
                else { continuation.resume(throwing: error ?? LibraryFailure.photoChangeFailed) }
            })
        }
    }
}

/// Generates responsive thumbnails without making full-size copies.
@MainActor final class ScreenshotImageLoader: ObservableObject {
    @Published var image: UIImage?
    private var requestID: PHImageRequestID = PHInvalidImageRequestID
    private var generation = UUID()
    private let manager = PHCachingImageManager()

    func load(asset: PHAsset, size: CGSize = CGSize(width: 1100, height: 1400)) {
        cancel()
        let token = generation
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true // iCloud photos are fetched via Apple's Photos service only.
        requestID = manager.requestImage(for: asset, targetSize: size,
                                         contentMode: .aspectFit, options: options) { [weak self] image, info in
            // Ignore a callback from a previous swipe or a cancelled iCloud request.
            if info?[PHImageCancelledKey] as? Bool == true { return }
            Task { @MainActor [weak self] in
                guard let self, self.generation == token else { return }
                self.image = image
            }
        }
    }
    func cancel() {
        generation = UUID()
        if requestID != PHInvalidImageRequestID { manager.cancelImageRequest(requestID) }
        requestID = PHInvalidImageRequestID
        image = nil
    }
}
