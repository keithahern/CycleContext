# CLAUDE.md — Bearings

Read `HANDOVER.md` first — it's the full brief on this project.

## Quick facts
- SwiftUI iOS app (iOS 17+, Xcode 16+). Glanceable orientation for cyclists/walkers.
- No dependencies, no API keys, no backend. Apple frameworks only
  (CoreLocation, MapKit, CLGeocoder).
- Source in `Bearings/`. Xcode project `Bearings.xcodeproj`
  (file-system-synchronized group — new files added to `Bearings/` are picked up
  automatically; no need to edit `project.pbxproj` to register files).

## Build / verify
- Build and run in **Xcode** — there is no Swift toolchain here, so you cannot
  compile from the CLI in this environment. Verify changes by building in Xcode.
- Test data in Simulator: Features ▸ Location ▸ Custom Location (e.g. Dublin
  53.333, -6.248).

## Conventions & guardrails
- Keep it glanceable: no interaction required, minimal on-screen info. Don't add
  speed/distance/routing.
- The map camera is driven **manually** from the compass heading — do not swap in
  `userLocation(followsHeading:)` without testing turning while stationary.
- Respect CLGeocoder rate limits: keep the throttle in `GeocodeService.update`
  and the sequential 0.25 s request gap.
- Direction cards must never repeat the current suburb, and must not show the
  city's parent county/province — city (`locality`) is the outermost level.

## Where things live
- UI + gestures + debug overlay: `Bearings/ContentView.swift`
- Location/heading: `Bearings/LocationManager.swift`
- Reverse geocoding + "next distinct area" logic: `Bearings/GeocodeService.swift`
- Models: `Bearings/Models.swift` · Geo maths: `Bearings/Geometry.swift`
- App Store assets & copy: `appstore/`
