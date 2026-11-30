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

    func testLocalVideoThresholdDoesNotRoundUp() {
        XCTAssertFalse(MediaRules.isLargeVideo(byteCount: 99_999_999))
        XCTAssertTrue(MediaRules.isLargeVideo(byteCount: 100_000_000))
        XCTAssertFalse(MediaRules.isLargeVideo(byteCount: -1))
    }

    func testSimilarImagesMustBeVisuallyCloseWithMatchingAspectAndTimestamp() {
        let fixture: [UInt8] = (0..<216).map { (index: Int) -> UInt8 in
            let sample = index * 13 + index / 6
            return UInt8(truncatingIfNeeded: sample)
        }
        guard let a = MediaRules.Fingerprint(fixture),
              let b = MediaRules.Fingerprint(fixture.map { UInt8(clamping: Int($0) + 2) }),
              let different = MediaRules.Fingerprint(fixture.map { 255 - $0 }) else {
            return XCTFail("Les empreintes des données synthétiques doivent être lisibles.")
        }
        XCTAssertTrue(a.closelyMatches(b, secondsApart: 13, dimensionsRatio: 1.01))
        XCTAssertFalse(a.closelyMatches(different, secondsApart: 2, dimensionsRatio: 1))
        XCTAssertFalse(a.closelyMatches(a, secondsApart: 21, dimensionsRatio: 1))
        XCTAssertFalse(a.closelyMatches(a, secondsApart: 1, dimensionsRatio: 1.4))
        XCTAssertNil(MediaRules.Fingerprint([UInt8](repeating: 128, count: 216)))
    }

    func testNoPhotosIsComplete() {
        let model = SelectionEngine(ids: [])
        XCTAssertTrue(model.isComplete)
    }
}
