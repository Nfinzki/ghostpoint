import GhostpointCore
import KeyboardShortcuts
import SwiftUI

struct PopoverView: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            if !model.isSupported {
                Text("This version of macOS doesn't support hiding the cursor from the background.", bundle: .module)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            toggleButton
            Divider()
            settings
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 300)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: model.isHidden ? "cursorarrow.slash" : "cursorarrow")
                .font(.title2)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text("Ghostpoint", bundle: .module).font(.headline)
                Text(model.isHidden ? "Cursor hidden" : "Cursor visible", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(model.isHidden ? Color.accentColor : .secondary)
            }
        }
    }

    private var toggleButton: some View {
        Button {
            let willHide = !model.isHidden
            model.toggle()
            if willHide { dismiss() }
        } label: {
            Text(model.isHidden ? "Show Cursor" : "Hide Cursor", bundle: .module)
                .frame(maxWidth: .infinity)
        }
        .controlSize(.large)
        .buttonStyle(.borderedProminent)
        .disabled(!model.isSupported)
    }

    private var settings: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
            GridRow {
                Text("Shortcut", bundle: .module)
                KeyboardShortcuts.Recorder(for: .toggleCursor)
            }
            GridRow {
                Text("Hold to reveal", bundle: .module)
                Picker(selection: $model.revealModifier) {
                    ForEach(RevealModifier.allCases, id: \.self) { modifier in
                        modifier.label.tag(modifier)
                    }
                } label: {
                    EmptyView()
                }
                .labelsHidden()
                .fixedSize()
            }
            GridRow {
                Text("Launch at login", bundle: .module)
                Toggle(isOn: $model.launchAtLogin) { EmptyView() }
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }
            if let error = model.launchAtLoginError {
                GridRow {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .gridCellColumns(2)
                }
            }
        }
    }

    private var footer: some View {
        HStack {
            Text("Hold the key for 1.5 s to see the cursor.", bundle: .module)
                .font(.caption)
                .foregroundStyle(.secondary)
                .opacity(model.revealModifier == .off ? 0 : 1)
            Spacer()
            Button {
                NSApp.terminate(nil)
            } label: {
                Text("Quit", bundle: .module)
            }
            .keyboardShortcut("q")
        }
    }
}

private extension RevealModifier {
    var label: Text {
        switch self {
        case .command: Text("⌘ Command", bundle: .module)
        case .option: Text("⌥ Option", bundle: .module)
        case .control: Text("⌃ Control", bundle: .module)
        case .off: Text("Off", bundle: .module)
        }
    }
}
