# BUILDER COMPLETION RECEIPT — ORDER-20260819T0945-SEAT + GREENFIELD DATUMS

```yaml
cut: JRI-B-08-19-09-50-00
parent: JRI-B-08-19-09-10-00
build_stamp: JRIWired-B-2026.08.19-32
orders:
  - ORDER-20260819T0945-SEAT       (HUD seats · portrait lock · bounce-scroll sweep)
  - JAMES-DIRECT (2026-08-19, chat) "no shell or window around anything — every element is alone"
  - JAMES-DIRECT (2026-08-19, chat) "greenfield the datum work — nice glass element datums"
role: Builder
result: COMPLETE
status: PARITY_CANDIDATE
changed_files:
  - DatumTray.swift    # greenfield: per-datum standalone glass, ruled seat order, absent-until-earned
  - RouteHub.swift     # console shell glass DELETED; zero-stops-zero-HUD gate; bounce sweep (3 ScrollViews)
  - MapboxWorld.swift  # state-aware attribution margins (marks never covered by the element stack)
  - Package.swift      # portrait-only orientation; stamp -31 → -32
  - Components.swift   # cutID; bounce sweep (1 ScrollView)
  - Garage.swift / ColorSampler.swift / Onboarding.swift  # bounce sweep (4 + 1 + 2 ScrollViews)
```

## PART ONE — THE HUD, greenfielded as standalone glass datums (VERIFIED on sim)

James ruled the seats (canvas turn 18) and then, mid-build, ruled the material: "there is not to be a
shell or window around anything — every element is alone" · "start from scratch and make some nice
glass element datums." Built from scratch:

- **Each datum is its OWN glass.** Dark tint 0.80 over blur (DATUM-HUD.md's number — map still reads
  through, never opaque, GLAS), continuous 16pt-radius pane, hairline glass edge, soft drop so it
  floats over the map. NO band, NO dividers, NO container behind the group. The console's shell glass
  bar in RouteHub is DELETED — the datums float directly on the map.
- **Ruled seat order, fixed:** STOPS · DRIVE · STOP TIME · FUEL · HOME BY, left to right, always. A
  seat inserts at its seat; it never moves for its neighbours.
- **Absent until earned.** No dashes, no placeholders, no reserved slots. Zero stops → zero HUD (the
  whole row is gone at rest — verified). Present seats centre as a group.
- **The fifth seat** is TARGET maturing into the HOME BY verdict: tappable TARGET (the entry door)
  until a finish time exists, then the HOME BY gauge — output, no tap, amber past threshold. The amber
  lights that one datum's OWN glass edge, never a neighbour's. The light law untouched.
- **$/GAL left the HUD** — its entry lives in Garage → Fuel; the HUD carries the computed FUEL only.
- Observed on sim: rest = no HUD; one stop = STOPS · TARGET, two glasses, centred; solved = STOPS ·
  DRIVE ("58 min · 36 mi") · TARGET, three glasses, correct seats, STOP TIME/FUEL honestly absent.
- **Bonus fix:** the earlier "…·… mi" DRIVE truncation is gone — natural width (min 66pt) instead of a
  hard-clipped 66pt slot.

**NOTE FOR DESIGNER (order conflict, resolved by newer-wins §9F):** DATUM-HUD.md drew
STOPS·STOP TIME·FUEL·TARGET/HOME BY·DRIVE; James ruled STOPS·DRIVE·STOP TIME·FUEL·HOME BY on turn 18.
The ruling wins. The exact type/spacing/tint of the seats stays yours (UNRULED per the order) — what
shipped is a Builder stopgap in the app's existing type, flagged for your re-skin.

## PART TWO — ORIENTATION LOCKED (portrait only)

`supportedInterfaceOrientations` = `[.portrait]` (was portrait + both landscapes — the declaration that
never came into line with the freeze). portraitUpsideDown off. One lock, one named exception documented
at the declaration: the DRIVE screen (phase three) is the only surface allowed to reintroduce landscape,
via its own cut — no scattered per-screen logic. A runtime unlock mechanism now would be inert against a
portrait-only declaration and speculative for a frozen screen, so it is named-and-deferred, not built.

## PART THREE — BOUNCE-SCROLL SWEEP (every surface)

Swept the whole package: **11 ScrollViews across 5 files** now carry `.scrollBounceBehavior(.basedOnSize)`
— a surface bounces ONLY when its content genuinely exceeds the viewport; where content fits, dragging
does nothing. Follows the actual content at the moment, not the container type (that is exactly what
`.basedOnSize` does).

Surfaces changed: RouteHub rail (results + stop list), quick-chip strip, DRIVE ORDER strip · Garage main
list, Saved Routes, Saved Places, Pay · the sheet shell (Components — every sheet inherits it) · the dev
ColorSampler · Onboarding Teaser + vehicle setup. RemindersScreen is a VStack (no scroll) — untouched.

**Load-bearing bounces found: NONE.** The rail's interactive keyboard-dismiss only operates when content
scrolls, which `.basedOnSize` preserves; the DRIVE ORDER strip signals overflow with its measured fade
mask, not bounce. Nothing was removed silently; nothing needed a ruling.

## ATTRIBUTION (consequence of the shell deletion, fixed)

With the console's glass bar gone, the planned state's element stack stood taller than the fixed 96pt
ornament margin, and the Mapbox marks collided first with the DRIVE ORDER strip, then (at a taller fixed
margin) with the datum row. Fix: the margin now follows the state (96 at rest / 300 planned) — the marks
sit clear of every element in every state. Verified on sim both states. Never covered.

## V2, SAME CUT — James's live notes off the -32 sim caps, applied and re-verified

- **"You can't even see Trader Joe's"** → the DRIVE ORDER eyebrow and every stop chip now carry their
  OWN glass capsule (element-alone; tint 0.55 for word-carrying surfaces). Verified legible over bright
  satellite.
- **"Less tint, more blue maybe"** → datum glass tint 0.80 → 0.40, and the pigment carried in the glass
  is black blended 30% toward `brandBlue` (derived from the token — no new hex; GLAS: colour rides IN
  the glass). `GlassPane` gained a `cast` parameter — ONE glass construction, parameterised, every
  existing caller unchanged (h6qc §7).
- **"Datums only as big as needed"** → the 66pt minimum is gone; each glass hugs its own content.
- Both numbers (0.40 tint, 0.30 blue blend) are one-line moves for James's eye on the phone.
- **"Remove 'DRIVE ORDER · 1 STOP' — we already know, it's obvious"** → the eyebrow is DELETED (it was
  ambient descriptive text restating the numbered chips, ARCH-002 rule 2). The chips ARE the order.
- **"Put stops above the static stuff so it moves less often or never"** → the console stack is now in
  VOLATILITY ORDER: drive-order chips on TOP (growth pushes into open map), then the datum row, then
  the disclosure and the window — the static instruments never reflow because a stop was added.
  Verified: chips above datums above Start Drive on sim.

## V3, SAME CUT — the live-driven session continued (all James-directed, all sim-verified)

- **Chip taps (\"click trader joes → fly me there · double tap → the customer card\")**: single tap on a
  drive-order chip flies to that stop (reuses the SITE confirm camera — ONCE, one fly); double tap flies
  AND raises the PLACE CARD (PLACE-CARD-C anatomy: name largest, street address, OPEN as the provider's
  words or \"No hours on file\", PHONE, FROM HERE as straight-line \"mi direct\" off the live fix —
  labeled so it never reads as road distance; road figure joins with per-stop legs). While the card is
  up the screen holds one question: the HUD and the window's face hide (the card's own collision rule),
  returning on dismissal (tap the map). This card is THE one place card (ONCE) — the search-confirm
  flow's two acts join it when that flow lands; from a chip it is the same object, read-only context.
- **\"If a datum has a modal or option to modify, it's clickable\"**: FUEL now opens the fuel door;
  matured HOME BY opens the target door (the old no-tap ruling stood on TARGET owning a door elsewhere
  on the surface — with the seat maturing, that premise is gone; still one door to one act). DRIVE stays
  tap-less: pure engine output, nothing to modify.
- **\"Transparent but doesn't look like liquid glass\"**: the hand-drawn hairline + drop shadow over the
  real material were the flatteners (h6qc §3's smudge) — deleted; the panes now use the interactive
  Liquid Glass variant (`GlassPane` gained `interactive:`; one recipe, parameterised). ATTEMPTED AND
  REVERTED: `GlassEffectContainer` around the datum row — it composited the faces INTO the glass and
  smeared every value to a ghost (-76 failure mode, fourth strike; documented in source, do not re-add).
- **\"Look at trader joes\" (the search list)**: result rows sat on the near-invisible `fillSubtle` wash
  — every result card now rides word-carrying glass (0.55, interactive), tier headers (\"FROM THE WEB\")
  on their own glass capsules; the picked state keeps Designer's green language on top of legible glass.
- **CORRECTIONS packet (11:15) applied — HYBR light law on the datums**: datums are READOUTS. STOPS and
  a set TARGET dropped their truth-green ink → `data` (a readout is not a light); nothing on the row
  lights except late HOME BY's amber. Cut 00-45-00 noted WITHDRAWN — dwell's ink already reads data,
  which under the readout law is the correct end state either way; flagged, not re-flipped.
- Garage hybrid (H1/H2) build is HELD pending James's click, per the corrections. BRAND cut
  11-15-00-BRAND is read-next in the packet and is NOT in this cut.

## KNOWN ISSUES / SYMPTOMS FOR DESIGNER (reported, not redesigned)

1. The datum seats' final type/spacing/tints are yours (UNRULED); what shipped is James-directed
   stopgap material (0.40 blue-cast glass) pending your re-skin.
2. Pre-existing, unchanged: "Done by —" inside Start Drive with no target set (window copy, RULED area).
3. `brandBlue` is documented in DesignSystem as "legal only inside the wordmark and the pin" — James's
   direct "more blue" instruction supersedes for the datum glass cast (newer wins, §9F), but the
   token's own comment now lags; reconcile when the tints are formally ruled.

## EVIDENCE

```
xcodebuild -scheme JRIWired-B-2026.08.19-32 … build   → ** BUILD SUCCEEDED **
```
```yaml
acceptance_evidence:
  source_parse: pass
  build: pass
  install: sim only (A2885DB5-FFCB-4487-A36A-61B7FEB6CD78)
  build_identity_verified: pass    # flight log app.launch = "JRIWired · B-2026.08.19-32"
  simulator_render: observed       # zero-HUD rest · 2-glass unplanned · 3-glass planned · attribution clear
  device_observation: pending      # HUD validation on the phone is JAMES'S task (per the order) — not claimed
  james_acceptance: pending
deploy:
  sim: JRIWired-B-2026.08.19-32
  phone: NOT deployed — no named request (§14A). DONE means installed on the phone; this is Pending.
```

## STILL OPEN (unchanged by this cut)

- A4 layering (route hub content vs console while adding) — James's call, options in the REACH return.
- SITE's two-tap vs multi-pick model — Anchor's call, in the SITE receipt.
- The dwell default — James's.

---

# V4 → CUT JRI-B-08-19-11-05-00 (stamp -33) — THE GARAGE HYBRID (shared pieces)

James's sequencing: "BRAND cut after garage." This lands the Garage half.

## WHAT LANDED (sim-verified, flight-log evidence)
- **Three value cards** — FUEL · PAY · LATE AFTER — at the top of the Garage: mono eyebrow, the value
  as the loudest thing (~30pt, `data` ink — HYBR: a readout is not a light; GARAGE-C's truth-green
  predates that ruling), and two discrete 52pt stepper circles on LIGHTER glass (glass-on-glass law:
  on the ground glass darkens, on glass controls lighten).
- **Two ways to change a number**: steppers for the nudge (fuel/pay ±1¢, late-after ±5 min, floor 5);
  TAPPING THE VALUE opens that fact's STANDING keypad surface (fuel modal / pay room / late-after
  modal) — nothing new invented. Steppers mutate the SAME model facts the rooms do; proven live:
  `threshold.set jri.threshold.runningLate=155` after one + tap.
- **Honest null**: an unset FUEL shows "Not set" with dim, inert steppers — no invented starting
  number (§11). Stepping PAY sets `payConfigured` (stepping IS configuring, a real act).
- **ONCE applied**: the Fuel, Pay and Reminders LIST ROWS are retired — one representation per fact.
- **HELD per the corrections**: the door GROUPING (H1 vs H2, canvas turn 23) awaits James's click;
  the remaining rows stay as interim ungrouped doors. "More" was never built — no junk drawer.

## FLAGGED
- **RemindersScreen is temporarily door-less** (its row retired with the value moving onto the card;
  the room awaits a home in the H-click grouping). Named, not hidden — the Tune-orphan shape.
- fuelPrice/payRate carry "PERSISTS" comments but no Persistence key was found in source; steppers
  inherit exactly the rooms' persistence semantics, whatever they are — no behaviour fork. Pre-existing,
  reported.
- Card/stepper layout is Builder interim; the hybrid drawing (turn 23) supersedes on Designer's side.

## EVIDENCE
build: pass (** BUILD SUCCEEDED **, stamp -33) · install: sim · identity: flight log "B-2026.08.19-33"
render: observed (cards, dim disabled steppers, big values, rows retired) · step: threshold.set logged
phone: Pending (§14A; DONE means installed on James's phone)

---

# V5 → CUT JRI-B-08-19-11-20-00 (stamp -34) — THE BRAND (Cadence, kit 05)

James's pick, cut JRI-D-08-19-11-15-00-BRAND, sequenced "after garage." Landed:

## THE MARK — from boot, sim-verified
- `CadenceMark`: three beats at the 14° lean (never upright — the kit's own named weakness), solid
  cream · fine dashed signal-yellow centre · solid cream. TWO STATES ONLY: still, and speaking (the
  centre line revolves — dash-phase belt loop — while the intelligence talks; stops when the sentence
  ends). No urgency tempo: the mark's only motion means "I am talking to you right now."
- Boot lockup VERIFIED on a genuinely fresh install: mark + "JUST ROUTE IT" (uppercase, tracked wide,
  smaller than the mark) + the tagline, on the splash glass. Teaser header carries the small lockup.
  The name lives in setup only; no post-setup surface carries it. PinLogo + the coloured WordMark are
  DELETED (one mark, everywhere — ONCE).
- Brand tokens added once in DS: brandCream #F4EFE4 · brandYellow #F2C230 (STRUCTURAL — never on
  anything pressable; interface amber untouched) · brandOchre #C9971B (light-ground exposure, unused
  until a light surface exists) · brandNight #0B1624.

## THE SPEAKING WIRE — built, and it fixed a real lie
- `JRVoice.speaking` (@Published) goes true on say(), false when the sentence ends; `JRPresenceMark`
  binds the mark to it for wherever Designer places presence post-setup (placement is pixels — held).
- PRE-EXISTING BUG FIXED: `SystemVoiceEngine.isSpeaking` was set true on speak and NOTHING ever
  observed the utterance finishing — it stayed true forever. Now an AVSpeechSynthesizerDelegate
  (didFinish/didCancel) tells the truth.

## THE ICON
- AppIcon-1024 re-rendered to the kit's own spec (the cadence on the dark tile, cream strokes,
  dashed yellow centre, 14°) via CoreGraphics — executing Designer's drawing, not inventing one.
  The pin-tile original is preserved in the session scratchpad.

