# Bearings — engineering handover

A concise, complete brief so a new coding agent (or developer) can come up to
speed fast. Read this top to bottom before making changes.

## 1. What the app is

Bearings is a deliberately minimal, **glanceable** iOS app for cyclists and
walkers in cities where suburb boundaries and street signs are unreliable
(built with Irish cities in mind). It answers, with no interaction:

- What **suburb** am I in, and what **street** am I on?
- What are the **neighbouring areas** ahead / behind / left / right of me?
- Which way is **north**?

It is explicitly **not** a sat-nav: no routing, no speed, no distance. The value
is spatial context you absorb over time.

Status: **works on device**; renamed from "CycleContext" to "Bearings";
App Store materials drafted (`appstore/`) but **not yet submitted**.

## 2. Tech stack & requirements

- SwiftUI, targeting **iOS 17+** (uses `onChange(of:)` two-param, MapKit
  SwiftUI `Map`, `MapCameraPosition`).
- Frameworks only — **no third-party dependencies, no API keys, no backend**.
  - CoreLocation: position, heading, course.
  - MapKit (SwiftUI `Map`): the live map.
  - CLGeocoder: reverse geocoding of place names.
  - Contacts: only for `CLPlacemark.postalAddress` fallback.
- Xcode **16+** (project uses `PBXFileSystemSynchronizedRootGroup`, objectVersion 70+).
- Bundle id: `ie.keithahern.Bearings`. Portrait only. iPhone + iPad
  (`TARGETED_DEVICE_FAMILY = "1,2"`) — see backlog re: iPhone-only.

## 3. Architecture (file by file)

All source is in `Bearings/`:

- **BearingsApp.swift** — `@main` entry; forces dark mode.
- **ContentView.swift** — the whole UI:
  - `Map(position:)` background, driven **manually** via a `MapCamera` built each
    heading update so it rotates to the user's compass heading (see §4).
  - Overlays: `CompassView` (top-right), and a bottom info panel with
    `CurrentPlaceView` + `DirectionRose`.
  - Gestures: **swipe down** collapses the panel to just the current place;
    **swipe up** restores. **Long-press** opens `DebugFieldsView`.
  - Also contains `PermissionPrompt` and `DebugFieldsView`.
- **LocationManager.swift** — `@MainActor ObservableObject` wrapping
  `CLLocationManager`. Publishes `location`, `trueHeading` (compass, drives the
  North arrow + map + rose), `courseHeading` (travel direction while moving),
  `authorized`, `headingAvailable`. Delegate methods are `nonisolated` and hop
  to the main actor.
- **GeocodeService.swift** — `@MainActor ObservableObject`. Reverse-geocodes the
  current point and, for each of the four directions, **steps outward until it
  finds a distinct area** (see §4). Publishes `current: PlaceInfo`,
  `neighbors: [RelativeDirection: AreaLabel]`, and `debugDump` (raw fields).
- **Geometry.swift** — pure helpers: `destinationPoint(from:bearing:distance:)`
  (great-circle projection), `angleDelta`, `normalizeBearing`.
- **Models.swift** — `nonEmpty(_:)` string cleaner; `PlaceInfo`; `AreaLabel`
  (holds `areas: [String]` fine→coarse + optional `interest`); `RelativeDirection`.

## 4. Key behaviours & the reasoning behind them

Understand these before changing anything — several were deliberate fixes.

- **Directions are relative to travel.** `ahead = heading`, `behind = +180`,
  `left = -90`, `right = +90`. The **compass heading** (`trueHeading`) is the
  reference for BOTH the map rotation and the rose, so "up" on screen always
  equals the "Ahead" card.
- **Map rotates with the phone.** SwiftUI's `userLocation(followsHeading:)` only
  reacts to GPS course (i.e. while moving), which felt broken when turning on the
  spot. So the camera is driven manually: on each `trueHeading` change we rebuild
  `MapCamera(centerCoordinate:distance:heading:pitch:)`. Don't revert to
  `followsHeading` without testing turning while stationary.
- **Next distinct area, never a repeat.** For each direction, `GeocodeService`
  samples outward at `probeDistances` (350 m → 2.4 km) and returns the first area
  whose name differs from the current suburb. This fixed cards all showing the
  same suburb.
