> **STALE re: colour (ORDER-20260819T0810-MONO, 2026-08-19):** any mention below of Day Ops, Night Ops, an ops-mode toggle, `OpsMode`, `OpsModeBox`, `AppModel.opsMode`, `DS.Color.mode`, or a persisted display mode describes the RETIRED two-palette system. JRI now has ONE colour schema (Night), resolved directly — no mode, no box, no toggle, no persisted key. Do not act on those passages.

## `-86` · Liquid Glass Action System rollout — what is Builder's to check (change ZERO pixels)

- **Two files touched:** `Window.swift` (`actButton`, `finishHold` — glass background swap + text
  colour fix), `Components.swift` (stamp). Nothing else moved.
- **Real bug fixed in the swap, not just a style pass:** the DRIVE full-width "I'm here" button and the
  hold face were rendering `DS.Color.data` text on a `data`-toned fill — a genuine contrast defect, not
  a taste call. Now `ink`, matching JRButton's own law for text-on-solid-fill everywhere else.
- **The quiet back control on the drive row is untouched on purpose** — no fill, chrome text, per the
  standing `-55` ruling. If you see it get a filled disc in a future cut, that's a reversal, not this one.
- **Named follow-up, not built:** `finishHold`'s progress-fill-as-timer is still its own small view
  riding `GlassPane`, not a mode of `JRButton` itself. If Anchor wants ONE literal source for every
  action face including hold-to-confirm, that's a `JRButton` API addition (a `holdProgress` param) —
  clean to add, deliberately not bolted on unreviewed this cut.
- **No behavior touched:** `onLongPressGesture`, `askConfirm`, `leaveDrive`, `complete(stop.id)` are
  byte-identical.

---

## `-87` · Teaser button pixel parity — what is Builder's to check (change ZERO pixels)

- New `JRButtonSize.floatingHero`, used ONLY by the Teaser face (`WindowFace.buttonSize`). Every other
  `WindowFace` still defaults to `.hero` and is byte-identical in rendered geometry.
- Grep `buttonSize:` — should return exactly one call site (Teaser) once you've confirmed no other
  face picked it up by accident during a transplant.
- No behavior touched.

---

# NOTE FOR BUILDER — from Designer

A running channel back to you, carried inside every bundle. `README FIRST.md` says what changed; this
file is for the things that are yours to decide, verify, or overrule. Newest first.

Reciprocal protocol as agreed: I write `// WIRE:` under any control that needs an engine, you write
`// LOGIC:` at every seam you transplant. `grep -rn "WIRE:\|LOGIC:"` is the checklist.

---

## `-55` · the ARRIVAL surface rebuilt (ORDER m5tp) — what is Builder's to check (change ZERO pixels)

Full item-by-item status table is in README FIRST (new standing rule: DONE / DECLINED / NOT THIS CUT).

- **`DriveScreen` is rebuilt, not patched.** `headPanel`, `datum`, `fuelDatum` and `dwellPanel` are GONE;
  the surface is now `heroName` → `addressLine` → `statRow` → `mapCard` → `hoursBar`. `CockpitScreen` is
  untouched. If a transplant re-introduces the old panels you will get two arrival layouts.
- **New view members to sweep for duplicates:** `heroName`, `addressLine`, `statRow`, `statCell`,
  `statDivider`, `mapCard`, `routePath`, `destinationPin`, `provenance`, `hoursBar` — all private to
  `DriveScreen`. `OwnshipArrow` is reused from `Components.swift`, not redeclared.
- **b6a9 still holds** in the new layout: the DONE HERE cell IS the dwell control (`app.openDwell`), so
  the fact and its producer cannot disagree. Verify tapping DONE HERE opens the dwell sheet.
- **-47/F3 capability claim:** the in-card provenance line is conditional on `app.isTruck &&
  app.truckCheckOn`. With the truck check off it must read "Route by JRI · HERE" — never the
  "Truck route checked" variant. Please verify both strings on device.
- **k8vt / p2wn (`Window.swift`) — the bottom void, fixed in two halves.** (a) The control's own inner
  band is gone: the CTA's `.padding(12)` became `.padding(.horizontal,12).padding(.top,12)` and the
  companion lost `.padding(.bottom,10)`. (b) The control no longer rides the FULL device inset — it is
  lowered back into that band by `.offset(y: controlDrop)`, leaving one deliberate 22pt margin
  (`TheWindow.bottomGap`).
  **The fcvh fix is INTACT and provably so:** `.padding(.bottom, bottomInset)` inside the background is
  byte-unchanged, and `.offset` is a render-time transform that does not alter layout bounds — so the
  background geometry, and the material at the physical edge, cannot have moved. Please still verify by
  eye at the home-indicator strip, since that defect is the expensive one.
  Check both frames: a home-indicator device (inset ~34 → `controlDrop` ~12, `controlFloor` 0) and a
  home-button frame (inset ~0 → `controlDrop` 0, `controlFloor` 22, so it is not flush). Hit-testing
  moves with the offset; confirm the hero and the 60pt act buttons still take taps at their new position.
