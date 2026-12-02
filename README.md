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

- Address: `192.168.x.x:8765` (the PC's LAN IP, no `http://` needed)
- Token: the access token printed by the server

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