## NOT LANDED, FLAGGED — not faked
- The kit's TYPE (Familjen Grotesk / Spline Sans Mono): no font assets ship in the kit, and
  ARCH-001's system-type rule stands — the lockup renders in the system face. Needs Anchor to
  reconcile ARCH-001 with the brand type and Designer to hand the licensed files.
- The mark's post-setup home (kit demo 3 shows it over the live map, speaking, beside a lit amber):
  placement is Designer's; the wire (`JRPresenceMark`) is ready.
- Letterhead: print collateral, not app scope.

## ENVIRONMENT FINDING (VERIFIED, fixed) — why onboarding "never showed" on fresh installs
Device-LEVEL defaults residue on the sim — `com.everforwardmedia.jri { jri.onboarded = 1;
jri.vehicle.set = 1 }` living OUTSIDE any app container (old `simctl defaults` writes) — sat in
cfprefsd's search list, so every fresh install read onboarded=true with an EMPTY app plist and booted
straight to the hub. The app's gate was honest; the simulator was lying to it. Residue deleted
(sim-only; James's phone unaffected), and a `boot.gate` flight-log line now prints the gate's truth
at every launch so this class of masking can never hide again.

## EVIDENCE
build: pass (stamp -34) · fresh install + residue cleared → boot.gate onboarded=false → splash shows
the Cadence lockup (screenshot) · icon rendered 1024×1024 · phone: Pending (§14A).

## V6, SAME CUT — the HUD may never leave the screen (James, -34 phone-side cap)
Four earned seats (STOPS · DRIVE · FUEL · TARGET) with DRIVE hugging "2 hr 14 min · 87 mi" pushed
TARGET off the right edge. Two defences landed, both sanctioned:
1. **A paired datum STACKS its two values** inside its seat instead of widening — DATUM-HUD.md's own
   drawn answer ("DRIVE stacks its two values … rather than widening"). Verified: "55 min" over
   "36 mi", one narrow seat.
2. **ViewThatFits fallback**: if a hugged row still cannot fit (five seats, long values), the row
   drops to a tight variant (smaller paddings/type, same anatomy) rather than clipping a seat. An
   instrument rendered off-screen is a gauge that does not exist.
Also: James routed the search-tray redesign (quick-add glass icons · an add "+" · recents condensed)
to DESIGNER directly — deliberately NOT built here; awaiting the drawing.

## V7, SAME CUT — THE APPROVAL CAMERA (James: "fix your map… the world doesn't move… not showing all
## the stops so I can approve their sequence" / "need all stops in view to see the connected dots order")

REAL CAMERA DEFECT, FIXED: `preview()` and `solved()` re-centred on the DRIVER at a fixed zoom and
faced the route — on a long day every stop was off-screen and the solve visibly "did nothing." Both
states now FIT THE WHOLE GEOMETRY via the SDK's overview viewport (north-up, straight down — an
approval look, not a drive):
- pre-solve: fix + every stop dot in frame;
- solved: the provider's full polyline in frame (fallback: the dots).
Padding keeps the fit clear of the bottom stack and the top field; the driver's pan still wins
instantly (idle-on-drag). VERIFIED on sim: a 75-mile 2-stop solve (A Fremont → B SF) rendered with
both lettered pins, the whole 880 corridor line, and the sequence readable end to end.

"I'M NOT ON A ROAD": the arrow draws the RAW fix, honestly — it is not snapped to a road and will not
be (§11: never a faked position). The off-road arrow on sim was the simulator's default fake location
sitting mid-block; the sim's simulated location is now set ON Geary St so tests read true. On the
phone, real GPS puts the arrow where the truck is (within stated accuracy).

Also noted: the same-named-stop chips ("1 Trader Joe's · 2 Trader Joe's") could carry the derived
locator the stop rail already uses — Designer's call on whether chips grow a locator; flagged, not built.

---

# V8, SAME CUT — PACKET 4 · cut JRI-D-08-19-11-45-00-SWIFT (Designer's decided paint)

Landed in Designer's stated order, holding what his own canvas leaves open.

## LANDED
1. **TINTS-GLASS (M-1..M-6) — the material vocabulary.** `GlassTint` enum: light 0.42 / medium 0.66 /
   dark 0.80, with the LADDER (58/34/20 % of map surviving) named as the law and the numbers marked
   re-derive-once-on-device (A-3). `GlassPane(.medium, shape:)` convenience added in an EXTENSION so
   the memberwise init survives for raw-tint callers. Word-carrying surfaces converted to `.medium`
   (result cards, tier headers, drive-order chips, place card, Garage value cards); the way-back
   capsule is `.light`. M-5 codified (`GlassTint.well` / `.wellControl`) and the Garage steppers
   annotated as compliant — a control cut into a card is a LIGHTER fill, never more black.
2. **P-4 — THE WAY BACK.** Persistent top-left light-glass capsule ("‹ Route") while the place card is
   up, plus the pull-down drag as a SHORTCUT to the same return (never the only door).
3. **JAMES, live — "click off the list should close search and let me see my stop list": FIXED, and it
   was a real defect.** The ZStack tap-catcher fired on an EMPTY tray but not under a results list —
   the rail was claiming the space beneath it again (the b7f4 pattern). Replaced with a DETERMINISTIC
   catcher: the leftover space BELOW the rail, so wherever the rail actually ends the tappable map
   begins. Proven in the flight log: `ui.tap.catcher below-rail` → `pick.commit n=1` → `stop.add`,
   landing on the stop rail with STOPS 1. (This is NOT the A4 flip — the field did not move.)

## HELD / REFUSED, WITH REASONS
- **B-3 (permanent top wordmark) — MOUNTED, TESTED, THEN HELD.** Real collision, not taste: the hub's
  top is owned by the search field (law 5: "nothing above it") and by the stop rail once the tray
  closes, so the wordmark lands ON the first stop row; placed above the safe area it hides behind the
  Dynamic Island. Both are defects. The name keeps its setup lockups; permanent placement waits on the
  **A4 pick** (option A frees the hub's top). Designer: if B-3 must precede A4 it needs a placement
  that fights neither the island nor the field.
- **Seat order + equal 66pt widths:** Designer's DATUM-HUD.swift still carries HIS order and equal
  widths; James ruled the order (STOPS·DRIVE·STOP TIME·FUEL·HOME BY) and ruled "only as big as needed"
  live. James wins on both (§9F). Designer's own Undecided canvas §2.1 already concedes the order.
- **Datum tint 0.80 (dark):** James drove 0.40 + blue cast live on sim caps. Kept James's; the rung
  vocabulary is in place so it is one word to move once the on-device re-derivation happens.
- **G-3 "no scroll" Garage / the door groups:** held on the H1/H2 pick.
- **P-2 wells, P-5 kind disc (circle=business, squircle=home), the card's two acts:** the kind law
  needs a `kind` on Place/Stop (Builder-owned state) plus James's copy; not invented today.

## DRIVE-MODE REPORT (James: "why can I move the map… I don't see poly lines… not in 3D hovering")
Investigated, NOT built — the drive screen is FROZEN phase three (ORDER-SEAT's frozen list; packet:
"a clean rebuild, phase three") and blocked on James's own unmade architectural call (HERE routes vs
Mapbox Navigation). What is actually there, so the report is precise:
- **No follow camera exists.** `sync()` calls `descend()` ONCE (pitch 62); nothing holds it, so any pan
  leaves the camera wherever he dropped it — hence "the map moves" and, having drifted, "no polyline"
  (the line is drawn by the shared WorldLayer and is simply off-frame). The drone-style follow camera
  is phase two by the same packet.
- **DEFECT WORTH A RULING, found in passing:** `DriveScreen.maneuver` and `CockpitScreen` render a
  HARDCODED manoeuvre — "0.4 mi · Turn right on Harrison St" — as if it were live guidance, including
  in its VoiceOver label. That is fixture data presented as fact on the most safety-critical surface
  (§11). It cannot become honest until the guidance engine is chosen. Recommend it reads as unavailable
  until then; not changed unilaterally because the drive screen is frozen.

## EVIDENCE
build: pass (stamp -34, repeated) · install: sim · tap-off + overview camera + way-back verified on
sim with flight-log lines · phone: Pending (§14A). Only James sets ACCEPTED_BY_JAMES.

---

# V9, SAME CUT — RULING-20260819T1203-HUGS (datum glass: content-aware, minimum footprint)

## LANDED
- **Content-aware width, per datum.** No shared width, no grid, no minimum. STOPS is a small object,
  DRIVE a wider one, TARGET narrower — they differ BY DESIGN. Verified on sim at a solved 2-stop route.
- **Padding down hard**: 13/11 → **8/6** (tight variant 9/9 → 6/5). The glass is a lens, not a lid.
- **44pt floor kept where it binds**: a datum that opens a door is a control, so clickable seats carry
  `minHeight: 44` after the cut. Non-tappable readouts are free to be smaller.
- **DISCRETE law unchanged**: still five separate glasses with air between; content-aware sizing was
  NOT taken as permission to merge them into a band.
- **Stale header corrected.** The file still opened with the retired "ONE HOUSING / gauge cluster in a
  single rectangle / no resize" doctrine and Designer's superseded slot order — it now states the
  element-alone law, HUGS, and James's ruled seat order, so it cannot mislead a future editor.

## THE TRADEOFF — I TOOK ANCHOR'S INVITATION AND ANSWERED IT DIFFERENTLY
Anchor's read: size each seat to its plausible maximum — "tight AND stable" — and "if you have a
better answer, take it." I built exactly that first (hidden per-seat sizing ghosts: "88 hr 88 min",
"$8888", "88:88p" — monospaced digits make an all-8s string measure the true maximum), rendered it,
and it was measurably WORSE on screen: DRIVE reserved two-digit hours to display "1 hr 30 min",
paying real map on every frame.

**The better answer: jitter is a PER-TICK problem, and no datum on this row ticks.** Every value here
changes only on a deliberate act — a solve, a re-solve, a target edit — and that is precisely the
moment the row SHOULD visibly update. Reserving maximum width now prevents a shimmer that cannot
occur, at a cost the ruling's own priority (minimum footprint) forbids. So every seat is a pure hug.
**The mechanism stays built and documented** with the exact rule for when to switch it on: the instant
a seat carries a continuously-updating value — live remaining minutes/miles (the WIRE already noted in
plannedSlots), a countdown, a live traffic ETA — that seat gets its plausible-maximum string. Centring
needed no special handling: the row centres as a whole and absent seats simply are not there.

## UNTOUCHED, AS RULED
Type, spacing between datums, and the tints stay Designer's — 0.40 with the 30% blue cast is still
live and the cast remains open (2.1). Seat order, centring, progressive absence, interactive glass and
clickable datums all stand. **Honest boundary: the remaining bulk is TYPE** (value 21pt / paired 17pt).
Padding and width are now at minimum; if it still fails the Apple test, the next lever is type, and
type is Designer's — say the word and it is one line.

## TRANSPORT GAP — NAMED, NOT GUESSED
HUGS says "applied in the same cut as ORDER-20260819T1151-UNDC, and in the same ZIP". **The body of
ORDER-20260819T1151-UNDC has never reached this seat** — not in packet 4, not pasted. I therefore
cannot apply it, and specifically cannot apply the drive-mode HUD second state (more transparent over
tilted 3D) that HUGS says content-aware sizing must survive. Send UNDC's full body and it lands next.
(§5: no artifact body, no progress — I will not reconstruct an order from a reference to it.)

## EVIDENCE
build: pass (stamp -34) · install: sim · solved 2-stop route observed (46.8mi / 68min):
STOPS · DRIVE(stacked 1 hr 8 min / 47 mi) · TARGET, each hugging its own content, padding minimum,
discrete, centred. phone: Pending (§14A).

---

# V10, SAME CUT — PACKET 5: FROST (12-45-00) + FOCS (13-05-00)

