import XCTest
@testable import CleanUp

final class SelectionEngineTests: XCTestCase {
    func testDeleteKeepAndCounters() {
        var model = SelectionEngine(ids: ["a", "b", "c"])
        XCTAssertEqual(model.currentID, "a")
        model.decide(.delete, identifier: "a")
        model.decide(.keep, identifier: "b")
        XCTAssertEqual(model.deletionIDs, ["a"])
        XCTAssertEqual(model.retainedIDs, ["b"])
        XCTAssertEqual(model.completed, 2)
        XCTAssertEqual(model.currentID, "c")
        model.decide(.keep, identifier: "c")
        XCTAssertTrue(model.isComplete)
    }

    func testUndoReopensLastPhoto() {
        var model = SelectionEngine(ids: ["first", "second"])
        model.decide(.delete, identifier: "first")
        model.decide(.keep, identifier: "second")
        XCTAssertTrue(model.isComplete)
        XCTAssertEqual(model.undo()?.identifier, "second")
        XCTAssertEqual(model.currentID, "second")
        XCTAssertEqual(model.retainedIDs, [])
    }

    func testRejectsSkippingPhoto() {
        var model = SelectionEngine(ids: ["first", "second"])
        model.decide(.delete, identifier: "second")
        XCTAssertEqual(model.completed, 0)
        XCTAssertEqual(model.currentID, "first")
    }

    func testDeduplicatesIdentifiersAndResets() {
        var model = SelectionEngine(ids: ["a", "a", "b"])
        XCTAssertEqual(model.total, 2)
        model.decide(.delete, identifier: "a")
        model.reset(ids: ["new"])
        XCTAssertEqual(model.total, 1)
        XCTAssertEqual(model.completed, 0)
    }

    func testDocumentProtectionRequiresExplicitReviewAndNeverUnlocksProtectedItems() {
        XCTAssertTrue(CaptureProtection.hasDocumentClue(in: "Référence de facture : SYN-204"))
        XCTAssertTrue(CaptureProtection.hasDocumentClue(in: "Boarding pass"))
        XCTAssertFalse(CaptureProtection.hasDocumentClue(in: "Partie multijoueur : réglages"))
        XCTAssertFalse(CaptureProtection.pending.canQueueDeletion())
        XCTAssertFalse(CaptureProtection.protected.canQueueDeletion(manuallyReviewed: true))
        XCTAssertFalse(CaptureProtection.review.canQueueDeletion())
        XCTAssertTrue(CaptureProtection.review.canQueueDeletion(manuallyReviewed: true))
        XCTAssertTrue(CaptureProtection.ordinary.canQueueDeletion())
    }

    func testNoPhotosIsComplete() {
        let model = SelectionEngine(ids: [])
        XCTAssertTrue(model.isComplete)
    }
}
