# Integration Brief — Personal Predictive Travel + Breadcrumb + Ready to Roll

**Author:** Trace (Builder chair, read-level)
**Date:** 2026-08-20
**Tickets integrated:** `PERSONAL-PREDICTIVE-TRAVEL-INTELLIGENCE.md`, `BREADCRUMB-ROUTE-MEMORY.md`,
`READY-TO-ROLL-DESIGN-BRIEF.md` (all in `docs/design/`).

**Rung / provenance caveat:** this brief is grounded in a **real code audit** of the imported
snapshot **cut `JRI-B-08-19-11-20-00`** at `app/JRI.swiftpm/` — not James's live
`/Users/husband/JRI V4 0001` working tree. Every `file:line` below is from that snapshot. If the
live tree has moved since the 2026-08-19 zip, re-verify the cited seams before landing code.
Nothing here has been built or run. **Rulings and review-driven refinements landed 2026-08-20 are
recorded in the Decisions block immediately below and take precedence over any earlier wording in
§§1–10.**

---

## Decisions — rulings + review refinements (2026-08-20)

### Rulings (James)
- **HERE `typicalDuration`/`baseDuration` decode — GO. LANDED this pass** in `HereRouting.swift`
  (optional decode + leg-complete totals surfaced as `JRRouteSolution.typicalDriveMinutes` /
  `.baseDriveMinutes`; nothing consumes them yet). Rung: edited + statically self-checked, **not
  compiled** (no toolchain in this chair).
- **Background location — OUT for the first cut.** MVP is **foreground-only**. Isolate the location
  session config so enabling background modes later is a trivial one-line change, but do **not** build
  the App-Review / privacy-UX / battery path until the foreground evidence loop is proven.
- **Personal Travel Prediction — opt-in OFF by default.**
- **Sequence — Ready to Roll BEFORE the breadcrumb MVP.** Ready to Roll ships on deterministic HERE
  facts first to establish the signature surface; the personal layer plugs in later.
- **Heatmap — DEFERRED. Not MVP.**
- **Blocked-work — confirmed clear.** The §6 Anchor confinement ticket (silence law, forbidden
  inventory, mangled-stop-name rules) does **not** block the headless breadcrumb pipeline. Keep
  recording isolated from ownship / drive-mode rendering.

### Review-driven refinements (folded; each extends the section noted)
1. **Prediction calibration loop** (extends §5, §9) — per completed trip, persist: JRI's prediction,
   HERE's estimate, the actual, whether the route variant matched, whether arrival fell in the
   predicted window. Derive `MAE(HERE)` vs `MAE(JRI)`, % arrivals within window, false-confidence
   rate, variant-misclassification rate. This is the instrument that proves JRI is actually better,
   not just louder — a required honesty mechanism, not analytics polish.
2. **Reliability-tail planning for deadlines** (extends §5, §6) — when the driver has an arrival
   deadline, plan toward the tail (≈ **P75 + buffer**), not the median. "If you must be there by
   9:00, plan for the slower end of your history." Median stays the default central estimate; the
   tail governs deadline-critical planning.
3. **Explicit, recoverable trip state machine** (extends §4, §5) —
   `enum JRTripState { inactive, preparing, active, paused, possiblyEnded, ended }`. Never infer trip
   state from scattered booleans; persist enough to recover an in-progress trip across app
   termination / crash / restart / permission change / background suspension. A crash mid-drive must
   not silently lose the trip.
4. **Map-match confidence weighting + unusual-trip exclusion** (extends §5, §9) — store map-match
   confidence per trip; low-confidence trips are marked provisional and must not strongly move
   predictions; let the driver flag a trip as unusual (accident / detour / weather / loading /
   wrong-route / one-off) to exclude it from learning. Weak or atypical evidence must not poison a
   variant's statistics.
5. **Advisory operating-hours language** (extends §6, §10) — Places hours are advisory: render
   "Reported closes 4:00 PM", never "Guaranteed open"; a driver-entered appointment/window
   **outranks** third-party hours. (Direct application of never-fake-data.)
6. **Combine-consistent observation** (extends §2, §4) — the app is `@Published`/Combine today with a
   pending wholesale Observation migration; the breadcrumb module observes `JRLocation.shared.$fix`
   via Combine and does **not** introduce `@Observable`, to avoid a half-migrated codebase. It
   migrates with the rest when that sweep happens.

> **Pending:** `JRI-AGENT-REVIEW.md` §7–22 (Apple coding techniques, engine-by-engine advice, risk
> register, acceptance criteria) are **not yet ingested** — the attachment did not reach this
> session. A further refinement pass will fold them in once received.

---

## 1. Ticket summary