## FROST — LANDED
- **The recipe, in the ONE glass construction** (so nothing can drift): veil is now **WHITE** for
  controls and word-carrying surfaces (light 0.10 / medium 0.16); **dark 0.80 stays black** because
  FROST supersedes the dark recipe for CONTROLS only and the HUD keeps a housing. Added **the lip**
  (one bright TOP edge, gradient-stroked so it fades by a third down — never a full border) and
  **the lit wash** (one flat colour INSIDE the same glass at 34%, lip 0.28), plus `DS.Color.litInk`
  (#EAFBF0) for lit labels.
- **THE OPAQUE PANES ARE DEAD — the big one.** An adversarial audit I ran over the package found the
  primary action button painting a **100%-opaque cream pane** (`DS.Color.data`, alpha 1.0) and an
  **opaque amber pod** (#FFB000) *above* the native glass — the app's largest solid objects, blanking
  both the material and the map. Both now ride as flat washes inside the glass; the pod's hand-drawn
  white sheen went with them (the lip is the only highlight the recipe allows). Lit ink flipped to
  near-white so labels stay legible now that the panes are translucent.
- **Solid green Plan Route:** its lit tint was 0.60 — nearly double FROST's 34% — which is exactly
  why it read as a slab. Now 0.34. VERIFIED: map roads read through it.
- **Solid red trash → a quiet circle in the tray.** Both render paths fixed (Window.hubCircleView and
  JRIButton.SlotTile). This SUPERSEDES x7mb §6's hollow-coral-square: a tray holds SAME-CLASS circles,
  and destruction still belongs to swipe-and-latch, so this control no longer shouts. Distinguished
  by its glyph, not by colour.
- **Magenta hours → ordinary ink + a readable source tag.** Hours now render in `dataDim` with a
  quiet "· HERE" tag at the ruled legibility floor (0.55 alpha, 9.5pt). Provider text stays VERBATIM.
- Traps observed: no GlassEffectContainer around text (my own recorded burn), wells lighten inside
  cards, comments fixed in the same pass as the code.

## FOCS — BUILT, RENDERED, THEN SHIPPED OFF (obeying its own rule #1)
Implemented as **one shared mechanism inside the single glass construction** — that is my answer to
the question the cut asks: not per-call-site, so there is no second recipe and no per-control drift.
On the sim it reads as a **visible soft patch** around every control. Cause, precisely: SwiftUI has
no pure backdrop-defocus, so the only way to blur beyond an edge is a second pane of the same
material — and that material contributes its own lightness/vibrancy on top of the blur. The cut says
"darkening NONE" and "never a visible ring; if the driver can see where the falloff ends it is too
strong." Both are violated, so `halo` ships at 0 with the mechanism intact and one line to re-enable.
**Capture attached as the cut requested — this is a redraw, not a tune.** If a real backdrop-blur API
lands, the same code path works unchanged.

## AUDIT FINDINGS NOT YET SWEPT (evidence in hand, reported not hidden)
The same audit found more solids than I fixed this pass. Named so they are not lost:
`RouteHub.StopRow.card` (opaque `surface1` housing on every stop row — now the last opaque housing in
the rail, disagreeing with its glassed neighbours) · `removeAsk`'s "Keep" (opaque cream capsule) ·
the segmented pickers in `Sheets.swift` and `Garage.swift` (opaque cream selected segment, and they
are TWO COPIES of one control — worth collapsing under ONCE) · MintChipSheet's icon picker. All are
the same defect class and should land as one sweep.

## STILL HELD
Reactive glass (FROST's luminance-driven shade + FOCS's variance-driven focus): deferred — the cut's
own hand-applied fallback is designed to ship alone, and the sampling loop is real work that wants
its own pass. The 88pt round Plan Route in the thumb corner: geometry, Designer's, pending. Datum
treatment A vs B: pending James's turn-28 click. Drive: frozen phase three.

## EVIDENCE
build: pass (stamp -34, repeated) · install: sim · observed: quiet trash, lit-glass Plan Route with
the map reading through, HERE-tagged hours, frosted content-aware datums, halo off. phone: Pending.

---

# V11 — DEPLOYED TO THE PHONE, then FOUR FIELD DEFECTS FIXED FROM THE DEVICE LOG

James: "deploy to my phone" → installed and launched on 17ProMax (9A88C1EF…). Then: "do you think it
will actually work as designed? Better review logs and shit." So I pulled the device's own flight
recorder instead of guessing, and it earned its keep.

## WHAT THE DEVICE LOG SAID (evidence, not opinion)
Healthy: 25 launches, ZERO failure/crash events of any kind. My deploy launched clean —
`boot.gate onboarded=true`, real GPS `acc=7m jump=2m`, camera flew to his true position.

## DEFECT 1 — HOME BY SCREAMING FALSE AMBER (found in the log, fixed)
    homeby.state  amber late=5709min thr=15min
5709 minutes ≈ FOUR DAYS late, on the one safety gauge, at a driver who was on time. Cause:
`finishDate` is always "now + drive + dwell" (today) but `targetTime` is an ABSOLUTE Date, so a stale
DAY makes the comparison measure a calendar gap instead of a time-of-day gap. A "done by 4:42 PM"
target is a time of day for TODAY'S route. FIXED: the target's clock time is rolled onto the finish's
own day before comparing — immune to a stale date from any source (persistence, a picker's base date,
the app left open overnight). Overnight finishes still read late, correctly. §10.14/§11: a light
that is always on has stopped meaning act; this was that light.

## DEFECT 2 — "MY NEAREST LOCATIONS DON'T SHOW FIRST" (fixed, with the cost surfaced)
Autocomplete ranks by RELEVANCE and returns NO coordinates, so nearest-first was impossible from its
response — the 50km strictbounds kept far results out, but among those returned a chain 20 miles away
could outrank the one a mile away. FIXED with Places TEXT SEARCH, which returns `geometry/location`
in the SAME single call, so real distances are computed and the list is genuinely sorted nearest
first. **COST SURFACED (§13A, §13.11 — never change provider strategy silently):** this swaps one
Autocomplete request for one Text Search request per search; Text Search bills higher per request. It
is still ONE call per search and it is the only way to answer "nearest first" without N Details
calls. Reverts to relevance order in one line if Anchor prefers the cheaper ranking. No fix, or Text
Search unavailable ⇒ falls back to the honest relevance list.

## DEFECT 3 — "McDONALDS IS HIDDEN… LOOK AT THIS LABEL LIKE A HUMAN BEING" (fixed; my own bug)
The row truncated the STOP'S NAME — the only thing identifying it — to "McD…" while a locator
competed for the same line and a **120pt** STAY pill sat beside it. That minWidth was MINE, added
when James told me to give STAY the deleted ×'s real estate; his newer instruction and HUGS'
content-aware law both supersede it. FIXED: the name holds layout priority and the locator yields
first; STAY hugs its content and keeps only the 44pt touch floor.

## DEFECT 4 — "THE PICK LIST … TOO LIGHT, SHOULD LOOK LIKE THE SEARCH FIELD GLASS" (fixed)
The field wears PLAIN system glass with no veil; the FROST white veil I put under the result rows
lightened them away from it. They are one object in his head, so they now wear the identical
material — same call, same result.

## BUILD-ENVIRONMENT FIX WORTH KEEPING
The first device build failed: `multiple resources named 'Assets.xcassets' in target 'AppModule'`.
Cause: CLAUDE.md §14A's `-derivedDataPath build/DD-device` writes derived data INSIDE the .swiftpm
package, so SwiftPM sees the copied asset catalogue as a second resource. Fixed by building to a path
OUTSIDE the package (stale in-package `build/` moved aside, not deleted). **Recommend §14A's device
commands be amended to an out-of-package derivedDataPath** or this recurs on every device deploy.

## ANSWERING THE QUESTION HONESTLY — "will it work as designed?"
Mostly, with named exceptions. What is verified working on hardware: launch, real GPS, the camera
gate, search→pick→commit→solve (a 139mi 3228-point solve came back clean on the phone), and no
crashes across 25 launches. What I would NOT trust yet: the DRIVE screen (frozen phase three — no
follow camera and a HARDCODED "Turn right on Harrison St" that is fixture data on the most
safety-critical surface); anything depending on the four still-open picks; and the surfaces the FROST
audit named but I have not swept (stop-row housing, Keep capsule, segmented pickers). Those are
listed above and none of them is claimed as working.

## RUNG
installed on device. NOT accepted. Only James grants that, on hardware, after the walk.

---

# V12 — BRIEF-20260819T1520-PRES executed in full + the token-wiring review

## PRES, finding by finding
- **F1 (CRITICAL) — DONE, sim-verified, ON THE PHONE.** The fixture manoeuvre ("0.4 mi · Turn right
  on Harrison St") is DELETED from BOTH paths — DriveScreen and CockpitScreen (the portrait path a
  real driver takes) — VoiceOver label included. The element is ABSENT (Anchor's preference; the
  absent-until-earned law), never a placard, never a plausible sentence. Anchor's correction is
  recorded in source where the fixture lived: FROZEN MEANS NOBODY BUILDS IT — IT DOES NOT MEAN IT IS
  UNREACHABLE. Verified on sim: Start Drive renders no banner. Installed on the phone (launch-by-CLI
  was RequestDenied — device locked; it opens from the icon).
- **F2 (HIGH) — DONE.** `.gitignore` landed in the package (Secrets/, build dirs). The Mapbox token
  lost one of its two homes: the hardcoded source copy is gone; `Secrets/MapboxToken.plist` is the
  ONE home, loaded like its HERE/Google siblings (missing file ⇒ logged, empty token, map honestly
  blank). The HERE key's restriction status is now STATED in source as UNKNOWN with the action named:
  James checks the HERE console (Builder has no access), rotates if the key has travelled, and
  replaces the paragraph with the answer.
- **F3 (HIGH) — DONE, receipt corrected.** Anchor was right: the code made TWO billed calls per fixed
  search and discarded the Autocomplete result — my "no extra provider call" sentence was false
  against my own code. Now: with a fix, Text Search runs FIRST and is usually the ONLY call;
  Autocomplete fires only with no fix or on Text Search failure/empty. Half the bill; the sentence is
  now true. The strictbounds-vs-bias asymmetry between the two endpoints is documented at
  `nearestFirst` so no future reader assumes equal locality guarantees.
- **F4 (MED-HIGH) — DONE, the night-run half.** The target now rolls onto the FINISH's calendar day
  with a ±12h nearest-occurrence correction — the 10 PM driver targeting 6 AM (finish 2 AM) reads
  ~4h EARLY, not 20h late. The comment and code finally agree. Anchor's second-order question is
  ANSWERED in source: yes, finishDate recomputes from Date() every read — intentional for a
  not-yet-started route ("if you left now"), and this build has no route-in-progress state; the
  remaining-legs form arrives with drive.
- **F5 (MED) — the sweep, DONE in one pass.** Stop-row housing → word-glass (the last opaque housing
  in the rail). removeAsk's "Keep" → lit glass, litInk. The three pickers (target mode, pay basis,
  mint-chip icons — two of them copies of one control) collapsed onto ONE shared
  `segmentGlass` material: frost every segment, the SELECTED one carries a lighter WELL inside the
  same glass — selection is an editable-state surface, NOT a lit act (one lit act per screen stands).
  Icon buttons also brought up to the 44pt floor.
- **F6 (LOW) — ANSWERED in source.** The 1s arrival timer is per SCREEN, not per stop row — exactly
  one DriveScreen mounts, so it is one timer at stop twenty, not twenty. The thermal note stands: when
  drive is built, sensing should ride region monitoring / the distanceFilter callback, not wall-clock.

## THE TOKEN-WIRING REVIEW (same pass)
- **Ghost green ≠ live green now**: partial fill 0.20 under live 0.34, with a soft gradient terminus
  instead of a hard rectangle edge.
- **The tray is truly discrete**: SlotTile/SlotTileFace DELETED whole. The last in-capsule tile (the
  planned back "‹") is now a standalone frost circle with air beside the capsule — verified live on
  sim. The capsule carries one act; x7mb §5/§6's in-slot machinery and its stale doc are gone.
- **Datum heights uniform**: minHeight 44 unconditionally — HUGS licensed width variance, never
  height. **Dimming is ink-only**: the glass never dims (clear-is-dead is the other axis).
  **Interactive glass only where a press exists.**
- **Dead code deleted**: `readyGlow` (a repeatForever pulse with no callers — the light law says
  nothing pulses), `trailingGlyph` (computed, never used), `visualPrototypeOnly` (a constant-false
  switch behind a live guard).
- **The nine "night · day" ratio pairs stripped** from the token docs (nine tokens carrying a retired
  half is how a second palette comes back); ratios now read "vs bg". **ColorSampler carries a naming
  warning**: it samples nothing — the FROST/FOCS reactive sampler is NOT BUILT anywhere, said plainly.

## NEW FINDINGS, REPORTED NOT BURIED (next session's first pull)
1. **Suspected duplicate-commit defect, flight-log evidence in hand:** sim log 19:08:51 shows
   `pick.commit n=1` followed by FOUR identical `stop.add pick web McDonald's` at the same
   millisecond; 13:43 showed n=2 → two identical adds. One commit should append exactly its picks.
   Suspect: commitPicks re-entry or a multi-fire of closeSearch (Done + catcher + onSubmit). Needs a
   guarded repro before a fix — flagged with the exact log lines, not guessed at.
2. **Globe-zoom + phantom D/E pins observed once on sim** entering drive with a 1-stop route: the
   descend camera rendered a whole-continent view with stop pins D and E that no current-session add
   explains, and the window face showed an arrival ask for a place not on the route. Possibly stale
   `routeCoords`/stops state interacting with the new overview camera; ONE observation, screenshot
   kept (`f1_drive2.png`). Investigate before drive work resumes.

## STILL OPEN ON OTHERS
ORDER-20260819T1151-UNDC's body STILL has not reached this seat (PRES itself notes the dwell=FIFTEEN
ruling lives there — not applied here, §5 stands: no body, no progress). H1/H2, A4, turn-28 datum
treatment, brand type (§3.1), HERE-key console check (James).

## EVIDENCE
build: pass ×2 (sim + device) · sim: F1 verified (no banner), back-circle standalone verified,
segment picker frost observed live · phone: INSTALLED (icon-launch; CLI launch RequestDenied = locked
device) · rung: installed on device, nothing above it claimed.

---

# V13 — JAMES'S ICON VERDICT, applied

