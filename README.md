# CycleContext

A deliberately minimal, glanceable iOS app for cycling around cities where suburb
boundaries and street signs are unreliable — built for Irish cities in particular.
It answers two questions at a glance, without any interaction: **what suburb am I
in, what street am I on**, and **what are the neighbouring areas around me**.

No speed, no distance, no turn-by-turn routing — just spatial context, so you
gradually learn the city as you ride.

<p align="center">
  <img src="docs/screenshot.png" alt="CycleContext showing the current suburb and the next areas ahead, behind, left and right" width="300">
</p>

<sub>Mockup with fictional place names.</sub>

## What it shows

- A **live map** centred on you that **rotates to your heading**, so the road
  ahead is always "up".
- **You are in** — the suburb and street you're currently on.
- A **direction rose** — the next *distinct* area **ahead, behind, left and
  right** of your direction of travel. Each card shows the suburb, the city
  beneath it, and any nearby **landmark** (area of interest) in a distinct style.
- A **north compass** so you always know which way is north.
- The screen **stays awake** while the app is open.
- **Swipe down** on the bottom panel to shrink it to just your current location;
  **swipe up** to restore the direction rose.

## How it works

Everything uses Apple frameworks only — there is **no account, no API key, and
no third-party service**.

- **Location & heading** come from CoreLocation. The map and the direction rose
  both key off the device compass heading, so they turn together as you turn.
- **Area names** come from Apple's on-device-style reverse geocoder
  (`CLGeocoder`): `subLocality` → suburb, `thoroughfare` → street,
  `locality` → city, `areasOfInterest` → landmark.
- **"Next distinct area"** — for each direction the app steps outward
  (≈350 m → 2.4 km) until it reaches an area whose name differs from where you
  are, so a card never just repeats your current suburb.
- **Throttling** — reverse-geocoding is rate-limited by Apple, so requests are
  spaced out and refreshed only when you move ~35 m, turn ~25°, and at most every
  few seconds.

## Privacy

CycleContext does not collect, store, or transmit any data. Your location is used
only on-device to look up nearby place names and is never sent anywhere by the
app. Location permission is requested as **"While Using the App."**

## Build & run

Requires a Mac with **Xcode 16+** and an iPhone running **iOS 17+**.

1. Open `CycleContext.xcodeproj`.
2. Select the **CycleContext** target → **Signing & Capabilities** and choose
   your own **Team** (the committed project intentionally ships with no team set).
3. If needed, change the **Bundle Identifier** to something unique to you, e.g.
   `com.yourname.CycleContext`.
4. Pick your iPhone as the run destination and press **Run** (⌘R). On the phone,
   trust your developer certificate under
   **Settings ▸ General ▸ VPN & Device Management**, then allow location access.

> Apps installed with a free Apple ID expire after 7 days and must be re-run from
> Xcode. A paid Apple Developer account removes that limit.

## Developer / debug

Long-press the bottom info panel to open a debug overlay listing every raw
geocoder field at your current location — handy for deciding which fields to show.

## Tuning

A few constants make behaviour easy to adjust:

- `GeocodeService.probeDistances` — how far out it looks for the next area.
- `GeocodeService` throttle thresholds (`update(...)`) — refresh sensitivity.
- `ContentView.mapDistance` — map zoom level.

## Notes & limitations

Suburb accuracy depends entirely on Apple's place data. It's good across Dublin
and Cork; in smaller towns it may fall back to the town name. There is no clean
administrative level between "suburb" and "city" in Apple's data, which is why
the cards show suburb → city (plus a landmark where one exists) rather than an
intermediate district.

## Project layout

```
CycleContext/
  CycleContext.xcodeproj
  CycleContext/
    CycleContextApp.swift     App entry point
    ContentView.swift         Map + glanceable overlays, compass, direction rose, debug panel
    LocationManager.swift     CoreLocation: position, heading, course
    GeocodeService.swift      Reverse geocoding of you + the 4 neighbours (throttled)
    Geometry.swift            Destination-point / bearing maths
    Models.swift              PlaceInfo, AreaLabel, RelativeDirection
    Assets.xcassets           App icon + accent colour
  icon_source.svg             Editable source for the app icon
```

## License

Released under the MIT License — see [LICENSE](LICENSE).