### What each ticket adds
| Ticket | Layer | Adds |
|---|---|---|
| BREADCRUMB-ROUTE-MEMORY | Data / infra | On-device 10-second logical crumbs during active trips; pipeline Core Location → BreadcrumbRecorder → BreadcrumbStore → TripBuilder → DwellAnalyzer → RouteMemory; 30-day raw + long-term learned tiers; blue-sand heatmap; per-leg travel-time learning. Flags the missing background-location config. |
| PERSONAL-PREDICTIVE-TRAVEL-INTELLIGENCE | Algorithm / product | Fuses personal history (median, P25/P75, route variants, dwell) with HERE `duration`/`typicalDuration`/`baseDuration`; prediction ladder (0–2 / 3–4 / 5–9 / 10+); fusion `PersonalBaseline + (HERELive − HERETypical)`; confidence; departure-time intelligence; a `JRPersonalTravelFacts` packet for JRMind. |
| READY-TO-ROLL (design brief) | Surface / UX | A signature preflight screen: J.R. briefing, verification hierarchy, run timeline, meaningful timing, open-at-arrival, truck-appropriateness, attention hierarchy, one Start Drive action. Liquid Glass, not a card grid. |

### How they relate
One stack, three layers: **Breadcrumb (record) → Predictive (learn/predict) → Ready to Roll (show)**.
Predictive is the bridge — it consumes Breadcrumb's `RouteMemory` plus HERE facts and emits fact
packets that BOTH Ready to Roll (visual) and JRMind (spoken) render. This is the same spine the app
already enforces in code: *the mind may not source facts* (see §7).

### Overlaps
- The crumb record, 10-second cadence, retention tiers, heatmap, prediction ladder, median-first
  stats, and fusion are **defined in both** the Breadcrumb and Predictive docs — consistent, but
  **two specs of the same types**. Unify to one canonical definition before coding (the crumb is a
  24/32-byte binary layout in Breadcrumb, a logical field list in Predictive — reconcile to one).
- Prediction ladder: both place "provisional" at 5 comparable trips. Adopt as canonical.
- Heatmap: both say blue family, density = time, viz-only. Consistent.
- Ready to Roll's timing / open-at-arrival / truck findings overlap with **HERE facts the app
  already computes**, not necessarily the new personal layer — so Ready to Roll can ship on HERE
  facts alone, before any personal prediction exists.

### Conflicts if handled carelessly
- **Route-variant bucketing** — both docs forbid mixing variants into one median; the *code* must
  enforce it. Naive origin→destination keying silently violates it.
- **JRMind overreach** — predictions + a briefing tempt number-massaging in the mind. Forbidden;
  the fact-packet boundary must stay strict (§7).
- **Background GPS vs privacy** — the heatmap/predictive value implies background location; doing
  it silently violates the privacy model. A "route learning is active" UX must gate it.
- **Phase-plan / blocked-work coupling** — Ready to Roll is a Phase-One interface surface (safe);
  breadcrumb *recording* sits near the fenced ownship/drive-mode work (RULING-20260819T2032-ANCH).
  Recording must be an isolated headless pipeline that never touches ownship rendering.
- **Route recommendation drift** — "best route today" edges toward a routing decision; it stays
  advisory. HERE still routes; personal preference never silently overrides HERE.

---

## 2. Existing-code audit (verified in the snapshot)