- **Amendment 1 grep still clean:** `voice` survives only at presence surfaces. The companion block's new
  frame/fill is `voice` — that is the protected presence surface, not chrome.
- **The icon (a1c8) is yours and the old note was stale:** `Package.swift` has NO `icon:`/`appIcon:`
  parameter and no `.placeholder(icon:)` to drop — it needs an asset catalog plus a manifest entry.
  Separately, it carries `accentColor: .presetColor(.blue)`, which I did NOT change: under Amendment 1 a
  blue system accent tints system-drawn controls, which is chrome wearing a role colour. That is a
  manifest-level ruling, not a pixel edit.
- **Deliberate subtractions you should not "fix" silently:** the next-maneuver row and the `offering`
  pulse glyph are gone (composition + one-voice); FUEL SPENT is displaced and awaiting a ruling. All three
  are declared in README. If any of them must come back, it comes back as a ruling, not a patch.

**FROZEN, untouched:** the DRIVE ORDER number (add-order until something reorders) and the unconfirmed
DRIVE ORDER scroll. `WIRE: [CDState.solvedOrder]` stays.

---

## `-54` (FIRST real -54) · two-item cut, ORDER k9dt — what is Builder's to check (change ZERO pixels)

This supersedes the earlier wrap-only -54 zip (that version number was voided). Two items folded in.

**ITEM 1 — Colour Law v2 Amendment 1 (interactive chrome takes no role colour).**
- Eleven `voice` chrome sites recoloured to `data`/`unknown`/`label` across `RouteHub.swift`,
  `Onboarding.swift`; four `Components.swift` sites classified by me (unlock glow, route line, ownship,
  schematic grid) — full table + reasoning in README. No new token, no hex change, nine roles intact.
- **Verify `voice` survives ONLY at presence surfaces**: `grep -rn "DS.Color.voice" *.swift` should return
  Window/JRWindow presence (orb, rings, trace, glow, J.R. lines), Onboarding:24 (presence glow), and the
  ColorSampler/Previews swatch boards — and nothing on a control. I ran that grep; it is clean.
- **One symptom to watch on device, named not hidden:** route line and ownship arrow are both `data`
  now. Shape (thin line vs arrow) + motion should separate them; if they blur in a dark cab, that is a
  real finding — comes back as a symptom, per the order.
- **The pin:** I read it as chrome, not brand mark (see README). One-line revert if you rule otherwise.

**ITEM 2 — DRIVE ORDER continuation affordance (NOT a scroll fix).**
- The `FlowLayout` from the voided -54 is REMOVED. The strip is back to a horizontal `ScrollView`, now
  with: a header count (`DRIVE ORDER · N STOPS`) and an overflow-measured trailing content fade. Verify
  the count matches the CTA and the fade appears only with 3+ stops overflowing.
- **Source read, per the order:** the strip has no structural block to scrolling; I make no "cannot
  scroll" claim and did not chase the unconfirmed scroll bug.
- **RECOMMENDATION for a ruling (not shipped):** a wrapping layout removes the horizontal overflow
  entirely (every stop visible, count inherently matches) at the cost of console height on long routes.
  I built and reverted it; it is a clean re-add if Anchor/James prefer it to the affordance.
- **`chipRow` (RouteHub:265)** is the same horizontal-hide structure. My judgment: lower-stakes
  (optional shortcuts, not the drive answer), so left untouched — naming it, not extending the order.

**FROZEN, untouched:** the DRIVE ORDER number (add-order until you reorder). `WIRE: [CDState.solvedOrder]`
stays. That seam is yours.

---

## `-53` · answering your RETURN-52 defect list — what is Builder's to check (change ZERO pixels)

Both defects you root-caused are fixed. Both fixes were design decisions and I made them; here is what
to verify, and the one new seam I need from you.

