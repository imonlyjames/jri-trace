# JRI Breadcrumb Route Memory

## Decision

Build one local, privacy-first breadcrumb system that becomes the historical source for four features:

1. personal travel-time learning
2. dwell detection
3. repeat-route memory / route playback
4. the driver's blue-sand heat map

The breadcrumb is evidence, not a routing decision. HERE continues to provide the deterministic road network, live traffic, restrictions, and truck route. JRI learns what actually happens to this driver and this run over time.

## Where it fits in the current app

Current location flow:

`Core Location -> JRLocation.fix -> AppModel / map / routing`

Add:

`Core Location -> JRLocation.fix -> BreadcrumbRecorder -> BreadcrumbStore`

Then derive:

`BreadcrumbStore -> TripBuilder -> RouteMemory`

`BreadcrumbStore -> DwellAnalyzer`

`BreadcrumbStore -> HeatmapFeed -> Mapbox HeatmapLayer`

`RouteMemory + HERE current route facts -> JRMind -> driver briefing`

JRMind must not manufacture any of these facts. It only interprets the stored history plus current deterministic facts.

## Current-code finding

`Location.swift` is already a good upstream sensor seam. It uses real `CLLocation`, `kCLLocationAccuracyBestForNavigation`, and a 5 m `distanceFilter`, and it explicitly refuses fake location state.

However, the current package only declares **When In Use** location permission and the current `JRLocation` does not enable background location delivery. A full breadcrumb record cannot be promised while the app is backgrounded or the phone is locked until that is deliberately added.

## The crumb

Use a fixed **10-second logical cadence** while a run is active.

Important: do not ask iOS for "a GPS fix exactly every 10 seconds." Core Location controls physical fix delivery. `BreadcrumbRecorder` should consume real fixes and normalize them into 10-second time buckets.

For each 10-second bucket:

- choose the newest sufficiently fresh real fix in that bucket
- write one crumb
- if there is no trustworthy fix, write no coordinate and preserve the gap rather than inventing one

This preserves the fixed-time math James wants without pretending iOS timers or GPS hardware are perfectly periodic.

### Minimum useful crumb

A practical binary record:

| Field | Suggested representation | Bytes |
|---|---:|---:|
| timestamp | UInt64 milliseconds | 8 |
| latitude | Int32, degrees x 1e7 | 4 |
| longitude | Int32, degrees x 1e7 | 4 |
| horizontal accuracy | UInt16, decimeters/meters scale | 2 |
| speed | UInt16, centimeters/sec | 2 |
| course | UInt16, hundredths of degree | 2 |
| flags | UInt16 | 2 |
| **packed total** | | **24 bytes** |

A 32-byte aligned record is also perfectly reasonable and simpler to evolve.

The run/trip identifier should live in the containing file/table rather than being repeated in every crumb.

### Why timestamp still belongs in the crumb

Even with a nominal 10-second cadence, timestamps are required to identify gaps caused by:

- app suspension
- GPS loss
- device restart
- permission changes
- tunnels / urban canyons
- deliberate tracking pauses

Without timestamps, missing data can look like valid dwell time.

## Storage reality

At one 32-byte crumb every 10 seconds:

- 6 crumbs/minute
- 360 crumbs/hour
- 8,640 crumbs/day if tracking 24 hours
- about 276 KB/day raw
- about 8.3 MB for 30 continuous days

For a more realistic 10 driving hours/day:

- 3,600 crumbs/day
- about 115 KB/day raw
- about 3.5 MB for 30 days

So raw binary crumb storage is cheap. JSON would waste several times more space and is unnecessary for the hot path.

## 30-day policy

Do **not** simply delete intelligence at day 30.

Use two tiers:

### Hot history — 30 days

Keep the full crumb stream for:

- exact playback
- detailed heat map
- dwell correction
- debugging
- recent route comparison

### Learned history — long term

After raw crumbs age out, retain compact summaries:

- origin cell
- destination cell
- optional ordered stop signature
- departure time bucket
- weekday/weekend
- actual travel duration
- dwell per stop
- distance traveled
- sample count
- median
- spread / reliability
- most recent observation date

This allows JRI to keep getting smarter without retaining an infinite trail of precise coordinates.

## Blue-sand heat map

James's visual analogy is correct.

Because every valid crumb represents approximately the same amount of time, **crumb density is time density**.

At a 10-second cadence:

- 6 crumbs ~= 1 minute present
- 60 crumbs ~= 10 minutes present
- 120 crumbs ~= 20 minutes present

A road driven repeatedly becomes a thin recurring blue trace.

A dock, yard, gate, fuel stop, or customer where the driver sits becomes a dense pile of blue "sand."

### Rendering

The current app already uses Mapbox Maps v11. Mapbox has a native `HeatmapLayer` that accepts point data and calculates a density surface. Use a local GeoJSON source generated from stored crumbs or from aggregated spatial cells.

Suggested visual behavior:

- sparse history: faint cool blue
- repeated history: deeper / brighter blue
- heavy dwell: larger and more intense region
- optionally transition from heatmap to individual crumb/circle detail as the driver zooms in

Do not make red automatically mean "bad" here. This visualization represents familiarity / accumulated presence, not danger. Keeping it within the JRI blue family better matches the meaning.

## Spatial aggregation

For rendering and long-term statistics, bin crumbs into small geographic cells rather than treating millions of points independently.

Start simple: a local fixed grid approximately 20-30 meters across at normal trucking latitudes, or another stable cell identifier.

Each cell can hold:

- crumb count
- total implied seconds
- first seen
- last seen
- visit count

The raw 30-day crumbs remain available for detailed playback; cells power fast maps and summaries.

