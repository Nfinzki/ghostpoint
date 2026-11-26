import AppKit
import GhostpointCore
import KeyboardShortcuts
import Observation
import ServiceManagement

extension KeyboardShortcuts.Name {
    static let toggleCursor = Self("toggleCursor", default: .init(.h, modifiers: [.control, .option, .command]))
}

/// App-level state the UI binds to. Wires the core session to the real system.
@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    private(set) var isHidden = false
    private(set) var isRevealing = false
    private(set) var launchAtLoginError: String?
    let isSupported: Bool

    var revealModifier: RevealModifier {
        didSet {
            UserDefaults.standard.set(revealModifier.rawValue, forKey: Self.revealModifierKey)
            session.setRevealModifier(revealModifier)
        }
    }

    var launchAtLogin: Bool {
        get {
            access(keyPath: \.launchAtLogin)
            return SMAppService.mainApp.status == .enabled
        }
        set {
            withMutation(keyPath: \.launchAtLogin) {
                do {
                    if newValue {
                        try SMAppService.mainApp.register()
                    } else {
                        try SMAppService.mainApp.unregister()
                    }
                    launchAtLoginError = nil
                } catch {
                    launchAtLoginError = error.localizedDescription
                }
            }
        }
    }

    @ObservationIgnored private let session: CursorSession
    @ObservationIgnored private let monitor: ActivityMonitor
    private static let revealModifierKey = "revealModifier"

    private init() {
        let cursor = SystemCursor()
        let stored = UserDefaults.standard.string(forKey: Self.revealModifierKey).flatMap(RevealModifier.init)
        let modifier = stored ?? .command

        isSupported = cursor.isSupported
        revealModifier = modifier
        session = CursorSession(driver: cursor, scheduler: TimerScheduler(), revealModifier: modifier)
        monitor = ActivityMonitor(session: session)

        // Fallback in case modifier notifications don't arrive: sampled on watcher ticks only.
        session.sampleModifiers = { ModifierKeys(NSEvent.modifierFlags) }
        session.onChange = { [weak self] in self?.sessionChanged() }

        KeyboardShortcuts.onKeyDown(for: .toggleCursor) { [weak self] in
            self?.toggle()
        }
    }

    func toggle() { setHidden(!isHidden) }

    func setHidden(_ hidden: Bool) {
        guard isSupported else { return }
        session.setHidden(hidden)
    }

    private func sessionChanged() {
        isHidden = session.isHidden
        isRevealing = session.isRevealing
        if isHidden { monitor.start() } else { monitor.stop() }
    }
}