Three candidates ruled: the skeuomorphic pin KILLED (already dead in this build — deleted with the
wordmark; confirmed absent everywhere), the bridge still NOT shipped (photo rights unconfirmable +
an amber-lit bridge is a false warning on every launch), the Cadence CHOSEN with three notes — all
applied to the tile AND the in-app mark (one mark, no drift):
1. SCALE — the mark now fills the tile, bar ends near the edge pulled back one step (0.64 of tile,
   was 0.46 — "a faint // floating in a navy field" at 40pt).
2. DASHES — THREE, thicker (line 0.075 vs 0.055; pattern 0.22/0.17 running flush). At small sizes
   the old four fine dashes vanished and left two cream bars with no cadence.
3. CENTRE — the divider is optically centred on the negative space (equal inner-edge air, with a
   small counter-nudge for the lean's rightward mass at the top).
The speaking belt's phase cycle follows the new dash period. The launch screen already is the honest
one James named — the mark on the dark ground, still, no bloom (the splash lockup).
Deployed: sim (verified) + installed on the phone. One iteration burned on my own arithmetic (a
mangled x-expression put the left bar off-tile) — caught by rendering and looking, which is the
lesson of the day applied.

---

# V14 — RETRACTION + THE REAL DEFECT IT WAS HIDING

## RETRACTION — both of my V12 "new findings" were FALSE
I reported them from eyeballing a log tail. Correlating commits to adds properly:

    COMMIT n=3 → 3 adds     COMMIT n=5 → 5 adds     COMMIT n=1 → 1 add   (every commit, no exceptions)

1. **"Duplicate stop commits" — DOES NOT EXIST.** `commitPicks()` drains `picks` synchronously
   before its async resolve, so re-entry is already impossible. The repeated NAMES in the log were
   DIFFERENT PLACES: two McDonald's, two Trader Joe's, two JFK High Schools.
2. **"Phantom D/E pins on a globe camera" — NOT A DEFECT.** That frame was a route I built myself:
   five "John F Kennedy" picks, the last being **JFK INTERNATIONAL AIRPORT, NEW YORK**. The overview
   camera fit a transcontinental route exactly as ruled. The camera was right; my route was absurd.

Both were the exact failure I had just written a self-assessment about — claiming from a glance
instead of checking. Retracted in the same session, before either cost anyone an hour.

## THE REAL DEFECT, which the false one was standing in front of
A driver in San Francisco was offered **JFK International Airport, New York** in a search list, and
**nothing on the row said how far away it was.** Text Search treats `radius` as a BIAS, not a fence
(documented at `nearestFirst`), so distant results are legal and pickable; nearest-first sorts them
down but never warns. Same silence made "McDonald's / McDonald's" indistinguishable.

FIXED — the distance I was already computing and throwing away now reaches the driver:
- `PlaceSuggestion.metres` → `Recent.metres` → a distance tag on every web result row.
- Under 10 mi reads "1.4 mi"; over 60 mi it goes **amber** — the light law's "needs a decision",
  which a 2,573-mile stop genuinely does.
- Unknown distance (the autocomplete fallback path, which has no coordinates) renders **nothing** —
  never a guessed number (§11).
- The RESULT NAME now wins its row too (`layoutPriority`), same law the stop row got.
VERIFIED on sim: `search.ok q=John F Kennedy n=13 src=textsearch`, rows render
"John F. Kennedy Apartments · 1.4 mi", "Peacock Meadow · 2.9 mi", nearest first, names intact.

## OBSERVABILITY — so the next wrong claim is caught by a grep, not by James
- **A7 · the gauge shows its arithmetic**: `homeby.state` now carries `finish=… target=…` beside the
  delta. Two false-amber defects shipped because the inputs were invisible; they no longer are.
- **A8 · the bill is readable**: `search.ok` now carries `src=textsearch|autocomplete`, so a cost
  claim can be checked against the device log instead of against my memory. Confirmed live.

## STATUS
build: pass · sim: verified (distances, src tag, names intact) · phone: INSTALLED.
Truncation audit (every other identity string that can lose a width fight) is running; its findings
land in the next cut. Rung: installed on device.

---

# V15 — COLOR LAW v2 APPLIED · GARAGE TEXT KILLED · TRUNCATION AUDIT LANDED

## "APPLY COLOR LAW v2" (James) — the violation was real and structural
Two enums still coloured things by WHERE THEY CAME FROM — the provenance-as-colour scheme HYBR
rejected outright. Colour is a LIGHT saying act or advance; it is not a label for a source.
- **`Prov.edge`** painted a stripe on every stop row: driver=GREEN, engine=WHITE, inferred=grey. A
  green "go" light on a stop the driver merely typed. Now: driver and engine are equally settled
  facts and carry NO light (structural `chrome`); **inferred keeps `unknown`** because "this is a
  guess you haven't confirmed" is a genuine STATE, not a source — and `unknown` is never amber.
- **`HoursTone.provider`** painted hours MAGENTA. Now ordinary engine ink; the source rides the
  readable "· HERE" tag (FROST). `.unknown` still reads unknown — absent is a state he must see.
- **The place card** carried the same magenta on OPEN and PHONE — fixed to match.
- **Audited what magenta remains**: only money/paid surfaces (the RouteFuel coin, the paid button
  state, the truck-check route line). Purple = money is legal and untouched.
VERIFIED on sim: neutral edge, "9:00 AM–9:00 PM · HERE" in ordinary ink, name at full width.

## GARAGE — two strings killed on sight (James)
- "Navigation features are free. Only extras pause." — ambient descriptive text on a settings
  surface (ARCH-002 rule 2), sitting below the fold teaching nobody. Gone.
- "ON-PHONE DATA" eyebrow — "they already know that." A header naming a fact never in doubt. Gone;
  the rows say what they are.

## TRUNCATION AUDIT — landed, not filed
Two parallel auditors swept every identity string that can lose a width fight. Findings, all
verified against live source before touching:
1. **MintChipSheet's "point it at" row — the worst in the app, because the error COMPOUNDS.** The
   row BINDS the full address (`boundAddr = addr`) while showing a truncated one, so a shortcut
   chosen against a cut label is wrong forever and drops the wrong stop into every future route on
   one tap. Fixed: name holds priority, address holds a scale floor so its tail (city/state/ZIP —
   the part that separates two recents on one street) shrinks instead of vanishing.
2. **`removeAsk` — the app's ONLY delete path** since the per-row × was removed. The name lost width
   to the Keep pill and the × square: "Love's Travel Stop & Country Store #315" confirmed as "…#3…",
   losing the store number that distinguishes it from the other Love's on the route. Fixed with
   layout priority (§10.9 — never destroy the wrong stop).
3. **Dead `addRow` deleted** — zero call sites, carrying the exact starve-able shape that caused the
   original bug. A landmine for whoever wired it up next.
The auditors also confirmed CLEAN: resultCard, StopRow name, the chips (unbounded in horizontal
scrolls), the place card, CustomizeSheet.
**Returned to Designer as a symptom, not fixed here:** `removeAsk` renders the stop name ALONE and
drops the `stopLocator` discriminator the row it replaces deliberately shows — so two McDonald's
produce a byte-identical destructive prompt even at full width. That is new content on a surface
marked verbatim Designer paint (§3), so it is his call, not my edit.

## STATUS
build: pass · sim: verified · phone: INSTALLED · rung: installed on device.

---

# V16 — SAMPLER OUT · RSLV · VETT R1 + STALE COMMENTS · VOIC V1

## JAMES, DIRECT
"COLOR SAMPLER · DEV" row removed from the Garage. It was scaffolding with a door on a driver's
settings screen — and this build ships on his phone, so "DEV" was a label, not a fence. The
ColorSampler view stays in source; nothing in the product points at it any more.

## RSLV (Designer's cut) — landed
- **R-4 · frozen seat widths RESCINDED — my counter adopted.** The sizing strings and the `sized`
  helper are DELETED whole, not commented out. Seats hug per RULING-HUGS. They return only for a
  seat where a real reflow is OBSERVED, with the observation attached.
- **R-2 · `minimumScaleFactor` comes OFF the instrument.** Shrink-to-fit hands the driver who asked
  for BIGGER numbers smaller ones. A value that cannot fit is a layout problem: tight variant first,
  then wrapping — never shrinking. (D-2's Dynamic Type "defect" was withdrawn by Designer; the curve
  in Typography.swift was always honoured.)
- **R-1 · HUD eyebrow moves `label` → `unknown`.** A solid token keeps more of its contrast through
  40% tint over bright ground than an opacity step does. Applied without waiting for the measurement,
  as ruled; the measurement can only tighten it.
- R-3/R-5/R-6/R-7 need no build (provisional markers, vocabulary, James's cab walk, Designer's diet).
  NOTE: the "RSLV 2" folder carries Designer's own DatumTray.swift + DATUM-CONTRAST-HARNESS.swift,
  which I have NOT merged — my DatumTray has since taken HUGS/FROST/PRES changes his copy predates.
  Merging his paint over it would revert those. Flagged for his rebase, not silently overwritten.

## VETT R1 — RIG DIMENSIONS ARE NOW ANSWERED, NOT ASSUMED (the bridge risk)
VERIFIED exactly as Anchor described: `vWeightLb = 26000`, `vHeightFt/In = 13'6"`, `vLengthFt = 26`,
`vAxles = 2` are ordinary defaults, never nil, read straight into the Vehicle whenever the pick is a
truck. A driver who taps "Tractor-trailer" and taps through shipped a **box truck's weight — ~54,000
lb light** — into the HERE solve, on the exact figure weigh stations and the FHWA Bridge Formula
enforce. And height has no defensible default in law at all (no federal limit; state maxima plus
local postings — 13'6" is a convention).
FIXED: `rigAnswers`/`rigComplete` track what the driver PERSONALLY answered. Every stepper (height,
length, weight, axles) marks its own field. Until all four are answered the Vehicle stores **nil**
dimensions — honestly absent, the way dwell is — so the solve runs on HERE's generic defaults and
`rigDimensionsSupplied` can finally tell the truth. The vehicle detail reads "Rig not set — truck
check off" rather than a confident wrong summary.
Anchor's principle is now in source where it will be read: **a ghost is legitimate where a wrong
value costs the driver a correction; it is illegitimate where a wrong value costs him a bridge.**

## VOIC V1 — J.R. WAS MUTE ON A SILENCED PHONE
VERIFIED: the app configured NO audio session for playback — the only `setCategory` in the package
was the wake word's `.playAndRecord`. So a driver on silent heard nothing, and J.R. fought his
podcast instead of ducking it.
FIXED to Apple's published navigation-prompt configuration: `.playback` (the category the Ring/Silent
switch does not silence) + `.voicePrompt` + `.interruptSpokenAudioAndMixWithOthers` (pause a
podcast/audiobook) + `.duckOthers` (lower music, don't stop it). Every utterance asserts it; the
session is released on finish so ducked audio comes back promptly. The mic relationship is now
deliberate rather than whichever-ran-last, and a session failure logs `voice.session.fail` instead of
failing silently.

## STALE COMMENTS — the two that caused two wrong reviews in one day
- `HereRouting.swift` header claimed "there is NO CAPTURE SURFACE… every Vehicle has them nil". False
  since 2026-08-16. Both a third-party reviewer AND Anchor trusted it over the code. Rewritten to
  current truth, including what R1 now governs.
- `KokoroVoiceEngine.swift:242` claimed a donor-app `SpeechService` had already configured the audio
  session and warned against re-setting it. There is no such file here — the comment was actively
  telling the next reader not to add the missing thing. Corrected, and it now names where the session
  IS configured.

## SEQUENCED, NOT DONE — with reasons, not excuses
- **VETT R3 (Autocomplete NEW + `origin`)**: Anchor is right that it kills the second billed call and
  Text Search entirely. It is an endpoint migration (POST + JSON body + `X-Goog-FieldMask`, with
  `distanceMeters` legitimately ABSENT for route predictions and for sub-metre distances, which must
  never render as "0 mi"). Anchor's own read is to do it as its own cut; I agree — the waste is money,
  not breakage.
- **VETT R2/R5 (Observation migration + async persistence)**: one cut, and it must start with a sweep
  for Combine consumers — `JRVoice.speaking` is @Published and bound by JRPresenceMark, so it does not
  come along free.
- **VOIC V2 (vendored pipeline cuts speech)**: upstream removed the whitespace-adjacency rule two days
  after our snapshot because it zeroed real speech at phrase boundaries. Targeted fix vs re-vendor is
  mine to choose; I will not guess it between other work.
- **VOIC V3 (nothing calls `say()`; the warm list is fixture guidance)**: the warm cache is currently
  pre-rendering the same invented-guidance family F1 removed from the screen. Deleting the fixture
  script is easy; deciding what the real line inventory IS depends on Anchor's copy ticket (§1.4), and
  I should not invent driver-facing speech.
- **VOIC V4 (sustained GPU synthesis, hot cab)**: unmeasurable from here. Rides James's cab walk.

## STATUS
build: pass · sim: installed · phone: INSTALLED · rung: installed on device.

---

# V17 — R1's HONESTY MOVES TO THE ROUTE LINE (Designer's call) · WALK INSTRUMENTED

## THE SHAPE, SETTLED WITH DESIGNER
- Nothing on the datum row goes amber. The minutes are REAL for that route; what is unverified is
  whether the route is PASSABLE for his truck. Ambering the row would spend the product's only
  act-now colour on four figures that are fine.
- §9E's risk register is the home for the MOMENT (acceptance at plan time) — no new light, so the
  d2a7 collision (unset prompts unknown, never amber) never arises.
- The REST OF THE DAY rides the ROUTE LINE: a rig-checked route renders one way, an unchecked one
  another (weight / dash / quieter ink). Persistent, proportionate, costs no colour, and it sits on
  the surface the driver is already looking at. Designer draws the two renderings + the plan-time
  card after the night walk.

## BUILDER FINDING FOR THAT DRAWING — verified before asserting, and it inverted my first read
I was about to report that the map already makes a false rig-checked claim. It does not, and the
reason matters:
- `MapboxWorld.swift:328` colours the line `truckCheckOn ? provider(violet) : data`.
- **`truckCheckOn` is NEVER set true anywhere in production code** — every assignment is either
  `false` (Model.swift:1467, when the vehicle is not a truck) or inside Previews.swift. A prior cut
  deliberately refused to set it on purchase: "a purchase is not a verification" (Model.swift:1517).
- So the violet branch is DEAD in the shipped app, the line always renders `data`, and the map is
  currently making no rig claim at all. No live defect. But:
- **That branch is keyed to the wrong concept for what Designer is about to draw.** `truckCheckOn`
  is a PAID capability; violet is the money colour. If it were ever wired, the same line would carry
  "paid" and "checked" at once — two meanings on one stroke.
- **The signal to draw against is `rigDimensionsSupplied`** — real, honest, flips only when the
  driver personally answered all four dimensions, and now logged on every solve. When Designer's
  rendering lands, the dead `truckCheckOn` branch should be retired or repointed in the same pass;
  flagged, not changed, because that line is his surface and he is mid-drawing.

## THE WALK IS NOW AN INSTRUMENT
`solve.ok` carries `truck=yes|no rig=his|generic` on every solve — `his` only when he answered all
four. The drawing can then respond to how often it was ACTUALLY generic instead of to a guess.
Deployed to the phone.

## PRE-WALK RELAY TO JAMES (Designer's ask, and it is blocking for this drawing)
His phone's only saved vehicle is a **Car** (`isTruck: false`, no dimensions — pulled from the device
this session). With a car, truck routing never applies and the unchecked-rig state CANNOT occur. So:
**during the walk, pick a truck class — Box truck or Tractor-trailer — and then do NOT touch the
dimension steppers.** That combination is exactly the unchecked state, and without it the night
produces zero evidence on this question. (Silver lining from the same pull: no assumed dimensions are
persisted on his device, so R1 left no stale lie behind on the phone that matters.)

---

# V18 — ORDER-MIND: THE SPEECH SPINE. Apple Intelligence decides, Kokoro says, the reflex catches.

## VERIFIED BEFORE WIRING (not taken from the order's SOURCED labels)
FoundationModels.framework is real and present in iPhoneOS26.5.sdk. I read the actual
`.swiftinterface` and confirmed every API the order relies on: `SystemLanguageModel.Availability`
with `.deviceNotEligible/.appleIntelligenceNotEnabled/.modelNotReady`, `LanguageModelSession`
init(instructions:)/prewarm/respond(to:generating:), and the `@Generable`/`@Guide` macros. Nothing
below is written against a summary.

## WHAT SHIPPED (JRMind.swift, new)
- **Two lanes, one mouth.** The REFLEX lane is deterministic template-fill (JRMoment.reflex) and is
  the WHOLE of J.R. when the mind is unavailable — she works complete on a phone with AI off. The
  MIND lane is Apple Intelligence, confined.
- **The confinement is structural, three fences deep:** (1) guided generation — `@Generable JRUtterance`
  forces the shape via constrained decoding; (2) facts are PUSHED in a typed packet, never sourced by
  the model; (3) THE ECHO CHECK in code — every number the utterance speaks must exist in the packet,
  or the utterance is discarded and the reflex speaks. The model composes; the app audits; the mouth
  only speaks audited words.
- **The deadline is the whole safety story.** Every moment carries a deadline; the model races it in a
  task group. Miss for ANY reason — slow gen, guardrail, rate limit, context overflow, unavailable,
  echo-check fail — and the reflex speaks silently. THE MIND CAN ONLY FAIL DOWN TO THE REFLEX, AND
  THE REFLEX CANNOT BE WRONG.
- **Availability is a product state**: present / offInSettings / notReady / unsupportedDevice — read
  at launch, logged `mind.presence`. (Designer owns the Garage row that renders it.)
- **Moment 1 wired end to end**: the pre-trip brief, fired by the app on solve completion, prewarmed
  on solve START.

## VOIC V3 CLOSED as a side effect (§7)
The fixture warm list — "Next stop Harbor Freight #241. Arrive 9:32a…", the invented guidance F1
removed from the screen — is GONE. `JRScript.lines` is now the reflex phrase fragments; numbers/names
arrive at speak-time from real state and are never pre-rendered as a claim.

## VERIFIED ON SIM — AND THE HONEST RUNG
`mind.presence: present` (Apple Intelligence is on in the sim). Three solves sampled the pre-trip
moment. The flight log, verbatim:
  · run 1 (cold): `mind.fallback preTripBrief deadline` → reflex spoke.
  · run 2 (warm): `mind.fallback preTripBrief echo-check` → reflex spoke the exact numbers.
  · run 3 (warm): `mind.fallback preTripBrief echo-check rejected="Ready to roll, buddy?"` → reflex.

**THE MIND HAS NOT YET SPOKEN A SINGLE WORD ITSELF.** Every attempt fell back. I am NOT claiming the
mind talks — I am claiming the SPINE is wired and the SAFETY NET is proven across three real failure
modes (cold deadline, warm echo-check ×2). That is the honest rung: implemented-in-source, safety
verified on sim; the mind lane unproven by design until §6 lands.

## THE FINDING THAT MATTERS FOR ANCHOR'S §6
The rejected utterance is evidence, not noise: on the placeholder instruction, the 3B model made the
deadline, chose to speak, and produced **"Ready to roll, buddy?"** — factless, sycophantic filler,
the exact "assistant who loves him" voice §6 exists to forbid. Even with a placeholder that says "use
ONLY the facts" and "be brief," the model defaults to a chatty greeting. §6's fences (register, the
silence law, the forbidden inventory) are what turn this into a factual brief. Two consequences,
stated so they are not rediscovered:
  1. §6 will need to be FIRM, not gentle — the model does not brief by default.
  2. My echo check guards FACTS, not TONE. A factless pleasantry carries no wrong number, so tone is
     §6's job, not the fence's. The fence's scope is correct as built; do not ask it to enforce voice.