- **Defect 2 (`.dull` conflation) is split into two states.** `JRButton.swift` now has `.plain`
  alongside `.dull`. `.dull` = "nothing to COMMIT yet" (stays in the `.disabled` predicate). `.plain` =
  "an exit — always tappable" (NOT in the predicate; same plain paint). Verify: the `.disabled` line at
  `JRButton.swift` still reads `state == .dull || state == .working` and `.plain` is absent from it.
  Verify the two trapped exits now pass `.plain` (`Window.swift:282`, `Sheets.swift:311`) and the two
  genuine commits still pass `.dull` (`Sheets.swift:397` dwell-at-0, `:679` no-place). If a transplant
  re-collapses `.plain` into `.dull`, the zero-stops Close goes dead again — that is the wf1a hard stop
  returning.
- **Defect 1 (unreachable solved disc) — the solved SEQUENCE now renders in State 2.** New file-scope
  `OrderDisc` is the ONE source for both faces; `StopRow.seqBadge` delegates to it (unsolved, because
  the rail is State-1-only), and a new `DRIVE ORDER` strip in `planData` renders the solved face. There
  is no second drawing of the disc to drift. Verify `OrderDisc` is declared once and the old inline
  `seqBadge` branch bodies are gone.
- **THE SEAM I NEED — `WIRE: [CDState.solvedOrder]` at the DRIVE ORDER strip.** The strip iterates
  `app.stops` in array order and labels them 1..n. Those numbers are only TRUE if `plan()` reorders
  `app.stops` into the solver's output (or you hand me a solved-order array to read). If the solve does
  not reorder, the strip is add-order wearing numbers — a lie in exactly the place a driver trusts most.
  Tell me which: does `plan()` reorder, or do I read a separate solved sequence? I rendered off the
  honest-today source and marked the seam rather than assume you reorder.
- **No new hue, no new token.** `OrderDisc` and the strip use only `data`, `ink`, `unknown`, `surface2`,
  `fillSubtle`, `stroke`, `label` — all pre-existing. `.plain` adds no colour; it reuses `label`/`data`.
  Unique-hex count unchanged from -52.
- **Still owed from before, unchanged:** icon wire (a1c8), sampler still throwaway (delete on
  palette-sign), lg1a half-two, voice-as-app-accent ruling.

---

## `-52` · ROUTE HUB colour-law surface + lg1a legibility — what is Builder's to check (change ZERO pixels)

- **The stop badge now reads `AppModel.routeOptimized` and renders two states** (see `StopRow.seqBadge`
  in `RouteHub.swift`). This is NOT new behaviour — `routeOptimized` is your existing `@Published`,
  set on `.done` and cleared by `unplan()`. I only render off it. If a transplant of the solve path
  changes when `routeOptimized` flips, the badge follows it for free; if it stops flipping, the rail
  freezes on provisional discs and that is a solve regression, not a paint bug.
- **The old inline disc is gone from `card`** — one `seqBadge` call replaces the `Text(letter) +
  fillRaised + stroke` block. A transplant that re-inlines the disc drops the solved/unsolved
  distinction and regresses lg1a.
