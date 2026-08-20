> **STALE re: colour (ORDER-20260819T0810-MONO, 2026-08-19):** any mention below of Day Ops, Night Ops, an ops-mode toggle, `OpsMode`, `OpsModeBox`, `AppModel.opsMode`, `DS.Color.mode`, or a persisted display mode describes the RETIRED two-palette system. JRI now has ONE colour schema (Night), resolved directly — no mode, no box, no toggle, no persisted key. Do not act on those passages.

# JRI GPT V2 — canonical JRIButton reset

STATUS: PARITY CANDIDATE — awaiting James acceptance.

- Renamed canonical action source/type to `JRIButton.swift` / `JRIButton`.
- Removed the global fake bottom tray/gradient around the button.
- Removed the Route Hub datum console from the live composition for now.
- TUNE / VEHICLE / STOPS / STOP TIME / TARGET remain in source as recovery material.
- Button remains in the one global bottom action region.
- Future datum return is a separate Glass Dash / HUD, not a parent of the button.
- See `README-FOR-BUILDER.md` for the exact handoff contract.

---

# JRI Skin — `D v2026.08.17-88`

FROM/TO: Designer → James
STAMP: D v2026.08.17-88 · Teaser screen only, `-87` base.

**TO BUILDER: PORT, DO NOT RECREATE.**

FAIL on `-87` — arrow not vertically centered with the label text.

Cause: the structural empty-subtitle line (m3xk §2d, correct for `.hero`) was still reserving its row
under the title on `.floatingHero`, which has no subtitle on its one face — that pushed the title up
out of center with the arrow beside it. `.floatingHero` now skips that reserved line when there's no
subtitle; `.hero` elsewhere is unchanged (still reserves it, per doctrine).

STATUS: UNVERIFIED — no simulator here to render it myself.

---

# JRI Skin — `D v2026.08.17-87`

FROM/TO: Designer → James (via Anchor)
TYPE: ORDER — TEASER BUTTON VISUAL PARITY, Teaser screen ONLY
STAMP: D v2026.08.17-87
BASE: `-86`, byte-identical except the items below.

**TO BUILDER: PORT, DO NOT RECREATE.**

## Accepted the rejection
The `.hero` face is a flush, square-cornered, full-weight slab by design everywhere else in the app
(m3xk/fcvh doctrine — the permanent bottom action). The gallery's single-action specimen is a smaller
floating PILL. Those are two different things and I was wrong to call them a match on "same component."

## What changed — Teaser screen only
New `JRButtonSize` case, `.floatingHero`: 60pt height (was 80), 15pt label (was 18), 19pt arrow (was
26), 34pt glyph holder (was 44), full pill corner radius (was the squared card radius). Added
`WindowFace.buttonSize` (plain value, not a closure — no -63/-64 risk) so this renders ONLY on the
Teaser face; every other screen still requests `.hero` explicitly and is pixel-unchanged.
- `JRButton.swift` — `.floatingHero` size added, hero-family constants parameterized by size.
- `Window.swift` — `WindowFace.buttonSize` field; Teaser's face now passes `.floatingHero`.
- `Components.swift` — stamp.

## Acceptance gate — honest status
I do not have a Swift toolchain or simulator from this desk (standing limit, stated every cut). I
cannot hand you a simulator screenshot of this build. What I can state: the geometry above is sized
directly off the gallery HTML's own literals (60px capsule height, ~14px label, 22px arrow glyph,
30px/full-pill radius) rather than approximated by eye. **James's own device/sim screenshot is still
the real gate** — if it's still off, tell me which axis (still too tall / too bold / not enough margin
from the edge / wrong radius) and I'll move that one number.

---

# JRI Skin — `D v2026.08.17-86`

FROM/TO: Designer → James (via Anchor)
TYPE: ORDER — LIQUID GLASS ACTION SYSTEM ROLLOUT
STAMP: D v2026.08.17-86
BASE: cut forward from the supplied `-85` archive (whose own BuildStamp read stale at `-83` — noted,
not inherited; this cut states its own identity).

**TO BUILDER: PORT THIS, DO NOT RECREATE IT.** Every file in this package is the real source —
transplant it directly into the working tree (or build straight from this package). Do not re-implement
these screens/components from the description above or from memory of an earlier build; the diffs
named below are the only changes versus `-85`, and everything else is byte-identical to what you already
have. If anything here looks odd, flag it — don't silently "fix" it by rewriting from scratch.

## What I found on opening `-85`
The rollout the order asks for was already mostly IN the prototype. `JRButton.swift`/`Components.swift`
already carry native `.glassEffect` riding the exact Color Law v2 roles the approved gallery uses —
`data` cream default, `truth` green only on `.ready`, `attention` amber on `.blocked`, `provider`
purple locked to paid, calm neutral on `.working`. The disclaimer gate (BEFORE YOU START → Two things)
already routes through this: `Tap both (n/2)` renders `.blocked` (amber, tappable), `Got it` renders
`.solid` (cream, real glass) — the "old large gray Got it" the order describes is not in this source
tree. That work landed in earlier Designer cuts (`-80` onward, see the carried entries below).

## What I converted this cut — the one real gap
`Window.swift`'s DRIVE companion row (`actButton`, `finishHold`) was the one surviving hand-rolled
button family outside the shared system: flat `RoundedRectangle().fill(DS.Color.fillSubtle)` cards,
no glass, `data`-on-`data` text on the full "I'm here" state (an actual contrast bug — cream text on a
cream-ish fill). Converted both to ride the same `GlassPane` construction and colour law as every other
control:
- **`actButton` (full, non-quiet):** real glass background (`GlassPane`, data tint), `ink` text (not
  `data`), stroke removed — matches JRButton's `.solid` face exactly. The quiet back control is
  UNTOUCHED — m5tp's ruling that it carries no fill and reads chrome-quiet stands; I did not silently
  relitigate a documented decision.
- **`finishHold`:** the hold-to-confirm face now sits on `GlassPane` instead of a flat fill, matching
  the gallery's `.isHold` specimen — the fill-is-the-timer treatment in `truth` rides real glass, `ink`
  text on it (was `data`, same contrast bug as above).

I did NOT touch the gesture wiring (`onLongPressGesture`, the 3-second hold, `askConfirm`) — pixels
only, per the order's boundary. I also did not merge these into `JRButton` itself: that would mean
teaching `JRButton` a bespoke hold-progress mode and I'd rather flag that as a clean follow-up than
bolt it on unreviewed (see NOTE FOR BUILDER).