### Location / sensor — `Location.swift`
- `@MainActor final class JRLocation: ObservableObject`, singleton `.shared`; owns
  `CLLocationManager` (`:52`). Exposes Apple's `CLLocation` directly: `@Published private(set) var
  fix: CLLocation?` (`:27`) — **no custom fix struct**. Also `heading`, `smoothHeading`,
  `authorization`, `failure`, computed `isFresh`/`age`/`metres(to:)`.
- `desiredAccuracy = kCLLocationAccuracyBestForNavigation`, `distanceFilter = 5`, `headingFilter =
  2` (`:67-69`).
- **`requestWhenInUseAuthorization()` only** (`:85`). `requestAlwaysAuthorization` is **absent** (it
  will *accept* `.authorizedAlways` if already granted, but never asks).
- **No background config anywhere** — no `allowsBackgroundLocationUpdates`,
  `pausesLocationUpdatesAutomatically`, `CLBackgroundActivitySession`, `CLLocationUpdate.liveUpdates`,
  and **no `UIBackgroundModes`** in `AppInfo.plist`.
- Honesty guards: staleness surfaced not dropped (`freshnessWindow = 60`), nil-until-real contract
  (no seeded coordinate), heading-accuracy guard. **No mock-GPS guard** (no
  `sourceInformation.isSimulatedBySoftware`) and **no `horizontalAccuracy` sanity check** on intake
  (`didUpdateLocations :125-135` assigns `locs.last` straight through).
- Seam: `didUpdateLocations` sets `fix`, writes single-slot `Persist.lastFix`, logs
  `JRFlightRecorder.log("gps.fix", …)`. Consumers **pull** `JRLocation.shared.fix`; it is **not**
  pushed into `AppModel`.

### Persistence — `Persistence.swift`
- `enum Persist` over `UserDefaults.standard`; Codable structs → `JSONEncoder` → `Data` under keys.
  **Not** SQLite, **not** a standalone file store.
- The **only** append-only on-disk store is `JRFlightRecorder` → `Documents/jri-flight.jsonl`
  (diagnostics; the only persisted position record today, one `gps.fix` line per fix).
- Persists onboarding, vehicles, places, recents, chips, `lastFix` (single overwritten slot),
  perms, wallet. **Not** persisted: today's route/stops/solve/arrival/dwell, and no `savedRoutes`.
- Explicit hole (`:29-34`): today's route/arrival/dwell "stays session state until there is a ruling
  and a real route ledger behind it … this file is where its storage would land."

### App model — `Model.swift`
- `final class AppModel: ObservableObject` (`:330`). Location is **pulled**, not observed.
- `struct Stop` (`:209-273`) already carries the arrival/dwell vocabulary:
  `arrivedAt`, `completedAt`, `sensedArrivalAt`, `dwell: Int?`, plus `bizHours`, `lat/lon`.
- `struct SavedRoute` (`:198-204`): `name, stopCount, finishedAt, summary` — **counts + summary
  only, session-only, not persisted**. The only trip-like type. No `Trip`/`Leg`/`Waypoint`.
- Arrival machinery: `senseArrival`/`confirmArrival`, `arrivalRadiusMeters = 150`; **dwell is
  driver-entered and never computed** (doctrine `:684-687`, "driver confirms, sensors remember").
- **Named-but-empty seam** for exactly this work: `Model.swift:1768` —
  `// WIRE: run end → visit records + run coverage; saving writes a reusable route [RouteLedger]`.
- **Absent:** any breadcrumb / trip-history / route-memory / GPS-trace recording (grep-confirmed).

### HERE routing — `HereRouting.swift`, `FlexiblePolyline.swift`
- `actor HereRouting.solve(nodes:isTruck:rig:departAt:)` → HERE **Routing v8** (`/v8/routes`, `:229`).
  Truck params conditional on a captured rig; `departureTime` conditional (live-traffic switch).
- **Decodes only `duration`** (`struct Summary { duration; length }` `:309`). **`typicalDuration`
  and `baseDuration` are absent** (grep-confirmed). **No route-matching** call exists.
- Result `struct JRRouteSolution` (`:95-117`): `miles`, `driveMinutes`, `legs`, `geometry`,
  `truckModeApplied`, `noticeCodes`/`notices` (restrictions ride here), `maneuvers`.
- `FlexiblePolyline` is **decode-only** (v1); emits `RouteCoord{lat,lng}`.

### Places — `PlacesService.swift`
- Google Places (`actor PlacesService`). Text Search path sets `metres`; the Autocomplete fallback
  (no fix) leaves `metres == nil` — this is the Rita "rows show no distance" finding, and it is
  path-specific, not global.

### Map — `MapboxWorld.swift`
- Mapbox Maps **11.28.2**, SwiftUI `Map` content-builder API (declarative), **not** UIKit.
- All drawing via the annotation API: `PolylineAnnotationGroup` (route casing+core),
  `MapViewAnnotation` (rigMark, stopPins, confirmPin, ownship). **No `HeatmapLayer`,
  `GeoJSONSource`, `addSource/addLayer`, or `StyleManager`** are used (the file flags that a
  non-annotation style layer would need StyleManager — deferred).
- Ownship in this file is a **geographic** annotation `MapViewAnnotation(coordinate: ownship.drawn)`
  gated by `anchorOwnshipToGround`. The **screen-centre drive HUD pointer is a separate mechanism,
  not in this file** (drive-mode work).

### Mind / voice — `Voice/JRMind.swift`, `Voice/VoiceSeam.swift`, `Mind.swift`
- The mind: `@MainActor final class JRMind` singleton `.shared`. One entry point
  `func words(for packet: JRFactPacket) async -> String?` (`:171`).
- `struct JRFactPacket` (`:35-51`): `var facts: [String:String]` (pre-formatted strings), `let
  moment: JRMoment`, builder `.with(k, v)` (drops nil/empty).
- **Fact fence in code:** `audit(_:against:)` (`:234-245`) extracts every number in the utterance
  and requires it be a subset of the packet's numbers; a hallucinated number is discarded and the
  deterministic `JRMoment.reflex` template speaks instead.
