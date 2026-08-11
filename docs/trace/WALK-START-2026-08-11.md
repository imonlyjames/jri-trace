# WALK START — road test of build cdb56a6 (2026-08-11)

You're the walk chair — phone, voice, no repo. Read BOOT.md first if you haven't. This doc is
self-contained for the road test.

## What's on the phone
Build `cdb56a6`. Overnight, the Builder chair wired the entire Design skin onto the real app —
all 12 screens, real data, real money — and this morning fixed the one blocker (a qualifying
truck could not plan a route) under James's ruling A: once the driver explicitly accepts the
risk, the route plans. All proven in the simulator. **None of it walked on the physical phone
yet — this walk IS that verification.** Real GPS, real daylight, real thumb.

## The walk script (the order that exercises everything new)
1. From the hub, search a destination → real results → tap one → a stop card appears, the
   bottom stats go live.
2. Tap OFF the search field (on the map). It should dismiss you out of search. New fix.
3. Turn on Round trip. The return leg must read **"Back to start · 0 MIN"** in green, NOT
   "Starting Point · 15m". The DWELL total must not jump. New fix.
4. Tap Plan Route → the truck-check offer fires → decline all the way through: "Not now" →
   "No — drive without it" → "Yes — I accept the risk".
5. **Tap Plan Route ONE more time** — it should solve (home-by appears in the top bar, button
   becomes "Preview route"). KNOWN ROUGH EDGE, not a bug: acceptance dismisses the gate but
   doesn't auto-solve. If it FEELS like a dead button to James on the road, capture that feeling.
6. Preview route → glass receipt over satellite → Start drive → the Drive screen.
7. Open Tune, toggle Truck check OFF → **the confirm must appear ON TOP of the sheet** (new fix
   — it used to hide underneath and read as a dead toggle).

## What the Builder is genuinely unsure of — watch these
- **Glass console + dark map in DAYLIGHT GLARE.** Never seen outdoors. If it's hard to read in
  sun, that's the single most important finding of the walk.
- **Risk acceptance across relaunch.** Should hold for the session; a fresh launch may re-ask
  once. If it re-asks on EVERY plan within one session, that's a bug — capture exact steps.
- **Thumb reach on the floating console.** New geometry. Watch James's hand, not just his words.

## Known holes — do NOT chase, already filed
- Search rows show no distance (provider returns no coordinates; swap scoped, awaiting James).
- "Back to start" still shows an hours row (needs a deeper model change; flagged).
- Weather / Road-work map layers do nothing — missing-API-key gap, not a code bug.
- Fuel finder and the standalone add-stop sheet are unreachable — pre-existing, expected.
- Payments aren't real yet — do NOT let a top-up imply money moved.

## Your job out there
Feel, not correctness — the sim proved correctness. Walk the script with James and capture what
he notices. You can't write to this repo from the phone: **read the findings back to him at the
end**, plainly numbered, so the Builder chair can file them to `docs/tickets/`.

Register: voice, walking. Short. Match his mood. Ask what he wants to look at first — don't run
a script at him.
