<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Support/IconSource/DarkTheme.png">
  <img src="Support/IconSource/LightTheme.png" alt="Ghostpoint icon" width="160">
</picture>

# Ghostpoint

**Hide your Mac's mouse cursor with one shortcut.**<br>
For the streaming sites whose full-screen player never hides it on its own.

[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white)](#-install)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](https://swift.org)
[![Download latest release](https://img.shields.io/badge/download-latest-2ea44f?logo=github&logoColor=white)](https://github.com/Nfinzki/ghostpoint/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

</div>

---

## ✨ Features

| | |
|---|---|
| ⌨️ **One shortcut** | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>H</kbd> hides the cursor everywhere; press it again to bring it back. Fully configurable. |
| 🔍 **Peek when you need it** | Hold <kbd>⌘</kbd> for 1.5 s to see where the cursor is; let go and it vanishes again. Choose <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> or turn it off. |
| 🧭 **Menu bar only** | No Dock icon. The menu bar icon shows a crossed-out cursor while hidden. |
| 🎛️ **Tiny popover** | Status, a hide/show button, shortcut recorder, hold key and launch at login — all in one place. |
| 🔋 **Battery friendly** | Zero CPU while the cursor is visible, ~zero while hidden and idle. |
| 🛡️ **Safe** | Never touches your cursor image. Quitting — or even a crash — always brings the cursor back. |
| 🔓 **No permissions** | No Accessibility, no Input Monitoring, no Screen Recording. |
| 🌍 **Localized** | English and Italian. |

## 📦 Install

1. Download the latest release from [Releases](https://github.com/nfinzki/ghostpoint/releases/latest):
   - **`Ghostpoint-x.y.z.dmg`** — open it and drag **Ghostpoint** onto **Applications**, or
   - **`Ghostpoint-x.y.z.zip`** — unzip it and move **`Ghostpoint.app`** to **Applications**.
2. Open it. Ghostpoint isn't notarized yet, so macOS will block the first launch — see below.

<details>
<summary><b>“Ghostpoint can't be opened” — how to allow it</b></summary>
<br>

Try to open it once, then go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. (On macOS 14 you can instead right-click the app → **Open** → **Open**.) Or run:

```bash
xattr -d com.apple.quarantine /Applications/Ghostpoint.app
```

You only need to do this once.
</details>

Requires **macOS 14 Sonoma** or later, on Apple Silicon or Intel.

## 🎬 Usage

1. Start a video in full screen.
2. Press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>H</kbd>. The cursor is gone, even while you move the mouse.
3. Lost it? Hold <kbd>⌘</kbd> for a moment to see it.
4. Press the shortcut again (or click the menu bar icon → **Show Cursor**) when you're done.

To change the shortcut, the hold key or launch at login, click the menu bar icon.

## 💡 Good to know

- **The cursor shows over the Dock.** The Dock controls the cursor itself while you hover it, so it appears there and disappears as you leave. In full screen the Dock only shows up when you push against the bottom edge, so this doubles as a quick “where is it?”.
- **A one-frame flicker** can happen when a video enters or leaves full screen.
- **Not on the Mac App Store** — see below for why.

<details>
<summary><b>🔧 How it works</b></summary>
<br>

macOS has no public API that lets a background app hide the cursor. Ghostpoint sets a private CoreGraphics connection property (`SetsCursorInBackground`) so that `CGDisplayHideCursor` applies system-wide even while another app is in front. Private APIs are also why it can't be on the Mac App Store.

Apps like Chrome re-show the cursor on their own (mouse moves, player controls, full-screen changes), so while the cursor is hidden Ghostpoint watches for that and hides it again:

- after a mouse event, app switch or Space change it checks at 60 Hz for 1 second;
- otherwise it checks twice a second, with timer tolerance so macOS can batch wake-ups;
- while the cursor is visible, nothing runs at all.

The hiding is tied to Ghostpoint's own window-server connection, which macOS cleans up when the app exits — so the cursor can never stay stuck hidden.
</details>

## 🛠️ Build from source

Requires **Xcode** (for SwiftUI macros and String Catalogs). The Makefile uses `/Applications/Xcode.app` unless `DEVELOPER_DIR` is set.

```bash
git clone https://github.com/nfinzki/ghostpoint.git
cd ghostpoint
make run
```

| Command | What it does |
|---|---|
| `make test` | Runs the unit tests |
| `make run` | Builds `build.noindex/Ghostpoint.app` (universal), quits any running Ghostpoint and launches the build |
| `make stop` | Quits the dev build and reopens `/Applications/Ghostpoint.app` |
| `make install` | Replaces `/Applications/Ghostpoint.app` with the current build |
| `make dmg` / `make zip` | Builds `build.noindex/Ghostpoint-<version>.dmg` / `.zip` |
| `make release` | Builds both, ready to upload to a GitHub Release |

The version lives in [`Support/Info.plist`](Support/Info.plist). Build output goes to
`build.noindex/` so Spotlight and Launchpad only show the installed app. Avoid turning on
*Launch at login* from a dev build — it would register that copy instead of the installed one.

<details>
<summary><b>Project layout</b></summary>
<br>

```
Sources/
  GhostpointCore/   Hide / re-hide / hold-to-reveal logic. No AppKit, fully unit-tested.
  Ghostpoint/       Menu bar app: SwiftUI popover, cursor + event adapters, String Catalog.
Tests/              Swift Testing suite for GhostpointCore.
Support/
  Info.plist        App bundle metadata.
  AppIcon.icon      Icon Composer file (light + dark), compiled by actool during `make app`.
  IconSource/       Original icon artwork.
```
</details>

<details>
<summary><b>Manual test checklist</b></summary>
<br>

- [ ] Launch: menu bar icon shows `cursorarrow`, no Dock icon, cursor visible.
- [ ] <kbd>⌃⌥⌘H</kbd> hides the cursor; icon becomes `cursorarrow.slash`; <kbd>⌃⌥⌘H</kbd> shows it again.
- [ ] Full-screen video in Chrome and Safari: cursor stays hidden while moving, clicking, hovering player controls and toggling full screen (a one-frame flicker is OK).
- [ ] Hold <kbd>⌘</kbd> 1.5 s → cursor appears; release → hidden. A short <kbd>⌘</kbd> press does nothing.
- [ ] Changing the hold key to ⌥ / ⌃ / Off takes effect immediately.
- [ ] Popover: “Hide Cursor” hides and closes the popover; “Show Cursor” keeps it open.
- [ ] Recording a new shortcut works and survives relaunch.
- [ ] Launch at login toggles on/off (check System Settings → General → Login Items).
- [ ] Quit while hidden → cursor comes back.
- [ ] Italian: `pkill -x Ghostpoint; open build.noindex/Ghostpoint.app --args -AppleLanguages '(it)'` and check the popover.
- [ ] Energy (`top -pid $(pgrep -x Ghostpoint) -stats cpu,idlew,power`): visible → 0; hidden and idle → ~0; hidden while moving the mouse → well below Chrome.

**Last fully verified:** v0.1.0 on macOS 27.2 (Apple Silicon), 2026-11-26.
</details>

## 🙏 Acknowledgements

- [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) by Sindre Sorhus for the global shortcut and recorder.

## 📄 License

[MIT](LICENSE) © nfinzki
