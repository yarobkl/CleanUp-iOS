import Foundation

/// Pure Swift rules used by the native app and by Linux/XCTest checks.
enum CleanupChoice: String, Codable, Equatable {
    case delete, keep
}

struct SelectionAction: Equatable {
    let identifier: String
    let choice: CleanupChoice
}

struct SelectionEngine {
    private(set) var order: [String]
    private(set) var decisions: [String: CleanupChoice] = [:]
    private(set) var history: [SelectionAction] = []

    init(ids: [String]) {
        // PhotoKit can theoretically return duplicates during library mutation; preserve first.
        var seen = Set<String>()
        self.order = ids.filter { seen.insert($0).inserted }
    }

    var currentID: String? { order.first { decisions[$0] == nil } }
    var completed: Int { decisions.count }
    var total: Int { order.count }
    var isComplete: Bool { currentID == nil }
    var deletionIDs: [String] { order.filter { decisions[$0] == .delete } }
    var retainedIDs: [String] { order.filter { decisions[$0] == .keep } }

    mutating func decide(_ choice: CleanupChoice, identifier: String) {
        guard currentID == identifier else { return }
        decisions[identifier] = choice
        history.append(.init(identifier: identifier, choice: choice))
    }

    @discardableResult mutating func undo() -> SelectionAction? {
        guard let action = history.popLast() else { return nil }
        decisions.removeValue(forKey: action.identifier)
        return action
    }

    mutating func reset(ids: [String]) { self = Self(ids: ids) }
}

func formattedFileSize(_ bytes: Int64) -> String {
    let formatter = ByteCountFormatter()
    formatter.countStyle = .file
    formatter.allowedUnits = [.useMB, .useGB]
    formatter.isAdaptive = true
    return formatter.string(fromByteCount: max(0, bytes))
}