- `JRMoment` (`:55-89`): only `.preTripBrief` is fired; `.etaSlipped`, `.arrivalSummary` are
  **wired-but-unfired** (defined with deadlines + reflex templates, no call site).
- Assembly pattern: `AppModel.speakPreTripBrief()` (`Model.swift:745-755`) builds the packet with
  `.with(...)` from already-formatted labels (`milesLabel`/`driveLabel` `:882-883`) and calls
  `JRMind.shared.words(for:)`; fired after a solve completes (`Model.swift:1239`).
- `VoiceSeam.swift`: `JRVoice.shared.say(text)` speaks a caller-supplied, doctrine-clean line;
  `ProsodySpec` already has **provenance tiers** `systemChecked` / `inferred` / `driverAttested`.
  The voice layer never sources facts. `Mind.swift` is only the Garage settings row.

### UI / Liquid Glass — `DesignSystem.swift`, `Components.swift`, `JRIButton.swift`, `Window.swift`, `RouteHub.swift`, `DatumTray.swift`, `Sheets.swift`
- Glass primitive: `GlassPane<S: Shape>` (`Components.swift:222`) + `.glass(_:tint:)` modifier;
  material is strictly a background layer (content never composited in). `enum GlassTint {light,
  medium, dark}`. Buttons are glass directly via `.glassEffect(Glass.regular.tint(_).interactive
  (true))`.
- Colour tokens `DS.Color` (`DesignSystem.swift:83-136`): `data`(white — **money**), `truth`
  (green — go), `voice`(cyan — **J.R. only**), `attention`(amber), `critical`(red),
  `provider`(magenta — **paid**), `unknown`(grey), `chrome`, `bg`. Light law
  (`JRIButton.swift:287-345`): amber = needs the driver; green = ready to advance; purple/`provider`
  = money authority.
- Datum HUD: `DatumTray` (`DatumTray.swift:52`), seats STOPS·DRIVE·STOP TIME·FUEL·HOME BY, each its
  own `GlassPane`, absent-until-earned; HOME BY is a **gauge**, amber only past the driver's target.
- `JRIButton`: sizes `{hero, floatingHero(alias of hero), large, regular, compact}`; kinds
  `{primary, secondary, tertiary, destructive, chip}`; states `{dull, plain, ready, working, paid,
  solid, blocked}`; `progress: Double?` fill. (`visualPrototypeOnly` was **deleted** 2026-08-19.)
- Screen system: `enum Screen` (`Model.swift:28-32`) with `@Published var screen`; `func go(_:)`.
  **One composition switch**: `RootView.screenBody` (`App.swift:130-154`). `WorldLayer` mounted once
  for `.route || .drive` (`App.swift:68`). `TheWindow` bottom action mounted once.
- `struct WindowFace` (`Window.swift:35-60`) = the ONE next act per screen; table
  `AppModel.windowFace` (`Window.swift:537-644`); view-local screens publish `windowOverride`.
- **plan → preview → drive:** there is **no dedicated Preview/Ready screen**. "Preview" is a
  **sub-state of `.route` keyed on `app.isPlanned`** — the "glass receipt over satellite" =
  `driveOrder` strip + `DatumTray()` + `handoverDisclosure` (`RouteHub.swift:787-795`), with the
  `.planned` "Start Drive" `WindowFace`. Transition: `.planned` tap → `everythingTap()` →
  `acceptRun()` → `screen = .drive` (`Model.swift:1317`).
- Sheets: one `.sheet(item: $app.sheet)` host; every sheet body is `SheetShell(title, face){content}`
  (`Components.swift:528`); detents `[.fraction(0.7), .large]`.

---

## 3. Gap analysis
| Capability | Status | Evidence / note |
|---|---|---|
| Honest foreground GPS sensor | **Supported** | `JRLocation`, nil-until-real, staleness surfaced. |
| Arrival/dwell vocabulary | **Supported** | `Stop.arrivedAt/completedAt/sensedArrivalAt/dwell`, `senseArrival/confirmArrival`. |
| Fact→mind boundary | **Supported (strong)** | `JRFactPacket` + `audit()` fence in `JRMind`. Rule 2 already enforced in code. |
| Liquid Glass surfaces, colour law, datum gauge, Start Drive action | **Supported** | `GlassPane`, `DS.Color`, `DatumTray`, `.planned` WindowFace. |
| Preview / "receipt" surface to grow Ready to Roll from | **Partial** | `.route`+`isPlanned` already renders driveOrder + DatumTray + handover; needs briefing/verification/timeline enrichment. |
| Provenance tiers for confidence | **Partial** | `ProsodySpec` tiers `systemChecked/inferred/driverAttested` exist for voice; no data-model confidence type yet. |
| HERE fusion inputs (`typicalDuration`, `baseDuration`) | **Missing** | Only `duration` decoded. Fusion formula uncomputable until added. |
| HERE Route Matching (route signatures) | **Missing** | No matching endpoint. MVP needs a geometry-based signature or this add. |
| Breadcrumb pipeline (recorder→store→trip→dwell→routememory→predictor) | **Missing** | Greenfield; `RouteLedger` seam named but empty (`Model.swift:1768`). |
| Persistent crumb/trip store | **Missing** | Persistence is UserDefaults whole-blob; needs a new append-capable store. |
| `JRPersonalTravelFacts` typed fact struct | **Missing** | Only the flat `JRFactPacket` exists. |
| Blue-sand heatmap | **Missing** | No `HeatmapLayer`/`GeoJSONSource`; needs the unused imperative StyleManager seam. |
| Background location | **Blocked (permission/arch)** | When-In-Use only, no plist background mode. Rule 12 + a ruling required. |
| Full drive-mode ownship/anchor | **Blocked (phase/ruling)** | RULING-20260819T2032-ANCH fenced; phase plan rules 13–14. Not required by this MVP if recording stays headless. |

