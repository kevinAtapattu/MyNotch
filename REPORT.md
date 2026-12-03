# MyNotch report

Fork of boring.notch (GPL-3.0) on branch `my-notch`. Installed at `/Applications/MyNotch.app` (Release, ad-hoc signed, no accounts needed) and running.

## What works (verified)
- **Background app**: `LSUIElement` (no Dock icon), menu bar item (Settings / Restart / Quit), sleep/wake + display-change recovery, non-notch Macs fall back to upstream's pill.
- **Launch at login**: `SMAppService.mainApp`, on by default, toggle in Settings > General. `status=enabled`, registered to `/Applications/MyNotch.app`.
- **Timer & stopwatch** (tab + collapsed ring/countdown + chime + haptic) - screenshots `timer-tab.png`, `timer-collapsed.png`.
- **Clipboard history** (25 items, click to re-copy, Clear, skips `org.nspasteboard.ConcealedType`/Transient + password-manager apps; in memory only) - `clipboard-tab.png`; a concealed item was confirmed skipped.
- **Low battery alert** at 20% (configurable) + charging activity - `low-battery.png` (preview trigger).
- **Download progress** from `~/Downloads` (Chrome `.crdownload`, Safari `.download` with real %, growing files) - `download-progress.png`.
- **Quick notes** tab (saves to Application Support/MyNotch/quicknote.txt) - `notes-tab.png` (renders).
- Existing boring.notch features untouched: media, calendar, shelf/AirDrop, HUD replacement, battery.
- All new toggles: Settings > MyNotch.

## Not fully verified / skipped (see BLOCKERS.md)
- Computer use was blocked (Screen Recording not granted to the Claude app), so I verified with CLI screenshots and DEBUG hooks only. I did **not** click through the Settings toggles or each tab in the Release build.
- Bluetooth connect activity + battery %: implemented, needs a real device connecting; unverified.
- Focus indicator: implemented, off by default; unverified.
- Download "Done" state: implemented, visual check inconclusive (hidden behind the low-battery preview).
- Typing in Quick notes: unverified.
- Notifications mirror: skipped (no reliable public API).
- Visual polish: spring animations and trackpad haptics already existed upstream; I added haptics for timer/clipboard/alerts. The notch is always black by design, so no light/dark restyle.
- The notch hides while a fullscreen app is frontmost (upstream default, Settings > Behavior).

## What you need to do by hand
1. **Uninstall NotchBox** (root-owned): `! sudo rm -rf /Applications/NotchBox.app` (only notch app found).
2. First launch: onboarding window appears; finish it.
3. System Settings > Privacy & Security: **Accessibility** (HUD replacement via the helper), **Calendar**, **Bluetooth** (prompt on first device connect), **Focus** (only if you enable it), and **Files & Folders / Downloads** is covered by entitlement (no prompt expected).
4. Optionally grant Screen Recording to Claude so I can run visual checks.

## Rebuild
    ./install.sh        # Release build, ad-hoc re-sign, install to /Applications, launch
    ./build.sh Debug    # debug build into ./build
(Plain `xcodebuild` Release leaves mixed signatures that dyld rejects; `install.sh` fixes that.)
Debug builds accept test commands via distributed notification `com.mynotch.debug` (see `MyNotch/Core/DebugHooks.swift`).
