import AppKit
import CoreGraphics
import Darwin
import GhostpointCore

/// Private CoreGraphics entry points. Loaded at runtime so a missing symbol on a
/// future macOS degrades gracefully instead of crashing at launch.
private enum PrivateCG {
    typealias ConnectionID = Int32
    typealias MainConnectionFn = @convention(c) () -> ConnectionID
    typealias SetPropertyFn = @convention(c) (ConnectionID, ConnectionID, CFString, CFTypeRef) -> CGError
    typealias IsVisibleFn = @convention(c) () -> boolean_t

    nonisolated(unsafe) private static let handle = dlopen(
        "/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", RTLD_NOW
    )

    static let mainConnection: MainConnectionFn? = load("_CGSDefaultConnection") ?? load("CGSMainConnectionID")
    static let setProperty: SetPropertyFn? = load("CGSSetConnectionProperty")
    static let isVisible: IsVisibleFn? = load("CGCursorIsVisible")

    private static func load<T>(_ name: String) -> T? {
        guard let handle, let symbol = dlsym(handle, name) else { return nil }
        return unsafeBitCast(symbol, to: T.self)
    }
}

/// Hides the cursor system-wide while Ghostpoint is in the background.
///
/// It never changes the cursor image: it only adds "hide" requests on our own
/// window-server connection, which macOS drops automatically if the app exits.
@MainActor
final class SystemCursor: CursorDriver {
    /// False if this macOS lacks the private calls Ghostpoint relies on.
    let isSupported: Bool
    private var hideCount = 0
    private let display = CGMainDisplayID()

    init() {
        guard
            let mainConnection = PrivateCG.mainConnection,
            let setProperty = PrivateCG.setProperty,
            PrivateCG.isVisible != nil
        else {
            isSupported = false
            return
        }
        let connection = mainConnection()
        let error = setProperty(connection, connection, "SetsCursorInBackground" as CFString, kCFBooleanTrue)
        isSupported = error == .success
    }

    var isCursorVisible: Bool {
        guard let isVisible = PrivateCG.isVisible else { return true }
        return isVisible() != 0
    }

    func hide() {
        guard isSupported else { return }
        CGDisplayHideCursor(display)
        hideCount += 1
    }

    func showAll() {
        while hideCount > 0 {
            CGDisplayShowCursor(display)
            hideCount -= 1
        }
    }
}
