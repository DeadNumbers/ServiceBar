# ServiceBar

A native macOS menu bar app for managing **Homebrew services** — start, stop, and restart them with a single click, all from an elegant floating window.

![Platform](https://img.shields.io/badge/platform-macOS-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-purple)

## Features

- **One-click service control** — Start, stop, or restart any Homebrew-managed daemon directly from the menu bar window
- **Live status overview** — See running / loaded states at a glance with an active services count badge
- **Expandable details** — Tap any service to reveal its PID, log paths, working directory, and more; copy paths to clipboard with one click
- **Autostart management** — Enable or disable services from starting automatically on login via `service autostart`
- **Automatic brew detection** — Works seamlessly on both Apple Silicon (`/opt/homebrew`) and Intel (`/usr/local`) Macs
- **Native menu bar integration** — Launches as a popover-style window from the macOS menu bar, right where you expect it

## Screenshots

[ServiceBar Screenshot](screenshots/screenshot.png)

## Requirements

- **macOS 15.0+** (Sequoia)
- **Homebrew** installed on your Mac

> If Homebrew is not detected, ServiceBar will display a helpful error screen with instructions to install it.

## Building & Running

Open the project in Xcode and press ⌘R:

```bash
open ServiceBar.xcodeproj
```

Or via command line:

```bash
xcodebuild -project ServiceBar/ServiceBar.xcodeproj -scheme ServiceBar build
```

## How It Works

ServiceBar communicates with Homebrew through the `brew services` CLI:

| Action | Command |
|--------|---------|
| List all services | `brew services info --all --json` |
| Start a service | `brew services start <name>` |
| Stop a service | `brew services stop <name>` |
| Restart a service | `brew services restart <name>` |

The app resolves the Homebrew binary path automatically, checking both `/opt/homebrew/bin/brew` (Apple Silicon) and `/usr/local/bin/brew` (Intel).

## Architecture

```
ServiceBar/
├── ServiceBarApp.swift          # App entry point — MenuBarExtra integration
├── ContentView.swift            # Main UI: service list, details panel, error states
└── Item.swift                   # BrewManager (Process wrapper for `brew` CLI)
                                 #   + BrewService model & BrewError types
```

- **`BrewManager`** — Singleton that executes Homebrew commands via `Process`, handles environment setup, and returns typed results.
- **`ContentView`** — SwiftUI view rendering the floating window with a material-blurred header, scrollable service list, and expandable detail rows.
- **`VisualEffectView`** — NSViewRepresentable wrapper for `NSVisualEffectView` to achieve native blur/mesh materials in SwiftUI.

## Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| ⌘R | Refresh service list |

## License

MIT License

Copyright (c) 2026 ServiceBar

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
