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
        print("SelectionSmoke: PASS — \(checks) assertions")
    }
}