- **Label hierarchy: suburb → city; landmark separate.** `AreaLabel.areas` is
  built from `subLocality` then `locality` (deduped). The **city is the outermost
  level shown**; county/province (`subAdministrativeArea`) is intentionally
  excluded (user rejected "Co. Dublin"). `areasOfInterest.first` is shown as a
  separate, visually distinct line (cyan, italic, pin icon). Note: Apple has **no
  clean level between suburb and city**, which is why there's no "district" line.
- **Compass short-path rotation.** The needle accumulates a continuous angle
  (`displayedHeading += angleDelta(...)`) so it never spins the long way round
  when heading wraps 359°→0°.
- **Throttling (important for rate limits).** CLGeocoder is rate-limited and
  single-request. `GeocodeService.update` only runs when moved >35 m, turned
  >25°, or >6 s elapsed, and issues requests sequentially with a 0.25 s gap.
  Probing 4 directions × up to 5 steps can be ~20 requests worst case; it stops
  early as soon as a distinct area is found. Be careful increasing frequency.
- **Screen stays awake** via `UIApplication.shared.isIdleTimerDisabled` while the
  view is visible.
- **Street fallbacks.** `thoroughfare ?? postalAddress.street ?? name`, all run
  through `nonEmpty` because Apple sometimes returns empty strings.

## 5. Build, run, signing

1. Open `Bearings.xcodeproj` in Xcode 16+.
2. Signing & Capabilities → select your **Team** (project ships with none).
3. Run to an iPhone (iOS 17+). Allow location "While Using the App."
4. In the Simulator, set a location via **Features ▸ Location ▸ Custom Location**
   (e.g. 53.333, -6.248 Dublin) to get populated data.
- Free Apple ID = 7-day provisioning (re-run weekly). Paid = 1 year.
- Export compliance handled: `ITSAppUsesNonExemptEncryption = NO` is set.

## 6. There is no Swift toolchain in the Cowork sandbox

Changes here were validated by brace/paren balance checks and manual review, not
compilation. **Always build in Xcode to verify.** A good first task for an agent
with a Mac: open the project, build, and fix any compiler errors before feature work.

## 7. Tuning knobs

- `GeocodeService.probeDistances` — how far out "next area" looks.
- `GeocodeService.update(...)` thresholds (35 m / 25° / 6 s) — refresh sensitivity.
- `GeocodeService.requestGap` — spacing between geocode calls.
- `ContentView.mapDistance` (650 m) — map zoom.
- `LocationManager` `distanceFilter` (5 m), `headingFilter` (3°).

## 8. Known limitations / gotchas

- Suburb accuracy = Apple's `subLocality` coverage. Good in Dublin/Cork; falls
  back to town name elsewhere.
- No administrative level between suburb and city in Apple data.
- Raw magnetometer heading can be jittery; smoothing not yet added.
- The debug overlay (long-press) is a dev tool; leave it or gate it behind a
  build flag before release if undesired.

## 9. App Store status

- Materials in `appstore/`: `APP_STORE_LISTING.md` (copy, keywords, categories,
  review notes, checklist), `PRIVACY_POLICY.md` (must be hosted + linked),
  `screenshot-6.9.png` (1290×2796, RGB/no alpha).
- App icon: generated, wired into the asset catalog; source `icon_source.svg`
  (four suburb zones around a central compass).
- Open decisions: reserve the name "Bearings" (an app called "Bearing" exists);
  decide **iPhone-only vs universal** (universal requires iPad screenshots);
  optionally add a second (collapsed-panel) screenshot.

## 10. Backlog / good next tasks

- Persist collapsed-panel state across launches.
- Light smoothing / low-pass filter on heading to reduce jitter.
- Optional OpenStreetMap (Nominatim) reverse-geocode for finer Irish suburbs.
- Switch `TARGETED_DEVICE_FAMILY` to iPhone-only to simplify submission.
- Add a tap-the-handle toggle in addition to swipe.
- Unit tests for `Geometry` (destinationPoint/angleDelta) and `AreaLabel` building.

## 11. Repo layout

```
Bearings/                 repo root
  Bearings.xcodeproj
  Bearings/               source (synchronized group)
  appstore/               store listing, privacy policy, screenshot
  docs/                   README screenshot + SVG source
  icon_source.svg         app icon source
  README.md  LICENSE  .gitignore  HANDOVER.md  CLAUDE.md
```
