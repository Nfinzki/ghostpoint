import Foundation

/// The system cursor, as seen by `CursorSession`.
@MainActor
public protocol CursorDriver: AnyObject {
    /// Whether the cursor is currently visible on screen (any app may have re-shown it).
    var isCursorVisible: Bool { get }
    /// Adds one hide. Calls stack, so they must be undone with `showAll()`.
    func hide()
    /// Undoes every `hide()` this driver has made.
    func showAll()
}

/// Something that can be cancelled, e.g. a scheduled timer.
@MainActor
public protocol Cancellable: AnyObject {
    func cancel()
}

/// Time and one-shot timers. Injected so tests can control the clock.
@MainActor
public protocol Scheduler: AnyObject {
    /// Monotonic seconds.
    var now: TimeInterval { get }
    /// Runs `action` once after `delay`. `tolerance` lets the OS coalesce wake-ups.
    func schedule(
        after delay: TimeInterval,
        tolerance: TimeInterval,
        _ action: @escaping @MainActor () -> Void
    ) -> any Cancellable
}

/// The modifier keys Ghostpoint cares about.
public struct ModifierKeys: OptionSet, Sendable, Hashable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let command = ModifierKeys(rawValue: 1 << 0)
    public static let option = ModifierKeys(rawValue: 1 << 1)
    public static let control = ModifierKeys(rawValue: 1 << 2)
    public static let shift = ModifierKeys(rawValue: 1 << 3)
    public static let function = ModifierKeys(rawValue: 1 << 4)
}

/// Which modifier, held down, temporarily reveals the cursor.
public enum RevealModifier: String, CaseIterable, Sendable {
    case command, option, control, off

    public var key: ModifierKeys? {
        switch self {
        case .command: .command
        case .option: .option
        case .control: .control
        case .off: nil
        }
    }
}

/// Tunables for the watcher and hold-to-reveal.
public struct Timing: Sendable {
    /// Check interval right after activity (mouse, app switch, Space change).
    public var fastInterval: TimeInterval = 1.0 / 60.0
    /// How long fast checking lasts after the latest activity.
    public var burstDuration: TimeInterval = 1.0
    /// Background safety check interval when nothing is happening.
    public var slowInterval: TimeInterval = 0.5
    /// Timer tolerance for the slow check, so macOS can coalesce wake-ups.
    public var slowTolerance: TimeInterval = 0.2
    /// How long the reveal modifier must be held before the cursor shows.
    public var revealHoldDelay: TimeInterval = 1.5

    public init() {}
}
