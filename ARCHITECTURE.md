# Architecture (boring.notch, as forked)

- **Entry point**: `boringNotch/boringNotchApp.swift`. `DynamicNotchApp` (SwiftUI `@main`) only declares a `MenuBarExtra` (Settings / Update / Restart / Quit). The real work is in `AppDelegate`, which creates a borderless `BoringNotchSkyLightWindow` (NSPanel) per screen, pinned to the top-centre, hosting `ContentView` via `NSHostingView`. `LSUIElement = YES` is already set in build settings (agent app, no Dock icon).
- **Screens**: `screenConfigurationDidChange` (NSApplication.didChangeScreenParametersNotification) tears down and rebuilds windows. `getClosedNotchSize` (sizing/matters.swift) uses `safeAreaInsets.top`; non-notch Macs fall back to a menu-bar-height pill.
- **Expand/collapse**: `BoringViewModel` (per screen) holds `notchState` (`.closed/.open`), `open()`/`close()`. `ContentView` handles hover (`handleHover`), tap, pan gestures and animates between `closedNotchSize` and `openNotchSize` with springs. Contents of the open notch are switched on `BoringViewCoordinator.currentView` (`NotchViews`: home, shelf), with tabs rendered by `TabSelectionView` from the global `tabs` array.
- **Closed-notch "live activities"**: `ContentView.NotchLayout()` is an if/else chain choosing between battery notification, inline HUD, music live activity, face animation, etc. `BoringViewCoordinator` publishes `sneakPeek` (volume/brightness/music HUD) and `expandingView` (battery/download) with auto-hide timers.
- **Settings storage**: `Defaults` package (`Defaults.Keys` in `models/Constants.swift`, backed by UserDefaults) plus some `@AppStorage` in the coordinator. Settings UI: `components/Settings/SettingsView.swift` (NavigationSplitView with one view per section), opened via `SettingsWindowController`.
- **Media**: `MusicManager` selects a `MediaControllerProtocol` implementation (NowPlaying via bundled `mediaremote-adapter`, Apple Music, Spotify, YouTube Music via AppleScript/HTTP). Publishes title/artist/art/playback state.
- **HUD replacement**: `MediaKeyInterceptor` (CGEventTap, needs Accessibility, granted via the XPC helper `BoringNotchXPCHelper`) intercepts brightness/volume/backlight keys and calls `VolumeManager`/`BrightnessManager`, which toggle `coordinator.sneakPeek`.
- **Shelf**: `components/Shelf/*` (drop service, persistence via security-scoped bookmarks, AirDrop/share via `QuickShareService`).
- **Battery**: `BatteryActivityManager` (IOKit power source callbacks) -> `BatteryStatusViewModel` -> `coordinator.expandingView(.battery)`.
- **Project**: App is sandboxed (`boringNotch.entitlements`). Only `private/`, `BoringNotchXPCHelper/` and our new `MyNotch/` folder are file-system-synchronised groups; other files are explicit in the pbxproj.

# MyNotch additions
All new code lives in `boringNotch/MyNotch/` (auto-included in the target).