## Screens/families audited and found already conformant, unconverted because there was nothing to fix
Disclaimer gate (blocked/partial/solid ladder), permissions gate, vehicle setup, hub ladder (dull →
blocked → ready → working → solid), the split2/split3 secondary-tile slot (`SlotTile`), confirmation
pairs (`askConfirm`), sheet completion (`SheetShell`'s footer face), Garage/Places/Routes/Pay exits —
all already `JRButton`-sourced, all already native glass, all already the correct role per state.

## Deliberately not converted
The DRIVE companion's back control staying chrome-quiet (no fill) rather than the SlotTile filled-disc
back used elsewhere — a named, prior Designer ruling (m5tp, "-55"), not a mutation I introduced or
silently reversed.

## Behavior dependency flagged for Builder, not invented
None new this cut. The standing ones (DRIVE ORDER's solved-order seam, the icon wire, etc.) are
unchanged — see NOTE FOR BUILDER.

## Confirmation
No old flat/opaque button treatment survives anywhere a `JRButton`/`GlassPane` equivalent already
existed. Grep `RoundedRectangle.*fill\(DS\.Color\.fillSubtle\)` against buttons: the two remaining
hits before this cut are now converted; nothing else in the tree matched.

---

# JRI Skin — `D v2026.08.16-79`

FROM / TO: Designer → James
TYPE: ORDER-20260816T0017-t3hv — THE THUMB ORDER. Geometry only, primary row.
STAMP: D v2026.08.16-79
BASE: `-78`.

---

## t3hv landed
- **2.1 · thumb-sized tiles** — the left tiles grow 48pt → **56pt**. Hit-without-aiming in a moving
  cab. Still well under the primary's share; m3xk holds (primary keeps all remaining width).
- **2.2 · arrow at tile weight** — the forward `arrow.right` goes 19pt → **26pt**, the row's most
  important glyph now its heaviest instead of its smallest.
- **2.3 · label butts the arrow** — the negative space moves LEFT of the label (Spacer before it), so
  `Plan route / All systems go` sits hard against the arrow and reads as one control.
- **§4 · label-drive retired** — butted to the arrow, it has nowhere to travel; the nudge is gone by
  construction, exactly as the order says.

Frozen and untouched: slot position/height/treatment (m3xk), the five-cell row, colour (no role
colour on tiles — distinctness stays by class), the U-turn position (still your interview §6).

## NOT in this cut — q6nd THE FLOATING PRIMARY is next
Read and understood. It shares this region, so it is the next cut, one pass: close the row→primary
gap first, then make the bottom full-bleed glass (no opaque panel, no seam), then drop the primary's
shadow so it floats on its own edge treatment. Its §5 flags a possible full-bleed vs -48 fcvh tension
— I will name it rather than silently resolve it when I cut.

## Rung
`cut-in-source`, unbuilt from this seat. Cap the unplanned face, thumb in frame if you can.

---

## Carried from `-78`

## Satellite tiles
Style is `satelliteStreets` now — real imagery under the roads and labels, so the world is
recognisable against what's out the windshield (the truth-first intent the old satellite stand-in
already carried in its comments). The night treatment holds: a `bg`-token wash at 0.45 over the
imagery keeps it dark-cab legible and inside the palette without recolouring the tiles, and the glass
panes read over it exactly as before. Route (truth-green over dark casing, data core) and the
extruded buildings are unchanged.

**One number to expect to move on device:** the 0.45 night wash. Too dark and the imagery is wasted;
too light and the panels lose contrast. It is the sheet-tint's sibling — cap it at night and name the
direction.

### Files changed vs -77
`MapboxWorld.swift` (styleURI + night-wash layer), `Components.swift` (stamp).

## Still queued, NOT in this cut — named so they are not lost
- **t3hv THE THUMB ORDER** (grow the left tiles to thumb size, arrow to tile weight, butt the label to
  the arrow, retire the label-drive). Read and understood; it is the next geometry cut.
- The **verbal interview** answers (return trip, fuel-spent, rail side, landscape, chips, U-turn
  swap, descent speed, night glass, empty TUNE, finish screen) — each unblocks a frozen item.
- **The second Drive link is unread.**

## Rung
`cut-in-source`, unbuilt from this seat.

---

## Carried from `-77`

## §12, answered

**Build number:** `D v2026.08.16-77` (from `BuildStamp.value`).

**What the unplanned row actually says today:** TUNE · VEHICLE · STOPS · STOP TIME · TARGET —
exactly §2's dictation. No reconciliation needed. The by-position mapping to the solved face
(MILES · FUEL · DRIVE · STOP TIME · STOPS) was already cut in -59 and survives unchanged.

**The touch-path law lives in `DesignSystem.swift`**, at the top, above the tokens — the first thing
anyone opening the system file reads. Named cases: the -66 overlay, the -69 opacity-0 window, b7f4's
greedy ScrollView, and -76's content-in-glass.

**What I think is wrong, since you asked for friction:**
1. **§5's middle position for the U-turn.** The destructive tile and the innocuous tile sit adjacent,
   same size, one slot apart. §6's class-distinction (hollow square vs filled discs) carries it, but
   if any driver ever trashes his stops reaching for the return trip, the fix is swapping the U-turn
   to the LEFT of the trash, not more paint. I built it as ordered; naming the first thing I'd change.
2. **"Home by" as ruled is thin exactly where you flagged**: I built "Home by" only when a return leg
   is actually set, "Done by" otherwise — no third variant. But `hasReturnLeg` is a derived stub
   (false until the return-leg WIRE lands), so on this build it will always read "Done by". Honest,
   and worth knowing before someone reports "Home by" missing.

## What landed

**§2** — one row, five fixed cells, two payloads. §7.1 fixed with it: cells are centred, even-width,
and every label and payload takes `lineLimit(1)` + `minimumScaleFactor`, so STOP TIME and STOPS can
never fuse again at any payload value.

**§3** — "No return trip set" is DELETED (the function moved into the slot, state and all). The
DRIVE ORDER strip sits between the row and the primary on the solved face, read-only as ruled — no
tap, no reorder, scrolls sideways with the count in its header. **The accordion:** the console
already grows under `DS.Motion.raise` on `isPlanned`; the strip appears inside the growth, and the
row and primary never move relative to each other because they are fixed elements of the same stack.

**§4** — the hero is deleted. DONE BY rides the primary's subtitle: `Start drive / Done by 4:42p`.
KILL 3's "one number, one place" still holds — this is now the number's one place.

**§5** — the split, inside the frozen envelope. Secondary controls are one fixed 48pt tile size,
product-wide. Unplanned-with-stops: [trash] [U-turn] [Plan route + arrow]. Solved: [back] [Start
drive + arrow]. The primary keeps all remaining width; each tile is its own `Button` with its own
target, so no tile shares a gesture with the act.

**§6** — distinctness by CLASS, not glyph: back and U-turn are filled discs; **clear-all is a hollow
square**. Shape family and fill state differ before the glyph is read, no role colour spent. The
U-turn carries set/unset on the tile (a `truth` dot when set — semantics, not decoration: a return
leg is a thing the DRIVER set). Confirmation: plainest available, **wording UNRULED as carried** —
"Removes every stop and turns off tuned capabilities. RouteFuel stays spent."

**Clear-all in Model** is deliberately a loop over the existing lawful paths — `removeStop` returns
chips to their slots, `removeCapability` already forbids implying refunds. Clears Tune: ruled, done.

## §7 defects
- **7.1** fixed (above).
- **7.2 ghosting** — I did NOT confirm your suspicion, per your own instruction. My read from source:
  those rectangles are the extruded 3D BUILDINGS showing through the pane, and -75/-76 changed what
  is under every cell (material-backed glass); the -76 pane may simply have removed it. **Status:
  cannot rule out from source. Cap the row on -77; if the blocks persist I chase it as its own item
  with the pane's tint as suspect #2.**
- **7.3 vehicle glyph** — NOT restored, and here is the argument instead: the glyph follows the
  ACTIVE vehicle by law (9d33 — a screen that says truck while the engine plans as car is the display
  lying). Your cap showed a car because the active vehicle WAS the car. Overriding it to a box truck
  rebuilds 9d33's lie. If the sim keeps landing on the car, the fix is the default vehicle, not the
  glyph.
- **7.4 Tune badge** — deliberate, documented in source since -47: the coin renders ONLY when paid
  capabilities are active; zero renders no badge, so a plain TUNE means nothing is running. Your cap
  had zero active. Not a regression; nothing restored.

## §11 — reported UNTESTED
Every tile target is untested on device, now three of them. Each is its own Button with its own
geometry; the collision risk is real until a finger says otherwise.

## CAPS — seven, with the build number in the message per §10.1
1. Unplanned, one stop: [trash][U-turn][Plan route] — all three visible, subtitle row present.
2. Tap trash → the confirmation. Then confirm → stops gone, chips back, TUNE plain.
3. Tap U-turn → the add-stop tray (same screen as Add a stop).
4. Solved: [back][Start drive / Done by 4:42p] — no hero, DRIVE ORDER between row and primary.
5. **The accordion mid-transition** — cap during Plan route's grow.
6. The five-cell row on both faces — labels clear of each other.
7. §7.2's ghost blocks: the solved row, close-up.

---

## Carried from `-76`

## What your caps showed
The glass itself is REAL — the map reads through every pane, which is the h6qc goal landing. But the
panes' CONTENT smeared: the tray's quick-picks and RECENT rows were unreadable ghosts, and the stop
card blurred with them.

## The cause, and the rule it writes
`content.glassEffect(...)` composites the view INTO the glass. That API is built for a control that
IS a piece of glass — a button, a chip — not for a panel of rows to live inside a lens. And the
`GlassEffectContainer` merge made it worse by folding both panes' content into one smeared union.

**Fix:** glass is strictly a BACKGROUND now. `GlassCard` puts a `GlassPane` *behind* the content;
the content renders on top, sharp, outside the glass compositor entirely. The container is removed —
grouping is for clusters of small all-glass controls, which we do not have. Alongside -71's rule
(decoration never in the touch path): **content never in the glass.**

## Not defects, for the record
- **The amber "Truck check required" face** in your second cap is the blocker ladder doing its job —
  the truck needs its check before a plan exists. Buy/enable it in TUNE and the face turns green.
- **The stop ring** may be sitting under the stop card at the top; if it is still missing after this
  build, cap it and I will chase it as its own item.

### Files changed vs -75
`Components.swift` (GlassCard → background pane, stamp), `RouteHub.swift` (container removed).

## Caps
Same two you just took: tray open (rows sharp, map through the pane) and the planned face. Plus one
sheet (Tune) — sheets share the same construction, so the smear would have been there too.

---

## Carried from `-75`

## The catch — accepted, and it was the dangerous kind
`GlassPane` hung the glass effect on `Color.clear`, which has dimensions but renders nothing — so
every pane built on it (console tray, sheets, rail background, stat panel, EdgeTab, day-modals)
risked rendering INVISIBLE. On a porting workflow with no second looks, that is the worst class of
bug: correct-looking source, empty screen. The shape now carries a real `.ultraThinMaterial` fill
under the glass.

**Caveat, stated for the device test:** material-under-glass is the direction h6qc §3 warns about.
If any pane reads doubled or smudged, the fix is to thin that fill — not to add layers above it.

## The spacing — a decision, not a bug, now stated in the code
`GlassEffectContainer(spacing: 12)` means the field and rail do NOT fuse into one slab — deliberate.
They stay two rows of one task under the container's shared lensing; the merge happens only when an
animation brings them into contact. A fused slab is the pre--56 tall-card rail this layout replaced.

## The arrow-centring note — acknowledged, left alone
The offset is an approximation tied to the inset constants. It works, it is accepted, and it is the
kind of number that gets ONE owner: if the console's height ever changes, `bottomInset` in
`WorldLayer` is the single place both the camera and the arrow read.

### Files changed vs -74
`Components.swift` (GlassPane fill + stamp), `RouteHub.swift` (the spacing decision written down).

## Rung
`cut-in-source`, unbuilt. Same six caps as -74's README, permission rows first.

---

## Carried from `-74`

## h6qc §12, answered point by point

**The floor:** already 26.0 (set in -71; it read 17.0 before I touched it).

**The construction now, two sentences:** `GlassCard` is a thin wrapper over the system's
`glassEffect`, tinted neutral black, defined once and inherited by every `.glass()` call site;
`GlassPane` is the same recipe as a free-standing pane for shape backgrounds (console, rail, sheets).
The -66 four-layer approximation is deleted, not stacked under the real thing.

**Grouping, and the §5 sentence you asked for:** the search field and the stop rail share a
`GlassEffectContainer` and merge as one pane; **the primary slot is in no container anywhere — its
fill is solid, not glass, so no merge can ever dissolve the one thing the driver presses.** The limit
is satisfied structurally, not by tuning. How I satisfied myself: by construction — a control that
carries no glass cannot lose its edges to a glass merge.

**The sheets, ruled, reason in the code (SheetShell):** SHEETS ARE GLASS. A sheet is a task in flight
over the live map, and the map staying legible behind it is the point of keeping sheets at all — the
argument that beat full-page navigation. Opaque `DS.Color.sheet` was the largest share of "there's no
glass at all." Heavier tint (0.42) for dark-cab text; if night reading suffers on device, the one
number to move is that tint, not a retreat to opaque. The centered day-modals and the presentation
layer came with it — `presentationBackground` goes **clear**, because anything opaque there sits
UNDER the sheet's glass and rebuilds FINDING B through the presentation API.

**Compensations removed:** the black tint overlays, the diagonal sheen, the graded edge strokes, and
the `.environment(\.colorScheme, .dark)` forcings — at `GlassCard`, the console tray, the stat panel,
`EdgeTab`, and `BottomActionBar`. **Kept: nothing.** The tint survives only as the parameter the
system API takes directly. The -71 lesson is structural now: the native material puts nothing in the
touch path.

**The permission screen:** the -71 fix was in the overlays that no longer exist; the native material
is not hit-testable over content. Verify with a tap on all three rows anyway — it is on the cap list.

**Found broken outside scope, named not fixed:** `CockpitScreen` (landscape) still draws its own
opaque `SchematicMap` over the real world — in landscape that is literally a second map again. Still
awaiting the landscape ruling.

**The 44pt back target:** still needs your finger. Fourth build asking.

## What did NOT change
The night palette and all nine tokens. m3xk in full — `JRButton` untouched. The window's bottom scrim
from -70 (it is coverage, not a panel — fcvh). The navigation model: sheets stay sheets. The rail,
left, frozen. Retired purple: still absent.

## CAPS — six, in order
1. Permission screen — tap all three rows (On and Later both).
2. A sheet over the hub (Tune) — the map reading through it.
3. The hub at rest — console glass vs -73.
4. Tray open — field and rail merging as one pane (the §5 grouping).
5. Solved face — slot edges crisp against the glass around it.
6. Anything that reads as a smudge — cap it and name the surface; that is a tint number, one line.

### Files changed vs -73
`Components.swift` (GlassCard → native, GlassPane, EdgeTab, BottomActionBar, SheetShell, stamp),
`Drive.swift` (statPanel), `RouteHub.swift` (console pane + §5 container), `Sheets.swift` (TuneSheet
wrapper + day-modal), `App.swift` (presentation background + attribution modal).

## Rung
`cut-in-source`, unbuilt from this seat. New API surface again — if the build fails, paste the error
text verbatim.

---

## Carried from `-73`

## Your three findings

### 1 · "I have one stop and I don't see any pin drops" — right, and fixed
The line is the engine's plan, so it rendered only after a solve — but the stop RINGS were gated
behind the same flag, which meant a stop you added and could not see. That was the app hiding your
own data. Now: **rings render the moment a stop exists; the line still waits for the solve.** And the
camera does exactly what you said — you stay centred, and the zoom walks out just far enough that
every stop's ring is inside the visible band (`preview()` in `MapboxWorld.swift`).

### 2 · "It's covered the hero — the map and the user's location" — right, and it was a definition bug
The camera centred you on the CENTRE OF THE SCREEN, and the solved sheet covers the bottom ~55% of
the screen — so "dead centre" put you behind the sheet. **Centre now means centre of what you can
see:** the camera pads by the console's current coverage (250 at rest, 470 solved, 170 in drive), and
the ownship arrow rides the same padded centre, one number driving both layers. You and the route now
live in the visible band above the sheet.

This does not answer your alternative — send it when ready and I'll take it against this baseline.

### 3 · The solved row collided ("TIME AT STOP" ran into "STOPS") — your cap caught it
The label is **STOP TIME** now, both faces, matching the mockup's own word. Two words that cannot
wrap and cannot reach into the neighbouring cell.

## The warnings
The four `no calls to throwing functions` warnings: `updateGeoJSONSource` is not throwing in v11 —
the four stray `try?`s are removed. `addSource`/`addLayer` keep theirs (those do throw).

The "depends on 3 binary libraries — not buildable in Swift Playgrounds" warning is **expected and
permanent**: Mapbox ships binary frameworks, so this package now requires Xcode. It runs on the
simulator and device exactly as you saw; it just can't open in the Playgrounds app any more.

**"Harbor Freight #241"** drew a straight stand-in line because it is not in the fixture coords table
— only the three RECENT places have real geometry. That's the named WIRE (real geocoding rides with
the solver), not a defect.