---

## 4. Proposed architecture

New isolated module (suggested group `Breadcrumbs/`), headless, no drive-mode coupling:

```
Core Location (JRLocation.$fix)         [existing, observe the @Published fix]
        │
        ▼
BreadcrumbRecorder   actor  — real fixes → 10s logical buckets; accuracy/quality filter;
        │                     preserve gaps; ACTIVE-TRIP ONLY
        ▼
BreadcrumbStore      actor  — append-only binary/SQLite in Documents; 30-day raw expiry
        │
        ▼
TripBuilder          actor  — segment crumbs into trips/legs; start/end from movement +
        │                     existing senseArrival/confirmArrival/endRun
        ├────────────► DwellAnalyzer  actor — cluster dwell; BACKFILL Stop.dwell, never override
        ▼
RouteMemory          actor  — per (leg × variant × time-bucket): median, P25/P75, count, recency;
        │                     long-term learned summaries
        ▼
PersonalPredictor           — RouteMemory + HERE facts → JRPersonalTravelFacts (typed)
        │
        ├──► JRPersonalTravelFacts ──► Ready to Roll UI (typed, rendered directly)
        └──► flatten to JRFactPacket.with(...) ──► JRMind.words(for:) ──► JRVoice.say  (spoken)
```

| Component | Kind | Attaches to (real seam) |
|---|---|---|
| `JRBreadcrumb` | value type | new; canonical crumb (reconcile the two ticket specs) |
| `BreadcrumbRecorder` | actor | observes `JRLocation.shared.$fix` (today pull-only; this is the first observer) |
| `BreadcrumbStore` | actor | new append store in `Documents/` (precedent: `JRFlightRecorder` jsonl); **not** `Persist` |
| `TripBuilder` | actor | trip start/end aligned to `endRun()`/arrival machinery; fills the `RouteLedger` seam (`Model.swift:1768`) |
| `DwellAnalyzer` | actor | backfills `Stop.dwell`/`arrivedAt` — assist only (dwell-never-computed doctrine) |
| `RouteMemory` | actor | new; the learned summaries the `RouteLedger` comment anticipates |
| `PersonalPredictor` | struct/actor | consumes `RouteMemory` + `JRRouteSolution` (after HERE fields added) |
| `JRPersonalTravelFacts` | value type | new typed facts struct (per ticket §23) |
| Ready to Roll | UI | **recommended:** enrich the existing `.route`+`isPlanned` preview (reuse `WorldLayer`, `DatumTray`, `.planned` "Start Drive"); **alt:** a new `Screen` case |
| verification states | UI | `DS.Color`: `truth`=verified, `attention`=needs-decision, `unknown`=learning/not-checked |
| J.R. briefing | UI | glass surface, `voice`(cyan) accent; text from `JRMind` phrasing a fact packet |
| blue-sand heatmap feed | data→map | new `HeatmapFeed` → GeoJSON → Mapbox `HeatmapLayer` via the **imperative StyleManager seam** (currently unused) |

---

## 5. Data model

Canonical crumb (reconciling both tickets — the Breadcrumb binary layout is authoritative):
```swift
struct JRBreadcrumb {            // 32-byte aligned; run id lives in the containing file, not per-crumb
    let timestampMS: UInt64      // gap detection requires real timestamps even at 10s cadence
    let latitudeE7:  Int32        // degrees × 1e7
    let longitudeE7: Int32
    let accuracyDM:  UInt16       // horizontal accuracy
    let speedCMS:    UInt16
    let courseCentiDeg: UInt16
    let flags:       UInt16       // gap / low-accuracy / trip-boundary bits
}
```

