# BLOCKERS

## Screen Recording permission for computer use (needs you)
`request_access` for the computer-use tool reported macOS Screen Recording is not granted to the Claude desktop app.
Fix: System Settings > Privacy & Security > Screen & System Audio Recording > enable Claude, then re-run visual checks.
Until then, visual verification falls back to `screencapture` from the CLI (if allowed) or is skipped.

## Notifications mirror (skipped, by design)
There is no public API to read other apps' notifications. The only routes are (a) scraping Notification Center's UI via the Accessibility API, which depends on private view hierarchy that changes every macOS release, or (b) reading the notification database, which needs Full Disk Access and is outside the sandbox. Neither is reliable across updates, so it was skipped as per the brief.

## Bluetooth live activity: not testable without a device connecting
Implemented with IOBluetooth connect/disconnect notifications (sandbox entitlement `device.bluetooth` + usage string added). Battery % is read from `system_profiler SPBluetoothDataType -json` (AirPods L/R, headphones) and only shown if that call works inside the sandbox. I could not connect/disconnect a device unattended, so the visual was not verified; the first connect will trigger a macOS Bluetooth permission prompt (see REPORT.md).

## Focus indicator: off by default
Uses public `INFocusStatusCenter` (on/off only, not which Focus). Needs a one-time macOS permission prompt, so the toggle defaults to OFF (Settings > MyNotch). Not verified visually.

## Quick-note typing not verified end to end
The notch window is a non-activating panel; it only becomes key while the Notes tab is open. Tab renders correctly, but typing could not be tested without GUI input (computer use unavailable).

## Uninstall NotchBox (needs your password)
/Applications/NotchBox.app is root-owned, so it can't be removed without admin rights (and I don't enter passwords). It's the only notch app found (also no Alcove/NotchNook/DynamicLake). It was NOT running when checked. Run in the Claude Code prompt:

    ! sudo rm -rf /Applications/NotchBox.app

Optional leftovers: ~/Library/Containers/com.tinfine.NotchBox and com.tinfine.NotchBox.SafariEx.
