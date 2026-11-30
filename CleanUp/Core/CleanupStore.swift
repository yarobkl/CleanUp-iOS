import Foundation
import Photos
import SwiftUI

@MainActor final class CleanupStore: ObservableObject {
    enum Page: Equatable { case home, permission, empty, sort, summary, done, results, settings }

    @Published var page: Page = .home
    @Published private(set) var category: MediaCategory = .screenshots
    @Published private(set) var pendingCategory: MediaCategory?
    @Published private(set) var counts: [MediaCategory: Int] = [:]
    @Published private(set) var engine = SelectionEngine(ids: [])
    @Published private(set) var isDeleting = false
    @Published var hasCompletedDeletion = false
    @Published var lastError: String?
    @Published var showDeleteConfirmation = false
    @Published var showPreview = false
    @Published private(set) var accessStatus: PHAuthorizationStatus = .notDetermined

    @Published private var protectionByID: [String: CaptureProtection] = [:]
    private var activeItems: [String: MediaItem] = [:]
    private var previousPage: Page = .home
    private var reviewedIDs: Set<String> = []
    private var sessionID = UUID()
    private var indexID = UUID()
    private var routeID = UUID()
    private var catalogs: [MediaCategory: [MediaItem]] = [:]
    private var scans: [MediaCategory: Task<[MediaItem], Error>] = [:]
    private let service = PhotoLibraryService()
    private let protection = ScreenshotProtection()

    init() { accessStatus = service.currentPermission() }

    var hasAccess: Bool { accessStatus == .authorized || accessStatus == .limited }
    var currentItem: MediaItem? { engine.currentID.flatMap { activeItems[$0] } }
    var deletionItems: [MediaItem] {
        engine.deletionIDs.compactMap { id in
            guard protectionStatus(for: id).canQueueDeletion(manuallyReviewed: reviewedIDs.contains(id)) else { return nil }
            return activeItems[id]
        }
    }
    var keptItems: [MediaItem] { engine.retainedIDs.compactMap { activeItems[$0] } }
    var deletionBytes: Int64 { deletionItems.reduce(0) { $0 + $1.bytes } }
    var keptBytes: Int64 { keptItems.reduce(0) { $0 + $1.bytes } }
    var estimatesOnly: Bool { category != .largeVideos }

    func begin(_ requested: MediaCategory, animated: Bool) {
        guard page == .home else { return }
        syncPermission()
        routeID = UUID()
        let route = routeID
        category = requested
        lastError = nil
        guard hasAccess else { pendingCategory = nil; page = .permission; return }
        if let result = catalogs[requested] {
            present(result, animated: animated)
            return
        }
        pendingCategory = requested
        Task {
            do {
                let result = try await indexed(requested)
                guard route == routeID, page == .home else { return }
                present(result, animated: animated)
            } catch {
                guard route == routeID, page == .home else { return }
                pendingCategory = nil
                syncPermission()
                if !hasAccess { page = .permission }
                else if !(error is CancellationError) { lastError = error.localizedDescription }
            }
        }
    }

    private func present(_ result: [MediaItem], animated: Bool) {
        guard hasAccess else { pendingCategory = nil; page = .permission; return }
        sessionID = UUID()
        activeItems = Dictionary(uniqueKeysWithValues: result.map { ($0.id, $0) })
        protectionByID = [:]
        reviewedIDs = []
        engine.reset(ids: result.map(\.id))
        pendingCategory = nil
        hasCompletedDeletion = false
        withAnimation(animated ? .spring(response: 0.43, dampingFraction: 0.88) : nil) {
            page = result.isEmpty ? .empty : .sort
        }
    }

    func requestAccess(animated: Bool) {
        let route = routeID
        Task {
            _ = await service.requestPermission()
            syncPermission()
            guard route == routeID, page == .permission else { return }
            if hasAccess {
                page = .home
                begin(category, animated: animated)
            } else {
                lastError = "L’accès à votre photothèque est nécessaire pour effectuer le tri."
            }
        }
    }

    func protectionStatus(for id: String) -> CaptureProtection {
        guard let item = activeItems[id] else { return .pending }
        if item.asset.isFavorite { return .protected }
        switch item.category {
        case .screenshots: return protectionByID[id] ?? .pending
        // Suggestions require side-by-side review. Never run screenshot OCR on video.
        case .similar: return .review
        case .largeVideos: return .ordinary
        }
    }

    func classifyIfNeeded(_ item: MediaItem) async {
        guard item.category == .screenshots,
              protectionStatus(for: item.id) == .pending, currentItem?.id == item.id else { return }
        let session = sessionID
        let result = await protection.classify(asset: item.asset)
        guard !Task.isCancelled, session == sessionID, currentItem?.id == item.id else { return }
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
        guard page == .sort || page == .summary, !isDeleting else { return }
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
                invalidateCatalogs()
                page = .done
            } catch {
                hasCompletedDeletion = false
                lastError = error.localizedDescription
                page = .summary
            }
        }
    }

    func finish(animated: Bool = false) {
        routeID = UUID()
        pendingCategory = nil
        showPreview = false
        withAnimation(animated ? .spring(response: 0.43, dampingFraction: 0.88) : nil) { page = .home }
        Task { await refreshStats() }
    }

    private func syncPermission() {
        let now = service.currentPermission()
        if now != accessStatus {
            accessStatus = now
            invalidateCatalogs()
        }
    }

    func refreshStats(refreshExisting: Bool = false) async {
        syncPermission()
        guard hasAccess, page == .home else { return }
        if refreshExisting && scans.isEmpty && pendingCategory == nil { invalidateCatalogs() }
        await withTaskGroup(of: Void.self) { group in
            for kind in MediaCategory.allCases {
                group.addTask { [weak self] in
                    _ = try? await self?.indexed(kind)
                }
            }
        }
    }

    private func indexed(_ kind: MediaCategory) async throws -> [MediaItem] {
        if let result = catalogs[kind] { return result }
        let generation = indexID
        let task: Task<[MediaItem], Error>
        if let existing = scans[kind] {
            task = existing
        } else {
            task = Task.detached(priority: kind == .screenshots ? .userInitiated : .utility) {
                try await PhotoLibraryService().catalog(kind)
            }
            scans[kind] = task
        }
        do {
            let result = try await task.value
            guard generation == indexID else { throw CancellationError() }
            scans.removeValue(forKey: kind)
            if catalogs[kind] == nil {
                catalogs[kind] = result
                counts[kind] = result.count
            }
            return result
        } catch {
            if generation == indexID { scans.removeValue(forKey: kind) }
            throw error
        }
    }

    private func invalidateCatalogs() {
        indexID = UUID()
        scans.values.forEach { $0.cancel() }
        scans = [:]
        catalogs = [:]
        counts = [:]
    }

    func showSettings() {
        previousPage = page
        if page == .home { pendingCategory = nil; routeID = UUID() }
        page = .settings
    }

    func leaveSettings() {
        page = previousPage
        if page == .home { Task { await refreshStats() } }
    }
}