```swift
struct JRTrip {                   // fills the RouteLedger seam (Model.swift:1768)
    let id: UUID
    let start, end: Date
    let originClusterID, destinationClusterID: UUID
    let elapsed, moving, dwell: TimeInterval
    let distanceMeters: Double
    let crumbRange: Range<Int>    // into the crumb log
    let routeSignature: RouteSignatureID
    let vehicleProfileID: UUID?   // from StoredVehicle (truck constraints)
}

struct RouteVariant {             // one statistical bucket = one actual path, never O/D alone
    let id: RouteSignatureID
    let originCluster, destinationCluster: UUID
    let sampleCount: Int
    let medianDuration, p25, p75: TimeInterval
    let medianDwell: TimeInterval
    let lastObserved: Date
}

struct JRPersonalTravelFacts {    // predictor output; per ticket §23
    let originName, destinationName: String
    let hereLiveSeconds: Int
    let hereTypicalSeconds: Int?          // requires the HERE decode change (§2/§Phase B)
    let personalMedianSeconds, personalP25Seconds, personalP75Seconds: Int?
    let comparableTripCount, routeVariantCount: Int
    let recommendedSeconds: Int
    let recommendationSource: JRTravelPredictionSource   // .here / .personal / .fused
    let typicalDwellSeconds: Int?
    let confidence: JRPredictionConfidence               // insufficient/low/medium/high
}
```

**Storage & retention.** Crumbs: append-only binary log file(s) in `Documents/`, one file per trip
or per day (run id in the filename), **not** UserDefaults. Trips + RouteVariants: small, keep long —
SQLite or a compact Codable index is fine at that volume. Origin/destination clusters: a local fixed
grid (~20–30 m cells) or a stable cell id. Tiers: **raw crumbs ~30 days then expire**; **trips and
learned RouteVariant summaries kept long-term** so intelligence survives raw expiry. Heatmap is a
projection built from crumbs/cells, **never** the storage model.

---

## 6. UI plan (Ready to Roll)

**Attach point (recommended, your ruling):** enrich the existing `.route` + `isPlanned` preview
("glass receipt over satellite") rather than add a new `Screen`. It already mounts `WorldLayer`,
`DatumTray`, the driveOrder strip, and the `.planned` "Start Drive" `WindowFace` — Ready to Roll is
the maturation of that surface, which is the most "always belonged here" path and avoids touching the
plan→drive transition or the `WorldLayer` mount condition. (Alt: a dedicated `Screen.readyToRoll`
wired through the four lists in §C of the audit — heavier, cleaner separation.)

- **Information hierarchy:** one calm glass column over the live satellite, not a card grid.
  Order: J.R. briefing → the single item needing attention (if any) → run timeline → Start Drive.
  Everything verified stays quiet; one exception breaks the rhythm.
- **J.R. briefing component:** a `GlassPane` (`GlassTint.medium`) with a `voice`(cyan) accent — the
  cyan token is J.R.-only. One or two sentences, phrased by `JRMind` from a fact packet (§7); never
  a paragraph.
- **Verification language (not five equal cards):** a compact row of checked categories (ROUTE,
  STOPS, TIMING, ACCESS, OFFLINE) using restrained `truth`(green) confirmation; any item needing a
  decision switches to `attention`(amber) and gains weight/position; not-yet-known reads
  `unknown`(grey), never amber. Colour reinforces, never sole signal (SF Symbol + label too).
- **Run timeline:** a compact vertical timeline (current location → stops with ETA + open/appt
  window → finish), native type, glanceable — reuse `DatumTray`'s gauge vocabulary for the times.
- **Attention hierarchy:** exactly one thing can be loud. Everything else is legible-quiet.
- **Start Drive:** the existing `.planned` `WindowFace` "Start Drive" → `acceptRun()` → `.drive`.
  Unchanged; one unmistakable action.
- **Empty / learning / provisional / established states:** drive off the confidence field —
  *learning* (0–2) shows HERE only + "Learning this route"; *provisional* (5–9) shows a personal
  median WITH sample size; *established* (10+) shows the fused number with spread. Never a bare
  number without its sample size when personal data is involved.

Guardrail: never render the route as "safe" — the language is "checked/verified against what JRI
could see." Never a wall of cards (rule 10).

---

## 7. Mind / voice plan

The boundary the tickets demand is **already enforced in code** — build to it, don't reinvent it.

- **Predictor produces facts.** `PersonalPredictor` emits the typed `JRPersonalTravelFacts`. All
  numbers originate in deterministic services (HERE) or stored history (`RouteMemory`).
