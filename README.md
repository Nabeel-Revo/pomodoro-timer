<img src="docs/icon.png" width="96" alt="Pomodoro app icon">

# Pomodoro

A small, native Pomodoro timer that lives in your Mac's menu bar. Built with SwiftUI. No account, no network, no dependencies, about 17 MB of memory.

<img src="docs/panel.png" width="280" alt="Timer card: progress ring, time, session dots, and controls"> <img src="docs/settings.png" width="280" alt="Settings card: preset, session lengths, daily goal, auto-start">

## Install

You need macOS 13 or newer and Apple's Command Line Tools (`xcode-select --install` if you don't have them). Full Xcode is not required.

```sh
git clone https://github.com/Nabeel-Revo/pomodoro-timer.git
cd pomodoro-timer
make install
open /Applications/Pomodoro.app
```

A tomato and a countdown appear in the menu bar. Click it to open the panel.

- **First launch warning.** The app is built on your machine and not notarized. If macOS blocks it, right-click the app in Finder and choose Open, or allow it under System Settings → Privacy & Security.
- **Start at login.** System Settings → General → Login Items → add Pomodoro.
- **Update.** `git pull && make install`, then quit and reopen the app.
- **Uninstall.** Quit the app, delete `/Applications/Pomodoro.app`, and run `defaults delete local.pomodoro` to remove saved settings.

To try it without installing, run `swift run` in the repo folder.

## Using it

| Action | In the panel | From any app |
|---|---|---|
| Start / pause | ⌘S or the Start button | ⌃⌥P |
| Skip to the next phase | ⌘K | ⌃⌥K |
| Reset the current phase | ⌘R | |
| Settings | ⌘, or the gear | |
| Quit | ⌘Q, or Quit in Settings | |

The global hotkeys play a short sound so you know what happened: "tink" for start, "pop" for pause, "purr" for skip.

## Features

- **Presets.** Focus (25 / 5 / 15 min) and Deep work (50 / 10 / 20 min). Change any length in Settings and it is saved as a Custom preset. Lengths lock while the timer runs. A long break follows every 4th work session.
- **Streaks and daily goal.** Set a goal of 1 to 8 sessions a day. Consecutive days that hit it form your streak. Today doesn't break the streak until midnight.
- **Honest counting.** Only a session that runs to zero counts. Skipped sessions don't.
- **Idle detection.** Five minutes without keyboard or mouse input during a work session pauses the timer and rewinds it to when you went idle. When you return, it asks whether to resume, count the away time as work, or stay paused.
- **Pause awareness.** After 2 minutes paused, the menu bar shows how long, e.g. `🍅 24:50 ⏸7m`.
- **Auto-start.** Optionally start breaks or work sessions automatically. Off by default.
- **Accurate timing.** The countdown is computed from an end time, so it stays correct after sleep.
- **Private.** Settings and history are stored locally in UserDefaults. Nothing leaves your Mac.
- **Notifications.** A sound and a notification when a phase ends. See below for Start and Skip buttons on the banner.

### Notification buttons (optional)

macOS only allows full notifications from apps signed with a certificate. Without one you still get a plain notification. To get the buttons, create a free certificate: open Xcode → Settings → Accounts → add your Apple ID → Manage Certificates → + → Apple Development. Run `make install` again and it is picked up automatically. The first launch asks for notification permission.

## Development

```sh
swift run     # run from source
swift test    # run the timer tests
make app      # build Pomodoro.app in this folder
```

If `swift test` can't find `Testing`, your active toolchain is the Command Line Tools, which don't ship test frameworks. Point that command at Xcode:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

Project layout:

- `Sources/Pomodoro/PomodoroTimer.swift`: timer state machine, presets, persistence. No UI, fully tested.
- `Sources/Pomodoro/PanelView.swift`: the drop-down panel and Settings card.
- `Sources/Pomodoro/PomodoroApp.swift`: app entry, global hotkeys, idle prompt, notifications.
- `Tests/PomodoroTests/`: tests for the timer logic.
- `Info.plist`, `AppIcon.icns`, `Makefile`: turn the build into `Pomodoro.app`.

To change the built-in presets, edit `Preset.builtIn` in `PomodoroTimer.swift` and rebuild.

## License

[MIT](LICENSE)
