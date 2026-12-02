# Daily Command Center - iOS app

Native SwiftUI client for the daily command center that runs on your PC
(`C:\Users\drahm\daily`). It reads the live prayer times and the day's plan
from the local server and lets you tick items off, mark misses, and run the
auto-rescheduler from your phone.

## What it shows

- Live prayer times for Umm Al Amad, Qatar (Fajr, Sunrise, Dhuhr, Asr,
  Maghrib, Isha) with the next prayer highlighted
- Now / Next block
- The day's schedule with checkboxes and a "missed" button per item
- The free window with prayer carved out, so you see the real open time
- The auto-moved / missed log with the reason for every move
- Notes

## Connecting

The PC runs `server.py` on port 8765. For phone access start it bound to the
LAN and use the token it prints:

```bash
cd C:\Users\drahm\daily
python server.py --host 0.0.0.0
```

Then in the app's **Settings**:

- Address: `100.114.177.86:8765` (Tailscale - works from any network) or
  `192.168.10.18:8765` (same Wi-Fi)
- Token: the access token printed by the server

### A note on App Transport Security

`Sources/Info.plist` sets `NSAllowsArbitraryLoads` and **must not** also set
`NSAllowsLocalNetworking`. When both are present iOS ignores
`NSAllowsArbitraryLoads` and applies strict ATS, which rejects Tailscale
addresses because `100.64.0.0/10` is CGNAT rather than an RFC1918 private
range. The app then fails with "The resource could not be loaded because the
App Transport Security policy requires the use of a secure connection."

## Building

The Xcode project is generated from `project.yml` with
[XcodeGen](https://github.com/yonaskolb/XcodeGen), so there is no `.xcodeproj`
in the repo.

```bash
brew install xcodegen
xcodegen generate
open DailyCommandCenter.xcodeproj
```

The GitHub Actions workflow `.github/workflows/build-ipa.yml` does the same on
a macOS runner and uploads an **unsigned** `.ipa`. Install it with Sideloadly
or AltStore using your Apple ID - those tools sign it for you (free Apple IDs
need a re-sign every 7 days).

## Layout

| Path | Purpose |
| --- | --- |
| `project.yml` | XcodeGen project definition |
| `Sources/Models.swift` | JSON models matching `schedule.json` / the API |
| `Sources/APIClient.swift` | HTTP client for the local server |
| `Sources/ServerStore.swift` | Observable state, polling, actions |
| `Sources/Views/` | SwiftUI screens |
| `Sources/Info.plist` | App metadata, local-network permission, ATS |
| `Assets.xcassets/` | App icon and accent colour |
| `tools/make_icon.py` | Regenerates the app icon PNG |