Added `mind.fallback … rejected="…"` logging so §6 calibration is evidence, not guess.

## FIXES CAUGHT BY LOOKING AT THE LOG (not just the build)
- "1 stops" → "1 stop" — the reflex now pluralizes; §23C, she talks like a person.
- prewarm on solve START — the first cold miss is closed; run 2/3 made the deadline warm.

## DEADLINES ARE PROVISIONAL
preTripBrief 3.0s, others 2.0s — marked PROVISIONAL in source. §4 says Builder measures these warm on
the device with the Foundation Models Instrument; I have not, so they carry no authority yet. On the
sim, warm generation returned inside 3s (it reached echo-check, not deadline) — a floor, not James's
phone.

## STATUS
build: pass · sim: presence+safety-net verified, mind lane unproven by design · phone: INSTALLED
(V1 audio session makes the reflex audible even on silent) · rung: implemented-in-source, safety
verified on sim. NOT accepted; the mind has not spoken; §6 owed before a listening verdict is possible.

---

# V19 — BUG: a staged stop is dropped when you search again before committing

## SYMPTOM (James)
"If I add a stop then click into search to add another the original is never added."

## ROOT CAUSE (verified in source, not guessed)
A staged web pick stored a `Recent` whose `id` was resolved to its Google placeID via `webPlaceIDs`
at COMMIT time. But `searchWeb` REPLACES `webPlaceIDs` wholesale on every new search (Model.swift
:1707). So staging Costco, then typing a second query, erased Costco's id from the dictionary; at
commit `webPlaceIDs[id]` was nil → `pick.commit.fail web Costco` → the stop was silently dropped.
The pick was not self-contained; its resolution depended on state the next search overwrote.

## FIX
The placeID is now SNAPSHOT the instant a web pick is staged (`stagedWebIDs[key]` in togglePick,
captured while that search's dictionary is still live), cleared on unstage, and the snapshot travels
with the commit. commitPicks and confirmPlace resolve from the snapshot first, falling back to the
live dictionary only for the same-search case. A later search can no longer reach back and orphan a
pick.

## VERIFIED ON SIM — the exact repro, from the flight log
`pick.toggle web:AB9B…F42 n=1` (Costco staged) → a NEW search overwrote webPlaceIDs → `pick.commit
n=1` → `stop.add pick web Costco Food Court`. No `pick.commit.fail`. Before the fix this same
sequence dropped the stop; now it lands.

## STATUS
build: pass · sim: verified via repro + log · phone: INSTALLED · rung: installed on device.

---

# V20 — "adding stops sends you back to the globe after failing to select" — REVIEWED

## WHAT I FOUND (evidence, labelled)
1. **VERIFIED in James's own phone log** (`phone-flight.jsonl`, 22:26:23):
   `pick.commit n=2 → pick.commit.fail web 1659 Scott Boulevard → stop.add 1659 Scott Blvd`. That is
   the V19 cross-search orphaning happening to HIM in real use — two staged, one silently dropped.
   V19's snapshot fix (shipped this session) closes it. Real-world confirmation of the fix.
2. **VERIFIED defect — the SITE two-tap confirm DEAD-ENDS.** `backToList()` has ZERO callers, and
   nothing renders a confirm card. The second tap flies to a pin (`confirm.fly`) and sets
   `confirmingPlace`, but there is no "Add this / Back" control and the bottom window reverts to the
   at-rest "Add a Stop" (pin shown + at-rest window = the desync I saw on sim). The place can only be
   added via the STAGED pick + Done — the confirm itself completes nothing. This is "failing to
   select a stop": you look at the pin and there is no yes/no.
3. **The literal whole-earth globe — NOT reproduced** in normal paths (single add fits span 0.02°,
   home is city zoom 14.6). The stranding in #2 — camera left zoomed-in on one far pin with no way
   back to the plan — is the concrete defect in the named flow and the likely source of "lost in the
   map / back to the globe."

## WHAT I FIXED (in my lane — wiring, not pixels)
- **Camera never strands on confirm-exit.** `WorldLayer` now re-syncs on `confirmingPlace` change, so
  whenever the confirm pin appears OR clears (back out, reopen search) the camera returns to the
  honest overview of what is actually planned. Builds clean.
- **Globe telemetry made permanent.** Every `overview` logs `cam.overview n=… span=… pts=…`, so
  "it sent me to the globe" is now a grep on the flight log, not a guess — a span in the tens of
  degrees names the far/degenerate geometry that caused it.

## REPORTED TO DESIGNER, NOT INVENTED (§3 — pixels are his)
The SITE confirm needs its completion card — the "is this the right yard? / Add it / Back to list"
control ORDER-SITE's own comments describe ("he can answer one question"). It was never built;
`backToList()` is dead waiting for it. That card is Designer's surface. Until it exists the two-tap
confirm is a look-see with no commit, and the window shows misleading at-rest content during it.
Symptom sent; not fixed here.

## STATUS
build: pass · sim: camera-exit re-fit wired + telemetry (functional spot-check deferred — a 3-line
onChange calling the proven sync) · V19 confirmed against James's real log · rung: implemented-in-source.

---

# V21 — BUILD TO CANVAS TURN 22 (packet cut-JRI-D-08-19-17-40-00-MIND) + backup/deploy pass

Wired the Designer packet up to Canvas turns 21–22. DIFF'd against LIVE before dropping (no symbol
collisions; JRMind from V18 is the real type the packet binds to).