- **Two role tokens, no new hue:** solved = `data`/`ink` (engine output), unsolved = `unknown`
  (nobody's-yet) + dashed ring on `surface2`. Verify against DesignSystem: still 36 unique hexes,
  zero `Color(hex:)` outside DesignSystem — this cut added none.
- **Still owed from before, unchanged:** icon wire (a1c8), and the sampler is still throwaway (delete
  on palette-sign). lg1a half-two (an "optimize" affordance), wf1a walk-blockers, and the
  voice-as-app-accent ruling are all flagged in README §Open — none cut this pass.

---

## `-45` · Denny 1 — what is Builder's to check

- **The permissions gate is view-local** (`answered`), published through `windowOverride` like
  vehicle setup — the face table's `.permissions` case returns nil now. When real prompts wire in:
  "On" fires the system prompt and records the answer; "Later" records without prompting.
- **The provider-disclosure ack lives in card 1's small print** — consent story intact per Anchor's
  note; don't delete it when wiring.
- **Shortcut minting is long-press-only on the chip strip.** Optional-only affordance by ruling;
  nothing required may join it there.
- **"TIME AT STOP" / "STAY" / "Not set" are copy renames only** — every internal name is still dwell.

---

## `-44` · the ear — what is Builder's to check

- **`AppModel.earState` is yours to write, and only yours** (the speech runtime). Designer never
  sets it except the .ok reset in `acceptRun` — that reset is the stickiness contract's other half:
  re-entry re-tries, you re-write if still down.
- **Delete your stopgap** (the injected sentence in the J.R. line) on transplant — the sticky line
  now renders from `earState.line` and your injection would double-speak.
- **The wake-word teach** renders only when ear==ok, no offer, presence idle. If the runtime can
  distinguish "listening right now" from "armed", that's a later refinement — the teach currently
  trusts .ok to mean the wake word works.
- **gaveUp is unknown-toned, not amber, on purpose:** a dead mic is a capability fact, not a
  stop-the-truck condition. If James wants it louder, that's a ruling, not a default.

---

## `-43` · ea3c — what is Builder's to check

- **The rule is now in the face table as law:** a finish face renders in proportion to what the task
  produced. When you wire real add flows (paste list, import, scan), their finish faces must follow
  the same conditional — count produced, then dress.
- **Checkmark glyphs were stripped from every plain exit** (Garage, pages, browse sheets). If a
  transplant face re-adds `icon: "checkmark"` to a non-producing Done, that's a regression against
  ea3c, not a style choice.

---

## `-42` · wsh1 — what is Builder's to check

- **`SheetShell` lost `onClose:` and gained `face: WindowFace?`.** Any transplant sheet still passing
  `onClose:` won't compile — that's on purpose; give it a finish face instead.
- **The root `TheWindow` opacity-gates on `app.sheet == nil && app.dayModal == nil`.** If a new
  presentation layer is added (fullScreenCover etc.), it must join that gate or two windows show.
- **Dismissal paths that survive:** scrim-tap (`ScrimTapDismiss`, unchanged), drag-down, and the
  window's finish press. The ✕ is gone everywhere — do not reintroduce it on new sheets.
- **Dwell §A moved onto the face** (dull + guard until total > 0). The old inline Done with
  `.allowsHitTesting` is deleted; if the transplant re-adds a bottom button inside dwell content,
  that's stale.
- **Run-finished:** the window carries Keep; discard is a content row; `parkRun()` on non-answer
  dismiss is unchanged and still the safety net.
- **AttributionPanel keeps a local `onClose`** — it is not a SheetShell and was already wsh1-shaped
  (no ✕, Done finishes, scrim leaves). Audited, left alone; the sweep now scopes the onClose ban to
  SheetShell call sites.

---

## `-41` · what is Builder's to check

- **`DS.MapArt` is two-mode now** — computed vars reading `OpsModeBox`, same as every token. If the
  transplant cached MapArt colours as `let`s, they'll freeze in one mode.
- **Your seven findings**: 1/2/3/6 fixed here, 5 was fixed in `-39`, 4 and 7 superseded by `-40`'s
  window — retest all seven against THIS shell, not -36.
- **`tuneSpotlight`** is session state with two writers (the blocker route sets it, the tile press
  clears it). If other gates start routing into Tune, set it there too or the pulse lies.
- **Inset law, learned the hard way**: content inside a safe-area inset must never carry
  `maxHeight: .infinity` — it eats the screen and can flip a GeometryReader's orientation test.
  Sim screenshot 89E02A71 is the receipt.

---

## `-40` · THE WINDOW — what is Builder's to check

- **`TheWindow` is mounted once, in RootView, via safeAreaInset — same law as WorldLayer.** Two
  permanent app-level fixtures now, one world behind, one window below. If either gets a second mount
  or moves inside the screen switch, the doctrine breaks silently.
- **`AppModel.windowFace` is the deterministic engine's face table.** `windowOverride` is the ONE
  door for view-local state (vehicle setup uses it; sheets will in phase 2). If you find a screen
  drawing its own bottom CTA, that is a regression against a founding directive.
- **`urgentCondition` has one legal writer: the condition table.** Nothing in the prototype writes it
  at all — it exists so the globe-up is wired to typed state from day one. The LLM never touches it.
- **Voice state moved to AppModel** (`presence`, `jrLine`, `advanceVoice`, `offerLine`). `JRWindow`
  the component is Previews-only now; `OrbControl` is the extracted press. If the transplant still
  mounts JRWindow on Drive, that is stale.
- **Sheets are phase 2, named:** the sheet layer presents above the root window, so the face component
  gets a second host in SheetShell. Until then sheet CTAs are unchanged.

---

## `-39` · what is Builder's to check

- **The travel matched-geometry system is GONE** — namespace, ids, pairing flag, occurrence suffixes,
  all of it. Third defect from one mechanism (6fab gap, 1bb8 phantom, e91c misorder) and the mechanism
  lost its seat. The lint worth adding: `matchedGeometryEffect` where either side of the pair renders
  from a FILTERED list — it will eventually pair against a removed counterpart and displace a row.
- **The tap-outside catcher was never broken — it was buried.** The rail's ScrollView was full-height
  regardless of content, eating every tap below two rows of results. It now hugs measured content
  (`railContentH`). If a future rail change makes it greedy again, tap-outside dies again with no
  console output — height is the thing to watch.
- **`-34`'s dwell "attention treatment" is superseded by d2a7**: unset driver facts prompt QUIET
  (unknown tone, neutral chip). Amber = warning, nothing else, ever. Applied to dwell (rows, card,
  tile, plan cell) and Drive's fuel/dwell prompts.
- **Q1 (forever button app-wide) is answered, not built** — two gating rulings for James inside
  `ANSWER-Q1-forever-button.md`. If both land yes, expect `ForeverButton` mounted in RootView plus a
  second host in SheetShell, one face source in AppModel.

---

## `-38` · continuity, and the sweep that backs it

- **`WorldLayer` must stay mounted exactly once, in `RootView`, outside the screen switch.** That is
  the whole continuity mechanism. If the transplant moves it inside a screen — or mounts a second one
  — the scene cut comes back and no screenshot will show you.
- **`camZoom` / `camBearing` / `drawProgress` are AppModel state on purpose.** They are the camera and
  the drawn line, and they have to outlive any one screen. `acceptRun()` and `leaveDrive()` are the
  only writers of `camZoom`; keep it that way or the transition forks.
- **Landscape:** `CockpitScreen` still draws its own `SchematicMap`, opaque, over the world layer. It
  works and it wastes a layer. When James rules on landscape, the cockpit should read the world too.
- **The sweep is comment-blind now** — it strips `//` and string literals before grepping, because the
  previous version flagged its own documentation. If you add a check, strip first.
- **Ten checks pass** (README has the table). None of them is a compile. Type inference, ViewBuilder
  arity and actor isolation are still yours — and the push-in has to be felt on device, which is the
  one claim I am not making.

---

## `-37` · cut-words directive — what is Builder's to check

- **`JRPresence.caption` no longer renders.** It is accessibility-only now. If anything in the
  transplant reads it as display copy, that is stale.
- **Status sentences are not allowed on drive-screen surfaces.** The rule is structural: words belong
  in the J.R. window. If the intelligence layer wants to say something, it goes through the window's
  line or a `JROffer` — not into a panel.
- **An unset driver fact renders "SET" only**, with the amber icon of the thing that is unset. WHICH
  fact is missing is the AI's line to say. Don't restore the long labels.
- The sweep beyond the drive screen is NOT done — see README §Scope for the candidate list I want a
  nod on before cutting, since several remaining sentences are doctrine-bearing.

---

## `-36` · drive-screen redesign — what is Builder's to check

- **`Vehicle.mpg` is new and nil by default.** Fuel spent does not exist without it *and* a driver-set
  fuel price. The vehicle-setup form has **no MPG field** — I did not add one (out of scope, and it is
  an onboarding change James should rule on). Until it exists, a real install shows SET MPG forever.
  That is honest, but it is a gap worth a ticket.
- **`Stop.sensedArrivalAt` vs `arrivedAt`** is the b6a9 doctrine in the model: sensed is a sensor fact,
  `arrivedAt` is the driver's claim, and `confirmArrival` backfills one from the other. `arrive(_:)` is
  retired — if the transplant still calls it, that is a path that records the tap instead of the
  arrival.
- **`JROffer` is the enforcement point for "offer everything, commit nothing."** Anything the AI wants
  to do goes through it, and the press is the only caller. If you find engine code that mutates route
  state from a proposal, that is the bug this ticket exists to prevent.
- **The drive clock's leg totals are fixtures** (`stubLegMinutes` 14, `stubLegMiles` 12.4,
  DELETE-ON-WIRE) and `driveStartedAt` is set on the screen's appear. Wire the leg from the solve and
  miles from the odometer; the arithmetic stays.

