import Foundation
import GhostpointCore

/// `Scheduler` backed by main-run-loop `Timer`s (common modes, so it keeps
/// running while menus are open).
@MainActor
final class TimerScheduler: Scheduler {
    private final class Token: Cancellable {
        var timer: Timer?
        func cancel() {
            timer?.invalidate()
            timer = nil
        }
    }

    var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    func schedule(
        after delay: TimeInterval,
        tolerance: TimeInterval,
        _ action: @escaping @MainActor () -> Void
    ) -> any Cancellable {
        let token = Token()
        let timer = Timer(timeInterval: delay, repeats: false) { _ in
            MainActor.assumeIsolated { action() }
        }
        timer.tolerance = tolerance
        RunLoop.main.add(timer, forMode: .common)
        token.timer = timer
        return token
    }
}
