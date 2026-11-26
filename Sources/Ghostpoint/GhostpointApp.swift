import AppKit
import SwiftUI

@main
struct GhostpointApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = AppModel.shared

    var body: some Scene {
        MenuBarExtra {
            PopoverView(model: model)
        } label: {
            Image(systemName: model.isHidden ? "cursorarrow.slash" : "cursorarrow")
                .accessibilityLabel(Text(model.isHidden ? "Cursor hidden" : "Cursor visible", bundle: .module))
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Always start visible (and create the model so the shortcut is registered).
        MainActor.assumeIsolated { AppModel.shared.setHidden(false) }
    }

    func applicationWillTerminate(_ notification: Notification) {
        // macOS also restores the cursor when the process exits; this is belt and braces.
        MainActor.assumeIsolated { AppModel.shared.setHidden(false) }
    }
}