---

## `-36` · what is Builder's to check

- **6fab/1bb8 cause FOUND — the console-check request below is superseded.** Duplicate
  matched-geometry ids (two stops, one street, one `travel-<street>` id) rendered the twin displaced:
  James's "phantom fifth box" and the `-34` gap were the same defect. Fixed by occurrence-suffixed
  ids + positional letter badges. If you ever see a displaced row again, look for a NEW shared
  geometry id first.
- **EdgeTab's rest clock is now staged** (+5s dim start, 5s symmetric dim, +10s ID re-home + hide),
  one generation counter across all three stages. `idShown` is view-local; persist it as "hidden"
  — the stamp is a review affordance, and rest-state is invisible by design (…-1e2e).

---

## `-35` · sim-walk batch two — what is Builder's to check

- **6fab (route-list split) did not reproduce from code inspection** — one array, one ForEach, no
  grouping by entry method exists. On your next repro, watch the console for *"Multiple inserted
  views in matched geometry group"*: if it prints, the `travel-*` ids are the culprit and I'll
  re-key them. Off-screen adds no longer enter through the travel pairing at all (they land as
  `isNew`), which removes the most plausible mechanism in the meantime.
- **`Stop` grew `bizHours`/`isOpen`/`isNew` and LOST `hours`/`hasHoursOnFile`** — the row line is
  now computed (`statusLine`). Hours are never invented: nil renders "No hours on file". Seed hours
  ride §B places (DELETE-ON-WIRE); real provider hours land in `Place.hours` → stop at add time.
