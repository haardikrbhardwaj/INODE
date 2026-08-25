# INODE

A small, honest Mac disk cleaner — a lightweight alternative to CleanMyMac, written in Swift + SwiftUI.

INODE finds the storage you can actually reclaim and gets out of the way. No fake "RAM boosters," no "speed up your Mac" theater — just the features that genuinely free space, with a hard safety guard so your important data is never touched.

## Features

- **System Junk** — scan user caches, logs, and saved app state; see real reclaimable size and clean them.
- **Deep Clean** — the real "System Data" hog: developer & system caches (Xcode DerivedData, iOS DeviceSupport, Gradle, npm, CocoaPods, Homebrew, Go, Pub…). All safe — apps rebuild them.
- **Uninstaller** — remove an app *and* its scattered leftover files (`~/Library` caches, preferences, containers, saved state). The real win over dragging to Trash.
- **Large Files** — scan any folder and list its biggest files, reveal in Finder.
- Live progress bars showing **real bytes freed**, native macOS UI (light/dark).

## Safety first

Cleaning moves files to the **Trash** (recoverable) — nothing is permanently deleted until you hit **Empty Trash**.

Every delete path is routed through a hard denylist (`Safety.shouldProtect`). INODE will **never** touch:

- iPhone / iPad backups (`MobileSync`, `*.sparsebundle`, anything named `Backup`)
- Photos libraries (`Pictures`, `*.photoslibrary`), Mail, Messages, Keychains, Contacts
- iCloud Drive (`Mobile Documents`), and `Documents` / `Desktop` / `Movies` / `Music`

## Requirements

- macOS 14 (Sonoma) or later
- Xcode 16+ / Swift 6 toolchain ([install Xcode](https://developer.apple.com/xcode/) or `xcode-select --install`)

## Get started

```bash
# 1. Clone
git clone https://github.com/haardikrbhardwaj/INODE.git
cd INODE

# 2. Run it (builds on first launch)
swift run INODE
```

The app window opens with a sidebar: pick a section, hit **Scan**, then **Clean**.

### Build a release binary

```bash
swift build -c release
open .build/release/INODE
```

### Run the tests

```bash
swift test
```

## How it works

- `Sources/CleanCore` — the engine (scanning, sizing, trash/empty, uninstall, safety guard). UI-agnostic and fully tested.
- `Sources/INODE` — the SwiftUI app.
- `Tests/CleanCoreTests` — unit tests, including the data-loss safety guarantees.

## Notes

- Some Mac App Store / system-protected apps may require an admin prompt to uninstall; if macOS blocks it, that app is skipped rather than half-removed.
- Deleting Xcode's iOS DeviceSupport just means Xcode re-downloads it next time you plug in a device — harmless.
- Not on the Mac App Store: sandbox rules forbid the delete/uninstall features, so INODE runs from source (or a self-built `.app`).

---

Built with [Claude Code](https://claude.com/claude-code).
