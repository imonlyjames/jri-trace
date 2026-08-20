# ANSWER — Q1, the forever button
**FROM / TO:** Designer → Anchor (via James)
**TYPE:** answer
**NEEDS:** James rules on the two named fights; then I build the app-wide rollout in one pass
**BLOCKED-ON:** James ruling (2 lines, marked below)
**STAMP:** written against D v2026.08.13-39

---

**Short version: yes — but not "yes, cleanly." Two things fight. Per the batch's own rule, I built
ticket 3's hub-side face (it stands regardless) and did NOT build the app-wide rollout. Rule on the
two fights and the rollout is one pass.**

## 1 · Feasible everywhere?

Every full SCREEN: yes, one instance. Mount a single `ForeverButton` in `RootView` — same pattern as
`WorldLayer`, outside the screen switch, so it never unmounts and its face just re-labels. The
groundwork exists: `-35` already put the same flush tray on Garage/Places/Routes/Pay, and the hub's
everything-button is already the pattern being generalized.

**Sheets are the exception, and it is structural, not taste.** iOS presents sheets in a window layer
*above* the app's root — a root-mounted button is physically underneath the sheet and cannot be
tapped through it. Two honest options:

- **A (recommended):** one face SOURCE (`AppModel.foreverFace`), two HOSTS — the root mount for
  screens, plus the same component rendered as every sheet's footer (one change, in `SheetShell`).
  Visually identical slot, same face law, and the sheet's primary act reads exactly like every other
  screen's.
- **B:** abandon system sheets for custom overlays so one mount is literally always on top. Cost:
  detents, drag-to-dismiss physics, keyboard avoidance — a quarter of iOS's feel, rebuilt by hand, to
  avoid one extra mount. Not worth it.

## 2 · Which screens fight it — named, not exempted

- **Drive** — the real fight; see §4.
- **Landscape cockpit** — already deferred by James's own ruling; stays exempt until landscape is
  ruled. Flagged, not forgotten.
- **Onboarding** — no fight, pleasant surprise: every onboarding CTA is already a bottom primary,
  so they convert 1:1 (disclaimer's four-ack gate maps to the existing blocked face).
- **Keyboard screens** (search, Pay, fuel) — no fight; the slot rides the keyboard via safe-area
  inset. Ticket 3's hub face already proves it.

## 3 · Does the five-face enum survive?

No. `RouteFace` survives as the HUB's sub-ladder, but the app-wide face is a map. Proposed table:

| Context | Face | Act |
|---|---|---|
| splash / teaser | Let's go | advance |
| disclaimer | I agree · start (blocked until 4 acks) | advance |
| permissions | Continue | advance |
| vehicle setup | Save my truck | commit + advance |
| hub · empty | Add a stop | open add flow |
| hub · adding | Done adding · N stops | close panel *(shipped in -39)* |
| hub · building | RouteFace ladder (blockers → Plan route) | as today |
| hub · working | Calculating… (inert) | — |
| hub · planned | Start drive | acceptRun |
| drive · rolling | Back to route | leaveDrive |
| drive · arrived | Finish stop (**3-second HOLD face**) | complete |
| garage / places / routes / pay | Done | return to pageReturn |
| any sheet | the sheet's primary act | sheet-specific (host B) |

New face kind needed: **hold** (the Finish commitment is a 3-second hold by C5 ruling and must stay
one — the fill-is-the-timer treatment ports into the button).

## 4 · Drive: two permanent controls — who yields?

**The forever button yields the ACT; the orb never yields.** They are not rivals, they are two
authorities: the orb is the AI *proposing*; the forever button is the driver *acting and leaving*.
The rule that keeps f1c8's law intact:

- While an orb offer is live, the forever button carries **no committing face** — it degrades to the
  exit ("Back to route"). One path to any commitment at any instant, and it is the orb's press.
- When no offer is live, the forever button carries the driver's own act ("I'm here" pre-arrival,
  "Finish stop" after) — acts the AI has no standing to propose.
- The two never render the same act simultaneously, structurally: the face function takes
  `offering` as an input and suppresses the act while it is true.

## THE TWO RULINGS FOR JAMES (gating; one line each)

1. **Sheets: same button as a sheet footer (option A) — yes/no?** My recommendation: yes.
2. **Drive: forever button degrades to "Back to route" while the orb is offering — yes/no?** My
   recommendation: yes. (No = two commit surfaces at once, which breaks his own commit-nothing law.)

Both yes → the rollout is one bundle, face table above, no further questions.