- **`pageReturn`** is session navigation state, one writer per entry point. If you add a new door
  into Places/Routes/Pay, set it or the back arrow lies.
- **The empty-state hub button** ("Add a stop") supersedes the old "empty renders no button" law —
  James's 7655 ruling. `face` still owns every populated state.

---

## `-34` · sim-walk batch — what is Builder's to check

- **`ScrimTapDismiss`** (Components.swift) hangs ONE `UITapGestureRecognizer` on the sheet's
  presentation `containerView` and fires only for touches outside `presentedView`. It routes through
  `hideSheet()` — the same close Done uses, one path. If the transplant swaps presentation stacks,
  this is the piece to re-verify on device.
- **The dwell heuristic is deleted, not moved** — see the superseded Q9 note below. `dwellMinutes`
  is now `Int?`: nil until every stop has a driver-set value. Anything downstream that summed dwell
  must accept "no total exists yet" as a state.
- **EdgeTab owns the ID re-home timer** (10s, generation-counted so a new touch or drag cancels).
  Tab and ID positions are view-local; persist both with driver preferences when wired.

---

## `-33` · the palette is now two-mode, and it is token-level only

**Nothing about this pass changes behaviour, layout, or wiring.** `DesignSystem.swift` is the whole
diff of substance: nine role tokens derived twice (Night Ops / Day Ops), everything else in the file a
named derivation of one of the nine. Screens changed only in which token name they call. If you are
mid-transplant on a screen, this will merge as a rename, not a rewrite.

**Three things that are yours to check:**

1. `OpsModeBox.shared` is a global read by the token layer so non-view code (`Prov.edge`,
   `HoursTone.color`) can resolve a colour. **`AppModel.opsMode` is its only writer** — that invariant
   is worth a lint rule on your side. Root repaint is forced with `.id(app.opsMode)`; if you move to a
   real environment-driven theme, that goes away.
2. **A stored `Color` cannot follow a mode swap.** `Stop.hoursColor` was one, and it is now
   `Stop.hoursTone: HoursTone` — the model stores the ROLE, the view resolves it. Any other colour you
   find living in data needs the same treatment. That is a real (if quiet) model change in this bundle.
3. `DS.MapArt` is the **one mode-invariant palette** in the skin, and deliberately so: real satellite
   tiles do not invert in daylight. Everything else swaps.

**Delete-on-wire is unaffected.** The §B seeds (`seededChips`, `seededPlaces`, `seededRecents`,
`seededVehicles`, `Fixtures.stops`) are still delete-on-wire and this pass did not touch them.

**J.R. copy is now a stated law**, not a style preference — see the comment block above `jrLines` in
`Drive.swift`. If the intelligence layer generates lines rather than filling templates, that law has to
move into the generator, and "is this watch actually running?" becomes a question the generator has to
be able to answer before it may print a `Watching:` line.

## `-22` · open items

**Blocks: still unruled, and the prototype currently does neither.** A block add/remove/clear does
**not** invalidate the solve here. Donor precedent says solver input (three sites), your
recommendation says solver input, and I agree — but you asked for a written line before wiring it
either way, so I've left it visibly undone rather than quietly picking. One line in
`addBlock`/`removeBlock` the moment it exists.

**C1 · 23 direct view mutations — deliberately not swept.** I'd be guessing at which ones matter. My
sweep now hard-fails on the four categories that do: a direct `calc` write outside the model, a view
writing any solver input (`targetMode`/`targetTime`/`targetSet`/`diamonds`/`truckCheckOn`/
`appliedCapabilities`), references to deleted symbols, and deprecated `onChange`. So the remainder is
cosmetic *by construction*. Send me the list of the ones you want intent-wrapped and I'll do them in
one pass.

**The dead-button phenotype.** If the donor's "Review & apply does nothing" turns out to be a silent
guard on the same path, then this prototype reproduced a production bug from first principles by
making the identical mistake. Worth checking `applyCapabilities`' donor equivalent for an early
`return` before you attribute it to something harder.

