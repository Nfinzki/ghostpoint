import Foundation

/// Owns the "cursor hidden" state and everything that keeps it true:
///
/// - **Toggle**: `setHidden(_:)` / `toggle()`.
/// - **Watcher**: other apps (e.g. Chrome) re-show the cursor. While hidden, the session
///   checks visibility and re-hides. It checks fast (≈60 Hz) for a short burst after
///   any activity, and slowly (≈2 Hz, coalescable) otherwise. No timers run while visible.
/// - **Hold-to-reveal**: holding the reveal modifier for `revealHoldDelay` shows the cursor
///   until the modifier is released. Changing the other held modifiers restarts the countdown.
@MainActor
public final class CursorSession {
    public private(set) var isHidden = false
    public private(set) var isRevealing = false
    public private(set) var revealModifier: RevealModifier

    /// Called after `isHidden` or `isRevealing` changes.
    public var onChange: (() -> Void)?
    /// Optional fallback: sampled on every watcher tick, in case modifier-change
    /// notifications are unavailable. Costs no extra wake-ups.
    public var sampleModifiers: (() -> ModifierKeys)?

    private let driver: any CursorDriver
    private let scheduler: any Scheduler
    private let timing: Timing

    private var currentModifiers: ModifierKeys = []
    private var burstUntil: TimeInterval = 0
    private var tick: (any Cancellable)?
    private var tickIsFast = false
    private var holdTimer: (any Cancellable)?

    public init(
        driver: any CursorDriver,
        scheduler: any Scheduler,
        revealModifier: RevealModifier = .command,
        timing: Timing = Timing()
    ) {
        self.driver = driver
        self.scheduler = scheduler
        self.revealModifier = revealModifier
        self.timing = timing
    }

    // MARK: Toggle

    public func toggle() { setHidden(!isHidden) }

    public func setHidden(_ hidden: Bool) {
        guard hidden != isHidden else { return }
        isHidden = hidden
        isRevealing = false
        cancelHold()
        if hidden {
            driver.hide()
            startBurst()
        } else {
            stopTicking()
            driver.showAll()
        }
        onChange?()
    }

    // MARK: Watcher

    /// Something happened that commonly makes apps re-show the cursor
    /// (mouse move/click, app switch, Space or full-screen change).
    public func noteActivity() {
        guard isHidden else { return }
        enforce()
        startBurst()
    }

    private func startBurst() {
        burstUntil = scheduler.now + timing.burstDuration
        if !tickIsFast { scheduleTick(fast: true) }
    }

    private func scheduleTick(fast: Bool) {
        tick?.cancel()
        tickIsFast = fast
        tick = scheduler.schedule(
            after: fast ? timing.fastInterval : timing.slowInterval,
            tolerance: fast ? 0 : timing.slowTolerance
        ) { [weak self] in self?.tickFired() }
    }

    private func stopTicking() {
        tick?.cancel()
        tick = nil
        tickIsFast = false
    }

    private func tickFired() {
        guard isHidden else { return stopTicking() }
        if let sample = sampleModifiers?() { modifiersChanged(sample) }
        enforce()
        scheduleTick(fast: scheduler.now < burstUntil)
    }

    private func enforce() {
        guard isHidden, !isRevealing, driver.isCursorVisible else { return }
        driver.hide()
    }

    // MARK: Hold-to-reveal

    public func setRevealModifier(_ modifier: RevealModifier) {
        guard modifier != revealModifier else { return }
        revealModifier = modifier
        cancelHold()
        if isRevealing { conceal() }
    }

    /// The currently held modifiers changed (or were re-sampled).
    public func modifiersChanged(_ modifiers: ModifierKeys) {
        let previous = currentModifiers
        currentModifiers = modifiers
        guard modifiers != previous, isHidden, let key = revealModifier.key else { return }

        if modifiers.contains(key) {
            // Already revealed: stay revealed while the key is held.
            guard !isRevealing else { return }
            // Pressed, or the combination changed: (re)start the countdown.
            holdTimer?.cancel()
            holdTimer = scheduler.schedule(after: timing.revealHoldDelay, tolerance: 0) { [weak self] in
                self?.reveal()
            }
        } else {
            cancelHold()
            if isRevealing { conceal() }
        }
    }

    private func reveal() {
        holdTimer = nil
        guard isHidden, !isRevealing, let key = revealModifier.key, currentModifiers.contains(key) else { return }
        isRevealing = true
        driver.showAll()
        onChange?()
    }

    private func conceal() {
        isRevealing = false
        driver.hide()
        startBurst()
        onChange?()
    }

    private func cancelHold() {
        holdTimer?.cancel()
        holdTimer = nil
    }
}
