import AppKit
import GhostpointCore

/// Feeds system events into a `CursorSession`. Runs only while the cursor is hidden,
/// so a visible cursor costs nothing. None of these monitors need permissions.
@MainActor
final class ActivityMonitor {
    private let session: CursorSession
    private var eventMonitors: [Any] = []
    private var observers: [NSObjectProtocol] = []

    init(session: CursorSession) {
        self.session = session
    }

    var isRunning: Bool { !eventMonitors.isEmpty }

    func start() {
        guard !isRunning else { return }

        // Mouse activity is what usually makes apps re-show the cursor.
        let mouse: NSEvent.EventTypeMask = [
            .mouseMoved, .leftMouseDown, .leftMouseUp, .leftMouseDragged,
            .rightMouseDown, .rightMouseUp, .otherMouseDown, .scrollWheel,
        ]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mouse, handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.session.noteActivity() }
        }) { eventMonitors.append(global) }

        // Modifier changes for hold-to-reveal. Global covers other apps, local covers our popover.
        if let global = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.session.modifiersChanged(ModifierKeys(event.modifierFlags)) }
        }) { eventMonitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.session.modifiersChanged(ModifierKeys(event.modifierFlags)) }
            return event
        }) { eventMonitors.append(local) }

        // App switches and Space changes (which includes entering/leaving full screen).
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.session.noteActivity() }
            })
        }
    }

    func stop() {
        eventMonitors.forEach(NSEvent.removeMonitor)
        eventMonitors.removeAll()
        let center = NSWorkspace.shared.notificationCenter
        observers.forEach(center.removeObserver)
        observers.removeAll()
    }
}

extension ModifierKeys {
    init(_ flags: NSEvent.ModifierFlags) {
        var keys: ModifierKeys = []
        if flags.contains(.command) { keys.insert(.command) }
        if flags.contains(.option) { keys.insert(.option) }
        if flags.contains(.control) { keys.insert(.control) }
        if flags.contains(.shift) { keys.insert(.shift) }
        if flags.contains(.function) { keys.insert(.function) }
        self = keys
    }
}