**~~`Fixtures.stops` still uses `dwell: 15` / `nil`.~~ SUPERSEDED `-34`:** dwell is never assumed
(ARCH-20260813T211200-f5a9). `defaultDwell` and the Q9 heuristic are DELETED — an engine may not
manufacture driver facts. `Stop.dwell` is nil until the driver sets it; every runtime creation site
ships `dwell: nil` — including, as of `-35`, fixture stop A (Builder's tenth-pass flag: a seeded walk
showed a value while the ticket said none should exist; the Previews now show the SET DWELL prompt,
which is the truth). If visit-history suggestions ever arrive, they render as a suggestion, never as
a filled-in value.

## Still carried, unresolved, from earlier bundles

- ~~**Voice-blue vs calculated-blue.**~~ **RULED `-33`.** Calculated becomes `data` app-wide; blue is
  reserved for J.R. and nothing else. Drive's ARRIVE / REMAIN / DONE HERE and Plan Preview's numbers
  now read `data`. Blue survives at exactly two addresses: `DS.Color.voice`, and the brand mark
  (`brandBlue`, logo only, mode-invariant, out of scope for the ticket).
- ~~**Green has no slot in the four-colour code.**~~ **RULED `-33`.** Green is `ds.truth` — a first-class
  role for anything the driver set, confirmed or lived. Driver provenance is expressible again
  (`Prov.driver` → `truth`), and it is still never used for a calculated value.
- **Provider violet now carries the OPEN badge — flagged for James's veto.** Google Places hours are
  Google's claim, not the driver's and not our engine's, so under the new law they read `provider`.
  This supersedes his earlier spoken "make it blue", because blue is now J.R.'s. If he wants OPEN back
  in a non-violet tone, the only doctrinally clean alternative is `truth` — and that would be a lie
  about where the fact came from. I have not softened it; it needs his word.
- **Leave-by is net-new engine work** (backward solve, punchlist 21). Priced as a feature, not paint —
  I've never treated it as free.
- **Satellite front page is unmeasured.** Tile cost on the most-visited screen. Measure before anything
  else gets built on top of it.
- **The static-arrow / rotating-world map is an open proposal, not a settled design.** I built it from a
  ticket without knowing continuous heading-up follow had already been rejected on device. If that
  rejection stands, the front page goes back to north-up-follow with a rotating marker.
- **Mapbox credit is rotated vertical** on the right edge. James's call, pre-publish; the terms may not
  permit it. Annotated at the site in `RouteHub.swift`.
- **Hazards pricing is incoherent either way** at ◆1 flag-only: WZDx can't carry a price surface, HERE
  incidents routes around. Whichever provider you pick, that row's copy or its price changes.
- **Paid picks appear to persist across runs** — nothing clears them on completion. You flagged it as
  possibly-a-bug; it's a money behaviour, so it shouldn't be settled by inference.

## Things I'd want from you when convenient

1. **The strict `canonicalWarning` order**, so the `Blocker` enum's declaration order stops being a
   flagged guess.
2. **The full blocker list** beyond the four rungs — I'll encode them with their priority.
3. **The overlay inventory** for the modal-taxonomy pass (full sheet / anchored popover / in-context
   layer). I want to map real surfaces, not the ones I happen to have built.
4. Whether James wants the **sheet count** reduced as part of that, or just the taxonomy made consistent.

## The HTML mirror — RETIRED 2026-08-13 (James's ruling, `-34`)

There was an HTML mirror (`JRI Mirror.dc.html`) so James could click the design without a sim. As of
`-34` it is retired: frozen at `-33`, no longer updated, never a source. The Swift is the spec and the
only design of record.

---

## `-46` · pressure-test pass over `-45` — what is Builder's to check

- Two changes only: the run-summary string (Model `endRun()`, "… at stops" — the word "dwell" no
  longer reaches the Run finished card) and one preview label. If your -45 transplant is mid-flight,
  it is these two lines, not a re-transplant.
- String-check addition for your ruled-copy suite: **"dwell" must not appear in any driver-facing
  string.** Comments and symbol names are exempt (ruled: copy, not model). `-45` failed this on
  exactly one string; `-46` passes.
- HAZARD: `uploads/DESIGNER/` mixes `-38`-era plain-named files with `-45` hash-named files.
  Do not lift source from there; this folder is the bundle.

---

## `-47` · answers to your -45 pressure test — what is Builder's to check

