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

This produces the `KeyboardCleaner` executable in the project directory.

## Usage

```sh
./KeyboardCleaner                  # lock keyboard + trackpad
./KeyboardCleaner --keyboard-only  # lock keyboard only
```

1. **Grant permissions on first run.** Open **System Settings → Privacy & Security** and allow the app you launched it from (e.g. Terminal or iTerm) under both **Accessibility** and **Input Monitoring**. Then run it again.
2. A ⌨️ icon appears in the menu bar.
3. Press **⌘ + ⇧ + Enter** to lock. The icon changes to 🔒 and an overlay appears.
4. Clean your keyboard and trackpad.
   With trackpad locking on, the shortcut is the only way to unlock.
5. Press **⌘ + ⇧ + Enter** again to unlock.
6. Quit from the menu bar icon. Unlock first: `Ctrl+C` in the terminal is blocked while locked.

## How it works

KeyboardCleaner installs a session-level `CGEventTap` that intercepts `keyDown`, `keyUp`, `flagsChanged`, and system-defined (media key) events, plus mouse, scroll, and gesture events. While locked, every event is dropped except the toggle shortcut, which is handled and swallowed in both states. When trackpad locking is on, the cursor is also detached from pointer movement (`CGAssociateMouseAndMouseCursorPosition`) and pinned to its position at lock time.

## Limitations

- The power / Touch ID button is handled by macOS and cannot be blocked. Avoid long-pressing it while cleaning.
- Some system-level trackpad gestures (e.g. Mission Control swipes) may still be handled by macOS before the event tap sees them. Disable them in System Settings → Trackpad if they get in the way.
- Permissions are granted to the terminal app that launches the binary, not to the binary itself.
