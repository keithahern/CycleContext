# Bearings — App Store submission pack

Everything you need to paste into App Store Connect. Character limits noted in
brackets; all copy below is within limits.

---

## App name  [30]
```
Bearings
```

## Subtitle  [30]
```
Streets & suburbs around you
```
*(28 chars. If "Bearings" is taken at reservation, try `Bearings: Local Area` or
`Bearings — Wayfinder`.)*

## Promotional text  [170]  *(editable any time, no review)*
```
A glanceable map for cyclists and walkers. See the suburb you're in, the street you're on, and the neighbouring areas ahead, behind, left and right. No clutter.
```

## Description  [4000]
```
Bearings helps you learn the city as you move through it.

It answers two simple questions at a glance, with no tapping and no setup: what suburb am I in and what street am I on — and what are the areas all around me.

Built for cyclists and walkers in cities where suburb boundaries and street signs are unreliable, Bearings shows just the essentials on a live map that turns with you:

• YOU ARE IN — the suburb and street at your current position.
• A DIRECTION ROSE — the next distinct area ahead, behind, to your left and to your right, so you build a mental map of how neighbourhoods fit together. Each card shows the suburb, its city, and any nearby landmark.
• A NORTH COMPASS — always know which way you're facing.
• A LIVE MAP that rotates to your heading, so the road ahead is always "up".

Bearings deliberately leaves out speed, distance and turn-by-turn directions. It isn't a sat-nav — it's spatial context. The kind of quiet awareness that, over a few rides or walks, teaches you a city.

Designed to be glanceable:
• No interaction required — mount your phone and just look.
• The screen stays awake while the app is open.
• Swipe down to shrink the panel to just your current location; swipe up to bring the surrounding areas back.

Private by design:
• No account, no sign-in, no ads.
• Nothing is collected, stored or transmitted.
• Your location is used only on your device to look up nearby place names.

Bearings works best in cities with good neighbourhood data. Place names come from Apple Maps; accuracy varies by area.
```

## Keywords  [100]  *(comma-separated, no spaces)*
```
suburb,neighbourhood,cycling,walking,compass,orientation,street,local,wayfinding,heading,area,bike
```
*(97 chars. Don't repeat words already in the app name/subtitle — Apple indexes
those separately.)*

## What's New (release notes for 1.0)  [4000]
```
First release of Bearings.

• Live, heading-up map centred on you.
• Current suburb and street.
• The next distinct suburb ahead, behind, left and right, with city and nearby landmarks.
• North compass.
• Swipe down to shrink the panel to just your location.
```

---

## Categories
- Primary: **Navigation**
- Secondary: **Travel**

## Age rating
- **4+** (no objectionable content). Answer "None" to every content question.

## Pricing
- **Free.** No in-app purchases.

## App Privacy (the "nutrition label" questionnaire)
- **Data collection: No, we do not collect data from this app.**
- No tracking. No third-party SDKs.
- (This is accurate: the app only calls Apple's on-device location + geocoding
  and never sends data anywhere.)

## Export compliance
- Uses no non-exempt encryption. The key `ITSAppUsesNonExemptEncryption = NO`
  is already set in the project, so App Store Connect won't prompt you.

## Sign-in / demo account
- **Not required.** Leave "Sign-in required" off.

## App Review information — notes to reviewer
```
Bearings is a glanceable orientation app for cyclists and walkers. There is no login or account.

To test:
1. Launch the app and allow location access ("While Using the App").
2. The app shows the suburb and street at your current location, plus the next distinct suburb in each of four directions relative to your heading, and a north compass over a heading-up map.
3. In the Simulator, set a location via Features ▸ Location ▸ Custom Location (e.g. 53.333, -6.248 for Dublin) to see populated data. On a device, simply walk or cycle.

Notes:
• Location is used only on-device for reverse geocoding (place names). Nothing is collected or transmitted.
• A developer debug overlay (long-press the bottom panel) lists raw geocoder fields; it is harmless and can be ignored.
```

## Contact / URLs to fill in
- **Support URL** (required): e.g. `https://github.com/<your-username>/Bearings`
- **Marketing URL** (optional): same or a landing page.
- **Privacy Policy URL** (required): host `appstore/PRIVACY_POLICY.md` somewhere
  public — GitHub Pages, or the raw file URL works:
  `https://raw.githubusercontent.com/<your-username>/Bearings/main/appstore/PRIVACY_POLICY.md`
- **Copyright**: `© 2026 Keith Ahern`

---

## Screenshots
- Provided: `appstore/screenshot-6.9.png` (1290 × 2796, iPhone 6.9"/6.7").
  This size is accepted as the required iPhone screenshot.
- You may add up to 10. A good second shot is the collapsed panel (swipe-down)
  state — say the word and I'll generate it.
- **iPad note:** the project currently targets iPhone **and** iPad
  (`TARGETED_DEVICE_FAMILY = "1,2"`). If you keep iPad support you must also
  upload iPad screenshots (e.g. 2048 × 2732). Simplest path for a phone-first
  cycling app: set the target to **iPhone only** (`TARGETED_DEVICE_FAMILY = 1`)
  and you won't need iPad assets. I can make that change if you want.

## Pre-submission checklist
- [ ] Reserve the name "Bearings" in App Store Connect (confirms availability).
- [ ] Set your Team and a unique Bundle ID (currently `ie.keithahern.Bearings`).
- [ ] Add a 1024×1024 marketing icon (App Store Connect pulls it from the app’s
      asset catalog automatically on upload — already present).
- [ ] Fill Support URL + Privacy Policy URL.
- [ ] Archive (Product ▸ Archive) and upload via Xcode Organizer or Transporter.
- [ ] Complete App Privacy = "Data Not Collected".
- [ ] Submit for review.
```