- **F1 (the gate):** fix is the owner-keyed override (Model: `publishOverride/clearOverride`).
  Check: fresh onboarding, default Box truck untouched → "Save vehicle" face present. Also check the
  reverse order (fast back-and-forth Garage→Permissions→Garage) — no stale clear should survive.
- **F2:** hold ON a chip must open "Save this as a shortcut" and must NOT add the chip; a plain tap
  must still add. The tap/hold race is the whole test. Sim synthetic touches were your caveat —
  device walk decides.
- **F6 is a visual generation change:** `.solid` renders data-fill neutral everywhere now. If a
  transplant diff shows green disappearing from Continue/Done faces, that is the intent, not drift.
  String-check suggestion: `state: .ready` should co-occur only with driver-commit actions.
- **F8(c):** the anchors now carry `WIRE: DELETE-ON-WIRE` — add them to the transplant grep.
- Your ruled-copy suite still holds — no driver-facing string changed this bundle except
  "Calculating route… / Optimizing for best outcome" → "Working out your route" (F3, one-phrasing)
  and the conditional "On your device" subline.
- RELAYED from Designer -46 (folded in): run-summary string "… dwell" → "… at stops"
  (Model `endRun()`); preview label "New quick-add chip" → "Save this as a shortcut".

---

## `-48` · fcvh (bottom dead band) — what is Builder's to check

- Two files: `Window.swift` (TheWindow gains `bottomInset`; background drops `.ignoresSafeArea`,
  adds `.padding(.bottom, bottomInset)`) and `App.swift` (RootView body wrapped in GeometryReader;
  window mounted with `proxy.safeAreaInsets.bottom`).
- The value MUST come from the ROOT GeometryReader, not from inside TheWindow — inside the
  safeAreaInset closure the bottom inset reads ~0, which is the whole reason the band existed.
- Check on a home-indicator device (17 Pro Max) AND on a Touch-ID/home-button frame (inset ~0):
  the second should look identical to before, no negative padding, no double gap.
- Check both window lives: life one (button) on every screen, life two (drive companion) — both sit
  in the same padded frame, so both should be flush.
- `fcvh-geometry-illustration.html` in the bundle is a DIAGRAM for James, not a capture. Ignore for
  transplant; it ships only so James can see the intent. Delete on transplant if you prefer.
- Acceptance screencap is yours — I can't run the sim from this desk.

---

## `-49` · Anchor's 3 device tickets — what is Builder's to check

- **k7f2 (blocker):** RouteHub search field only. Verify keyboard retracts via (1) return key,
  (2) the keyboard-down button, (3) dragging the list; and that AFTER retraction the chips, RECENT
  list, tap-outside catcher and window "Close" are all live. Confirm you can't reach a state with
  the keyboard up and no way out. Closes the sim-walk tap-outside ticket too.
- **m3q9:** the -48 fix (shared window owns the bottom edge). Check on a home-indicator device AND a
  home-button frame (inset ~0 → no-op).
- **a1c8:** wire the icon. AppIcon-1024.png is in the bundle root (1024², no alpha, square). Add the
  asset catalog + `appIcon: .asset(...)` and drop the `.placeholder(icon:.location)` stopgap from
  Package.swift. If you want dark/tinted variants I'll cut them — the single opaque tile is legible
  on both home-screen modes as-is.
- All three acceptances are device captures — mine to hand you the art and the code, yours to shoot.

---

## `-51` · Color Law v2 + sampler — what is Builder's to check (change ZERO pixels)

- **Palette:** whole swing is inside DesignSystem.swift. Old surface names (screen/sheet/bgLift/
  inset/surfaceDeep/chip/chip2/disabled/fillRaised) are now ALIASES onto surface1/2/3 — no call site
  changed. Do NOT rename call sites; that's a later pass. Verify: 36 unique hexes in DesignSystem,
  zero `Color(hex:)` outside it, no blue except brandBlue.
- **New file:** ColorSampler.swift, and a Garage dev row + `Screen.sampler` + its window face + the
  App.swift screen switch case. All Designer/pixels. It is throwaway — DELETE the file, the enum
  case, the Garage row, the two switch cases when James signs the palette (I'll cut that pass).
- Sampler must show zero hex literals of its own (acceptance #1) — it computes hex/ratio from the
  live token via UIColor. If a lint flags UIColor(Color) in a pure-GUI file, that's the measurement,
  not a colour source.
- Nothing here touches behavior. The mode toggle writes AppModel.opsMode, which was already the only
  writer of OpsModeBox.
- Icon (a1c8) still owed as a wire on your side — AppIcon-1024.png rides in the bundle root.