## Dwell from crumbs

Breadcrumbs can infer dwell without a separate stopwatch.

A first practical rule:

1. group consecutive 10-second crumbs within roughly a 25-40 m area
2. ignore isolated low-accuracy fixes
3. when the cluster persists at least 30-60 seconds, begin a candidate dwell
4. end it after the driver has clearly moved away for multiple buckets
5. total dwell = count of valid stationary buckets x 10 seconds, adjusted for actual timestamps at gaps

JRI can associate a dwell cluster to a known stop when the cluster overlaps the stop's destination area.

The current manual `arrivedAt` / `completedAt` model can remain the authoritative driver confirmation. Breadcrumb inference can backfill and assist it, matching the existing "the driver confirms, the sensors remember" philosophy already present in `Model.swift`.

## Personal travel-time learning

Do this by **leg**, not only by whole run.

A learned leg key can be:

`origin area -> destination area`

with optional context:

- weekday vs weekend
- broad departure-time band
- truck profile / vehicle class if relevant

For the first few runs, HERE remains the baseline.

After **5 completed comparable trips**, JRI can show a provisional personal median.

Example:

- HERE current estimate: 47 min
- driver's five observed trips: 49, 51, 52, 55, 63
- personal median: 52 min

JRI can say:

`HERE says 47 min. Your recent median is 52 min. Planning on 52.`

This is better than blindly replacing HERE. HERE knows current road/traffic conditions; JRI knows the driver's real operating history. The product advantage comes from combining them and clearly showing the source of each fact.

With more history, store a dispersion metric such as median absolute deviation or percentiles so JRI can distinguish a reliable 52-minute leg from a wildly variable one.

## Route familiarity

A repeated route can be recognized by comparing its ordered destination sequence and/or the spatial path of its crumbs.

This enables future JRI statements such as:

- `You've run this leg 18 times.`
- `Your median is 52 minutes.`
- `This run is usually 6 minutes slower on weekday mornings.`
- `You typically spend 17 minutes at this dock.`

Those are device-earned facts, which fits the JRMind rule: the mind may interpret facts, but may not source them.

## Background-location requirement

Apple documents that continuous background updates require deliberate background-location support. The current JRI package is not configured for that.

Before calling breadcrumbs a complete trip recorder, add the appropriate background location mode/session and give the driver explicit, honest UX explaining when route learning is active.

Do not hide this behind the general permission flow. Tracking precise driving history is materially different from using location to show the current position.

## Battery strategy

Keep the **logical breadcrumb cadence fixed** at 10 seconds, but let Core Location manage real fix production.

JRI should not force a separate GPS acquisition every ten seconds. Apple explicitly recommends choosing appropriate accuracy/distance settings and letting Core Location optimize power.

For active navigation, the current `bestForNavigation` + 5 m filter is defensible. Outside an active run, stop high-accuracy breadcrumb collection entirely and use lower-power system mechanisms if JRI later needs visit awareness.

## Proposed types

```swift
struct JRBreadcrumb {
    let timestampMS: UInt64
    let latitudeE7: Int32
    let longitudeE7: Int32
    let accuracyDM: UInt16
    let speedCMS: UInt16
    let courseCentiDeg: UInt16
    let flags: UInt16
}
```

```swift
actor BreadcrumbRecorder
actor BreadcrumbStore
actor TripBuilder
actor DwellAnalyzer
actor RouteMemory
```

Responsibilities stay narrow:

- `JRLocation`: obtains honest device location
- `BreadcrumbRecorder`: converts real location updates into the 10-second crumb cadence
- `BreadcrumbStore`: append/read/expire raw crumbs
- `TripBuilder`: segments crumbs into trips/legs
- `DwellAnalyzer`: derives dwell clusters
- `RouteMemory`: calculates medians, sample counts and reliability
- map layer: visualization only
- `JRMind`: interprets results for the driver, never invents them

## MVP order

### Phase 1 — Record

- active-run-only breadcrumbs
- 10-second logical buckets
- local binary/SQLite persistence
- 30-day raw retention
- trip start/end boundaries

### Phase 2 — Understand

- leg duration
- median after 5 comparable trips
- dwell clusters
- route/stop association
- long-term aggregate summaries

### Phase 3 — Show

- blue-sand Mapbox heatmap
- route playback line
- tap a hot area to reveal visits and typical dwell

### Phase 4 — Speak

Feed only derived, auditable facts to `JRMind`:

- historical median vs HERE estimate
- abnormal delay
- typical dwell
- route familiarity

## Product principle

**HERE knows the roads. JRI learns the run.**

That is the cleanest boundary.

JRI should not discard HERE once personal history exists. It should let deterministic routing answer what the network looks like now and let device history answer what repeatedly happens to this driver.

The combination is more valuable than either source alone.

## Research references

- Apple Core Location, `CLLocationManager`: https://developer.apple.com/documentation/corelocation/cllocationmanager
- Apple, Getting the current location of a device: https://developer.apple.com/documentation/corelocation/getting-the-current-location-of-a-device
- Apple, Handling location updates in the background: https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background
- Apple, `allowsBackgroundLocationUpdates`: https://developer.apple.com/documentation/corelocation/cllocationmanager/allowsbackgroundlocationupdates
- Apple, `CLVisit`: https://developer.apple.com/documentation/corelocation/clvisit
- Mapbox Maps SDK for iOS, `HeatmapLayer`: https://docs.mapbox.com/ios/maps/api/latest/documentation/mapboxmaps/heatmaplayer
- Mapbox Maps SDK for iOS, sources and layers: https://docs.mapbox.com/ios/maps/guides/styles/work-with-layers/