- **JRMind explains, never sources.** Feed the mind through the existing seam:
  `AppModel` assembles a `JRFactPacket` with `.with("personalMedian", facts.personalMedianLabel)`,
  `.with("hereLive", …)`, etc. — **already-formatted strings** — then calls
  `JRMind.shared.words(for: packet)` (`JRMind.swift:171`), exactly as `speakPreTripBrief()`
  (`Model.swift:745-755`) does today.
- **The fence stays honest by construction.** `audit()` (`JRMind.swift:234-245`) already discards any
  spoken number not present in the packet, falling back to the deterministic `JRMoment.reflex`. A
  hallucinated ETA cannot survive it.
- **New moments (optional):** add a `JRMoment.readyToRoll` (and light up the already-defined
  `.etaSlipped` / `.arrivalSummary`, currently wired-but-unfired) with their own deadline + reflex
  template. Departure-time intelligence and arrival summaries are the natural fact sources for those.
- **Formatting (not math) placement:** number → speakable words is `JRSpeechText` in `VoiceSeam`;
  number → display label is upstream in `AppModel` (like `milesLabel`). The predictor and mind add
  no arithmetic. Confidence maps cleanly onto the existing `ProsodySpec` provenance tiers
  (`systemChecked`/`inferred`/`driverAttested`).

---

## 8. Implementation sequence (aligned to the JRI phase plan)

| Phase | Goal | Touches | Safe without a new ruling? |
|---|---|---|---|
| 0 · Fusion inputs | Add `typicalDuration`/`baseDuration` to HERE decode + `JRRouteSolution` | `HereRouting.swift` only | **Yes** — additive, no behavior change |
| 1 · Record | `JRBreadcrumb`, `BreadcrumbRecorder`, `BreadcrumbStore`; active-trip-only; behind a flag | new module + observe `JRLocation.$fix` | **Only foreground** without a bg ruling; needs background-location ruling for full trips |
| 2 · Understand | `TripBuilder`, `DwellAnalyzer`, `RouteMemory`; medians after 5 comparable trips | new module + read arrival machinery | Yes (headless) |
| 3 · Show (heatmap) | `HeatmapFeed` → Mapbox `HeatmapLayer` via imperative StyleManager seam | `MapboxWorld.swift` | Yes; needs the new style seam |
| 4 · Speak | `PersonalPredictor` → `JRFactPacket` → `JRMind`; light up moments | assembly method + `JRMoment` | Yes (fence already enforces safety) |
| 5 · Ready to Roll | Enrich the `.route`+`isPlanned` preview: briefing, verification, timeline | `RouteHub.swift` / `Window.swift` | Yes (Phase-One interface); can run on HERE facts alone, before Phase 1–4 |
| 6 · Fusion | `PersonalBaseline + (HERELive − HERETypical)`, confidence, departure-time | predictor | Needs Phase 0 + real trip data first |

**Ruled order (2026-08-20):** Phase 0 (HERE fields) is **landed**. **Ready to Roll (Phase 5) ships
FIRST**, on deterministic HERE facts — it is the signature surface and needs no breadcrumb work.
Then Phase 1–2 record + understand **foreground-only** (background location is OUT for the first cut;
keep the session config isolated so enabling background is a later one-line change). Phase 4 speak
and Phase 6 fusion follow once real trip data exists. **Phase 3 heatmap is deferred** (not MVP).
Personal prediction is **opt-in OFF** by default.

---

## 9. Risk list
| Risk | Note / mitigation |
|---|---|
| Background location | When-In-Use only today; full trip recording needs plist background mode + Always auth + `allowsBackgroundLocationUpdates` + honest "learning active" UX. Ruling required (Phase C). |
| Battery | Keep `bestForNavigation`+5 m only during an active trip; stop high-accuracy outside a trip; logical 10 s cadence, never a forced 10 s hardware fix. |
| Privacy messaging | Local-first, 30-day raw expiry, pause/delete/toggle; distinct consent from "show my position." |
| False confidence | Prediction ladder + sample size + spread always shown; never a bare number; don't call five trips "AI." |
| Weak sample sizes | Median default; provisional at 5; don't over-segment time/day buckets early. |
| Route-variant confusion | Bucket by actual path signature, never O/D alone; needs HERE Route Matching or a geometry signature. |
| UI clutter | Ready to Roll must be one calm glass column, not a card grid; one loud item max. |
| JRMind overreach | Strict `JRFactPacket` boundary + the `audit()` fence; predictor supplies pre-formatted strings. |
| Mapbox/HERE boundary | HERE = routing/duration/truck/matching; Mapbox = rendering only (incl. heatmap). Don't cross them. |
| No mock-GPS guard today | `BreadcrumbRecorder` must do its own accuracy/quality filtering; drop low-accuracy fixes, preserve gaps. |
| Blocked-work coupling | Keep recording headless; do not touch ownship rendering / drive HUD centre pointer (fenced). |

---

