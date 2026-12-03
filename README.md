# MyNotch

MyNotch turns the notch on a MacBook into a small control center. It is a fork of [boring.notch](https://github.com/TheBoredTeam/boring.notch) with the extras that paid notch apps charge for. It is free, it runs locally, and it needs no account.

I built it because I wanted NotchNook-style features without a subscription. Everything boring.notch already did still works: media controls, calendar, the file shelf with AirDrop, the volume and brightness HUD, and the battery indicator.

<p align="center">
  <img src="https://github.com/user-attachments/assets/2d5f69c1-6e7b-4bc2-a6f1-bb9e27cf88a8" alt="boring.notch demo" />
</p>
<p align="center"><sub>Demo of the original boring.notch, which MyNotch builds on.</sub></p>

## What I added

Each of these has its own switch in Settings > MyNotch.

- **Timer and stopwatch.** Start one from the expanded notch. While it runs, the closed notch shows a progress ring and the time left. It plays a chime and a trackpad tap when time is up.
- **Clipboard history.** The last 25 text and image items. Click one to copy it again. Anything marked as concealed, such as a password manager entry, is skipped. History stays in memory and is gone when you quit.
- **Quick notes.** A text box in the expanded notch. It saves to `~/Library/Application Support/MyNotch/`.
- **Battery alerts.** A warning in the closed notch at 20% (you can change the level), and a short charging animation when you plug in.
- **Download progress.** Watches `~/Downloads`. It shows progress for Safari downloads, size for Chrome downloads, and a done state when the file finishes.
- **Bluetooth devices.** Shows when AirPods or headphones connect, with battery level when macOS reports it.
- **Focus indicator.** A moon in the closed notch while a Focus is on. It is off by default because macOS asks for permission first.

It also runs as a background app with no Dock icon, adds a menu bar item (Settings, Restart, Quit), starts at login by default, and recovers after sleep or a display change.

<p align="center">
  <img src="screenshots/timer-collapsed.png" width="420" alt="Timer countdown in the closed notch" />
  <img src="screenshots/low-battery.png" width="420" alt="Low battery alert in the closed notch" />
</p>
<p align="center">
  <img src="screenshots/timer-tab.png" width="420" alt="Timer tab" />
  <img src="screenshots/clipboard-tab.png" width="420" alt="Clipboard history tab" />
</p>
<p align="center">
  <img src="screenshots/notes-tab.png" width="420" alt="Quick notes tab" />
  <img src="screenshots/download-progress.png" width="420" alt="Download progress in the closed notch" />
</p>

## Status

I tested the timer, clipboard, battery alert, download progress and the notes tab on a notch MacBook. I could not test Bluetooth connect events or the Focus indicator without the hardware and permissions, so treat those two as untested. I also did not test typing in the notes tab end to end.

I skipped a notification mirror. macOS has no reliable public way to read other apps' notifications, and the workarounds break on every update.

## Install

You need macOS 14 or later and Xcode.

```bash
git clone https://github.com/kevinAtapattu/MyNotch.git
cd MyNotch
./install.sh
```

`install.sh` builds a Release version, signs it locally, copies it to `/Applications/MyNotch.app` and opens it. No Apple Developer account is needed.

Please use the script instead of a plain `xcodebuild` Release build. A plain build leaves mixed signatures, and macOS refuses to load the app.

For a debug build, run `./build.sh Debug`.

## Permissions

macOS asks for these as you use the features:

- Accessibility, for the volume and brightness HUD replacement.
- Calendar, for the calendar view.
- Bluetooth, the first time a device connects.
- Focus, only if you turn on the Focus indicator.

The notch hides while an app is fullscreen. That comes from boring.notch, and you can change it in Settings.

## Project layout

My code lives in `boringNotch/MyNotch/`, one folder per module. `ARCHITECTURE.md` explains how the notch, its tabs and its settings fit together.

## Credits and license

MyNotch is built on [boring.notch](https://github.com/TheBoredTeam/boring.notch) by the Boring Notch team and its contributors. Third-party licenses are in `THIRD_PARTY_LICENSES`.

Licensed under the GNU GPL v3.0, the same license as boring.notch. See `LICENSE`.
