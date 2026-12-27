<div align="center">
  <img src="assets/logo.png" alt="Flow app icon" width="112">
  <h1>Flow</h1>
  <p><strong>One task at a time.</strong></p>
  <p>A lightweight, native menu bar task timer for macOS.</p>
  <p>macOS 26+ · Swift · MIT License</p>
  <p><a href="#getting-started">Getting started</a> · <a href="#how-it-works">How it works</a> · <a href="#development">Development</a></p>
</div>

![Flow running on macOS Tahoe with a floating countdown and the menu bar task list open](docs/preview.png)

Flow keeps your task list one click away and your active countdown in sight. Start a task, close the menu, and focus on what matters.

## Features

- **Floating glass timer** — a color-coded countdown with pause, resume and time extensions.
- **Menu bar tasks** — add, edit, reorder and complete tasks without opening a separate window.
- **Your workspace, your way** — centered or right-aligned HUD, optional completion sound and motion.
- **Local by design** — no accounts, telemetry, network requests or third-party dependencies.

## Getting started

Requires macOS 26 or later and Apple Command Line Tools with the macOS 26 SDK. Full Xcode is not required.

If you do not have Command Line Tools, install them with `xcode-select --install` and update them through Software Update.

Download or clone the source, open Terminal in the project folder, and run:

```sh
./scripts/build.sh --run
```

Flow appears in the menu bar. The build creates `dist/Flow.app`, which you can move to Applications. The local build is ad-hoc signed, not notarized.

## How it works

1. Click the Flow checklist icon in the menu bar.
2. Enter a task name and duration, then add it to your list.
3. Press play to start the floating timer. Pause or extend it whenever needed.
4. When time runs out, press **OK** to dismiss the timer. Mark the task complete separately.

### Duration input

Enter minutes, optionally followed by a dot and seconds. This is not decimal-minute notation.

| Input | Duration |
| :--- | :--- |
| `25` | 25 minutes |
| `2.1` | 2 minutes, 10 seconds |
| `2.5` | 2 minutes, 50 seconds |
| `0.05` | 5 seconds |

Only one timer runs at a time. Extensions apply to the current session, not the saved task duration.

## Development

Flow uses SwiftUI and AppKit for its native interface, a deadline-based timer core, and UserDefaults for local persistence.

```sh
swift test                 # Test the portable timer core
./scripts/build.sh --run   # Build and launch the macOS app
```

The native build script invokes the Swift compiler directly, so Swift Package Manager is not required to build the app. If the build reports a missing SDK, check `xcrun --sdk macosx --show-sdk-version` and update Command Line Tools.

Bug reports, suggestions and pull requests are welcome. See the [contribution guide](CONTRIBUTING.md).

## Author

Flow was created by **Ricky Rodrigo** (2026).

## License

Flow's source code is released under the [MIT License](LICENSE). The screenshot includes macOS artwork and interface elements belonging to their respective owners.
