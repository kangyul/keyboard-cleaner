<p align="center"><img src="icon/icon_1024.png" width="160" alt="KeyboardCleaner icon"></p>

# KeyboardCleaner

A tiny macOS menu bar utility that **locks your keyboard and trackpad so you can clean them** without typing garbage, clicking things, or triggering shortcuts.

Toggle the lock with **⌘ Command + ⇧ Shift + Enter**.

## Features

- Blocks all keyboard input while locked: regular keys, modifier keys (⌘ ⌥ ⌃ ⇧ fn), and brightness / volume / media keys
- Optionally blocks the trackpad and mouse too (on by default): clicks, cursor movement, dragging, scrolling, and gestures
- One global shortcut to lock and unlock: `⌘ + ⇧ + Enter` (Return or keypad Enter)
- Menu bar icon showing the current state (⌨️ unlocked / 🔒 locked), with menu items to toggle and quit
- On-screen overlay and sound feedback while locked
- Toggle trackpad locking from the menu bar (**Lock trackpad too**) or start with `--keyboard-only` to leave the trackpad usable
- Single Swift file, no dependencies

## Requirements

- macOS (Apple Silicon or Intel)
- Xcode Command Line Tools (`xcode-select --install`) for `swiftc`

## Build

```sh
./build.sh
```

This produces two things in the project directory:

- `KeyboardCleaner.app`: a double-clickable menu bar app (no Dock icon)
- `KeyboardCleaner`: the same program as a command-line binary

## Usage

### App (double-click)

1. Double-click `KeyboardCleaner.app`. Optionally move it to `/Applications` first.
2. **Grant permissions on first run.** Open **System Settings → Privacy & Security** and allow **KeyboardCleaner** under both **Accessibility** and **Input Monitoring**. The app shows an alert with a shortcut to the settings if permissions are missing. Then launch it again.
3. A ⌨️ icon appears in the menu bar.

### Command line

```sh
./KeyboardCleaner                  # lock keyboard + trackpad
./KeyboardCleaner --keyboard-only  # lock keyboard only
```

When run from a terminal, permissions are granted to the terminal app (e.g. Terminal or iTerm) instead of KeyboardCleaner.

### Locking and unlocking

1. Press **⌘ + ⇧ + Enter** to lock. The icon changes to 🔒 and an overlay appears.
2. Clean your keyboard and trackpad.
   With trackpad locking on, the shortcut is the only way to unlock.
3. Press **⌘ + ⇧ + Enter** again to unlock.
4. Toggle **Lock trackpad too** in the menu bar menu to choose whether the trackpad is locked.
5. Quit from the menu bar icon. Unlock first: `Ctrl+C` in the terminal is blocked while locked.

## App icon

The icon is drawn in code by `icon/make_icon.swift`. To regenerate it:

```sh
swift icon/make_icon.swift icon/icon_1024.png
mkdir -p AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s icon/icon_1024.png --out AppIcon.iconset/icon_${s}x${s}.png
  sips -z $((s*2)) $((s*2)) icon/icon_1024.png --out AppIcon.iconset/icon_${s}x${s}@2x.png
done
iconutil -c icns AppIcon.iconset -o icon/AppIcon.icns && rm -rf AppIcon.iconset
```

## How it works

KeyboardCleaner installs a session-level `CGEventTap` that intercepts `keyDown`, `keyUp`, `flagsChanged`, and system-defined (media key) events, plus mouse, scroll, and gesture events. While locked, every event is dropped except the toggle shortcut, which is handled and swallowed in both states. When trackpad locking is on, the cursor is also detached from pointer movement (`CGAssociateMouseAndMouseCursorPosition`) and pinned to its position at lock time.

## Limitations

- The power / Touch ID button is handled by macOS and cannot be blocked. Avoid long-pressing it while cleaning.
- Some system-level trackpad gestures (e.g. Mission Control swipes) may still be handled by macOS before the event tap sees them. Disable them in System Settings → Trackpad if they get in the way.
- The app is ad-hoc signed, so macOS may ask for permissions again after each rebuild. If it stops working, remove KeyboardCleaner from the Accessibility and Input Monitoring lists and add it again.
- Because it is not notarized, a copy downloaded from elsewhere may be blocked by Gatekeeper. Right-click the app and choose **Open** to allow it.
