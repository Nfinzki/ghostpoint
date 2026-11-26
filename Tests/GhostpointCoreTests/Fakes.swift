import Foundation
@testable import GhostpointCore

@MainActor
final class FakeCursor: CursorDriver {
    private(set) var hideCount = 0
    private(set) var hideCalls = 0
    var isCursorVisible = true

    func hide() {
        hideCount += 1
        hideCalls += 1
        isCursorVisible = false
    }

    func showAll() {
        hideCount = 0
        isCursorVisible = true
    }

    /// Simulates another app (e.g. Chrome) re-showing the cursor.
    func otherAppShowsCursor() { isCursorVisible = true }
}

@MainActor
final class FakeScheduler: Scheduler {
    final class Task: Cancellable {
        let fireAt: TimeInterval
        let delay: TimeInterval
        let tolerance: TimeInterval
        let action: @MainActor () -> Void
        var cancelled = false
        init(fireAt: TimeInterval, delay: TimeInterval, tolerance: TimeInterval, action: @escaping @MainActor () -> Void) {
            self.fireAt = fireAt
            self.delay = delay
            self.tolerance = tolerance
            self.action = action
        }
        func cancel() { cancelled = true }
    }

    private(set) var now: TimeInterval = 0
    private var tasks: [Task] = []

    var pending: [Task] { tasks.filter { !$0.cancelled } }

    func schedule(after delay: TimeInterval, tolerance: TimeInterval, _ action: @escaping @MainActor () -> Void) -> any Cancellable {
        let task = Task(fireAt: now + delay, delay: delay, tolerance: tolerance, action: action)
        tasks.append(task)
        return task
    }

    /// Advances the clock, firing due tasks in order (including ones they schedule).
    func advance(by seconds: TimeInterval) {
        let end = now + seconds
        while let next = pending.filter({ $0.fireAt <= end + 1e-9 }).min(by: { $0.fireAt < $1.fireAt }) {
            now = max(now, next.fireAt)
            next.cancelled = true
            next.action()
        }
        now = end
        tasks.removeAll { $0.cancelled }
    }
}