## 10. Things not to do
- Do **not** replace HERE, or silently override it with personal history.
- Do **not** compute ETA/dwell/distance/duration in JRMind — it phrases facts, never sources them.
- Do **not** mix route variants into one statistical bucket.
- Do **not** hide sample size or uncertainty; median default, always carry spread.
- Do **not** call five trips "AI" or certainty.
- Do **not** store unlimited raw GPS by default — 30-day raw, learned summaries long-term.
- Do **not** synthesize a coordinate; preserve a gap.
- Do **not** assume or silently enable background GPS; name the exact Core Location/plist changes and
  gate them behind explicit UX.
- Do **not** run navigation-grade GPS continuously outside an active trip.
- Do **not** make Ready to Roll a card-grid dashboard; use the Liquid Glass language.
- Do **not** present the route as "safe" — say checked/verified against available information.
- Do **not** use red for blue-sand familiarity; red stays for warnings.
- Do **not** use the heatmap as the data model.
- Do **not** jump ahead to full drive-mode, and do not couple breadcrumb recording to the blocked
  ownship/anchor work.
- Do **not** resolve the Phase-Three routing / turn-by-turn fork.

---

## Phase B — smallest safe implementation step (PROPOSAL ONLY — no code landed)

**Primary proposed step — capture the HERE fusion inputs.** This is the smallest change that
unblocks the whole predictive spine, changes no behavior, and is independently useful.

| Field | Detail |
|---|---|
| File to change | `HereRouting.swift` only |
| Reason | The fusion model needs `typicalDuration` (and ideally `baseDuration`); today only `duration` is decoded, so nothing downstream can compute `HERELive − HERETypical`. |
| Public interface | Add optional decode fields to the private `Summary` (`typicalDuration: Double?`, `baseDuration: Double?`) and surface `typicalDriveMinutes: Double?` / `baseDriveMinutes: Double?` on `struct JRRouteSolution`. Request `return=summary` already returns them when available. |
| Dependencies | None. |
| Risk | Very low — additive optional fields; missing values stay `nil`. |
| Affects existing behavior? | **No.** Nothing reads the new fields yet; `duration`-based solve output is untouched. |
| Safe to land now? | **Yes.** |

**Optional companion — isolated scaffold (only if you want the skeleton in place):** a new
`Breadcrumbs/` module defining `JRBreadcrumb` and a `BreadcrumbStore` protocol with **no call
sites**, behind `FeatureFlags.breadcrumbs = false`. Files: new only. Risk: low (unreferenced).
Affects existing behavior? No. Safe to land now? Yes, but adds dead code until Phase 1 — I would
hold it until you say GO on recording.

I have **not** made either change. Say GO and I'll land the HERE-fields step first (smallest, safest)
and we validate before anything else.

---

## Phase C — questions that need James's ruling

> **RESOLVED 2026-08-20 (James).** (1) GO — HERE fields landed this pass. (2) Background location OUT
> for the first cut; foreground-only MVP, session config kept isolated for a trivial later enable.
> (3) Personal prediction opt-in OFF by default. (4) Ready to Roll BEFORE the breadcrumb MVP (ships
> on HERE facts first). (5) Heatmap deferred, not MVP. (6) Confirmed — the §6 Anchor confinement
> ticket does not block the headless recording pipeline; keep recording isolated from ownship / drive
> rendering. Original questions kept below as the record.

1. **Begin code now?** Land the Phase B HERE-fields step (safe, additive), or keep everything as
   plan until you review?
2. **Background location** — request Always + add the plist background mode + `allowsBackground
   LocationUpdates` (unlocks real trip recording), or keep foreground-only for a first cut? This is
   the gate on Phase 1 beyond foreground.
3. **Personal Travel Prediction default** — opt-in OFF by default (recommended by the ticket's
   privacy stance), with a clear "Use My Travel History" toggle?
4. **Sequence** — Ready to Roll (Phase 5, buildable now on HERE facts alone) **before** the
   breadcrumb MVP, or after? They're independent fronts.
5. **Heatmap** — MVP or later? It needs a new Mapbox imperative style seam (StyleManager) the app
   doesn't use yet.
6. **Blocked-work check (needs your confirmation).** I can see the concrete intersection: breadcrumb
   *recording* is upstream of the ownship/drive-mode work that is fenced by
   RULING-20260819T2032-ANCH (the geo-anchored ownship is in `MapboxWorld.swift`; the drive HUD
   centre pointer + follow/free-pan are the fenced pieces). My plan keeps recording **headless** so
   it does not touch that. But I do **not** have the "V3 / Anchor §6" document in my context and
   cannot confirm exactly what it fences — please confirm whether §6 covers anything beyond the
   drive-mode ownship/anchor work, so I don't plan into it blind.