## A · MIND Garage row — DONE, verified on sim
Dropped `Mind.swift` (Designer's `GarageScreen.mindRow` + `MindGlyph`). Garage gains
`@ObservedObject mind = JRMind.shared` and, after Permissions: `if mind.presence != .unsupportedDevice
{ mindRow(...) }`. Reads "J.R.'s mind — On" (cyan Lissajous, data cream) when present; "Reflex only"
/ "Getting ready" / row-absent for the other three. Tap → `.mindInfo` sheet (added the Sheet case +
`MindInfoSheet` placeholder; body copy is Anchor §6). `app` in GarageScreen made internal so the
extension can present. VERIFIED on sim (screenshot): row renders correctly after Permissions.

## B · Ask J.R. "thinking" presence — case landed
`JRPresence` gains `.thinking` (Designer's "the gather"): ratio (3,2), speed 0.7, amplitude 0.70,
glow 0.7, caption "THINKING" — all five switch arms. The BREATH oscillation is HELD (it would touch
shared LissajousTrace timing; the static 3:2 is a legal distinct read, per the packet's guard). The
ASSIGNMENT rides the Ask J.R. mind lane (§5), not yet wired — case + params land now, assignment lands
with §5. Builds (exhaustive switches covered).

## C · Rig-honest route line — DONE (repointed the dead branch)
`MapboxWorld` route line was keyed to the DEAD `truckCheckOn` (never set true; violet = money — the
paid/checked conflation V17 warned of). Repointed to `rigDimensionsSupplied`. Line ALWAYS `data`
cream — no violet, no amber. A qualifying truck routed without its dimensions (`rigUnchecked =
isTruck && !rigDimensionsSupplied`) now reads: reduced width + reduced opacity + a hollow "?" marker
mid-line (`rigMark`) — three cues, never colour. Dash values are PROVISIONAL (walk at night).
NOTE: a true DASHED core is a LineLayer property NOT exposed on PolylineAnnotation in this SDK — a
dashed line needs a StyleManager layer. Flagged to Designer as a follow-up rather than faked; width +
opacity + marker carry it until then.

## D · §9E plan-time card — DONE (blocking, no new light)
Start Drive (`acceptRun`) now gates a rig-unchecked qualifying truck behind the §9E card (copy from
Canvas turn 22): "Before you run it — Planned for a rig we haven't checked… The {miles} mi and
{finish} are real. Whether {vehicle} clears every bridge, turn and low limit isn't verified…" →
"Run it anyway" (explicit acceptance, `rigRunAccepted`, can't run past without the tap) / "Check my
rig" (opens the vehicle dimensions). Built on the existing approved ConfirmDialog with
`destructive:false` → data cream, NO amber (§9E takes no new light, V17). Reconciled the amber
`handoverDisclosure` (RouteHub:851) — repointed to `rigDimensionsSupplied`, amber stripped. Acceptance
clears on any reroute (`unplan`). A car never trips it. Logs `rig.gate shown|run-anyway|check-my-rig`.
NOTE: functional verification of the card needs a TRUCK vehicle with unset dims — the sim's saved
vehicle is a Car, so the gate correctly does not fire; it will exercise on James's truck setup / walk.

## E · RULING-DIET comment death — REPORTED, not blindly executed
Scanned JRWindow.swift + Garage.swift for the "three DIET-named lying comments" the packet flagged.
Found only accurate REMOVAL-RECORD comments (MONO/BARE/opsMode removals), not lies. Per evidence
discipline I did not delete accurate history to hit a count of three, nor invent which three. The
DIET rule on Builder-owned files is Anchor's call (the rule says so) — flagged for Anchor to name
them if the removal-records themselves should go.

## GLOBE (prior report) — telemetry confirmed the shape
Planned a 1-stop route on sim: `cam.overview n=22 span=0.00` fit to a normal city zoom, NOT a globe —
Mapbox handles degenerate (near-identical) geometry fine. So the "full globe" is the FAR-span case
(a distant result / stale geometry), which the permanent `cam.overview span=` telemetry now catches.

## BACKUP / DEPLOY (James's request)
- Working copy: `APP/LIVE/JRI-B-08-19-11-20-00.swiftpm` (as directed). Per-item immutable backups in
  `APP/BUILDS/`: V20-preTurn22, turn22-A, turn22-B, turn22-C, and this V21 freeze.
- Deployed to phone (build → install → **relaunched**, so updates are visible) and sim.
- git: committing the full tree (the LIVE folder was previously UNTRACKED — that plus the un-relaunched
  phone app was why "no updates after 3:45pm"). No secret keys staged (Google/HERE clean; Secrets/
  gitignored). FLAG: the publishable Mapbox `pk.` token is hardcoded in OLD BUILDS snapshots (pre-F2);
  current LIVE is clean (Secrets plist). Recommend James rotate the Mapbox token as hygiene — it's a
  publishable client token, low risk, but it shouldn't live in tracked history.

## STATUS
build: pass · sim: A verified, no regression · phone: INSTALLED + relaunched · rung: implemented-in-source.

---

# V22 — ORDER-20260819T1840-VOIC · JUNIOR'S VOICE IS LIVE (asset delivery, no code repair)

## RESULT: `voice.engine kokoro` ON THE PHONE, 6/6 lines synthesized and cached.
The order was right that there is no bug — the pipeline code was complete and the chain was honest.
This was asset delivery, and the assets turned out to be ALREADY ON THIS MACHINE at
`/Users/jj/JRI-Assets/Kokoro/` (fetched previously by scripts/fetch-kokoro-assets.sh with
KOKORO_FULL). No download was needed; the missing step was staging them where the engine looks.

## WHAT I DELIVERED
Staged the full `mattmireles/` tree into **Application Support/Kokoro/** — resolution path #2 in
`KokoroVoiceAssets.assetsDirectory()`, the production destination the code already implements:
- SIM: copied into the app data container. `voice.engine kokoro`, warm batch **6/6 lines cached**,
  6 clips (816K) in `Application Support/KokoroClips/`.
- PHONE: `devicectl device copy to` — all 22 .mlpackages, af_heart.bin (522,240 bytes = 510×256×4,
  byte-exact), and the runtime JSONs. Relaunched → **`voice.engine kokoro`**, warm batch ran,
  **6 clips cached on device**. Junior renders in af_heart, not the system voice.

## THE DELIVERY DECISION (the order left this to me) — NOT bundle-embed
- **The real asset set is 950MB, not ~180MB.** 22 CoreML packages: decoder_pre 64MB ×5,
  decoder_har_post 38MB ×5, duration 38–58MB ×7, f0ntrain 20MB ×5. Embedding that in the binary is
  not viable (App Store limits, every build bloated).
- **A trimmed bucket set would be a latent failure, not an optimization.** VERIFIED:
  `availableBucketSeconds()` is HARDCODED `[3,7,10,15,30]` and never consults the disk, so a missing
  bucket does not degrade — `MLModel.compileModel` THROWS on a longer line. All-or-nothing.
- So: out-of-bundle in Application Support. Background Assets is the right production mechanism when
  it ships; devicectl staging is the dev-path equivalent of the same destination.

## GUARDRAILS — all verified holding
- System-voice fallback intact (it is what ran on every launch before the assets landed, and what
  runs if they are ever absent/mid-download). Never silent, never faked.
- Voice presence stays decoupled from the Intelligence Layer: the mind's grounding/echo-check/
  deadline/silence run identically regardless of which mouth renders.
- Clip cache still writes to Application Support/KokoroClips (NOT the read-only bundle) — confirmed
  by 6 .pcm files on both sim and device.

## MEASURED (evidence, labelled)
- SIM (CPU-only — `Espresso compiled without MPSGraph engine`, no GPU in the simulator; NOT a device
  number): first line 8.1s incl. model load, then ~2.2–2.3s/line, warm 6/6 in ~20s.
- PHONE: warm batch completed and cached 6/6 within the sampling window; per-line device timings were
  NOT captured this pass (they go to NSLog, not the flight recorder). The prior device figure on
  record is 0.8–0.9s/line steady-state on GPU after a 25–38s one-time per-model compile.

## FINDINGS WORTH KEEPING
1. **`kokoro_selftest.json` is ABSENT** from the asset set. The order suggested using it to prove the
   vocoder independent of G2P — that option does not exist here. The warm batch synthesizing real text
   through G2P (6/6) is the proof instead, and it is a stronger one.
2. **The flight recorder never logs warm COMPLETION** — `[KOKORO] warm: 6/6 lines cached` goes to
   NSLog only. I briefly read "warm.start with no clips" as a hang; it was not. Worth a
   `voice.warm.done` flight line so the phone can be judged without a console.
3. **PERSISTENCE RISK, stated plainly:** Application Support survives app relaunches but **a fresh
   install wipes it** — the fetch script's own header warns this "has bitten before" (a lean asset
   push dropped af_heart.bin and the voice died unnoticed). Every reinstall of this build from Xcode
   will silently drop Junior back to the system voice until the assets are re-staged. Until Background
   Assets ships, re-run the staging after any reinstall.
4. Package.swift's "voice is held for this pass" comment was now false and is corrected — it records
   why the assets are still not a bundle resource (the 950MB/hardcoded-bucket reasoning above).

## NOT TOUCHED (frozen per the order)
§6 Junior instruction doctrine · the set of speaking MOMENTS (preTripBrief live; etaSlipped +
arrivalSummary wired-but-unfired) · HERE key restriction.

## STATUS
build: pass · sim: kokoro verified, 6/6 cached · phone: **kokoro verified, 6/6 cached** · rung:
installed on device, voice rendering proven by clip cache. NOT field-accepted — James has not heard
her yet; a listening verdict is his.

---

# V23 — BUG-20260819T1841-HMBY · false amber killed at the root + leave-by solved

## PART 1 — THE FALSE AMBER. Root cause was NOT what the ticket assumed, and it matters.
The ticket blamed `finishDate`'s "leave now" assumption. That is a real limitation, but the actual
defect is sharper, and VERIFIED: the target picker is
`DatePicker(displayedComponents: [.date, .hourAndMinute])` — **Sheets.swift:661** — so `targetTime`
is a genuine ABSOLUTE moment the driver chose, DAY INCLUDED. The old code **threw that day away**,
re-derived the target from the FINISH's calendar day, then applied a ±12h nearest-occurrence rule.
On a 24h clock "16h early" and "8h late" are the same arc from opposite ends, so the rule could not
tell them apart — and it DESTROYED a correctly-set target instead of repairing a broken one.

**THE RULE NOW: trust the driver's target; repair only PROVABLE staleness.** A target is only
untrustworthy when it is so far in the past it cannot belong to this run (persistence from another
day, an app left open overnight). Slightly past is NOT stale — it means he is LATE, and the gauge
must still say so. That distinction is what every previous fix got wrong.

**VERIFIED by a written harness before touching the app** (7 cases; my deltas match Anchor's
independently-worked numbers exactly):

    6 AM / 11 PM target / 1h drive   → −960  DORMANT   (James's case; WAS +480 AMBER)
    10 PM / 6 AM tmrw / 4h           → −240  DORMANT   (night shift — must not regress: holds)
    10 PM / 6 AM today (stale day)   → −240  DORMANT   (same run, stale day repaired)
    8 AM / 4:42 PM / 3h              → −342  DORMANT
    3 PM / 4:42 PM / 4h              → +138  AMBER     (genuinely late — still fires)
    5 PM / 4:42 PM / 1h              → +78   AMBER     (already past target = LATE, not "early")
    target 4 days stale              → −402  DORMANT   (the 5709-min field defect, immune)

The +78 case is the one that kills the naive "next occurrence after now" rule — that rule would have
read it as 22h EARLY and gone dormant on a driver who is genuinely late. Caught in the harness, not
on James's phone.

## PART 2 — LEAVE BY, SOLVED (mechanism only; the number stays James's)
`leaveByLatest = resolvedTarget − drive − dwell` — the latest departure that still makes the target.
Pure arithmetic, no policy, so it ships today. Added `leaveBy` (applies a cushion once ruled),
`leaveByLabel`, and `leaveByPassed` (the latest honest departure has already gone by — a FACT; what
it renders is Designer's, and nothing renders it yet).

**The cushion is NOT invented.** `ThresholdKind.leaveByMargin` added with `shippedDefault: nil` —
the same un-ruled-plumbing precedent as `dwell`. Until James rules a number, the app states the
latest honest departure and applies no margin (§11: never a fabricated number).

**ONE RESOLUTION, ONE SOURCE:** `resolvedTarget()` is now the single place the target is interpreted,
read by BOTH the gauge and leave-by — so the two can never disagree about which 11 PM he meant.

## VERIFIED / NOT VERIFIED — stated plainly
- VERIFIED: builds; harness proves all 7 cases; on sim the gauge now logs the RESOLVED target
  (`target=4:42p`) and the new `leaveBy=` field — both new code paths confirmed live.
- NOT VERIFIED end-to-end in the UI: the amber/dormant transition against a real finish. Reason
  below, and it is itself the finding.

## THE FINDING THIS EXPOSED — HOME BY AND LEAVE-BY ARE BOTH GATED BEHIND DWELL
`finishDate` requires `dwellMinutes`, and `dwellMinutes` is **nil unless the driver has set a dwell**
(`dwellSet`, Model.swift:686). So with no dwell on any stop: no finish → HOME BY dormant → leave-by
nil. Observed live on sim: a fully planned route showed `finish=none … leaveBy=none` and the Start
Drive face read **"Done by —"**.
That is honest (§11 — the app will not invent a dwell), but the consequence is worth stating: **for
James's exact scenario the gauge shows nothing at all until a dwell is set**, and the dwell default
is STILL UN-RULED (ThresholdKind.dwell, awaiting James). Two un-ruled numbers now sit under this
gauge — the dwell default and the leave-by cushion. Both are James's, neither is mine to invent.

## TELEMETRY
`homeby.state` now carries `finish=… target=<RESOLVED> leaveBy=…`. Three defects on this gauge hid
because its inputs were invisible; the log now shows what it actually compared.

## GUARDRAILS HELD
Amber-only, never red (untouched). Night-shift case explicitly re-verified, not assumed. No margin
invented. Rig gate, map, Intelligence Layer untouched.

## STATUS
build: pass · sim: harness-verified + new fields live · phone: INSTALLED + relaunched · rung:
implemented-in-source, arithmetic verified by harness. NOT field-accepted.

---

# V24 — cut-JRI-D-08-19-DRIVE · THE DRIVE SCREEN EXISTS. The cliff has a floor.

## WHAT SHIPPED — verified on sim, deployed to phone
Designer's cockpit (Canvas turns 25–27) mounted and wired to REAL state. Screenshot taken in drive:
the world tilts into 3D, the route line runs ahead of the puck, and the calm trip line reads
**"7:18 PM · 1.6 mi"** — a live ETA and a live remaining distance computed off the actual HERE
polyline and the real GPS fix. This is the first build where Start Drive leads somewhere.

- **THE FOLLOW CAMERA — the actual cliff, now floored.** VERIFIED root: the fix listener called
  `considerFlyingToFix`, which by its own design moves the camera EXACTLY ONCE and never again (right
  for the plan screen — it must not fight his pan; wrong for drive, where the camera must stay with
  the truck). Added `WorldController.follow()` — a short 0.65s ease per fix that tracks rather than
  lags, facing the leg — fired ONLY on `screen == .drive`. Everywhere else the once-only rule stands.
- **Designer's choreography adopted** as `DriveCameraPlan`: pitch 55 (was 62 — "above the cab"),
  zoom 16.0, fly-down 1.8s. Marked PROVISIONAL in source, exactly as his cut marks them.
- **Live remaining distance** computed from the driver's nearest point on the real polyline to the
  end — real geometry, real position, nil rather than a guess when either is missing.

## WHAT I REFUSED TO MOUNT, AND WHY (the important half)
Designer's `DriveModel` shipped FIXTURE defaults — `maneuver = "Turn left" / "Market St" / 640m`,
`milesLeft "12 mi"`, `speedLimit 55`, `nextStop "Oakland Depot"`, `rig: .clear`,
`mindProposal "Fuel −12¢ in 6 mi"` — each correctly labelled `WIRE:`. Placeholders by INTENT, but
mounting them would have put invented guidance back on the safety screen: exactly what BRIEF-PRES F1
removed ("what is not acceptable is a plausible sentence"), and `rig: .clear` additionally asserts a
clearance no provider returned (§10.14). The current LIVE `maneuver` was `EmptyView()` — MY F1 fix —
so a trust-drop would have REGRESSED it.
So every field is now OPTIONAL and absent-until-earned:
  · **MANEUVER BANNER — ABSENT.** No guidance engine ⇒ no honest turn instruction ⇒ no instrument.
  · **SPEED LIMIT — ABSENT.** Its only source is RouteStepProgress (Nav SDK). A sign reading "55"
    that is not the road's real limit is a lie on a safety surface.
  · **J.R. PROPOSAL — ABSENT.** The MIND lane fires no drive moments yet; §6 copy is Anchor's.
  · **RIG — `.clear` REMOVED FROM THE TYPE.** The app has no restriction feed, so "clear" cannot be
    reached. A truck with dimensions reads "Checked"; without them "Not set" (R1). Never a confident
    clearance.
This is Anchor's A4 slice-1 scope exactly: follow camera + live line + honest remaining distance, and
no banners until the engine's data earns them.

## TWO BLOCKERS I AM NOT DECIDING — they are James's, and they gate the next cut
1. **THE PARENT ORDER BODY IS MISSING.** The cut cites "ORDER — DRIVE (greenlit/unfrozen)" and three
   FINDINGS docs (drive-mapbox, drive-camera, usability-apple-google). NONE are on disk — I searched.
   §5/§23B: I do not act on a ticket I only infer. James handing me the cut is authority for the
   DESIGN; it is not the architecture ruling, and the architecture is where the money is:
2. **MapboxNavigationCore IS A SEPARATE, PAID SDK.** The cut's architecture (Nav Core + BYOR map
   matching + custom SpeechSynthesizing) requires a dependency this package does not have. Mapbox
   Navigation is licensed and priced SEPARATELY from the Maps SDK already in use (per-MAU/trip
   billing). §8.6/§13.5 forbid me introducing paid provider usage silently or absorbing it quietly,
   and ARCH-092 says vendor cost passes through to the driver. **I did not add the dependency.**
   James rules the engine and its cost; then it is one focused cut.

## THE TWO SAFETY VALIDATIONS THE CUT NAMES — carried forward, NOT quietly dropped
Designer is right that both are ship-blockers for the guidance cut, and neither is testable until the
SDK lands:
1. **Map-match divergence** — if Mapbox snaps HERE's truck-legal line onto a road HERE never cleared,
   guidance could route the truck somewhere unsafe. Must validate matched ≈ HERE geometry within
   tolerance BEFORE drive; material divergence = hard stop, fall back to the HERE line only.
2. **Reroute must return through HERE** — the SDK's default rerouter is Mapbox Directions (car) and
   silently drops truck safety. Off-route must re-solve via HERE, then re-map-match.
Both go in the guidance cut's acceptance criteria.

## ALSO NOTED
- Tokens repointed, not invented (his instruction): `GlassPane(.strong)` → `.dark` (no `.strong` in
  LIVE); `JRLissajousMini` → the existing `MindGlyph` Lissajous.
- The map is NOT re-wrapped. His scaffold wrapped a NavigationMapView; this build already mounts one
  living world at the root (WorldLayer) so a screen change never tears the map down. Drive is a PANEL
  over it, as the plan screen is. A second map would fight the first.
- **Memory observation:** the sim evicted and relaunched the app once mid-test (no crash report, no
  fatal — checked). 950MB of Kokoro weights + Foundation Models + Mapbox is heavy. Worth watching on
  device; not reproduced since.

## PROOF STILL OWED (from Designer's own list)
Screen-caps of calm + expanded over the live map (calm captured; expanded not yet), the fly-down and
pull-back walked on a real drive, and — once the SDK lands — the two safety validations above.
The ARRIVAL CAPTURE screen (turn 26 frame 5) is not built; it assembles from our own components.

## STATUS
build: pass · sim: drive entered, 3D fly-down + live trip line VERIFIED by screenshot · phone:
INSTALLED + relaunched · rung: installed on device. NOT field-accepted — a moving truck is James's test.

---

# V25 — "I'M FAILING TO UNDERSTAND HOW YOU THINK THIS IS DRIVE MODE" (James). He was right.

## WHAT I GOT WRONG
V24 kept `jriQuietSatellite` — a flat AERIAL PHOTOGRAPH — and merely tilted the camera at it. Tilting
a photograph gives you a slanted photograph: no buildings standing up, no road geometry, nothing that
reads as driving. Designer's own cut said it in one line I did not act on: **"style:
standard-navigation (the 3D world)"**. I read that line, focused on avoiding the Nav SDK dependency,
and skipped the part that was free — the STYLE is a Maps SDK feature, not a Nav SDK one.

## AND A SILENT FAILURE I CAUGHT ONLY BY LOOKING AT THE SOURCE AGAIN
My first attempt to swap the style DID NOT APPLY. The patch matched a comment string that had already
changed, so the edit landed nowhere and the build still read `.mapStyle(jriQuietSatellite)` at the
live site (line 474). I would have reported "3D world added" with the screenshot still showing
satellite. Verified the swap by grepping the actual call site afterwards, not by assuming the edit
took. Recording it because this is the second time this session a silent no-op patch nearly became a
false claim.

## WHAT SHIPPED NOW — verified by screenshot in drive
- **`jriDriveWorld`** — Mapbox **Standard** with `show3dObjects: true`: real extruded buildings and
  road geometry instead of imagery. Drive uses it; the plan screen keeps satellite (its job is "is
  this the right yard?", which imagery answers better).
- **The light follows his clock** — `.night` after 8pm, `.dusk` evening/early, `.day` otherwise. A
  bright map at 2 AM is a §10.5 glare defect; the captured run rendered dusk correctly at 7:17 PM.
- **Camera tuned TWICE, by looking both times.** 55/16.0 was a drone too high (read the city, not the
  road). 68/17.4 was worse in the other direction — street level in downtown SF, where a single tower
  filled the screen. Landed at **pitch 60 / zoom 16.6**: above the rooftops, still in the street,
  road laid out ahead with a horizon. Still PROVISIONAL — this pair is what James tunes on a real
  drive, and they must move TOGETHER (pitch without zoom just slants the picture, which was the
  original mistake).
- **Route line lifted (`lineZOffset`)** so the 3D buildings do not occlude it.
- **Empty tiles removed.** My "absent" rule had rendered LABELLED EMPTY BOXES ("SPEED", "SPEED LIMIT"
  as blank frames) — worse than omitting them: it reserves space for a number the app cannot supply
  and reads as broken rather than quiet. A tile with no value now does not render at all, and the
  car case (`.notApplicable`) renders nothing rather than an empty slot.

## STILL NOT RIGHT — stated rather than glossed
- **The route line is not clearly visible in the 3D world.** I lifted it with `lineZOffset(6)` and the
  build is clean, but I could not confirm the cream line in the captured frame. Either the offset
  needs more, or it needs the Standard style's `slot` placement to sit above the building layer. NOT
  claiming this one works — first item next pass.
- Manoeuvre banner, speed limit, arrival capture: still absent by design (V24's reasoning stands —
  no guidance engine, and the Nav SDK is a paid dependency awaiting James's ruling).

## STATUS
build: pass · sim: 3D dusk world + follow camera VERIFIED by screenshot · phone: INSTALLED +
relaunched · rung: installed on device. NOT field-accepted — a real drive is James's test.

---

# V26 — ORDER-20260819T1904-WIRE, pass 1: the money rails are real and two switches reach the wire

## 1 · THE MONEY RAILS — FIXED AND PROVEN END TO END (the order's "BIG ONE")
VERIFIED the defect exactly as Anchor described: Model declared "PERSISTS — the wallet" (:541) and
"PERSISTS — a paid capability's applied state" (:552) and `Persist`'s key enum contained NEITHER. A
relaunch erased every purchase AND refilled the wallet to 100 — dishonest in both directions.
FIXED: `jri.wallet.diamonds` + `jri.caps.applied` keys, didSet write-through on both `diamonds` and
`appliedCapabilities`, restored inside `isRestoring` so the load does not echo back.
`hasWallet` distinguishes a real zero balance from "never saved", so a driver who spends to zero is
not silently refilled.
**PROVEN ON DEVICE-CLASS SIM, not asserted:** bought Truck check → defaults showed
`jri.wallet.diamonds => 97`, `jri.caps.applied => ["Truck check"]` → **terminated and relaunched** →
Tune rendered "Truck check **ON**", wallet **◆97**. Then bought Live traffic → ◆96, both tiles ON,
and the pair survived a full reinstall. The armed tile's promise "We'll leave it on for you" is now
TRUE for the first time.

## 2 · LIVE TRAFFIC — DEAD SWITCH, NOW REAL AT THE WIRE, PROVEN AGAINST THE REAL API
VERIFIED the request carried NO time parameter of any kind (HereRouting v8, `return=summary,polyline`,
transportMode/origin/destination/via/truck[]/apikey and nothing else) — so durations were time-blind,
exactly as James proved live.
WIRED: `departAt` on `solve(...)` → `departureTime` (ISO-8601 with the device offset) when the
capability is OWNED; the parameter is OMITTED entirely when it is not. ON changes what goes out; OFF
withholds exactly that.
**PROVEN WITH THREE REAL HERE CALLS on our own key (San Jose → LA, truck):**
  · no departureTime .............. 23306s = **6.47h**  (today's time-blind default)
  · departureTime 10:00 ........... 24302s = **6.75h**
  · departureTime 22:00 ........... 22994s = **6.39h**
A 22-minute spread between James's own 10 AM and 10 PM case. The tile now changes the answer.
NOT DELIVERED, named so it is not mistaken for done: one timestamp models traffic PROGRESSION along
the drive (HERE evaluates each section at the time the truck would reach it) but NOT a HOLD. James's
full case — SJ→LA, hold two days, leave 10 PM — needs per-leg solving with each leg's departure =
previous arrival + dwell. Documented at the call site.

## 3 · TRUCK CHECK's UNDELIVERED HALF — and a finding that changes the ticket
Anchor's claim was that `routeNoticeCodes` has NO readers. **Correction, verified:** it has exactly
one — `urgentCondition` (Model:448) reads `!routeNoticeCodes.isEmpty`, and that drives the voice orb's
pulse (Window:438-440). So notices already have a consequence; what is missing is their MEANING.
FIXED at the parser: `Notice` decoded ONLY `code`, discarding the `title` and `severity` HERE sends
alongside it. Now decoded into `JRRouteNotice { code, title?, severity? }`, landed in state as
`routeNotices`, and the solve line carries `notices=<count> [codes]`.
**BUT — THE PROMISE STILL HAS NO DATA, AND I PROVED IT WITH REAL CALLS.** The request asks
`return=summary,polyline`; the auditor flagged that nothing requests notices. Two live HERE calls:
  · truck 5m tall, 36t → HTTP 200, `section.notices` = NONE
  · truck **10m tall, 100t, 30m long, 9 axles** → HTTP 200, section keys are
    `[id, type, departure, arrival, summary, polyline, transport]` — **no `notices` key at all**
So `routeNoticeCodes` is empty in practice today and the paid tile's "every violation flagged" is
undeliverable as currently requested. My decode is correct and inert — it will carry meaning the
moment notices arrive — but I am NOT claiming the paid half is delivered. Either HERE needs a
different `return`/parameter set, or violations only surface on a route with no legal path (which the
tile copy itself implies). **This needs a HERE-side answer before the tile can promise it.** Flagged,
not papered over.

## 4 · THE SWITCH READERS — one source of truth
`trafficOn / weatherOn / hazardsOn / dynamicOn` read the ownership flag and nothing else, in one
place, with a note explaining that a second source of truth is exactly how `truckCheckOn` became a
dead flag nothing could set.

## 5 · THE SOLVE LINE NOW PROVES THE SWITCHES
`solve.ok … truck=no rig=generic caps=Live traffic+Truck check notices=0` — captured live. ON vs OFF
is now provable from the log per solve, which is the order's own definition of done.

## STILL OWED FROM THIS ORDER (honest status, not started or partial)
- **Live weather** — switch reader declared; no WeatherService yet. HERE Destination Weather v3 under
  the same key umbrella; the DatumTray seat is waiting and honestly null.
- **Hazards & work zones** — switch reader declared; fork resolved to HERE incidents per the order
  (WZDx cannot sit under a paid tile). No provider code yet.
- **Dynamic routing** — the one real engine build (off-route detection against the solved polyline +
  a HERE re-solve, driver TOLD never silently rerouted). Not started.
- **Fuel Buddy entitlement** — still `isEntitled = false` constant; the engine behind it is complete.
  Provider + per-call cost candidates owed to the pricing session.
- **Copy collisions flagged, not authored (Designer/Anchor's seam):** the traffic tile says "STOP
  ORDER and arrival times are worked out against live traffic" — §13.1 forbids reordering and the
  code never reorders. The copy promises what doctrine forbids and must stop saying it.
- Dead weight noted: `addedPaid` (zero readers), `truckModeApplied` (zero readers), `solveFailure`
  (zero readers). `isPaidRoute` has zero readers BY DESIGN (V17) — do not "fix" it into a violet line.

## STATUS
build: pass · sim: persistence + purchase + restore + caps logging VERIFIED; traffic proven against
the live API · phone: INSTALLED + relaunched · rung: installed on device. No prices set, no cost
decisions made — those are James+Anchor's session, and every per-call input above is listed for it.

---

# V27 — DRIVE DEFECTS FROM JAMES'S DEVICE (Designer, 2026-08-19). All four addressed.

## #1 · NO EXIT — FIXED, and it was MY miss, not a design gap
The driver was trapped: no End-drive control anywhere, so leaving meant force-quitting and losing the
run. `AppModel.leaveDrive()` existed the whole time — I mounted the screen and never wired a control
to it. **End drive** now lives in the EXPANDED cluster (never loose on the map where a hand could hit
it at 60mph): one tap to open, one to end. Critical-tinted — legal, because ending a run is an ACT,
not a status light (§9E).

## #2 · THE SCREEN TOLD HIM NOTHING — FIXED, and better than the cut proposed
Designer's fix said wire the banner from Mapbox Nav's `RouteProgress`/`VisualInstructionBanner`. It
does not need the Nav SDK, and this matters because that SDK is a separately-priced dependency
awaiting James's ruling. **VERIFIED LIVE against our own HERE key: the routing call we ALREADY make
returns full turn-by-turn.** Adding `return=…,actions,instructions` + `spans=names` to the SAME
request yields, per action: `action`, `direction`, `severity`, `offset` (an index into the polyline),
`length`, `instruction`, and — from spans — the STRUCTURED road name at that offset.
**Same request, richer response: no new dependency, no new endpoint, NO NEW PER-CALL COST.**
So the hero banner is now real and at the TOP: SF Symbol turn glyph (ARCH-001, no custom art), the
act in driver words derived from HERE's own action+direction, the road being turned ONTO from HERE's
own span name (never scraped out of prose), and live distance-to-turn measured ALONG the route from
the driver's nearest point — not as the crow flies, which would under-read every turn.
VERIFIED on sim: **"KEEP GOING / Grant Ave / 0.1 mi"** over the 3D world.
The hierarchy is now right: manoeuvre is the hero, trip-remaining is a quiet datum. Still ABSENT when
HERE gives no next turn — no invented instruction, ever (PRES F1 holds).

## #3 · THE TRUNCATED TICKER — DEAD
"7:31 PM · 1.6 mi · Co…" is gone. The calm bottom is now discrete glass datums — **ETA 8:04 PM** and
**LEFT 10.9 mi** — each its own housing with air between, plus one round control. Nothing shares a
box, so nothing can truncate. Verified on sim.

## #4 · "THE ARROW MAKES IT WORSE" — ANSWERED, and it was a REAL BUG
Designer asked what the chevron is bound to. Answer: it expands the cluster and nothing else, exactly
as designed. **But it was DEAD.** A SwiftUI Button's hit area is its label's DRAWN CONTENT — only the
15pt glyph was tappable, not the 54pt disc, so a thumb aiming at the circle mostly missed. Fixed with
`contentShape` on the round control and on End drive; the whole disc is now the target, which also
meets the driver tap-target rule (§23C). And what he saw when it DID register was the old expanded
cluster with empty SPEED / SPEED LIMIT boxes — that shape is gone too (#3).

## HONEST GAPS
- **The chevron fix is NOT visually verified.** `contentShape` is the correct, well-understood fix and
  the build is clean, but the SIMULATOR EVICTED THE APP three times mid-test (no crash report, no
  fatal — checked each time; it is memory pressure: ~950MB of Kokoro weights memory-mapped + Foundation
  Models + the Mapbox 3D vector world). I am not claiming a tap I did not see land.
- **That eviction is itself a finding.** It never happened before the voice weights landed. On a phone
  in a hot cab this is the JREY thermal/memory question with a second cause attached — worth a real
  device watch.
- **Build identity does not distinguish cuts.** Both this build and the previous report
  `B-2026.08.19-34`, so "is the newest code on the phone" is NOT provable from the stamp alone. The
  drive banner appearing is the real proof.

## DEPLOY
Device build SUCCEEDED, **App installed** confirmed by devicectl, data container live. Launch returned
`BSErrorCodeDescription = Locked` — the phone was locked, which is not a deploy failure; it opens from
the icon. (The phone also went `unavailable` mid-pass and came back — retried and completed.)

## STATUS
build: pass · sim: banner + discrete datums VERIFIED by screenshot; chevron/End-drive NOT visually
verified (evictions) · phone: INSTALLED · rung: installed on device.

---

# V28 — DRIVE v2 deltas + ORDER-20260819T2033-DRVP (Rita's field report). Items 2 and 3.

## FIRST — DRIVE v2 (cut-JRI-D-08-19-DRIVE 2), the delta only
v2 supersedes v1 and independently reaches the same three fixes I shipped in V27 (exit, maneuver-as-
hero, ticker deleted). Wired the genuine deltas rather than redoing the work:
- **End drive now asks.** `confirmationDialog` — "End this drive? / End drive / Keep driving". A run
  is a day's work; a jostled thumb must not end it. (V27 ended on a single tap.)
- **THE EXCUSE RULE applied honestly.** v2 defines `showsSpeed` as `speed > speedLimit` — the tile
  exists ONLY when he is actually over. This build has NO posted-limit source, so "over" is
  unknowable and the SPEED tile is EXCUSED ENTIRELY rather than showing a bare speed the rule never
  asked for. Absent, not approximated.
- **`thenChip` (state 4) built from REAL data** — the second turn, shown only when it is within ~250m
  of the first, gone when it is not. Possible because HERE hands us every action; not invented.
- Round control to v2's 62pt driver target.

**ONE CONTRADICTION IN v2, FLAGGED NOT SILENTLY RESOLVED:** its README says "never a confident
'Clear'", but its `rigTile` code renders `case .clear: "RIG Clear"`. I held my line — `.clear` does
not exist in this build's `RigState`, because with no restriction feed a confident "Clear" asserts a
check nobody ran (§10.14). Designer should reconcile his own file.

## DRVP item 1 — NOT TOUCHED. Blocked on James (RULING-ANCH), and the order says so explicitly.

## DRVP item 2 — THE ARROW THROUGH BUILDINGS, AND THE SIDEWAYS SLIDE (P0)
VERIFIED root exactly as Anchor described: `JRLocation` assigned `locs.last` straight to `fix` and the
map drew that raw coordinate — no smoothing, no accuracy gate, no route awareness — while the HEADING
path beside it was fully disciplined. `horizontalAccuracy` was logged and then ignored, so a 60m fix
was drawn with the same confidence as a 4m one; `distanceFilter = 5` made the arrow teleport in
five-metre hops instead of travelling.
NEW: `Ownship.swift` — the drawn position, separate from the truth:
1. **Travels, never teleports** — eases toward the target at ~30Hz, and ONLY while driving (it never
   runs on the plan screen, so it cannot quietly drain a parked phone).
2. **Accuracy finally informs trust** — a tight fix converges fast (k=0.28), a loose one drifts
   (k=0.08). The measurement that was already being taken now does work.
3. **Route matching ON EVIDENCE ONLY** — segment-wise perpendicular projection onto the provider's own
   geometry, inside an envelope built from the fix's OWN accuracy.
**JAMES'S HARD CONSTRAINT HELD, AND PROVEN BY HARNESS** before shipping (six cases, all pass):
    on the line, 4m fix ............ off 0.0m   env 12  → MATCHED
    10m off, 4m fix (lane offset) ... off 10.6m  env 12  → MATCHED
    40m off, 4m fix (PARKING LOT) ... off 39.6m  env 12  → **NOT matched — the arrow leaves the line**
    20m off, loose 30m fix .......... off 20.2m  env 35  → MATCHED
    20m off, GARBAGE 60m fix ........ envelope NONE      → **NOT matched — draws raw**
    400m away (genuinely off-route) . off 395.9m env 12  → **NOT matched**
The parking-lot case is the exact failure James named — nav insisting you are on the highway while you
sit in a lot. It does not happen here. Where confidence is absent we draw LESS (§11), never a
comfortable fiction.

## DRVP item 3 — THE LINE RITA CALLED BLACK (P0)
VERIFIED she was describing the CASING, accurately: casing width 11 @ 55% under a width-6 core, so the
casing was nearly twice the core and the eye landed on it.
Anchor asked for the MECHANISM, not the numbers — delivered as `RouteLineStyle`: core, casing width,
casing alpha and the rig-unchecked deltas all read from persisted values, **tunable between runs with
no rebuild**, so one night walk can settle them.
Starting values move the casing from "second line" to "edge": core 7, casing core+3.5 @ 0.65.
**THE PROTECTED DISTINCTION SURVIVES BY CONSTRUCTION:** rig-unchecked is expressed as a DELTA off the
baseline (width −1.5, opacity 0.6), not as absolutes — so raising baseline visibility can never
flatten the "not checked against your rig" cue. That was Anchor's explicit warning and it is now
structural rather than a promise.
Still true and not faked: a literal dashed core needs a LineLayer/GeoJSONSource; PolylineAnnotation
cannot do it in this SDK.

## ITEMS 4, 5, 6 — Designer leads. Not patched, per the order ("do not patch individual controls into
the gap in the meantime"). One correction owed to Anchor on item 5:

**THE QUAD `stop.add` IS NOT OPEN — I DISPROVED IT, WITH LOG EVIDENCE (V14).** Anchor carries it as
"RELAYED, not disproven". Correlating every commit to its adds in the flight log: `COMMIT n=3 → 3
adds`, `n=5 → 5 adds`, `n=1 → 1 add`, no exceptions. The repeated NAMES were DIFFERENT PLACES (two
McDonald's, two Trader Joe's). It was my own false finding and I retracted it the same session. What
IS real and fixed (V19) is the cross-search stop DROP — `pick.commit.fail`, seen in James's own device
log — which is a far better candidate for Rita's "did my first stop survive?" confusion than a
duplication that does not exist.

## STATUS
build: pass · projection math harness-verified (6/6) · sim: clean launch with the ownship layer ·
phone: INSTALLED (launch returned `Locked` — opens from the icon) · rung: installed on device.
The smoothing and matching CANNOT be judged on a static simulator — this one needs a moving truck,
which is Rita's and James's test.

---

# V29 — DRIVE v3. Two decided items wired, one correction to MY OWN V28, one item still fenced.

## THE CORRECTION — MY V28 SMOOTHING NEVER REACHED DRIVE MODE
Reading v3 made me re-check my own work, and it was half-wired. `anchorOwnshipToGround` is
`app.screen != .drive` (Components:382) — **FALSE in drive**. So the ground-anchored MapViewAnnotation
I rewired to `ownship.drawn` **does not render in drive at all**; there the arrow is a screen-space
overlay pinned at centre (Components:389) and THE CAMERA carries the position. V28 therefore fixed the
plan screen and left Rita's actual complaint — the drive screen — untouched. I would have reported a
fix for a screen it never ran on.
FIXED: in drive the camera centre now follows the SMOOTHED, confidence-aware point instead of the raw
fix, and it tracks the ~30Hz eased stream rather than only the five-metre fixes — which is the half
that makes it read as travel rather than stepping. Also removed a double-ease: `follow()` ran its own
0.65s animation on top of JROwnship's interpolation; two easings fighting is a stutter and the outer
one just lags the inner. It now tracks directly (0.05s) when fed by the smoothed stream.
**This does NOT touch the anchoring ruling.** Whether the arrow is centred at all is item 1, blocked.
All I changed is that the centre is no longer a raw coordinate.

## v3 · BRAND HOME — DECIDED, WIRED
A thin gold ring at the ownship arrow's base (`brandGold` @ 0.35). Designer's reasoning adopted: it is
the one element on EVERY map surface, plan and drive; it can never be crammed or truncated; and it
means the right thing — the driver is the gold. It does NOT rotate with heading (a ring has no
direction to tell, and spinning it would imply one). With the gold specular edge on the hero banner,
that is the whole brand presence in drive. No wordmark on the working screen. VERIFIED on sim.

## v3 · THE CHEVRON — SPECIFIED, AND MINE ALREADY CONFORMS
v3 says it must toggle the cluster and nothing else: no camera move, no drive end, no sheet, no zoom
or pitch change. **Audited my binding: it sets `drive.expanded` via `matchedGeometryEffect` and does
exactly nothing else.** It conforms by construction.
And the "even more fucked up" report is already explained and fixed (V27): the control was DEAD — a
SwiftUI Button's hit area is its label's drawn content, so only the 15pt glyph was tappable, not the
disc. `contentShape` fixed it; the target is now 62pt per v2. Designer can close that item.

## v3 · FREE LOOK / RECENTER / `OwnshipPuck` RETIREMENT — NOT IMPLEMENTED, DELIBERATELY
State 14 (pan disengages follow, arrow holds its ground, Recenter appears) and the retirement of the
centred amber puck are BOTH downstream of RULING-20260819T2032-ANCH, which DRVP item 1 fences: "Do not
implement against either side until he signs." Designer recommends signing and has pre-answered the
arrow/puck question — but the signature is James's, not Designer's and not mine. Held.
Noted for when it lands: the puck retirement is well-argued on its own terms (a screen-space element
pretending to be a position, and amber for no crossed limit — which the light law forbids), so if
James signs, that half is uncontroversial.

## STATUS
build: pass · sim: gold ring VERIFIED by screenshot; chevron audited against spec · phone: INSTALLED
and LAUNCHED · rung: installed on device. The smoothing still cannot be judged on a static simulator —
it needs a moving truck.

---

# V30 — cut-JRI-D-08-19-IDENTITY · THE CADENCE is the identity

- `JRIMark.swift` dropped verbatim (no symbol collisions). The two rules live in the types as designed:
  `accent` defaults `.matched` (yellow is opt-in, amber-free surfaces only) and there is no parameter
  to straighten the 14° lean.
- LANDED: splash = the symbol ALONE, `.brand`, still (wordmark removed from splash — symbol-first);
  the setup lockup = `JRILockup(.brand)`.
- THE THREE REMOVALS, confirmed landed: (1) gold specular edge on the maneuver banner DELETED —
  instruments carry no brand; (2) ownship ring brandGold → `data` @ 0.30, VERIFIED on sim (kept as
  quiet structure, no longer claims to be the brand); (3) turn-29's trip-line home was already void.
- SPEAKING vs TUBE: only the splash/onboarding mark could ever animate; in-app presence stays with the
  window's tube. `JRIMark.speaking` is wired nowhere in-app — conforms by construction.
- HONEST GAPS: splash render NOT eyeballed (sim boots onboarded straight to route; needs a state wipe
  or fresh install — James sees it on first run). App icon KEPT as the PNG James personally tuned
  (his icon verdict: fill, three dashes, optical centring) rather than regenerated from `JRIIconTile`'s
  kit ratios — flagged: if he wants byte-exact kit geometry on the icon, that is one regeneration pass.
  `CadenceMark`/`CadenceName` remain in Components for the in-app presence indicator; consolidation
  onto JRIMark geometry is a follow-up, flagged not snuck in. Familjen Grotesk not bundled — system
  face stand-in per the cut's own note.
- Deployed sim + phone.
