import Foundation
@main struct SelectionSmoke {
    static func main() {
        var checks = 0
        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            precondition(condition(), message)
            checks += 1
        }
        var engine = SelectionEngine(ids: ["a", "b", "b", "c"])
        check(engine.total == 3, "IDs must be unique")
        check(engine.currentID == "a", "Initial position")
        check(engine.completed == 0, "Initial progress")
        engine.decide(.delete, identifier: "b")
        check(engine.completed == 0, "Cannot decide out of order")
        engine.decide(.delete, identifier: "a")
        check(engine.deletionIDs == ["a"], "Deletion list")
        engine.decide(.delete, identifier: "a")
        check(engine.history.count == 1, "Cannot decide twice")
        engine.decide(.keep, identifier: "b")
        check(engine.retainedIDs == ["b"], "Keep list")
        check(engine.currentID == "c", "Advance to next item")
        engine.decide(.keep, identifier: "c")
        check(engine.isComplete, "Completed")
        check(engine.completed == engine.total, "Completed count")
        check(engine.undo()?.identifier == "c", "Undo last action")
        check(engine.currentID == "c", "Undo restores current")
        check(!engine.isComplete, "Undo reopens session")
        engine.decide(.delete, identifier: "c")
        check(engine.deletionIDs == ["a", "c"], "Reselect after undo")
        check(engine.isComplete, "Complete after reselection")
        check(engine.undo()?.identifier == "c", "Undo once")
        check(engine.undo()?.identifier == "b", "Undo twice")
        check(engine.retainedIDs.isEmpty, "Undo removes keep")
        check(engine.currentID == "b", "Cursor after multiple undo")
        engine.reset(ids: ["x", "x", "y"])
        check(engine.total == 2, "Reset deduplicates")
        check(engine.completed == 0 && engine.history.isEmpty, "Reset clears history")
        check(engine.currentID == "x", "Reset first item")
        engine.reset(ids: [])
        check(engine.isComplete && engine.total == 0, "Empty session")
        check(engine.undo() == nil, "Undo empty session")
        check(CaptureProtection.hasDocumentClue(in: "REÇU : 34,90 €"), "Accented receipt")
        check(CaptureProtection.hasDocumentClue(in: "BULLETIN\nde PAIE"), "Multiline payslip")
        check(CaptureProtection.hasDocumentClue(in: "Carte d’embarquement"), "Apostrophe")
        check(!CaptureProtection.hasDocumentClue(in: "Une facturette décorative"), "Whole words only")
        check(!CaptureProtection.pending.canQueueDeletion(manuallyReviewed: true), "Cannot bypass pending")
        check(!CaptureProtection.protected.canQueueDeletion(manuallyReviewed: true), "Cannot bypass protection")
        check(!CaptureProtection.review.canQueueDeletion(), "Review excluded from quick deletion")
        check(CaptureProtection.review.canQueueDeletion(manuallyReviewed: true), "Explicit manual review")
        check(CaptureProtection.ordinary.canQueueDeletion(), "Ordinary asset can be queued")
        check(MediaCategory.allCases.count == 3, "Only the three Photos categories")
        check(!MediaRules.isLargeVideo(byteCount: 99_999_999), "Under 100 MB is not large")
        check(MediaRules.isLargeVideo(byteCount: 100_000_000), "At threshold is large")
        check(!MediaRules.isLargeVideo(byteCount: -1), "Unknown is not a measured size")
        check(MediaRules.Fingerprint([UInt8](repeating: 128, count: 216)) == nil, "Flat images are not paired")
        let fixture: [UInt8] = (0..<216).map { (index: Int) -> UInt8 in
            let sample = index * 13 + index / 6
            return UInt8(truncatingIfNeeded: sample)
        }
        let similar = fixture.map { UInt8(clamping: Int($0) + 2) }
        let different = fixture.map { 255 - $0 }
        let original = MediaRules.Fingerprint(fixture)!
        check(original.closelyMatches(MediaRules.Fingerprint(similar)!, secondsApart: 13, dimensionsRatio: 1.01), "Close match")
        check(!original.closelyMatches(MediaRules.Fingerprint(different)!, secondsApart: 3, dimensionsRatio: 1), "Distinct images not paired")
        check(!original.closelyMatches(original, secondsApart: 21, dimensionsRatio: 1), "Distant images not paired")
        check(!original.closelyMatches(original, secondsApart: 1, dimensionsRatio: 1.4), "Inconsistent aspect not paired")
        print("SelectionSmoke: PASS — \(checks) assertions")
    }
}
