import Foundation
import Photos
import SwiftUI

@MainActor final class CleanupStore: ObservableObject {
    enum Page: Equatable { case home, permission, analysis, sort, summary, done, results, settings }

    @Published var page: Page = .home
    @Published var photos: [ScreenshotItem] = []
    @Published var engine = SelectionEngine(ids: [])
    @Published var progress: Double = 0
    @Published var isScanning = false
    @Published var isDeleting = false
    @Published var hasCompletedDeletion = false
    @Published var lastError: String?
    @Published var showDeleteConfirmation = false
    @Published var showPreview = false
    @Published var previousPage: Page = .home
    @Published var accessStatus: PHAuthorizationStatus = .notDetermined

    @Published private var protectionByID: [String: CaptureProtection] = [:]
    private var reviewedIDs: Set<String> = []
    private var scanID = UUID()
    private let service = PhotoLibraryService()
    private let protection = ScreenshotProtection()

    init() {
        accessStatus = service.currentPermission()
    }

    var hasAccess: Bool { accessStatus == .authorized || accessStatus == .limited }
    var currentItem: ScreenshotItem? {
        guard let id = engine.currentID else { return nil }
        return photos.first { $0.id == id }
    }
    var deletionItems: [ScreenshotItem] {
        let ids = Set(engine.deletionIDs)
        return photos.filter {
            ids.contains($0.id) &&
                protectionStatus(for: $0.id).canQueueDeletion(manuallyReviewed: reviewedIDs.contains($0.id))
        }
    }
    var keptItems: [ScreenshotItem] {
        let ids = Set(engine.retainedIDs)
        return photos.filter { ids.contains($0.id) }
    }
    var totalEstimate: Int64 { photos.reduce(0) { $0 + $1.estimatedBytes } }
    var deletionEstimate: Int64 { deletionItems.reduce(0) { $0 + $1.estimatedBytes } }
    var keptEstimate: Int64 { keptItems.reduce(0) { $0 + $1.estimatedBytes } }

    func begin() {
        lastError = nil
        if hasAccess { Task { await scan() } }
        else { page = .permission }
    }

    func requestAccess() {
        Task {
            accessStatus = await service.requestPermission()
            if hasAccess { await scan() }
            else { lastError = "L’accès à vos captures est nécessaire pour effectuer le tri." }
        }
    }

    func scan() async {
        guard !isScanning, hasAccess else {
            if !hasAccess { page = .permission }
            return
        }
        lastError = nil
        page = .analysis
        progress = 0
        isScanning = true
        photos = []
        scanID = UUID()
        protectionByID = [:]
        reviewedIDs = []
        defer { isScanning = false }
        do {
            // Fetching PhotoKit records can take time on a large library. Do not
            // block the SwiftUI main actor while Photos enumerates its assets.
            let found = try await Task.detached(priority: .userInitiated) {
                try PhotoLibraryService().screenshots()
            }.value
            var indexed: [ScreenshotItem] = []
            indexed.reserveCapacity(found.count)
            let step = max(1, found.count / 32)
            for (index, item) in found.enumerated() {
                indexed.append(item)
                if (index + 1) % step == 0 || index == found.count - 1 {
                    photos = indexed
                    progress = Double(index + 1) / Double(max(1, found.count))
                    await Task.yield()
                }
            }
            photos = indexed
            engine.reset(ids: indexed.map(\.id))
            progress = 1
            page = indexed.isEmpty ? .home : .sort
        } catch {
            lastError = error.localizedDescription
            page = .permission
        }
    }

    func protectionStatus(for id: String) -> CaptureProtection {
        protectionByID[id] ?? .pending
    }

    func classifyIfNeeded(_ item: ScreenshotItem) async {
        guard protectionStatus(for: item.id) == .pending, currentItem?.id == item.id else { return }
        let session = scanID
        let result = await protection.classify(asset: item.asset)
        guard !Task.isCancelled, session == scanID, currentItem?.id == item.id else { return }
        protectionByID[item.id] = result
    }

    func select(_ choice: CleanupChoice, id: String, manuallyReviewed: Bool = false) {
        guard page == .sort, currentItem?.id == id else { return }
        if choice == .delete {
            guard protectionStatus(for: id).canQueueDeletion(manuallyReviewed: manuallyReviewed) else { return }
            if manuallyReviewed { reviewedIDs.insert(id) }
        }
        engine.decide(choice, identifier: id)
        if engine.isComplete { page = .summary }
    }
    func undo() {
        if page == .summary { page = .sort }
        if let action = engine.undo() { reviewedIDs.remove(action.identifier) }
    }

    func executeDeletion() {
        guard page == .summary, showDeleteConfirmation, !isDeleting else { return }
        showDeleteConfirmation = false
        let toDelete = deletionItems
        if toDelete.isEmpty { hasCompletedDeletion = false; page = .done; return }
        isDeleting = true
        lastError = nil
        Task {
            defer { isDeleting = false }
            do {
                try await service.delete(toDelete)
                hasCompletedDeletion = true
                page = .done
            } catch {
                hasCompletedDeletion = false
                lastError = error.localizedDescription
                page = .summary
            }
        }
    }

    func finish() { page = .home; Task { await refreshStats() } }
    func refreshStats() async {
        accessStatus = service.currentPermission()
        guard hasAccess else { photos = []; return }
        guard page == .home, !isScanning else { return }
        do {
            let current = try await Task.detached(priority: .utility) {
                try PhotoLibraryService().screenshots()
            }.value
            // Ignore an old background refresh after the user started sorting.
            if page == .home && !isScanning { photos = current }
        } catch {
            if page == .home { lastError = error.localizedDescription }
        }
    }
    func showSettings() { previousPage = page; page = .settings }
    func leaveSettings() { page = previousPage }
}