## Caps that would settle this cut
1. One stop added, tray closed, BEFORE planning — you centred in the band, ring visible, no line.
2. Planned — you AND the route in the band above the sheet.
3. The solved row — STOP TIME sitting clear of STOPS.

### Files changed vs -72
`MapboxWorld.swift` (padding, preview, rings-before-line, try cleanup), `Components.swift`
(WorldLayer insets + arrow on the padded centre + stamp), `RouteHub.swift` (STOP TIME, both faces).

## Rung
`cut-in-source`, unbuilt from this seat.

---

## Carried from `-72`

## What landed

### 1 · The map is real
`MapboxWorld.swift`, new: `WorldController` (the camera's one owner) + `MapboxWorldView` + the
fixture coords. `WorldLayer` in `Components.swift` now hosts it — same mount point, RootView, once,
never torn down (a3f2 unchanged). The schematic stand-in and its drag-to-spin gesture are retired;
Mapbox owns its own gestures.

**The camera vocabulary, signed against the HTML prototype:**
- at rest / planning — straight down, zoom 14.6, north-up, driver dead centre
- solved — still ON the driver; the **world rotates** to face the route. Never a fly-away fitBounds:
  the plan reads as "ahead of me", not "over there"
- the descent — 0° → 25° → 45° → 65°, three chained eases (1.4s / 1.6s / 1.5s), buildings extruding
  from zoom 14
- released — any touch takes the camera (driver's right, not an error); ~30s hands-off and it comes
  home in a 2.2s ease. Never a snap.

**Colour law on the world:** route is truth-green over a dark casing with a data core; destination is
a green-ringed disc; buildings are chrome-dark. Nothing wears voice.

### 2 · Token and dependency
`Package.swift` gains `mapbox-maps-ios` v11 (public SPM — no netrc, no secret download token). The
pk. token rides in `Secrets.mapboxToken` — public-class token, rotate in the dashboard at will.
**First open will pause while Xcode resolves the package; that is SPM, not a hang.**

### 3 · The six warnings are gone
All one thing: `Text + Text` deprecated in iOS 26. Replaced with styled-interpolation `Text`s —
same rendered runs, no deprecated operator. Two in `Components` (the wordmark), four in
`Onboarding` (the teaser).

## Named losses and seams — not silent
- **Stop-tap on the route is not re-hung yet.** The old `RouteOverlay` tap targets died with the
  schematic; map-annotation taps are the WIRE named in `MapboxWorld.swift`.
- **Fixture geometry.** Three known places have real coords; an unknown stop gets a deterministic
  stand-in bearing line. The solver's real polyline is the WIRE.
- **`camZoom`/`camBearing`** still animate in `acceptRun()`/`leaveDrive()` but nothing consumes
  them now — the controller owns the camera. Harmless this cut; they retire when Builder wires.
- **`CockpitScreen` (landscape) still draws its own `SchematicMap`** — pre-existing, out of scope,
  still awaiting the landscape ruling.
- **Mapbox's native logo + attribution now render on the map** (terms). The rotated `MapCredit`
  ornament stays as designed; the ToS verification before ship is already logged.

## PRESSURE-TEST CAPS — the five I need, in order
1. **At rest** — real tiles behind the console, ownship centred, five dashes.
2. **Planned** — route drawn to Pier 80 (add it from RECENT), world rotated to face it, driver still
   centred, DONE BY hero up.
3. **Mid-descent** — press Start drive and cap during the tilt (~2s in): buildings extruding, no
   chrome. This is 7c.
4. **Cockpit settled** — pitch 65, HUD landed.
5. **The release** — drag the map somewhere, cap, then wait ~30s hands-off and cap again. Second cap
   should be home. And while you are there: **the 44pt back target** — press the dark disc on the
   solved face and try to make Start drive fire too. Fourth build asking; first one able to answer.

### Files changed vs -71
`MapboxWorld.swift` (new), `Components.swift` (WorldLayer + wordmark + stamp), `Onboarding.swift`
(teaser Texts), `Package.swift` (dependency). All others byte-identical.

## Rung
`cut-in-source`. I cannot compile — and this cut carries a new dependency and a new API surface, so
treat the first build as the test it is. If it fails, send the error text verbatim; that is faster
than any guess.

---

## Carried from `-71`

## §10 · The permission screen. Found, and it is mine.

**`.overlay()` draws on top of the content AND receives touches.**

The old `GlassCard`'s only overlay was a hairline `.stroke` — hit-testable along the stroke path and
nowhere else, harmless. **In `-66` I added a FILLED gradient overlay covering the whole shape.** Since
that build, every view wearing `.glass()` has had an invisible sheet over its content eating every tap.

`PermissionsScreen.permRow` ends `.padding(14).glass(15)`. The On/Later chips on all three rows sit
under that sheet. **The chips were wired correctly the whole time.** James could not get past that
screen because I put a pane over it.

Fixed at the modifier and at every inline copy of it: every decorative layer is now explicitly
`.allowsHitTesting(false)`.

**Third time this family has bitten in three days** — `…-b7f4` (a greedy ScrollView), `-69` (an
opacity-0 window still hit-testing), now this. The rule I should have written after the first one:
**decoration is never in the touch path.** Recommend it as a lint.

Anchor's §10 caution was exactly right — a transparent layer over the controls eating touches. It was
already true before the glass work, not caused by it.

## §2 · The floor
`Package.swift` read **`.iOS("17.0")`** before I touched it — the relayed reading was correct. It now
reads `.iOS("26.0")`.

## What is NOT in this cut, and why I split it

The native-glass pass is not here. **I split it deliberately rather than bundling it**, and §10 is the
reason: the blocker is a curtain, and it is now provably cleared by a change small enough to read in
one screen. If I had shipped it inside a pass that rewrites every surface's material, and the screen
still failed, nobody could tell which change was at fault.

Still due, in the next cut, as one pass: `glassEffect()` replacing the construction,
`GlassEffectContainer` grouping, the compensations sweep, `SheetShell`, `EdgeTab`,
`BottomActionBar`, and v8kt's remaining items. My §5 answer will come with it — grouping the console
tray and rail while keeping the primary slot out of the container, so the one thing you press keeps
its own edges.

**One correction I owe, since it has come round twice:** `Material.glass` and `.fill(.glass)` do not
exist. The API is `.glassEffect(_:in:)` on a view, with `GlassEffectContainer` for merging adjacent
panes. Building against the wrong name would have failed the build.

## §11 · Flagged for device test
The 44pt back target inside the primary pill, still unverified. `-68` made it a white chevron on a
dark disc — more inviting, so the risk of a stray press is higher, not lower. Needs a finger.

### Files changed vs -70
`Components.swift` (GlassCard overlays + stamp), `Drive.swift`, `RouteHub.swift` (inline copies),
`Package.swift` (floor).

## Rung
`cut-in-source`, unbuilt from this seat.

---

## Carried from `-70`

## The button is no longer in a window

**What makes it read as a panel is not the material — it is the BOUNDARY.** Two rounded top corners
and a lit stroke draw a card. A card has an inside. Anything sitting in it reads as contained.

So the boundary goes and the coverage stays: no corners, no stroke, no edges at all. What is left is
an unbounded scrim — transparent where the button starts, solid at the physical edge. There is
nothing to be inside of. The button carries its own presence; it always did, it was just competing
with a frame drawn around it.

## Two things I did not do, and why

**1 · I did not delete the background.** That was the proposed fix and it breaks a frozen constraint.
This material is what covers the home-indicator band down to the physical edge — the **-48 fcvh fix**.
Delete it and the dark strip showing the screen behind returns on *every* surface, because there is
one window and it rides all of them. The panel look and the edge coverage were two jobs sharing one
shape; the fix is to separate them, not to drop both.

**2 · I did not switch to `Material.glass`.** **That API does not exist.** There is no `.fill(.glass)`
or `Material.glass` in iOS 18. Apple's real Liquid Glass API is `glassEffect()` and it is **iOS 26** —
which is exactly what Anchor's FINDING A said when it reported zero `.glassEffect()` occurrences in
this package. Building a cut on an API that does not ship would have failed the build and cost
another round trip. If we raise the target to 26, `glassEffect()` is a real and worthwhile
conversation; `ultraThinMaterial` plus the layered treatment in `GlassCard` remains the correct
answer below that.

## What did not change
`JRButton` — geometry, height, structure, the constant subtitle row: untouched, m3xk intact. The
window still owns the bottom edge. `bottomGap`, `controlDrop`, `controlFloor`, `bottomInset`: all
untouched. The `-69` hit-testing fix stands. The companion (drive) face is unchanged — the ask was
about the button, and I did not take a swing at J.R.'s block on the way past.

### Files changed vs -69
`Window.swift` (the background), `Components.swift` (stamp).

## Rung
`cut-in-source`, unbuilt from this seat.

---

## Carried from `-69`

## "I cannot click on the buttons in the turn-on-what-you-want section"

**Found, and it is not the tiles.** `Window.swift:161` drops the window to `opacity 0` while a sheet
is up. **An opacity-0 view in SwiftUI is invisible, not absent — it still receives touches.** The
window's full-width bottom reserve was therefore sitting over the lower part of every sheet, unseen,
swallowing every tap that landed on it.

The Tune sheet's capability tiles are in that lower half. Nothing is wrong with the tiles, their
gestures, or their state — **the taps never reached them.** Any sheet with content low on the screen
has the same defect; Tune is just where it was noticed.

**Fix:** `.allowsHitTesting(app.sheet == nil && app.dayModal == nil)`, matching the existing opacity
gate exactly. wsh1 is unchanged and still right — the window belongs to the topmost surface and goes
dark under a sheet. This makes dark mean gone for the finger as well as the eye.

This is the same family as `…-b7f4`, where the rail's greedy ScrollView ate the taps meant for the
tap-off catcher. Invisible geometry with an appetite. Worth a lint: any `.opacity(… ? 1 : 0)` on an
interactive container needs the matching `.allowsHitTesting`.

## The window around the yellow button
**No screen capture arrived with the message** — the text referenced one but nothing was attached, so
I have not seen it and I am not guessing at which surface or which control. My strong suspicion is
that it is the same reserve: an invisible band framing the control it sits behind. If it is still
visible in `-69` with the hit-testing fixed, send the cap and I will take it properly.

### Files changed vs -68
`Window.swift` (one modifier), `Components.swift` (stamp).

## Rung
`cut-in-source`, unbuilt from this seat.

---

## Carried from `-68`

## Built

### The cutout is retired. It was mine and it failed on a phone.
A hole punched through a green pill shows what is *behind* the pill, which at the bottom of the
screen is near-black. So the mark rendered dark-on-green inside a ring — and a dark shape in a ring
is how this app draws a **status badge**, not an exit. It is the same class of mistake as the
"ARRIVED" orb: the treatment said receipt while the job was act. Elegant technique, wrong signal.

**Drawn instead:** a solid white left-chevron on a dark disc. White-arrow-on-dark is the one back
signal nobody has to learn, and the disc gives it a contrast ground that does not depend on what
happens to be behind the pill. Still subordinate to Start drive — smaller, quieter, no fill of its
own. **Subordinate is not the same as invisible, and I read m3xk §3 as the former.**

### One forward mark on every face
It was a 15pt chevron at 0.8 opacity on the unplanned face and a 19pt solid arrow on the solved one.
Two marks for one act — m3xk's complaint, one layer down. The thin chevron is retired everywhere.
Solid arrow, 19pt, full opacity, far right, stationary; the label drives toward it.

---

## Ruled, and NOT built in this cut

### Clear-all-stops does NOT go in the left circle. That siting is a trap.
That slot is about to become muscle memory for **back** on the solved face. Putting a destructive act
in the same position one state earlier teaches the thumb one location for two opposite consequences —
and it learns the safe one first. Red paint and a confirmation dialog do not fix that; they add a
dialog to a mistake the layout invited. m3xk §3 also says the secondary face is quiet and
subordinate, and a destructive act is neither.

**Where it belongs: the foot of the stop rail**, next to the stops it destroys, where the per-stop ×
controls already live. Same act, same neighbourhood, no shared position with an exit.

Not built here because it needs a model function (`clearAllStops`) and I would rather add that in a
cut where it is the subject than bolt it onto a legibility pass.

### The wallet question is already answered in source — no ruling needed
`Model.swift:965`, on `removeCapability`: *"Nothing about this path may imply money comes back."*
Clearing stops must follow the same law. **RouteFuel stays spent**, and the confirmation copy has to
say so out loud rather than let a driver discover it afterwards. No refund, and not a new decision —
the existing one, applied.

### Sheets onto the glass modifier — still open
`SheetShell` and the remaining inline panel in it were the gap in the cohesion pass. `EdgeTab` was
already converted in `-66`. Sheets should be glass for the reason the order gives: they are tasks in
flight over the map, and the map should stay legible behind them.

### Files changed vs -67
`JRButton.swift` (back glyph, unified forward mark), `Components.swift` (stamp). Nothing else.

## Rung
`cut-in-source`, unbuilt from this seat.

---

## Carried from `-67`

## `-66` failed to build. Two causes.

**1 · `UnevenRoundedRectangle` argument order — Window.swift and Components.swift.**
The memberwise init is `topLeadingRadius, bottomLeadingRadius, bottomTrailingRadius, topTrailingRadius`.
I wrote the leading pair backwards at both sites. The irony is that this file already carries a
"label-order law" comment stating the tail of that order — I read it, matched the tail, and got the
head wrong. Corrected at both sites. **The geometry is unchanged:** both top corners round, both
bottom corners square, which is what FINDING B asked for and what fcvh requires.

**2 · `Cannot find 'label' in scope` — Sheets.swift.**
I renamed `wheel`'s parameter from `label` to `symbol` and missed its remaining use in the `Picker`.
Fixed properly rather than by reverting the name: the picker now takes a spelled-out `unit` string.
The `.wheel` style does not draw that label, but **VoiceOver reads it** — losing the visible word must
not lose the spoken one. Icons are for the eye; the unit stays spelled out for the screen reader.

### Files changed vs -66
`Window.swift`, `Components.swift` (argument order + stamp), `Sheets.swift` (the `unit` binding).
Nothing else. All 18 others byte-identical.

## Rung
`cut-in-source`, unbuilt from this seat.

---

## Carried from `-66`

## What I ruled, and why

### The glass was never glass, and the reason was the stacking order
Every panel in this product put an **opaque fill UNDER the material** — `screen` at 55%, 62%, 75%
depending on the call site. A material only reads as glass when something behind it is worth
blurring, and an opaque layer underneath guarantees there never is. On the hub the map was back there
and it half-worked. On a flat surface it was a grey rectangle on near-black. That is the object James
kept pointing at, and Finding A's diagnosis was right.

**The fix is not a new hex. The tint moves ON TOP of the blur.** The material keeps sampling real
content; the tint darkens the result for a dark cab. Four layers: Apple's material forced to the dark
scheme, a neutral black tint, a diagonal sheen so a large pane has direction, and an edge that is
light at the top and dark at the bottom — real glass catches light on its top edge and shadow on its
lower one. The uniform hairline is what made these read as boxes.

**Ruled once, in `GlassCard`.** Every `.glass()` call site inherits it, and the loose inline copies
in `Drive`, `RouteHub` and `Components` were converted to the same language or folded into the
modifier outright. A cohesion pass applied component by component is thirteen more inconsistencies
with better intentions.

### The colour I did not use, and this one cost me
The obvious way to make glass feel alive is to tint the sheen — cyan into the highlight, cream into
the falloff. **I will not.** `voice` is J.R. and only J.R., and Amendment 1 says structural chrome
takes no role colour. A panel background wearing `voice` puts J.R.'s voice on every surface in the
app and quietly retires the one signal that means he is speaking. The sheen is neutral light. It
photographs slightly less well and it keeps the palette meaning what it says.

### The window's band — two faults, and only one of them was the fill
Fault one was the opaque fill, same as above. **Fault two was the shape:** it rounded one corner.
Both leading corners defaulted to zero, so the left side terminated square and it read as a box that
got cut off. **Both top corners round now**, and the same correction went to the console tray in
`Components`.

**What I did not do, though it was proposed to me: round the bottom corners.** That opens a sliver at
the physical edge and lets the screen show through at the corners — the -48 fcvh defect returning by
a prettier route. The bottom stays square. The window owns the bottom edge.

### Centred, and fewer words
The drive hero is on the screen's axis now, address beneath it, stat panel beneath that — one column,
one line of gravity. Left-alignment was making the eye start over at every band.

`DAYS` / `HOURS` / `MINUTES` are gone from the dwell wheels; `MINUTES` was the longest word on the
sheet and the first to wrap in a narrow column. Calendar, clock and timer glyphs carry the unit, the
number carries the value, and nothing wraps. The parameter is named `symbol` rather than `label` so a
future edit cannot mistake it for copy and pass a word back in.

### Frozen, and untouched
m3xk in full — this was done THROUGH the primary control, not to it: `JRButton`'s geometry, height,
structure and the constant subtitle row are byte-identical. `WindowFace` still carries one closure and
`backAct` still lives in the view. The Edit stops pill stays deleted. fcvh behaviour unchanged. The
rail did not move. No new hex, no palette change, no purple.

### Still open, re-raised per §6 rather than left parked
- **§6.5 the descent** — whose cut it is remains undecided.
- **§3.2's drive face + FUEL SPENT's home** — named in -59, never ratified.
- **The 44pt back target inside the primary pill is still unverified on device.** Source cannot
  answer whether tapping it also fires the primary act. Nothing in this pass makes that harder to
  test — the split's hit geometry is untouched.

### Files changed vs -65
`Components.swift` (GlassCard rewritten, `glass(_:tint:)`, console tray, edge rail), `Window.swift`
(band material + both top corners), `Drive.swift` (hero centred, stat panel, hours bar),
`RouteHub.swift` (search field, rail background, console), `Sheets.swift` (dwell wheels).

## Rung
`cut-in-source`, unbuilt from this seat.

---

## Carried from `-65`

## I broke the build twice with the same mistake, and `-64` was the wrong fix

`-63`: `back` between `subtitle` and `icon` → *"Argument 'back' must precede argument 'icon'"* + 3 warnings.
`-64`: `back` moved before `act` → *"Argument 'state' must precede argument 'back'"* + 7 warnings.

I treated it as a declaration-ORDER problem. It was not. **The problem was putting a second closure on
`WindowFace` at all.**

`WindowFace` has thirteen call sites in `Sheets.swift`, every one written as
`WindowFace(title: "Done") { close() }`. A struct with two closure properties makes every one of those
trailing closures ambiguous **wherever the second closure is declared**. Moving it just moved the
error and multiplied the warnings — which is exactly what the second screenshot shows.

### The actual fix
`WindowFace` goes back to ONE closure, `act`. The split is decided in the view instead:

```swift
private var backAct: (() -> Void)? {
    guard app.screen == .route, app.isPlanned else { return nil }
    return { withAnimation(DS.Motion.raise) { app.unplan() } }
}
```

**This is better design, not just a workaround.** Which face gets a back control is a function of the
screen's state, not data the face should be carrying. The behaviour is unchanged: `unplan()`, the same
call the deleted Edit stops pill made, on the solved route face and nowhere else.

### What I should have done
Read the failure as "why does this struct now have two closures" rather than "which order do they go
in". The first error told me the ordering; the three warnings told me the real problem and I did not
listen to them. The seven warnings in `-64` were the same message, louder.

### Files changed vs -64
- `Window.swift` — `WindowFace.back` removed; `backAct` added to `TheWindow`; call site updated.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.15-65`.
- All 19 others byte-identical.

## Rung
`cut-in-source`, unbuilt from this seat. Two failed builds in a row is the cost of that limit and I
am not dressing it up.

---

## Carried from `-64`

## `-63` failed to build. One cause, four symptoms.

```
Window.swift — Argument 'back' must precede argument 'icon'        (error)
Sheets.swift — Backward matching of the unlabeled trailing closure  (×3 warnings)
```

I added `WindowFace.back` between `subtitle` and `icon`. That broke two things at once:

1. The **memberwise init** then expected `back:` ahead of `icon:`, while my call site in
   `Window.swift` passed `icon:` first. Hard error.
2. A **closure parameter sitting ahead of `act`** forced every unlabeled trailing closure in
   `Sheets.swift` through backward matching. All thirteen sheet faces are written as
   `WindowFace(title: "Done") { close() }`, so they all depend on `act` being last.

**Fix:** `back` moves to second-to-last, immediately before `act`. `act` stays the final parameter so
a trailing closure binds to it by forward matching. No call site changed. No pixels changed.

I have no Swift toolchain on this desk, so I cannot catch a compile error before it reaches you —
that is the standing limit of this seat, not an excuse for this one. Declaration order around a
trailing-closure parameter is something I should have reasoned about when I added it.

### Files changed vs -63
- `Window.swift` — `WindowFace` field order only.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.15-64`.
- All 19 others byte-identical to -63.

## Rung
`cut-in-source`. Unbuilt from this seat — the `-63` failure is exactly why that rung exists.

---

## Carried from `-63`

## ITEM 1 — closed. Anchor found the seam; my audit was too narrow.

In `-62` I reported I could not reproduce the 6:59 control from source. **That was a bad audit and
the correction is right.** I searched `JRButton(` call sites in `Sheets.swift` and concluded every
sheet action was `.large` or `.compact`. The sheets do not call `JRButton` for their primary act —
**`SheetShell` renders its `face` at `size: .hero`**, and `TuneSheet` passes
`WindowFace(title: "Done")` into it. That is the hero branch reached from a sheet, not the window
behind it. Thirteen faces in `Sheets.swift` pass no icon and no subtitle, so the circular holder
rendered empty and the pill lost a line of height.

### The fix is in one place, not thirteen
- **A hero face with no glyph now falls back to one**, by the same rule I set on the tray face in
  `-61`: a check where something was produced, a dismiss chevron where nothing was. Glyph presence
  constant, identity follows the act. The holder is never empty again on any surface.
- **The subtitle row is structural on every hero face** (m3xk §2d) — it holds its line at zero
  opacity when there is nothing to say, so the object's height never collapses. That was the other
  half of why the sheet's Done read as a different object.

Fixing it at the call sites would have meant thirteen edits and thirteen future chances to drift.
One object, one rule, one place.

### Files changed vs -62
- `JRButton.swift` — hero glyph fallback; structural subtitle row.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.15-63`.
- All 19 others byte-identical to -62.

### Frozen — untouched
m3xk §5 in full, the w2np frozen list, and every sheet's own copy and behaviour. No `WindowFace` in
`Sheets.swift` was edited — the sheets did not change, the object they render did.

## Rung
`cut-in-source`. Not built, not installed, not accepted.

---

## Carried from `-62`

## ITEM 2 — the split, built

**The split lives inside `JRButton`, not in the caller.** That is the whole discipline of m3xk §3:
the slot may not move, change height, or change treatment when it splits, so the split has to
happen inside the one object. Two sibling buttons would be two objects again — the exact drift
the ruling exists to stop. `JRButton` gains one optional `back:` closure; non-nil splits the face.

**2a · the marks trade places.** The right-edge chevron moves into the left circle and flips to
point left. The up-arrow leaves the circle and lands at the far right, uncircled, pointing right,
at 19pt — the size it had inside the holder, noticeably larger than the chevron it replaces.
Stationary: the label moves toward it, not the other way.

**2b · the left circle is the back control, and it is a real cutout.** `blendMode(.destinationOut)`
against a `compositingGroup()` on the pill, so the chevron is a hole that reads through to whatever
is behind — white space on white, glass on glass. A painted glyph would have to guess at the
backdrop and would be wrong the moment the pill moved; a hole cannot disagree with what is behind
it. It calls `unplan()` — **exactly what Edit stops did. No new behaviour invented.** 44pt target.

**2c · the label drives at 2.0s**, my pick inside the ruled 1.5–3s window. Under 1.5 it reads as the
layout still settling rather than as a nudge; past 2.5 the driver has already looked away. Once,
then rest. Not a loop — a control that keeps moving is a control that keeps asking.

**2d · the slot is unchanged.** Same position, same height, same green fill. Start drive keeps the
dominant share and the side it always occupies.

### The Edit stops pill is deleted — my call, per the order
The back act did not disappear, it **moved** into the slot where the thumb already is. Keeping the
pill as well would be two entry points to one act on one surface, which is what killed the hub's
top field in h6tq §2. The rule has to apply to my own controls or it is not a rule.

**The -53 guarantee still holds:** State 2 dissolves the field and the rail, so without a way back
the driver is committed by a state change. That way back is now the left circle, calling the same
`unplan()`. Nothing was traded away. The DONE BY hero also gets its own line back.

---

## ITEM 1 — audited, NOT closed, and here is the honest finding

I audited every `JRButton` call site in `Sheets.swift`. **I could not reproduce the control Anchor
photographed at 6:59, and I will not guess a fix into a tree.**

The empty circular holder exists **only on `size: .hero`**. Every primary action in `Sheets.swift`
is `.large` or `.compact` — `"Done"` (`:586`, `.primary/.ready/.large`), `"Buy ◆"` (`:299`),
`"Set my price"` (`:471`), `"Add a block"` (`:830`), `"Don't keep it"` (`:257`), `"Top up"` (`:216`).
The non-hero branch draws a label and an optional trailing glyph and **no circle at all**, so none
of these call sites can render the object described.

Two possibilities, and I can rule out neither from source: the cap caught the window's hero control
behind or beneath the sheet, or a sheet is routing through the hero size somewhere I have not
found. **What I need before cutting:** the 6:59 cap itself, or confirmation of which sheet was open.

What I am NOT doing: making every sheet button a hero pill to satisfy the ticket. Sheet actions are
a different size class serving a different job, and flattening them on a guess would be a larger,
worse change than the one the ruling asked for.

### Files changed vs -61
- `JRButton.swift` — `back:`, the cutout chevron, the far-right arrow, the label drive, the
  compositing group.
- `Window.swift` — `WindowFace.back`, `RouteFace.isPlanned`, the solved face's back act, pass-through.
- `RouteHub.swift` — the Edit stops overlay deleted.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.15-62`.
- All 17 others byte-identical to -61.

### Frozen — untouched
m3xk §5 in full, plus the DONE BY hero, the five-cell solved row, the DRIVE ORDER list, the
truck-check line, the route line and stop pin, and the night palette. `bottomGap` stayed at 12 and
the geometry did not fight.

## Rung
`cut-in-source`. Not built, not installed, not accepted.

---

## Carried from `-61`

## `-61` — the primary control is one element

### The drift Anchor's two caps caught, and it was mine
Hub: filled cream pill, subtitle, plus glyph. Tray open: no fill, no subtitle, empty glyph.
Same slot, same job, two objects. Ruled wrong and ruled correctly.

### What changed
- **Treatment is constant.** The add-stop face is `.solid` in both states — the data fill with
  ink text. `.plain` is retired from this face; it was the tonal inversion that read as a
  different control.
- **`.solid`, not `.ready`, and that is deliberate.** Solid-neutral is confident and mode-safe
  and is NOT green (-47/F6). Green stays earned — it still means the driver set or lived
  something. The object never changes character, and green is not spent on closing a tray.
- **§2d — the subtitle row is structural.** It renders in every state so the object's height
  never collapses. At zero stops it reads "Nothing added yet" rather than going blank.
- **Glyph presence constant, identity not.** §2c binds presence. A checkmark on a face closing
  an empty tray is the lie ea3c guarded against, so the mark is a collapse chevron with nothing
  added and a check with something added. The circle is never empty again.
- **The hub face states `.solid` explicitly** rather than relying on the default, so a future
  edit to that default cannot silently break the continuity this ruling protects.

### This costs the last of ea3c, which was mine
`-59` kept one remnant: at zero stops the face stayed plain so green would not decorate an
empty act. §2c ends it. I am naming it rather than letting it look like an oversight. A control
the driver has to re-find is worth less than a finish face that is proportional.

**wf1a still holds by construction:** `.solid` is absent from the disabled predicate, so the
exit stays tappable at zero stops. No trapped driver.

### §3, the split — my call, and I am making it narrow
**Exactly one place: the solved face**, where `Edit stops` is the only way back once the field
and the rail dissolve. Everywhere else a back path already exists off-slot, so a split would be
decoration and §3 says splitting is not the default. **Designed, not built in this cut** — the
slot's split is a structural addition to `JRButton`, not a face-table edit, and I would rather
land it as its own pass than bolt it on beside an identity fix.

### §4 — carried, not cut
Tap-off does not dismiss the tray. Worth knowing: I fixed that catcher's mechanism in `-55`
(…-b7f4 — the rail's ScrollView was greedy and ate the taps). If it is dead again in `-60` the
cause is new, and I want to find it rather than patch over it.

### §5 frozen — nothing touched
The morph chain, the permanent five-cell row and its dashes, `bottomGap` 12 with `bottomInset`
untouched, the return-trip hairline, the "I'M HERE" orb and the ARRIVED law, the rail's LEFT
placement, Colour Law v2. **The geometry did not fight** — this was a face-table change, so
KILL 5 was never re-opened.

### Files changed vs -60
- `Window.swift` — the add-stop face's state, subtitle and glyph; the hub face's explicit state.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.15-61`.
- All 19 others byte-identical to -60.

## Rung
`cut-in-source`. Not built, not installed, not accepted.

---

## Carried from `-60`

## `-60` — one ruling, one change

### h6tq §2 — the hub's top field is dead, both hub states

The band reading "Tap here to add a stop." (caret, pin glyph, full-width grey field, pinned
under the status bar) no longer renders on the hub. The window's "Add a stop" button is the
single entry point to that act.

**Why this is KILL 1's rule and not a new preference:** KILL 1 removed a row that had nothing
to say. This removes a row that had something to say which something else already said,
louder and lower, where the thumb is. A surface may not carry two entry points to one act.

**How, since the ticket deliberately named no symbol:** `content` gated `searchField` on
`!app.isPlanned` only. It now also requires `app.addingStops`. One condition, one line.

**What did NOT die, per the ruling's own limits:**
- The field as a mechanism. It renders **with the tray** — open the tray and the field, the
  quick-picks and RECENT are exactly as they were.
- Nothing about tapping the map to drop a stop is decided here, either way.
- The tray's own header is untouched; Anchor has not seen it in -59 and did not rule on it.

### Left alone deliberately
- **h6tq §3 — "No return trip set" at zero stops.** Anchor's finding is correct: I guarded it
  only by `!app.addingStops`, so it renders at rest where there is no trip to return from.
  Raised, not ruled. **Not gated, not defended.** Awaiting James.
- **§4 frozen list, all eight items.** The permanent row, the morph chain, `bottomGap` 12 with
  `bottomInset` untouched, the "I'M HERE" orb, KILL 1–5, 1h, onboarding, and the rail's LEFT
  placement — none touched while I was in the files.

### Files changed vs -59
- `RouteHub.swift` — one guard on `searchField` in `content`.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.15-60`.
- All 19 others byte-identical to -59.

## Rung
`cut-in-source`. -59 reached installed-and-on-screen; this cut has not. Not accepted.

---

## Carried from `-59`

## §9 REPORT

**Item 1 — skipped.** CORRECTION r7bv §1 closes it.

### Item 2 · the two copy picks

**§8.5 — the first cell reads TUNE.** It is the live name, it carries the paid-capability
coin, and "Route" would collide with the ‹ROUTE act KILL 1 removes. DOC A 1a is the stale
one and I will fix it there rather than leave the two documents disagreeing.

**§8.4 — the fifth solved datum is STOPS. And this is where I close my own -55 FUEL SPENT
flag, by NOT putting it here.**

STOPS is the only datum true on both faces of the permanent row, so when the solve lands
no cell changes identity underneath the driver — the row's job in §3.2. Five against five,
same dividers, same footprint, no reflow.

FUEL SPENT does not belong on this face, and saying why is the ruling my -55 flag was
asking for. **It is not a solve output. It is a lived value.** At the moment the solved
screen renders, nothing has been spent — so seating it here would put an empty cell in the
exact row that exists to answer the screen. That is the same defect as an ARRIVE cell with
nothing to show, which is KILL 1.

**Its home is the DRIVE face of the same permanent row.** The row persists into
turn-by-turn and arrival, and once wheels are rolling FUEL (est.) has done its job. The
cell holds the estimate before the drive and the actual after it: one cell, one meaning per
phase, estimate in `data` (engine) and spent in `truth` (lived). That also restores the
quiet "SET" prompt from …-d2a7 — spent can only be honest if the driver's own price and mpg
are known, and asking there is asking at the moment it matters. **Not built in this cut**
(the drive face of the row is §3.2's next increment), named so it is not lost a third time.

**TARGET rejected as the fifth:** DONE BY is already the hero, and repeating the anchor is
KILL 3 again.

### Item 3 · what I cut, as file paths

`RouteHub.swift`
- **KILL 1** — `trayTitle`, `trayYardFixture`, `trayArriveFixture`, `trayTitleCell`,
  `trayTitleDivider` deleted, plus the call site at the top of `console`. It sat there
  unconditionally, so it died on **all three** surfaces — at-rest included, per r7bv §1.
- **KILL 2** — the LEAVE ——— PLAN TO SEE FINISH strip removed from the unplanned console.
- **§3.2** — the solved face gains its fifth cell (`STOPS`), matching the planning face.
- **§5.1** — `returnTripLine`, drawn to Anchor's objection: hairline, chrome grey, full
  width, 44pt target, no fill, no border weight, no icon.

`Window.swift`
- **KILL 3** — `RouteFace.windowSubtitle`, `.planned` → `nil`.
- **KILL 5** — `bottomGap` 22 → 12. **The surface's `.padding(.bottom, bottomInset)` is
  untouched** — that is the fcvh fix, and shrinking the surface to pull the control down
  brings the dark home-indicator strip back on every screen.
- **§3.1** — the add-stop face reads "Done adding stops" always. **This overrules ea3c,
  which was mine.** I kept only what §3.1 left me: at zero stops the face is plain and
  earns no checkmark. The words are constant; the celebration is not.
- **§6.7** — `OrbControl` label "ARRIVED" → **"I'M HERE"**, glyph `checkmark` →
  `hand.tap.fill`. r7bv §3 is the better diagnosis and the one I built to: nothing was
  unwired, the orb always was the control — but past tense plus a check is how this app
  renders a state already true, so it read as a receipt. Law restated in source: **"ARRIVED"
  may only ever render on a state that is already true.**

`Model.swift`
- `hasReturnLeg`, derived and currently `false`, with the WIRE marker. No new stored state,
  no new writer.

`Drive.swift` (landed in `-57`, carried)
- **KILL 4** — `mapCard`, `routePath`, `destinationPin` deleted; `provenance` promoted out
  of the card onto the surface, which is what r7bv §2 requires. The stat row also gained the
  panel it never had — it was the one element with no material behind it, which is why the
  live world's route line was drawing through `4:30p`.

`Components.swift` — `BuildStamp.value` → `D v2026.08.15-59`.

### Item 4 · what I could NOT do, plainly

- **§6.5, the descent (DOC B 7a→7d), is NOT built.** It is a camera-and-chrome-timing piece
  in `WorldLayer`/`AppModel`, not a panel edit, and it is the one item in this order I
  cannot land as pixels alone: pitch, extrusion and the chrome's departure schedule are all
  behaviour-adjacent. Everything it needs from me is specified — planning UI leaves on the
  way down, the middle of the flight is deliberately bare, the HUD arrives only after the
  camera rests — but the cut is a seam, not a view.
- **§3.2's DRIVE face** — see the FUEL SPENT ruling above. The row is permanent across
  planning and solved in this cut; carrying it into turn-by-turn and arrival is the next
  increment.
- **No run claim.** I cannot compile from this desk.
- **1h is untouched**, as instructed — including the stop-3 restack out from under the
  companion panel.

## Rung
`cut-in-source`. Not built, not installed, not device, **not accepted**. Only James accepts.

---

## Carried from `-58`

## §8.8 — answered before the correction arrived, and it agrees

The YARD / HAYWARD / ARRIVE / ‹ROUTE row was not in `wired/` because it was never in
`wired/`. **I wrote it earlier the same day**, in `-56`, as `trayTitle` in
`RouteHub.swift`. Anchor searched the right files in a stale tree. Same for the inset
map card: `mapCard` in `Drive.swift`, D-channel, from `-55`.

---

## Landed in `-58`

### KILL 1 — the tray title, deleted on ALL THREE surfaces
`trayTitle`, `trayYardFixture`, `trayArriveFixture`, `trayTitleCell`, `trayTitleDivider`
and the call site at the top of `console` are gone. r7bv §1 is right that it rendered on
at-rest as well as plan and solved — it was unconditional. I built it two hours earlier
because a brief said to; James looked at it on a phone and killed it. Not defended, not
softened into a collapse-on-empty.

### KILL 2 — the LEAVE ——— PLAN TO SEE FINISH strip
Removed from the unplanned console. Before a solve there is no leave time and no finish
time, so the strip drew a capsule between two empty anchors.

### KILL 3 — the repeated DONE BY
`RouteFace.windowSubtitle`, `.planned` case → `nil`. `4:42p` rendered three times on one
screen; killing the tray row removed one, this removes the second. The hero keeps it.

### §3.1 — the one button, constant words
The add-stop face now reads **"Done adding stops"** always, at zero stops included.
**This overrules ea3c, which was mine.** The order names it by tag, so I have not
re-litigated it. What I kept, because §3.1 left the treatment to me: at zero stops the
face stays plain and earns no checkmark. The words are constant; the celebration is not.

### KILL 4 — already landed in `-57`
The card is gone and the provenance line was promoted out of it onto the surface, which
is exactly what r7bv §2 requires. r7bv is also right that my "two maps" was never the real
charge — the card was a fixture schematic, deliberately built to stay inside §11. It still
had to go: it was the largest object on the screen and it showed a route that was not his.

---

## What is NOT in this cut — named plainly, not buried

The order asked for all eight surfaces in one silent turn. Four items remain:

1. **KILL 5** — pulling the control to the bottom edge. Untouched. The hard constraint is
   real and I will not rush it: `bottomInset` must keep its reach or fcvh comes back. The
   number to move is `TheWindow.bottomGap` (currently 22) and the control's own padding —
   never `.padding(.bottom, bottomInset)` on the surface.
2. **§3.2 — the permanent five-cell datum row.** The planning face exists; the solved face
   still renders as its own band in `planData` rather than in the permanent row's
   footprint. This is the largest remaining piece.
3. **§5.1 — the return-trip line.** Not drawn. When it is, it is a hairline row in chrome
   grey, no fill, no border weight, no icon — Anchor's standing objection is correct and I
   am designing to it.
4. **§6.7 — the arrival orb copy.** Not changed. r7bv §3 is a better diagnosis than the
   order's: the orb IS the control, but "ARRIVED" + checkmark is past tense, so it reads as
   a receipt. The fix is an imperative present-tense label, and "ARRIVED" may only ever
   render on a state already true. Also unresolved from source: whether the way out was
   unreachable or merely too quiet.

### My two copy picks (§8.4, §8.5)
- **First cell reads TUNE.** It is the live name, it carries the paid-capability coin, and
  "Route" would collide with the ‹ROUTE act KILL 1 removes. DOC A is the stale one.
- **The fifth solved-face datum is STOPS.** It is the only planning-face datum that stays
  true after solving, so the row keeps its footprint without a cell changing identity under
  the driver, and the totals need to say how many stops they cover. I rejected TARGET:
  DONE BY is already the hero, and repeating the anchor is KILL 3 again.

### Files changed vs -57
- `RouteHub.swift` — KILL 1 (five members + call site), KILL 2.
- `Window.swift` — KILL 3, §3.1 constant words.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.15-58`.
- All 18 others byte-identical to -57.

## Rung
`cut-in-source`. Not built, not installed, not device, **not accepted**. No run claim —
I cannot compile from this desk.

---

## Carried from `-57`

## What was wrong, in James's words

*"A map inside a map on top of another map."* He is right, and it was mine.

There were three map-looking things stacked on the arrival surface:

1. **The live world map**, running underneath since the route screen. Correct, by design.
2. **My inset `mapCard`** — a gradient field with fixture route geometry, an ownship arrow and a
   destination pin. A second, fake map drawn on top of the real one.
3. **The world's own route line and pin, crossing the unpanelled stat row** — which read as a third
   map bleeding through the numbers.

The file's own header said *"PANELS ONLY. The world is already on screen, underneath."* The card
contradicted that line eight views below it.

**I had already diagnosed this and then shipped past it.** `Arrival - one map, four directions`,
cut 08:52 on 2026-08-15, opens with: *"The build has two maps … The card goes."* I wrote that, then
cut `-56` carrying the card anyway. Builder flagged the third symptom in his `-55` return (§3, the
half-occluded pin) and I answered that it might be intentional depth. It was not. It was this.

---

## `-57` — what changed

### 1 · The map card is DELETED
`mapCard`, `routePath` and `destinationPin` are removed from `Drive.swift` — gone, not commented
out. The live world map carries the map, as it already did.

`OwnshipArrow` is **untouched**: it lives in `Components.swift` and belongs to the world layer,
where the arrow, the route line and the destination pin all already exist. There was never a reason
to draw them a second time on this screen.

### 2 · The stat row gets the panel it never had — the root cause
Every other element on this surface sat on material. The stat row was bare text on the live world, so
world art drew straight through engine output: the magenta route line ran through `4:30p`, and a
green-ringed pin landed on the digits of the arrival time.

**Two law breaks came out of that one omission, and neither was a colour mistake:**
- `provider` magenta decorating a `data` value it has nothing to do with.
- A ring reading `truth` — driver-confirmed — sitting on a *calculated* arrival, which the colour law
  forbids in as many words: *"Never a calculated value."*

The row now carries the same `ultraThinMaterial` + `screen` 0.55 + `glassStroke` treatment the rest of
the surface uses. Nothing from the world layer can cross a number again. No token changed, no target
reduced.

### 3 · Provenance survives, promoted
The provenance line lived inside the deleted card. It is now its own row directly under the stats,
because a route claim must always name who routed it (§11 no-claim-without-a-map). `-47/F3` still
holds: the truck-check wording renders only when the capability is actually on.

### Files changed vs -56
- `Drive.swift` — `mapCard` / `routePath` / `destinationPin` removed; `statPanel` added and mounted
  behind `statRow`; `provenance` promoted out of the card into the main stack.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.15-57`.
- All 19 other files byte-identical to -56. No new token, no hex change; nine roles intact.

### How to reach it
`app.screen == .drive`, by planning a route and starting the drive. Nothing preview-only. The world
map is live behind the panels in every state, which is the point — you should now see it *between*
the panels and never *through* one.

---

## NOT DONE HERE — deliberately

**Which of the four arrival directions the surface takes is your pick, and I did not make it.**
`Arrival - one map, four directions` has all four side by side (1a HUD overlay · 1b split edges ·
1c scattered pills · 1d side rail). This cut removes the second map and panels the numbers. It does
not choose the composition — every one of the four requires the card gone first, so this is the
groundwork under all of them, not a vote for one.

Still not landed, still named, unchanged from `-56`: **maneuver-first** and the **gauge rail** both
have no ruling on disk. **Tray behavior** and the **blue accent** remain unruled and unasserted.
**Descent** is `-58`.

## Rung
`cut-in-source`. Not built, not installed, not device, **not accepted**. I cannot compile from this
desk, so I make no run claim. Only James accepts.

---

## Carried from `-56`

## EVERY ORDERED ITEM, WITH A STATUS (silence is not a status)

| Item | Status |
|---|---|
| Tray title — YARD · ARRIVE · back-to-route | **DONE** |
| Colour law v2 | **CARRIED, VERIFIED** — `DesignSystem.swift` byte-identical to -55; nine roles, night first |
| Colour law v2 Amendment 1 | **CARRIED, VERIFIED** — the eleven sites landed in -54 are untouched; the new tray row takes no role colour |
| Stop rail | **UNTOUCHED — right and fixed, per the brief** |
| Arrival frame | **NOT IN THIS CUT, deliberately** — ruled out of -56 |
| Descent | **NOT IN THIS CUT** — ruled in as `-58` with the interrupt law attached |
| Tray BEHAVIOR | **NOT LANDED — unruled.** Drawn at rest only |
| Blue accent | **NOT LANDED — unruled.** No blue, no cyan on the tray |
| **Maneuver-first** | **NOT LANDED — NO RULING ON DISK.** See §Named, not landed |
| **Gauge rail, right and fixed** | **NOT LANDED — NO RULING ON DISK.** See §Named, not landed |

---

## `-56` — what changed

### The tray title
The console has always been the same tray in every state, and it never said what it was carrying. It
does now, in three items and no fourth:

- **YARD** — the yard the day starts from.
- **ARRIVE** — the arrival the engine is solving toward.
- **‹ ROUTE** — the way back. Entry owns the exit (…-7787), so this hands the driver back to the
  route surface rather than opening anything new.

44pt minimum target on all three. Divider hairlines between them, `hairOverlay`, matching the
control row directly below.

**Colour, stated:** values are engine output → `data`. Eyebrows → `label`. The back control's glyph
and label → `data` because it is an active control, which is Amendment 1 applied, not an exception to
it. **Nothing on this row carries an accent**, because the accent is unruled (below).

**Two fixtures, marked not faked.** No model value exists for the yard, and I do not invent model. It
renders `HAYWARD` behind `WIRE: yard ← [CDState.yard]`. ARRIVE reads `app.finishAnchor.time`, which
is real engine output, and falls back to `—`. Both seams are named in source at the call site.

### Tray behavior — drawn at rest, and only at rest
The brief says the tray behavior is open, so this cut asserts none of it. The title does not expand,
latch, auto-reveal, or respond to a drag, and no affordance implies that it can. When the behavior is
ruled, it attaches to this row without moving it.

### The blue accent — absent, not forgotten
There is no blue and no cyan anywhere on this surface. Under Amendment 1 affordance is shape, fill,
position and target, so the row is complete without one. If an accent is ruled in, this row is the
first place it lands and it is one pass.

### Files changed vs -55
- `RouteHub.swift` — `trayTitle` + `trayTitleCell` + `trayTitleDivider` + two fixture accessors, new;
  `console` gains one line mounting the title above its contents.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.15-56`.
- All 19 other files byte-identical to -55. No new token, no hex change; nine roles intact.

### For every state, how the app reaches it (the -52 rule)
The tray title renders on the Route Hub in **all three states** — it is above the state-dependent
contents, so it is present at zero stops, with stops, and after planning. Nothing here is
preview-only. ARRIVE shows `—` until a route is solved; that is the honest unset, not a placeholder.

---

## NAMED, NOT LANDED — two ordered items with no ruling I can find

I was told not to ship around anything. These two were ordered and are **not in this tree**, because
landing them would mean inventing the ruling that authorises them.

### 1 · Maneuver-first
`-55` records the next-maneuver row as **DECLINED / REMOVED**, in writing, with the reason: *"the
reference composition has no maneuver row and I did not invent a slot for it … if guidance must live
here it needs a ruling and a slot."* Maneuver-first reverses that. I searched the vault and found no
ruling reversing it. **What I need:** the ruling, or your word, plus the slot — maneuver-first on
which surface, displacing what.

### 2 · Gauge rail, right and fixed
The brief I was handed reads *"the rail is right and fixed,"* which I took to mean the **stop rail**
is settled — and I left it untouched on that reading. A **gauge rail pinned to the right edge** is a
different component, and no file on this disk describes one. I did not guess which was meant.
**What I need:** which rail, and if it is a gauge rail, what it gauges.

---

## Still open — carried, NOT cut from memory
- **FUEL SPENT has no home** (displaced by REMAIN in -55). Needs a ruling. No slot invented.
- **`accentColor: .presetColor(.blue)`** in `Package.swift:22` — Amendment-1 adjacent, manifest-level,
  flagged not changed.
- **lg1a half-two** — surfacing that optimize *can* run. Unchanged this cut.
- **The app icon (a1c8)** — Builder lane. Builder's -55 return corrected me: the PNG *does* carry an
  alpha channel (fully opaque), and Apple rejects on the channel's presence. Still his to flatten.
- **p2wn / k8vt fixed here, still live in the WIRED tree** (`Window.swift:60`). Carrying it across
  trees is Builder work at integration.

## Rung
`cut-in-source`. Not built, not installed, not device, **not accepted**. I make no run claim — I
cannot compile from this desk. Only James accepts.

---

## Carried from `-54`

# JRI Skin — `D v2026.08.14-54`  (the FIRST real -54)

FROM / TO: Designer → Builder (via James)
TYPE: ratified two-item cut — ORDER k9dt (Colour Law v2 Amendment 1 + DRIVE ORDER continuation) — 100% pixels
NEEDS: pressure-test + install, change ZERO pixels; run the acceptance walks below on device
BLOCKED-ON: nothing
STAMP: D v2026.08.14-54
BASE: cut forward from D v2026.08.14-53, verbatim except the changes below.
SUPERSEDES: the earlier -54 zip (wrap-only, Defect-3). That version number was voided per the order;
this is the first real -54, folding BOTH ordered items into one pass.

---

## `-54` — what changed (pixels only)

Two ordered items (ORDER-20260815T0020-k9dt), one pass.

### ITEM 1 — Colour Law v2, Amendment 1: interactive chrome takes no role colour

Rule in force: affordance is carried by shape, fill, position and tap target — never by a role token.
Active interactive glyphs/labels take `data`, inactive take `unknown`. `voice` contracts to J.R.
presence surfaces only. Vocabulary stays at nine; no new token, no hex change, no reassignment.

**The eleven sites (voice → chrome), done:**

| Site | Was | Now | Why |
|---|---|---|---|
| RouteHub search caret bar | voice | `data`/`unknown` by field state | field chrome, follows active/idle |
| RouteHub map-pin glyph | voice | `data`/`unknown` by field state | see PIN read below |
| RouteHub keyboard glyph | voice | `data` | active control chrome |
| RouteHub Home/Depot/Office icons | voice | `data` | interactive quick-chips |
| RouteHub web globe glyph | voice | `data` | active row |
| RouteHub web row label | voice | `data` | active row |
| RouteHub web row chevron | voice | `data` | active row |
| RouteHub leave→finish ribbon capsule | voice | `data` (0.55) | route/timeline art, engine-derived |
| Onboarding "YOUR RIG" eyebrow | voice | `label` | a static section label, not an affordance |
| Onboarding minus stepper | voice | `data` | active control |
| Onboarding plus stepper | voice | `data` | active control |

**THE PIN (RouteHub search field), my read stated out loud:** I read this glyph as functional CHROME —
it labels what the field accepts ("place"), it is not the brand mark. Colour Law's brand-mark exemption
is for the wordmark/splash pin, not a live input glyph. So it loses voice and follows the field's
active/idle state like the placeholder. If you disagree and read it as the brand mark, it is a one-line
revert to brand blue — but my call is chrome.

**The four `Components.swift` sites Anchor left me to classify — decided, with reasoning:**

| Site | My call | Now | Reasoning |
|---|---|---|---|
| :386-387 hold-to-unlock accruing glow | chrome / affordance feedback | `data` | it is the driver's own 5-second hold accruing on a mechanical unlock — triggered by a finger, not by J.R. speaking. Not a presence surface. |
| :548 route line (`paid ? provider : voice`) | map / engine art | `paid ? provider : data` | the route line is the engine's drawn plan, not J.R. The outbound (unpaid) line becomes `data`; paid stays `provider` (money axis). |
| :669 map arrow / ownship | map art | `data` | it is the DRIVER's position, not J.R. The arrow shape + white stroke + heading rotation carry "this is you"; no role hue needed. |
| :701 schematic map grid (0.06) | neutral map scaffolding | `chrome` (0.06) | a stand-in grid is structure, not presence. (Also a proposed non-shipping state.) |

**Where a site lost its hue, what carries the affordance now** (per the order's check): search field —
shape + fill + the caret bar + tap target, unchanged; steppers — the filled circle + 34pt target;
web row — the row shape + chevron. **One to watch on device:** the route line and the ownship arrow are
both `data` now; shape (thin line vs arrow) and motion should separate them, but I can't prove it from
the desk. If they blur in a dark cab, that is a symptom to raise, not a quiet re-colour.

**Stays `voice` (verified untouched):** the ear/presence orb, breathing rings, Lissajous trace, glow,
"SAY J-R-I", and J.R.'s spoken lines (Window.swift, JRWindow.swift); the onboarding presence glow
(Onboarding.swift:24, a presence glow, not chrome); the swatch boards that label the token itself
(ColorSampler, Previews).

### ITEM 2 — the DRIVE ORDER strip now admits it continues

The strip could show 2 chips while the CTA read "3 stops," with `showsIndicators: false` so nothing said
more existed. Per the order I designed the **affordance**, not a scroll-mechanics change:
- **The header states the count** — `DRIVE ORDER · N STOPS` — so the strip can never *silently* disagree
  with the CTA. Fewer chips than the number = you know the order continues.
- **A trailing mask fades the content at the right edge when (and only when) it overflows** (measured
  content-vs-viewport). The strip never reads as complete when it is not. The fade is on the content
  itself, so it needs no background-colour match.

**Source read, per the order:** the strip is a plain horizontal `ScrollView` with no structural block to
scrolling — so I make NO "cannot scroll" claim and did NOT chase the unconfirmed scroll bug. I also
**reverted the wrap** from the voided -54: a wrapping layout satisfies the same intent by removing the
scroll, but it re-lays-out State 2 beyond "design the affordance only," so it is a **recommendation for a
ruling** (see NOTE FOR BUILDER), not shipped unilaterally.

### Files changed vs -53
- `RouteHub.swift` — 8 chrome recolours; DRIVE ORDER header count + overflow-measured trailing fade;
  two measurement `@State` vars. (`FlowLayout` from the voided -54 removed.)
- `Components.swift` — 4 classification recolours; `BuildStamp.value` → `D v2026.08.14-54`.
- `Onboarding.swift` — 3 chrome recolours.
- All 18 other files byte-identical to -53. No new token, no hex change: nine roles intact.

### For every state, how the app reaches it (your -52 rule)
- Chrome recolours render on the live hub / onboarding / plan surfaces — reached by the normal walk
  (onboarding steppers; hub search field active + idle; web row after typing ≥ web-min chars; ribbon
  and route line after planning; ownship on drive). None are preview-only.
- The DRIVE ORDER count + fade: reach State 2 by planning a route; the fade needs 3+ stops to overflow.

### Acceptance, for James (dark cab, The17Pro)
1. **Amendment 1:** no cyan on any control — search field, chips, steppers, web row all read `data`;
   cyan appears only where J.R. is present/speaking. Route line and ownship read `data`; confirm you can
   still find yourself at a glance.
2. **ITEM 2:** add 3+ stops, plan → header reads `DRIVE ORDER · N STOPS`; the strip fades at the right
   edge, signalling more; the count can't disagree with the CTA.
3. -53 walks still hold: zero-stops **Close** dismisses (wf1a); solved minted discs render.

### Still open — flagged, NOT cut from memory
- **The DRIVE ORDER number is FROZEN by James** and I did not touch it. Builder proved `plan()` never
  reorders `app.stops` (Hayward→SF→Oakland preserved). The marker `WIRE: [CDState.solvedOrder]` stays.
- **RECOMMENDATION for a ruling:** the wrapping layout as an alternative to the horizontal strip (see
  NOTE). Also: `chipRow` (RouteHub:265) is the same horizontal-hide structure — my judgment is it is
  lower-stakes (optional shortcuts, not the drive answer), so I left it; naming it, not extending.
- **lg1a half-two** (surfacing that optimize *can* run) remains open, unchanged this cut.

---

## Carried from `-53`

# JRI Skin — `D v2026.08.14-53`

---

## `-53` — what changed (pixels only), and why

You returned -52 with two defects, both root-caused to lines, both handed to me as design decisions.
Here is each, resolved.

### DEFECT 1 — the solved disc was unreachable → the solved SEQUENCE now has a home

You were right: `routeOptimized == true` ⟺ `isPlanned == true` ⟹ the rail is off-screen, so the
minted numbered disc could never render. But the deeper finding is worse than a stranded badge: the
**optimized order — the actual output of planning — was never shown to the driver at all.** State 2
showed totals (DONE BY, MILES, FUEL, DRIVE, TIME AT STOP) and no sequence. A driver committed a route
and never saw what order to drive it.

**The pick — and the ones I rejected, so you and James can veto cheaply:**
- **CHOSEN — a `DRIVE ORDER` strip in State 2 (`planData`).** A horizontal run of numbered stop chips,
  each a solved `OrderDisc` (minted `data` disc, `ink` number) + stop name, in solve order. This gives
  the solved disc its one reachable home AND fills the real product gap. It respects my own
  `RouteHub.swift:143` ruling that State 1's setup controls dissolve — the drive order is not a setup
  control, it is part of "the whole picture" State 2 is for.
- REJECTED — *rail survives planning, read-only.* Re-clutters State 2 and contradicts the dissolve.
- REJECTED — *drop the solved/number concept.* Abandons the cut's purpose and leaves the pre-existing
  gap you flagged at `RouteHub.swift:707` unfixed.
- **One source, no drift.** Both disc faces now live in ONE file-scope `OrderDisc` view. The rail
  (State 1) renders the unsolved face; the strip (State 2) renders the solved face. There is no longer
  a second drawing of the same disc to fall out of sync — the one-shape-two-drawings version of the
  one-hex-two-names sin.
- **WIRE flagged, not faked:** the strip iterates `app.stops` in array order. The order shown MUST be
  the solver's output sequence — if `plan()` does not reorder `app.stops`, these numbers are add-order
  wearing a number, which is a lie. Marked `WIRE: [CDState.solvedOrder]` at the strip. Your seam.

### DEFECT 2 — the zero-stops exit was disabled (wf1a hard stop) → new `.plain` state

You root-caused it exactly: `.dull` carried two meanings and the disable won. Anchor's rule —
"render plain and unearned … but it must not be disabled" — is now satisfiable because the two
meanings are split into two states:
- **`.dull`** = "nothing to COMMIT yet" — stays disabled. Correct for the dwell "Done" at 0 minutes
  (`Sheets.swift:397`) and "Pick a place first" (`Sheets.swift:679`). Both left as `.dull`.
- **`.plain`** (NEW) = "nothing to celebrate, but you may always LEAVE" — renders exactly as plain and
  unearned as `.dull` (no green, no check, no glow) but is NOT in the `.disabled` predicate. Applied to
  the two exits that were trapped: the window "Close / No stops yet" (`Window.swift:282`) and the Add
  stops sheet "Close" (`Sheets.swift:311`). Foreground is `data` (AAA cream) so the exit label stays
  legible in a dark cab.

### Files changed vs -52
- `JRButton.swift` — new `.plain` case in `JRPrimaryState` + its fill/foreground/stroke/strokeOpacity.
- `Window.swift` — line 282, zero-stops exit `.dull` → `.plain`.
- `Sheets.swift` — line 311, Add-stops "Close" `.dull` → `.plain`. (397 / 679 unchanged.)
- `RouteHub.swift` — `OrderDisc` (new, one source), `seqBadge` delegates to it, `DRIVE ORDER` strip in
  `planData`.
- `Components.swift` — `BuildStamp.value` → `D v2026.08.14-53`.

### Acceptance, for James (dark cab, The17Pro)
1. **wf1a:** open Add a stop, add nothing, tap **Close** → the sheet closes. (Before: dead, trapped.)
2. **Defect 1:** add 3 stops (letters, dashed provisional discs), buy the truck check, tap **Plan
   route** → State 2 shows a **DRIVE ORDER** strip with solid minted **1 / 2 / 3** discs. The order
   you were told to drive is finally on screen. **Edit stops** returns to provisional.

### Still open — flagged, NOT cut from memory
- **The DRIVE ORDER numbers are only true once `plan()` reorders `app.stops`** (or exposes a solved
  order). Skin shows array order; the WIRE names the seam.
- **lg1a half-two** (surfacing that optimize *can* run), **voice-as-app-accent** ruling — both still
  open, unchanged this cut.

---

## Carried from `-52`

## `-52` — what changed (pixels only)

**One behavioural-looking thing that is NOT behaviour:** the stop sequence badge now renders
differently for a solved route than an unsolved one. It reads `AppModel.routeOptimized` — the
existing `@Published` the solve already sets to `true` on `.done` and `unplan()` resets. No new
state, no new writer, no WIRE. The engine already knew solved-from-unsolved; the pixels finally say
it.

- **`lg1a` root cause fixed on the ROUTE HUB.** Before, an unsolved order (letters A/B/C) and a
  solved order (numbers 1/2/3) rendered on an identical disc — same `data` ink, same `fillRaised`
  fill, same stroke. The distinction the list exists to carry was riding glyph-shape alone, which a
  glancing driver reads as noise. Now it rides three axes:
  - glyph — provisional letter vs committed number (unchanged)
  - fill — hollow provisional disc (`surface2` + dashed `unknown` ring) vs a solid MINTED disc (`data`)
  - role — `unknown` ("nobody's order yet") vs `data`/`ink` ("this is the engine's output")
- **This IS the colour-law-v2 showcase call.** `data` is the engine-output token; painting the
  solved order in `data` is the law stating what the number means. `unknown` is "stale, or nobody's
  yet"; an unplanned order is exactly nobody's-yet. No new hue — two existing role tokens doing their
  documented jobs. Never colour alone (doctrine): glyph and fill carry it too, and both states carry
  an accessibility label naming solved vs not-planned.
- **Only two files changed vs -51:** `RouteHub.swift` (new `seqBadge`, replacing the inline disc in
  `StopRow.card`) and `Components.swift` (`BuildStamp.value` → `D v2026.08.14-52`). Everything else
  is -51 byte-for-byte.

### Acceptance, for James (dark cab, The17Pro)
1. Add stops, DON'T plan → letters in dimmed dashed discs read as "order not set yet."
2. Plan route → letters/numbers flip to solid `data` discs — the rail visibly commits.
3. Unplan (Edit stops) → discs go back to provisional. The state is legible at a glance both ways.

### Open, carried to James/Anchor — NOT cut from memory (the -54 discipline)
- **`lg1a` half-two: the app performs optimize but never SHOWS it can.** Making the *result* legible
  (this cut) is distinct from surfacing the *affordance* that a route can be optimized. An "optimize"
  control is behaviour-adjacent and needs a ruling before I draw it — flagged, not invented.
- **`wf1a` walk-blockers and the tap-off catcher over-hug** are a separate surface from this one;
  left untouched this cut so -52 stays a clean single-surface diff. Ready to take next on your word.
- **voice-as-app-accent tension.** `voice` is doctrinally "J.R. only," yet -33 also kept it as the
  app's single chromatic blue on the ownship arrow, the outbound route line and the search field.
  That is a real ambiguity in the law, not a bug I should resolve unilaterally. It needs one ruling;
  I have changed none of those call sites.

---

## Carried from `-51` (base) — for reference

# JRI Skin — `D v2026.08.14-51`

FROM / TO: Designer → Builder (via James)
TYPE: bundle (Color Law v2 palette swing + sampler harness — 100% pixels)
NEEDS: pressure-test + install, change ZERO pixels; then James drives it dark and signs the palette
BLOCKED-ON: nothing
STAMP: D v2026.08.14-51 (first 08.14 generation)

Two paired Anchor tickets, both 100%-pixels, both landed here:
`COLOR-LAW-v2-COCKPIT` (the swing) + `TICKET-...-COLOR-SAMPLER` (the harness).

---

## Color Law v2 — swung in one pass over DesignSystem.swift
Hues re-derived from FAA AC 25-11B / §25.1322 electronic-flight-display assignments + peer
legibility research. ROLE MEANINGS UNCHANGED — only which hue plays each role, and how many exist.
- **Nine role tokens re-derived**, night + day, every ratio in a comment: data→WHITE, truth GREEN
  (+sat), voice CYAN (blue's long-wavelength replacement), attention AMBER (off yellow), critical
  RED, provider **VIOLET→MAGENTA** (the one meaning-adjacent change — magenta is the published
  colour for a selected reference the system is honouring = a third party's fact; also settles
  violet=money-only, one token both meanings), unknown LIGHT GRAY, chrome neutralised off blue.
- **Surface ramp 11 charcoals → 3** (`surface1/2/3`). Old names kept as ALIASES onto the three, so
  NO call site changed this pass (one variable per pass). Delete an alias when nothing uses it.
- **Backdrop gradient → derived from tokens**, zero literals — the last uncontrolled night blue
  (`#0C1A2B` navy lift) is gone.
- **Map art 16 hexes/mode → 5 bases/mode**; every shade is a base at an opacity, not a new hex.
- **No blue anywhere** except `brandBlue` inside the wordmark/pin (out of scope, untouched).

### Acceptance, checked
1. DesignSystem.swift = **36 unique hex literals** (≤36). Counted.
2. **Zero** `Color(hex:)` at any call site outside DesignSystem. Confirmed.
3. Every role token's WCAG ratio vs its own bg is in a comment; all text tokens ≥4.5:1; `chrome`
   labelled below-AA on purpose.
4. Both modes authored, night first.
5. Amber (`attention`) rides only caution surfaces — role meanings untouched.
6. Duplicate-symbol sweep clean.

## The sampler harness (dev-only, throwaway)
`ColorSampler.swift` — a scrollable screen reachable from the Garage ("COLOR SAMPLER · DEV" row).
- **Reads live `DS.Color` tokens only — zero hex literals in the file** (grep it for `#`). The
  printed hex and WCAG ratio are COMPUTED from the resolved token via UIColor at render time, so what
  James sees IS what ships.
- Pinned NIGHT/DAY toggle (drives AppModel.opsMode → OpsModeBox, the one writer); nine role cards in
  driver-frequency order with fill+ink+role sentence+live hex/ratio+text-on-bg; the 3-step surface
  ramp; ink-on-fill matrix; one in-situ stop row; the mono-8 provenance eyebrow at real size
  (rendered, NOT changed — the flagged type-floor check).
- It rides this stamp, earns no ladder pass, and gets DELETED when James signs the palette.

## For James
`color-law-v2-swatches.html` (project root) is an at-desk approximation of both modes so you can
eyeball ink-on-fill now — the real gate is the sampler on The17Pro in a dark cab. I can't run the sim
from this desk; that's Builder's.

## Note back to Anchor
Your -47 green-face correction (§5) is noted and needs nothing from me — `Save vehicle`/`Done adding`
are `.ready` (earned green) by design; `-47` neutralised `.solid` only.

## Status
**UNBUILT here** — palette + harness pass, no run claims from me. Carried, unruled: "2.5 hr" vs
"2 hr 30 min" · cut-words list · fixture fallback · MPG. Two James words still open (Garage "pause",
onboarding CTAs neutral). The eyebrow type-floor is rendered for judgement, not changed (GUESS until
a cab capture).
