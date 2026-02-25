# Clipboard+

A lightweight macOS menu bar clipboard manager that remembers your last 10 copies.

![macOS](https://img.shields.io/badge/macOS-13%2B-blue) ![Swift](https://img.shields.io/badge/Swift-5.9-orange)

## Features

- 📋 **Menu bar icon** — lives in your menu bar, no dock icon
- 🔄 **Auto-captures** — every ⌘C is saved (up to 10 items)
- ⌨️ **Global shortcut** — press **⌘⇧V** to open the picker from anywhere
- 🔢 **Numbered shortcuts** — press 1–9 or 0 while the menu is open
- 💾 **Persists** — history survives app restarts
- 🎯 **Deduplication** — re-copying an item moves it to the top

## Build

```bash
chmod +x build.sh
./build.sh
```

## Install

```bash
cp -r "Clipboard+.app" /Applications/
```

To auto-start at login: **System Settings → General → Login Items → Add Clipboard+.app**

## Usage

| Action | How |
|--------|-----|
| View history | Click 📋 in menu bar |
| Re-paste item | Click it → ⌘V |
| Quick access | ⌘⇧V from anywhere |
| Select by number | 1–9 or 0 while menu is open |
| Clear history | ⌘K or "Clear History" |
| Quit | ⌘Q |

## License

MIT
