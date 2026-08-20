//
//  Model.swift
//  JRI Skin
//
//  The fake-wired app model. This is a SKIN pass, not a logic pass — no engine, no routing, no
//  persistence, no network. `AppModel` holds deterministic fixtures and just enough state transitions
//  that James can tap through the app as if it were live.
//
//  ── PLACEMENT DOCTRINE (2026-08-12, James via Anchor) — read this before adding any surface ───────
//
//  ANY DATA UNIQUE TO THE DRIVER LIVES IN THE GARAGE — even if every other driver sets their own
//  version of it. That makes it identity/ownership, not shared route state.
//
//    • GARAGE (yours):      Block time, fuel price, vehicle profile, pay rate — things that are *you*.
//    • FRONT PAGE (today):  Stops and Dwell can't belong to a person; they're just a count and a time
//                           for today's run. Target's Leave-by / Done-by are today's route
//                           CONSTRAINTS, not identity, so they stay on the front page.
//
//  The front page stays pure route setup. The Garage holds personal/identity data. When a future
//  "where does this live?" question comes up, answer it with this rule rather than a new ruling.
//

import SwiftUI
import CoreLocation   // WIRED v1: real coordinates on stops, real GPS fix into the solve

// MARK: - screen flow (mirrors CDScreen / CDRootView's switch)

enum Screen: String, CaseIterable, Identifiable {
    case splash, teaser, disclaimer, permissions, vehicleSetup
    case route, garage, routes, places, pay, reminders, drive, cockpit
    case sampler   // -51 · Color Law v2 sampler harness (dev-only, throwaway; deleted at palette signoff)
    var id: String { rawValue }

    /// COGNITIVE-LOAD DOCTRINE law 5 (2026-08-12): the wordmark and the placeholder logo are OFF every
    /// in-app screen. Brand is introduced on the way IN (splash / teaser) and after that is carried by
    /// COLOUR ALONE. There is no persistent brand bar anymore — a logo shouting on every screen is
    /// exactly the non-cognitive clutter law 1 forbids. Kept as a named property so the REASON survives
    /// the deletion instead of the concept quietly vanishing.
    var showsBrandChrome: Bool { false }
}

enum Sheet: String, Identifiable {
    case add, tune, store, customize, fuelFinder, vehicle, backup, calSync, block, mintChip, runComplete, dwell, mindInfo
    var id: String { rawValue }
}
/// CONSOLIDATE (2026-08-12): TARGET replaces Block on the front page; Block moved to the Garage as a
/// full sheet (many entries + recurrence), so it is no longer a day-modal.
// Dwell left the day-modals for its own sheet (ARCH-20260813T211200-f5a9) — per-stop entry needs a
// stop context a centered pop-up never had.
enum DayModal: String, Identifiable { case target, fuel, lateThreshold; var id: String { rawValue } }
enum CalcState { case idle, working, done }

/// Target's two time anchors — both are route constraints for today's run.
enum TargetMode: String, CaseIterable {
    /// Anchors the START. The route solves FORWARD from it.
    case leaveBy
    /// Anchors the FINISH, pinned to the LAST stop. The route solves BACKWARD so the final stop
    /// completes at this time.
    case doneBy
    /// Copy discipline: "Done by", never "Arrive by" — on a multi-stop route "arrive by" is ambiguous
    /// (arrive by *which* stop?). "Done by" is when the driver needs to be finished.
    var label: String { self == .leaveBy ? "Leave by" : "Done by" }
    var eyebrow: String { self == .leaveBy ? "LEAVE BY" : "DONE BY" }
    var explain: String {
        self == .leaveBy
            ? "Anchors your start. The route solves forward from this time."
            : "Pinned to your last stop. The route solves backward so the final stop finishes then."
    }
}

/// THE EVERYTHING-BUTTON'S FACES.
///
/// A DETERMINISTIC LOGIC TREE — if-this-then-that, not the intelligence layer.
///
/// LOGIC: stops.isEmpty → `face` is nil and NO action button is rendered at all. The console is the
///        floor. The old "Plan route / Add a stop to begin" dull button was dead furniture: it couldn't
///        be tapped and taught nothing the em-dashes on the tiles don't already say.
enum RouteFace {
    /// GREEN — go. The driver's own confirmed truth.
    case ready
    /// AMBER — attention, and only ever attention. Tap opens that blocker's fix.
    case blocked(Blocker)
    /// NEUTRAL — solving. Display-only.
    case working
    /// GREEN — the route is solved; this is State 2's commit.
    case planned
}

/// MODEL-LAYER COPY ENFORCEMENT (§3b, 2026-08-12). "Home by" and "Arrive by" are not representable in
/// this app. A view cannot type a finish-anchor string — it can only ask this enum for one, and the only
/// finish word this enum knows is DONE BY. Same technique as `TargetMode`, for the same reason: the
/// killed string came back twice by being typeable at the view layer.
///
/// "Home by" is wrong because the last stop is not necessarily home. "Arrive by" is wrong because on a
/// multi-stop route it is ambiguous — arrive by *which* stop?
enum RouteAnchor {
    case leaveAt(String)
    case doneBy(String)
    case unplanned

    var text: String {
        switch self {
        case .leaveAt(let t): return "LEAVE \(t)"
        case .doneBy(let t):  return "DONE BY \(t)"
        case .unplanned:      return "PLAN TO SEE FINISH"
        }
    }
    /// The label alone, for split label/value layouts (Drive's cards). Still no "Home by" to be had.
    var label: String {
        switch self {
        case .leaveAt:   return "LEAVE"
        case .doneBy:    return "DONE BY"
        case .unplanned: return "PLAN TO SEE FINISH"
        }
    }
    var time: String? {
        switch self {
        case .leaveAt(let t), .doneBy(let t): return t
        case .unplanned: return nil
        }
    }
    /// The long clock a big numeral wants — "4:42p" → "4:42 PM".
    var timeLong: String? {
        guard let t = time else { return nil }
        if t.hasSuffix("p") { return String(t.dropLast()) + " PM" }
        if t.hasSuffix("a") { return String(t.dropLast()) + " AM" }
        return t
    }
    var isKnown: Bool { if case .unplanned = self { return false }; return true }
}

/// The conditions that can block a plan — the REAL ladder from `canonicalWarning` (Q12), not my
/// earlier invention. ARCH-002: exactly one canonical warning renders at a time.
///
/// LOGIC: declaration order is this prototype's precedence. Builder has the strict order in the
///        `canonicalWarning` computation and will extract it on request — do not treat this as ruled.
enum Blocker: Identifiable, CaseIterable {
    case noFix, nothingToRoute, truckAwareUnprocured, walletGate
    var id: String {
        switch self {
        case .noFix:                return "noFix"
        case .nothingToRoute:       return "nothingToRoute"
        case .truckAwareUnprocured: return "truckAwareUnprocured"
        case .walletGate:           return "walletGate"
        }
    }
    var title: String {
        switch self {
        case .noFix:                return "Waiting for GPS"
        case .nothingToRoute:       return "Nothing to route yet"
        case .truckAwareUnprocured: return "Truck check required"
        case .walletGate:           return "Not enough RouteFuel"
        }
    }
    /// The single blocker line the button says on its own face.
    var line: String {
        switch self {
        case .noFix:                return "We can't see where you are yet"
        case .nothingToRoute:       return "Add a stop or a finish to plan"
        case .truckAwareUnprocured: return "This vehicle needs it before we can plan"
        case .walletGate:           return "Top up to apply what you picked"
        }
    }
}

// MARK: - fixtures

/// A vehicle in the Garage. `isTruck` is the only field that changes how the app behaves — it decides
/// whether truck-aware routing is required, which decides whether the everything-button is blocked.
struct Vehicle: Identifiable {
    let id = UUID()
    var name: String
    var icon: String
    var isTruck: Bool
    var detail: String
    /// Miles per gallon — DRIVER-SUPPLIED. nil is the honest default: without it, fuel spent does not
    /// exist and the drive header says so. Never inferred from vehicle class.
    // WIRE: ← vehicle setup. The setup form has no MPG field yet — flagged for James, not invented.
    var mpg: Double? = nil

    // ── RIG DIMENSIONS (WIRED, fixed for real 2026-08-16) ─────────────────────────────────────────
    // DRIVER-SUPPLIED, same law as mpg above: nil is the honest default, never inferred from isTruck
    // or the vehicle name. `VehicleSetupScreen.dimensions` (Onboarding.swift) IS the capture surface
    // — it already existed in -79 and dialed real numbers into session state (vHeightFt etc.), but
    // `selectOrAdd` only ever received a formatted `detail` STRING, so these fields stayed nil on
    // every vehicle regardless of what the driver entered. Fixed at `selectOrAdd`'s call site
    // (Onboarding.swift) and inside it (Model.swift) — see the fix note on `selectOrAdd` below.
    // HereRouting.swift already read these and would send them the moment they were real; that half
    // was correct the whole time.
    var heightInches: Double? = nil
    var weightLb: Double? = nil
    var lengthFt: Double? = nil
    var axles: Int? = nil
}

/// A run the driver finished and chose to keep. The saved-routes screen used to list fixtures that
/// nothing in the app could produce; a completed run is what produces one.
struct SavedRoute: Identifiable {
    let id = UUID()
    var name: String
    var stopCount: Int
    var finishedAt: Date
    var summary: String
}

/// Q6 — mirrors `CDStop.kind`. Whether hours are even a concept for this place.
enum StopKind { case business, residential, area, openAccess, unknown }

struct Stop: Identifiable {
    let id = UUID()
    var letter: String
    var name: String
    var street: String
    var city: String = ""
    /// Drives whether hours are even a concept for this stop.
    var kind: StopKind = .business
    /// That day's business hours ("8:00a–5:00p"); nil = no hours on file. NEVER invented — provider
    /// or §B seed data only (ARCH-20260813T215258-85bc).
    var bizHours: String?
    var isOpen: Bool = true
    /// Google's own dial-ready number, when it has one. nil = no phone on file — never invented (§11).
    var phone: String? = nil
    var hoursTone: HoursTone
    var source: String
    var baseProv: Prov
    var dwell: Int?
    /// REAL COORDINATES (WIRED v1). Set from Google Places Details at add time. nil = this stop has no
    /// geocode and CANNOT be routed through or measured against — never a fabricated position (§11).
    var lat: Double? = nil
    var lon: Double? = nil
    var coordinate: CLLocationCoordinate2D? {
        guard let lat, let lon else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }
    var located: Bool = true
    /// C5 · ARRIVE ≠ COMPLETE (§10.6/10.7, D7/D8). Two separate facts, deliberately not one:
    /// `arrivedAt` records PRESENCE and starts the dwell clock — it does not finish the stop.
    /// `completedAt` is a separate deliberate act. Collapsing them designs away a safety ruling.
    var arrivedAt: Date? = nil
    var completedAt: Date? = nil
    /// SENSED, not confirmed (ARCH-20260813T234504-b6a9). The geofence observing the truck inside the
    /// arrival radius is a FACT; it is not a commitment and never becomes one on its own. J.R. may
    /// narrate it ("stopped here 12 minutes"); only the driver's press writes `arrivedAt`, and that
    /// press may BACKFILL from here — the driver confirms, the sensors remember.
    var sensedArrivalAt: Date? = nil
    var isArrived: Bool { arrivedAt != nil && completedAt == nil }
    var isComplete: Bool { completedAt != nil }
    /// Set when this stop came from a quick-add chip. It is what lets the chip animate back to its EXACT
    /// original slot on removal — the stop knows which chip it owes itself to.
    var chipID: UUID? = nil

    /// JUST-ADDED (ARCH-20260813T215256-437b): set when the stop arrived from any screen other than
    /// the route list itself, so the driver can tell what's new on return. Dim + a NEW tag — never
    /// colour alone. Cleared on tap, or once the list has been on screen a beat.
    var isNew: Bool = false
    /// The row's status line (ARCH-20260813T215258-85bc): verdict | date | that day's hours — the
    /// fact, not just the verdict. "No hours on file" stays exactly that; hours are never invented.
    var statusLine: String {
        guard let h = bizHours else { return "No hours on file" }
        return "\(isOpen ? "Open" : "Closed") | \(Stop.todayStr) | \(h)"
    }
    /// "Aug 13" — computed at render, so the date is never stale.
    static var todayStr: String { Date().formatted(.dateTime.month(.abbreviated).day()) }

    /// FIXED (James, real-world test 2026-08-17): the honest last-resort fallback for a screen that
    /// requires a current stop when genuinely none exists (should be unreachable — Drive/Sheets/the
    /// finish-hold all gate on a real stop existing first — but a fallback must still exist for the
    /// type system). Replaces `Fixtures.stops[0]`, which fabricated a real-sounding fake business
    /// ("Sanctuary Warehouse") — banned now: nothing wired may inject fixture data, ever, full stop.
    /// This reads as unmistakably empty instead.
    static let none = Stop(letter: "–", name: "No stop selected", street: "",
                           bizHours: nil, hoursTone: .unknown, source: "NONE", baseProv: .system, dwell: nil)
}

/// A quick-add chip. IDENTITY DATA, owned by the Garage per the placement doctrine — the front page only
/// renders them. Home / Work / Grocery are NOT system defaults: they are the driver's own saved places,
/// with the driver's own icon and label.
struct Chip: Identifiable {
    let id = UUID()
    var icon: String
    var name: String
    var addr: String
}

struct Place: Identifiable {
    let id = UUID(); var name: String; var addr: String
    /// Provider-sourced business hours, when they exist. §B seeds carry them (DELETE-ON-WIRE); a
    /// place saved from the web tier starts nil until real provider hours arrive.
    var hours: String? = nil
}
/// Personal reserved time — the driver's own "me time" inserted around the route (daily prayer, a
/// standing appointment). Lives in the GARAGE per the placement doctrine: it is identity, not route
/// state. Entered as a start-and-finish clock (A to B), never a minute spinner.
struct BlockEntry: Identifiable {
    let id = UUID()
    var label: String
    var start: Date
    var end: Date
    var repeatsDaily: Bool
    var range: String { "\(AppModel.clock(start)) – \(AppModel.clock(end))" }
}
struct Recent: Identifiable {
    let id = UUID(); var title: String; var sub: String
    /// HOW FAR AWAY, straight-line, when the provider ranking knew it. The driver picked JFK
    /// INTERNATIONAL AIRPORT (New York) out of a San Francisco search once because nothing on the
    /// row said how far it was — Text Search treats radius as a bias, not a fence, so distant
    /// results are legal and pickable. Distance is the honest discriminator, and it doubles as the
    /// answer to same-name confusion ("McDonald's · 2 mi" vs "McDonald's · 14 mi").
    /// nil = genuinely unknown ⇒ the row shows nothing (§11: never a guessed distance).
    var metres: Double? = nil
}

struct Confirm: Identifiable {
    let id = UUID()
    var title: String
    var body: String
    var confirmLabel: String
    var cancelLabel: String?
    var glyph: String = "trash"
    var destructive: Bool = true
    var action: () -> Void
    /// Declining must be able to REVERT the caller's state, not just close the dialog. Nothing uses it
    /// since the purchase path lost its modal, but it stays: it's the property that stops a future
    /// confirm from leaving half-armed residue behind a decline.
    var onCancel: (() -> Void)? = nil
}

// MARK: - AppModel

final class AppModel: ObservableObject {
    // navigation
    // SESSION ONLY — navigation.
    @Published var screen: Screen = .splash
    // SESSION ONLY — navigation.
    @Published var sheet: Sheet?
    // SESSION ONLY — navigation.
    @Published var dayModal: DayModal?
    // SESSION ONLY — navigation.
    @Published var confirm: Confirm?
    // SESSION ONLY — a per-drive preference.
    @Published var nightWatch = false
    // OPS MODE — RETIRED (ORDER-20260819T0810-MONO). Day Ops is deleted; JRI has one colour schema
    // (Night) and no mode. The `opsMode` published property, its OpsModeBox write and its persistence
    // are gone. `nightWatch` above is unrelated — it is the per-drive dimming overlay, not a palette.
    /// True only while `restore()` is loading persisted state into these properties — every didSet
    /// below checks this so loading never immediately re-writes what it just read (harmless, but
    /// wasteful, and the wrong order to reason about). NOT @Published — purely a load-time guard.
    private var isRestoring = false

    /// THE RESTORE IS PART OF BEING BORN (BUG fix, James 2026-08-18: "every time I launch the app,
    /// it asks me the same questions over and over again"). This used to be called from App.swift as
    /// `_app.wrappedValue.restore()`. That reaches into a @StateObject before SwiftUI has installed
    /// it, so it restored a throwaway instance that SwiftUI then discarded and replaced with a fresh,
    /// UNRESTORED one — the driver's completed onboarding, rig, and rolodex were read off disk and
    /// dropped on the floor every single cold start. Restoring in init means the model cannot exist
    /// in an unrestored state at all, so there is no ordering left to get wrong.
    init() {
        restore()
    }

    /// WIRED (James, 2026-08-17): bring back what the driver already told us. Absent key ⇒ absent
    /// value ⇒ the app behaves exactly as a genuine first run — never a fixture, never a guess.
    /// Called once, from `init()`, so the first screen renders from restored state.
    func restore() {
        isRestoring = true
        defer { isRestoring = false }

        disc = Persist.discAcks
        // OPS MODE restore removed (ORDER-MONO): one palette, nothing to load.

        vehicles = Persist.vehicles.map { sv in
            Vehicle(name: sv.name, icon: sv.icon, isTruck: sv.isTruck, detail: sv.detail, mpg: sv.mpg,
                   heightInches: sv.heightInches, weightLb: sv.weightLb, lengthFt: sv.lengthFt, axles: sv.axles)
        }
        activeVehicle = min(Persist.activeVehicle, max(0, vehicles.count - 1))
        vehicleSet = Persist.vehicleSet

        // WIRE · the money rails restore BEFORE anything reads them, inside `isRestoring` so the
        // didSets above do not write the loaded values straight back.
        diamonds = Persist.diamonds
        appliedCapabilities = Set(Persist.capabilitiesApplied)

        places = Persist.places.map { Place(name: $0.name, addr: $0.addr, hours: $0.hours) }
        recents = Persist.recents.map { Recent(title: $0.title, sub: $0.sub) }
        chips = Persist.chips.map { Chip(icon: $0.icon, name: $0.name, addr: $0.addr) }

        // A genuinely completed onboarding (vehicle actually saved) skips the gate chain on this and
        // every future launch. Never inferred any other way — see VehicleSetupScreen's save action,
        // the ONE place isOnboarded is written true.
        if Persist.isOnboarded { screen = .route }
        JRFlightRecorder.log("boot.gate", "onboarded=\(Persist.isOnboarded) screen=\(screen)")
    }
    // SESSION ONLY — navigation.
    @Published var attribution = false
    /// ENTRY OWNS THE EXIT (BUG-20260813T215252-7787): a full page returns to wherever the driver
    /// actually came from — never to the page's slot in some menu hierarchy.
    // SESSION ONLY — navigation.
    @Published var pageReturn: Screen = .garage
    /// THE WINDOW (ARCH-20260814T010500-wndw). App-level because the window is app-level: one face
    /// source, one reserve. Screens with view-local state publish an override; everything else is the
    /// deterministic face table in Window.swift.
    // SESSION ONLY — the window.
    @Published var windowOverride: WindowFace?
    /// -47 · Builder P1: the override CLEAR is OWNER-KEYED. On a screen switch SwiftUI runs the
    /// incoming view's onAppear BEFORE the outgoing view's onDisappear, so a bare
    /// `windowOverride = nil` in onDisappear destroys the face the next screen just published
    /// (vehicle setup rendered NO act on the default pick). A screen may only clear what it owns.
    var windowOverrideOwner: String?
    func publishOverride(_ face: WindowFace, from owner: String) {
        windowOverrideOwner = owner; windowOverride = face
    }
    func clearOverride(from owner: String) {
        if windowOverrideOwner == owner { windowOverride = nil; windowOverrideOwner = nil }
    }
    /// -47 · Builder F4: where Permissions returns AFTER onboarding (Garage sets it). nil = the
    /// onboarding flow itself, which continues to vehicle setup. Entry owns the exit (…-7787).
    // SESSION ONLY — navigation.
    @Published var permissionsReturn: Screen? = nil
    /// The add-stops panel — model state now, because the window's face reads it.
    // SESSION ONLY — navigation.
    @Published var addingStops = false
    /// The companion's voice. Lives here because the companion is the app-level window, not a screen.
    // SESSION ONLY — voice state.
    @Published var presence: JRPresence = .idle
    // SESSION ONLY — the current line. Templates only; values are engine output (JR-NARRATION-SPEC).
    @Published var jrLine = "Next stop Harbor Freight #241. Arrive 9:32a. 12.4 mi out."
    /// Finding 6 (The17Pro): the truck-check gate routed to Tune correctly and then abandoned the
    /// driver — "I don't know why I'm in this screen." The gate now names the tile it came for; Tune
    /// pulses that tile on arrival. Attention used honestly: this IS the thing needing the driver.
    // SESSION ONLY — cleared when Tune closes or the tile is pressed.
    @Published var tuneSpotlight: String?

    /// EMOTION LAW: the globe-up trigger. Deterministic — driven ONLY by conditions that earn
    /// `attention`/`critical` tokens, never by the LLM (it composes; it never considers).
    /// WIRED (Builder, 2026-08-17, urgentCondition ticket): computed, not stored — same pattern as
    /// `face`/`vehicle`/`isTruck` elsewhere in this file, so it's always the CURRENT truth rather than
    /// something that can go stale from a missed write site. Two real, already-computed sources, both
    /// genuinely "the condition table" this comment always meant:
    ///   · `firstBlocker != nil` — an active blocker IS an attention-level "needs a decision" fact
    ///     (§9D truck-aware-unprocured, no-fix, nothing-to-route — the exact ladder the app already
    ///     computes and shows amber for elsewhere).
    ///   · `!routeNoticeCodes.isEmpty` — a real HERE-reported route restriction/notice. Provider
    ///     severity isn't surfaced to this layer yet (HereRouting.swift maps it internally but only
    ///     the bare codes reach AppModel) — ANY real notice pulses for now rather than risk silently
    ///     under-reacting to one this layer can't yet tell apart. Surfacing real severity here is a
    ///     clean next step, not invented today.
    /// No stored property, no write site to forget, no session-only staleness.
    var urgentCondition: Bool { firstBlocker != nil || !routeNoticeCodes.isEmpty }

    // THE EAR (BUG report, Builder -42 review). The wake word is live on device; the runtime produces
    // four failure states that are DESIGN states, not wiring accidents. Each is STICKY until the drive
    // screen is re-entered; the tap ALWAYS still works. Copy law: what happened + what still works —
    // deterministic templates, fifth-grade words, no adjectives, no promises.
    enum EarState { case ok, micDenied, speechDenied, unavailable, gaveUp
        /// The sticky line the companion renders while the ear is down. Words live in the window.
        var line: String? {
            switch self {
            case .ok:           return nil
            case .micDenied:    return "Mic is off for JRI. Turn it on in Settings. Tap still works."
            case .speechDenied: return "Speech is off for JRI. Turn it on in Settings. Tap still works."
            case .unavailable:  return "This phone can't listen for J-R-I. Tap still works."
            case .gaveUp:       return "The mic keeps failing, so I stopped listening. Tap still works."
            }
        }
    }
    /// WIRE: earState ← the speech runtime, and ONLY the speech runtime. Sticky by contract: nothing
    /// clears it but re-entry to Drive (acceptRun resets to .ok; the runtime re-writes if still down).
    // SESSION ONLY — the ear.
    @Published var earState: EarState = .ok

    let jrLines = [
        "Next stop Harbor Freight #241. Arrive 9:32a. 12.4 mi out.",
        "Arrive 9:32a — window 10:00a–9:00p. Watching: hours, arrival time.",
        "Sanctuary Warehouse closes 5:00p. Projected done here 4:50p.",
        "Leg 3 of 5 complete. 18.2 mi remaining.",
    ]
    /// WIRE: presence ← the intelligence layer. The prototype tap walks the states for review.
    func advanceVoice() {
        withAnimation(DS.Motion.settle) {
            switch presence {
            case .idle:      presence = .listening
            case .listening: presence = .speaking; jrLine = jrLines.randomElement() ?? jrLine
            default:         presence = .idle
            }
        }
    }
    /// The offer's words: numbers, then the ask. Sensed minutes are a SENSOR fact and may be narrated.
    func offerLine(_ s: Stop) -> String {
        if let m = sensedMinutes(s, now: Date()), m > 0 { return "Stopped \(m) min. Start the clock?" }
        return "Stopped here. Start the clock?"
    }

    // MARK: - THE WORLD CAMERA (ARCH-20260813T234501-a3f2, properly this time)
    //
    // The map, the arrow and the route are ONE PERSISTENT LAYER that both the plan screen and the drive
    // screen are drawn over — see `WorldLayer`. That is why there is no scene cut: there is no second
    // map to cut TO. The camera lives here rather than in either screen, because a value owned by a
    // screen dies when that screen unmounts, and a camera that dies is a cut.
    //
    // A previous pass animated a local `pushIn` on the drive screen's own map instance. That LOOKED
    // continuous in a screenshot and was not: two map instances, one replacing the other. Fixed.
    // SESSION ONLY — the camera.
    @Published var camZoom: CGFloat = 1.0
    // SESSION ONLY — the camera.
    @Published var camBearing: Double = 0
    /// How much of the route is drawn. Bound to the solve's clock. App-level for the same reason as the
    /// camera: the drawn line has to survive the screen change intact.
    // SESSION ONLY — derived from the solve.
    @Published var drawProgress: Double = 0

    // route — EMPTY AT LAUNCH. First run is the real first run: James walks onboarding, adds his own
    // vehicle, adds his own stops. Fixtures still exist for Previews only.
    // PERSISTS — the driver's route survives a launch.
    @Published var stops: [Stop] = []
    // SESSION ONLY — derived from the solve.
    @Published var routeOptimized = false
    // SESSION ONLY — a solve does not survive a launch.
    @Published var calc: CalcState = .idle

    // QUICK-ADD CHIPS (2026-08-12). The array is ORDER-STABLE and is never mutated on use — a used chip
    // is only MARKED used. That is what makes the return animation land a chip back in its exact
    // original slot: the row always renders the same ordered source, filtered.
    // PERSISTS — the driver curated these. §B sim seeds three quick-picks; empty in blank mode and in a
    // real install. DELETE-ON-WIRE.
    @Published var chips: [Chip] = [] {   // FIXED (James, 2026-08-17): no fake data, ever
        didSet { if !isRestoring { Persist.chips = chips.map { .init(icon: $0.icon, name: $0.name, addr: $0.addr) } } }
    }
    /// PERSISTS — runs the driver finished and kept. Empty at launch, like everything else.
    @Published var savedRoutes: [SavedRoute] = []
    // SESSION ONLY — the run that just ended, awaiting the driver's keep-or-discard.
    @Published var finishedRun: SavedRoute?
    /// The finished run the driver dismissed without answering. Parked, not lost: a swipe is not an
    /// answer, so it stays keepable from Saved routes until they say otherwise.
    // PERSISTS — a dismissed-but-unanswered run.
    @Published var lastRun: SavedRoute?
    // PERSISTS — must match the route's chip-sourced stops.
    @Published var usedChipIDs: Set<UUID> = []

    // search (view-local expansion lives in the hub; the draft + fired flag live here)
    // SESSION ONLY — a text field in flight.
    @Published var stopDraft = ""
    // SESSION ONLY — one search's in-flight flag.
    @Published var webFired = false

    // money / vehicle / disclaimer acks
    // PERSISTS — the wallet. FIFO lots in the real app. (WIRE: this comment was a CLAIM with no key
    // behind it until 2026-08-19; the didSet below is what makes it true.)
    @Published var diamonds = 100 {
        didSet { if !isRestoring { Persist.diamonds = diamonds } }
    }
    // FOUND AND FIXED, WIRED v1 (BUG-x4nq, the same defect bb56296d fixed on the old tree — -79 never
    // got that fix, it reproduced here): this used to be set true the instant the driver PAID for
    // "Truck check", while every reader of it — Drive.swift's provenance line, RouteHub's
    // handoverDisclosure — states "restrictions checked against your rig." Nothing runs that check.
    // plan() sends transportMode=truck (real routing) but no rig dimensions exist to check ANY
    // restriction against (see HereRouting.swift's header) — a purchase is not a verification.
    // MEANING NOW: "a check ran and returned." Nothing writes this true today — the purchase writer
    // below is DELETED, not redirected — so it renders its honest OFF state always. §9D is preserved
    // separately: the hard block for a qualifying vehicle now reads the PURCHASE
    // (appliedCapabilities), not this. PERSISTS — a paid capability's applied state.
    @Published var truckCheckOn = false
    /// The vehicle profile is only "set" once the driver has actually been through setup.
    // PERSISTS — onboarding completion.
    // PERSISTS — onboarding completion. False in blank mode so the true first run walks vehicle setup.
    @Published var vehicleSet = false {   // FIXED (James, 2026-08-17): a real driver has not set up a rig yet
        didSet { if !isRestoring { Persist.vehicleSet = vehicleSet } }
    }
    /// Q12 — no GPS fix is the first rung of the real blocker ladder.
    // SESSION ONLY — live GPS.
    @Published var hasFix = true
    /// What the driver has actually applied and paid for. Feeds Tune's "Yours" section.
    // PERSISTS — what the driver paid for.
    @Published var appliedCapabilities: Set<String> = [] {
        didSet { if !isRestoring { Persist.capabilitiesApplied = Array(appliedCapabilities) } }
    }
    // SESSION ONLY — mirrors appliedCapabilities for the console; not a second source of truth.
    @Published var addedPaid: Set<String> = []
    // PERSISTS — identity data (Garage).
    @Published var fuelPrice: Double? = nil
    // PERSISTS — identity data (Garage).
    @Published var payConfigured = false
    // PERSISTS — identity data (Garage).
    @Published var payRate = 0.62
    /// TARGET (front page) — today's route constraint, one anchor at a time.
    // PERSISTS — today's route constraint.
    @Published var targetMode: TargetMode = .doneBy
    // PERSISTS — today's route constraint.
    @Published var targetTime: Date = AppModel.at(16, 42)
    // PERSISTS — whether an anchor exists at all.
    @Published var targetSet = false
    /// BLOCK (Garage) — personal reserved time, as many entries as the driver wants.
    // PERSISTS — identity data (Garage): the driver's own reserved time.
    // FIXED (James, 2026-08-17): a fake "Prayer" block the driver never entered. No fake data, ever.
    @Published var blocks: [BlockEntry] = []
    /// Empty at launch — the driver adds their own in setup or the Garage.
    // PERSISTS — identity data (Garage).
    // PERSISTS — §B sim seeds a truck and a car so vehicle-swap is exercisable; empty in blank mode,
    // where the driver adds their own in setup. DELETE-ON-WIRE.
    @Published var vehicles: [Vehicle] = [] {   // FIXED (James, 2026-08-17): no fake data, ever
        didSet {
            if !isRestoring {
                Persist.vehicles = vehicles.map { v in
                    .init(name: v.name, icon: v.icon, isTruck: v.isTruck, detail: v.detail, mpg: v.mpg,
                         heightInches: v.heightInches, weightLb: v.weightLb, lengthFt: v.lengthFt, axles: v.axles)
                }
            }
        }
    }
    /// Index into `vehicles`. Switching this is what lets a car and a truck be compared back to back.
    // PERSISTS — which rig is in use.
    @Published var activeVehicle: Int = 0 { didSet { if !isRestoring { Persist.activeVehicle = activeVehicle } } }
    /// nil until a vehicle exists. Everything downstream reads through this, so nothing can assume one.
    var vehicle: Vehicle? {
        guard !vehicles.isEmpty else { return nil }
        return vehicles[min(activeVehicle, vehicles.count - 1)]
    }
    var vehicleName: String { vehicle?.name ?? "No vehicle set" }
    /// Drives the truck-aware blocker. No vehicle → not a truck → that rung can't trip; `vehicleNotSet`
    /// owns the button instead.
    var isTruck: Bool { vehicle?.isTruck ?? false }
    /// TRUCK DIMENSIONS (§2) — height, weight, length and axles are the entire basis of truck-legal
    /// routing. Asked for at setup for truck classes only; a car and a van don't need them.
    // PERSISTS — identity data (Garage): the dimensions truck routing depends on.
    /// R1 (RULING-20260819T1605-VETT) · RIG DIMENSIONS ARE **ANSWERED, NEVER ASSUMED** — a NAMED
    /// EXCEPTION to the ghost-prefill law. The steppers below still OPEN on sane starting numbers so
    /// the driver has something to move, but a number he never touched is NOT HIS and must never
    /// reach HERE as his rig. Until he answers all four, `rigAnswers` is incomplete and the vehicle
    /// stores nil dimensions — honestly absent, the way dwell is.
    ///
    /// WHY THIS IS THE ONE PLACE GHOSTING IS ILLEGAL (Anchor's principle, worth keeping in source):
    /// a ghost is legitimate where a wrong value costs the driver a CORRECTION; it is illegitimate
    /// where a wrong value costs him a BRIDGE. The shipped 26,000 lb default is ~54,000 lb light for
    /// a loaded tractor-trailer — the exact figure weigh stations and the FHWA Bridge Formula operate
    /// on. And height has NO defensible default at all: there is no federal height limit, only state
    /// maxima (~13'6"–14'6") plus thousands of local bridge postings. 13'6" is a convention, not law.
    @Published var rigAnswers: Set<String> = []
    /// True only when the driver personally answered every dimension truck routing depends on.
    var rigComplete: Bool { ["h", "w", "l", "a"].allSatisfy(rigAnswers.contains) }
    func answeredRig(_ field: String) { rigAnswers.insert(field) }

    @Published var vHeightFt = 13
    // PERSISTS — identity data (Garage).
    @Published var vHeightIn = 6
    // PERSISTS — identity data (Garage).
    @Published var vWeightLb = 26000
    // PERSISTS — identity data (Garage).
    @Published var vLengthFt = 26
    // PERSISTS — identity data (Garage).
    @Published var vAxles = 2
    var dimsSummary: String { "\(vHeightFt)'\(vHeightIn)\" · \(vWeightLb.formatted()) lb · \(vLengthFt) ft · \(vAxles) axles" }
    // PERSISTS — the two acknowledgements (p1 · four cards collapsed to two).
    @Published var disc: Set<Int> = [] { didSet { if !isRestoring { Persist.discAcks = disc } } }

    /// The driver's own rolodex. §B sim seeds in simSeeded mode, empty in blank — a real install ships
    /// this empty and the web tier fills it. DELETE-ON-WIRE: persistence fills this, never fixtures.
    // PERSISTS
    @Published var places: [Place] = [] {   // FIXED (James, 2026-08-17): no fake data, ever
        didSet { if !isRestoring { Persist.places = places.map { .init(name: $0.name, addr: $0.addr, hours: $0.hours) } } }
    }
    // PERSISTS — where the driver has actually been. §B sim seeds; empty in blank mode and in a real
    // install. DELETE-ON-WIRE.
    @Published var recents: [Recent] = [] {   // FIXED (James, 2026-08-17): no fake data, ever
        didSet { if !isRestoring { Persist.recents = recents.map { .init(title: $0.title, sub: $0.sub) } } }
    }

    // MARK: derived
    /// §5.1 · DERIVED, NOT STORED. A return leg is just the last stop being somewhere the driver
    /// already started from — there is no new state to own and no new writer. Until the model knows
    /// the origin this is false, which renders the quiet "No return trip set" face. That is honest.
    /// WIRE: ← true when the final stop resolves to the run's origin [CDState.returnLeg]
    var hasReturnLeg: Bool { false }

    var hasStops: Bool { !stops.isEmpty }
    var stopCount: Int { stops.count }
    /// The chips still sitting in the favorites row. Derived — never a second stored list.
    var availableChips: [Chip] { chips.filter { !usedChipIDs.contains($0.id) } }

    // TRAVEL MOTION (§2, 2026-08-12). A place already on the route is no longer offered in the panel —
    // it LEFT. That is what lets the tapped item visibly move rather than flash while a copy appears
    // below it, and it is honest besides: a stop already on today's route isn't something to add twice.
    /// Addresses currently on the route — the panel's filter, and the travel animation's shared id.
    var addedAddrs: Set<String> { Set(stops.map(\.street)) }

    /// DWELL IS NEVER ASSUMED (ARCH-20260813T211200-f5a9). The old Q9 heuristic (30 with hours on
    /// file, else 15) is DELETED, not relocated: an engine may calculate from driver-supplied facts;
    /// it may not manufacture the facts. A stop's dwell is the driver's own or it does not exist.
    // WIRE: none — there is deliberately no computed dwell. If visit-history SUGGESTIONS ever exist,
    //       they are a later ticket and render as a suggestion, never as a filled-in value.
    func dwell(of s: Stop) -> Int? { s.dwell }

    /// True only when EVERY stop carries a real driver-set value.
    var dwellSet: Bool { hasStops && stops.allSatisfy { $0.dwell != nil } }
    /// THE single source for every dwell figure on screen — and a summary may only summarize facts
    /// that exist (§F): nil until every stop is set. It never sums the set ones and quietly ignores
    /// the rest, and it never shows 0.
    var dwellMinutes: Int? { dwellSet ? stops.reduce(0) { $0 + ($1.dwell ?? 0) } : nil }
    /// Fifth-grade plain language (§E): "10 min" · "2 hr 30 min" · "2 days". Never "1.5h", never
    /// "150 min", never "0.5 days". Minutes drop once days are on the board — nobody plans a
    /// two-day stay to the minute.
    static func plainDuration(_ minutes: Int) -> String {
        let d = minutes / 1440, h = (minutes % 1440) / 60, m = minutes % 60
        if d > 0 {
            let days = d == 1 ? "1 day" : "\(d) days"
            return h > 0 ? "\(days) \(h) hr" : days
        }
        if h > 0 { return m > 0 ? "\(h) hr \(m) min" : "\(h) hr" }
        return "\(m) min"
    }
    /// The bar tile's DWELL value: the honest total, or "SET" (attention) while any stop is unset.
    var dwellLabel: String { dwellMinutes.map(Self.plainDuration) ?? "SET" }
    /// p1x3 · RULED (James, twice): the field is a COMMAND, not a question a slow reader can ignore.
    /// This kills the "we, never you" fingerprint the field carried (9594) — heard, ruled, shipped:
    /// the companion's voice lives in the window, not in placeholder text.
    var searchPrompt: String { hasStops ? "Tap here to add another stop." : "Tap here to add a stop." }
    var canPlan: Bool { hasStops }
    /// The console ribbon's two ends. Both come from `RouteAnchor`, so no screen can type the string.
    // LOGIC: WIRED v1 — the hardcoded "9:10a"/"4:42p" sim anchors are DELETED (rd7v: "'done by' is
    //        fiction"). LEAVE BY is a backward solve from a target time, which no engine here performs,
    //        so it reads unplanned rather than showing a plausible fake.
    var leaveAnchor: RouteAnchor { .unplanned }
    /// DONE BY = now + real drive time + the driver's own time at stops. BOTH are required: drive time
    /// from the provider, dwell from the DRIVER (never assumed — ARCH-f5a9). With dwell unset the finish
    /// is genuinely unknown, so this reports unplanned and the face reads "—" rather than finishing the
    /// route early by pretending every stop takes zero minutes.
    /// The finish as a DATE, so a gauge can compare it to the driver's target without re-deriving
    /// what finishAnchor owns. One source: finishAnchor now reads this. (Same math as the datum-tray
    /// cut's Model addition — landed here first, by THRESH; the tray merge finds it already present.)
    var finishDate: Date? {
        guard calc == .done, let drive = routeDriveMinutes, let dwell = dwellMinutes else { return nil }
        // PRES F4 (second-order question, ANSWERED): yes, this recomputes from `Date()` on every
        // read, so the finish slides forward as time passes. That is CORRECT for a route that has
        // not started — "if you left now" is the honest planning answer, and this build has no
        // route-in-progress state at all (drive is frozen phase three; no leg progress exists to
        // subtract). When drive lands, the in-progress finish becomes now + REMAINING drive + REMAINING
        // dwell from live progress — a different input, same formula. Intentional; not a countdown bug.
        return Date().addingTimeInterval((drive + Double(dwell)) * 60)
    }
    var finishAnchor: RouteAnchor {
        guard let finish = finishDate else { return .unplanned }
        return .doneBy(Self.clockLabel(finish))
    }
    /// ORDER-MIND · the pre-trip brief moment. Assembles the FACT PACKET from live state — nothing
    /// invented, nothing computed here that the glass is not already showing — asks the mind, and
    /// speaks whatever comes back audited. Silence is a legal answer and produces no sound at all.
    @MainActor func speakPreTripBrief() {
        let packet = JRFactPacket(moment: .preTripBrief)
            .with("stops", hasStops ? "\(stopCount)" : nil)
            .with("drive", routeMiles == nil ? nil : driveLabel)
            .with("miles", routeMiles == nil ? nil : milesLabel)
            .with("homeBy", finishAnchor.isKnown ? finishAnchor.text : nil)
        Task { @MainActor in
            guard let line = await JRMind.shared.words(for: packet) else { return }
            JRVoice.shared.say(line)
        }
    }

    /// THE REDLINE (THRESH). Minutes the finish misses the driver's target by: positive = LATE,
    /// negative = early. nil when there is no target or no finish — a gauge with no limit shows none.
    var homeByDeltaMinutes: Int? {
        guard targetSet, let finish = finishDate else { return nil }
        // FIELD DEFECT, FOUND IN JAMES'S OWN DEVICE LOG (2026-08-19 walk):
        //     homeby.state  amber late=5709min thr=15min
        // 5709 minutes is ~4 DAYS late — the safety gauge screaming amber at a driver who was on
        // time. Cause: `finishDate` is always "now + drive + dwell" (today), but `targetTime` is an
        // ABSOLUTE Date, so once it carries a stale DAY the comparison measures the calendar gap
        // between two different dates instead of the gap between two times of day.
        //
        // A "done by 4:42 PM" target is a TIME OF DAY for TODAY'S route — never a moment in history.
        // So the clock time is rolled onto the finish's own day before the comparison, which makes
        // the gauge immune to a stale date from ANY source (persistence, a picker's base date, an app
        // left open overnight). An overnight finish is still honestly late: the target lands on the
        // day the run started, so crossing midnight reads as late, which it is.
        // §10.14 / §11: a light that is always on has stopped meaning act — this was that light.
        // PRES F4 · THE NIGHT-RUN HALF. The first fix rolled the target onto TODAY (`of: Date()`),
        // and Anchor caught the comment/code disagreement: a 10 PM driver targeting 6 AM (finish
        // 2 AM tomorrow) got a target 16 hours in the PAST and a solid false amber while running four
        // hours EARLY — the identical defect class, same gauge, and night drivers are a shift, not an
        // edge case. The algorithm the comment always described, now actually implemented:
        //   1. roll the target's clock time onto the FINISH's own calendar day;
        //   2. if that puts the target more than 12h before the finish, it belongs to the NEXT day
        //      (10 PM → 6 AM is an 8h run, not a 16h-late one); more than 12h after, the PREVIOUS.
        // "A time of day for THIS run" means the occurrence nearest the finish, and ±12h is exactly
        // the nearest-occurrence rule for a 24h clock.
        // BUG-20260819T1841-HMBY · THE THIRD VARIANT, AND THE ROOT THIS TIME.
        // James, planning at 6 AM: "I want to be there at 11 PM, it's a 1-hour drive — it's not going
        // to tell me to leave right now, right?" It was: finish 7 AM, target rolled back to LAST
        // night's 11 PM, +480 min, solid amber at a driver ~16 HOURS EARLY.
        //
        // THE ACTUAL ROOT (verified, not assumed): the target picker is
        // `DatePicker(displayedComponents: [.date, .hourAndMinute])` — Sheets.swift:661 — so
        // `targetTime` is a genuine ABSOLUTE moment the driver chose, day included. The old code threw
        // that day away, re-derived the target from the FINISH's calendar day, and then applied a ±12h
        // nearest-occurrence rule. On a 24h clock "16h early" and "8h late" are the same arc read from
        // opposite ends, so the rule could not tell them apart — and it DESTROYED a correctly-set
        // target rather than repairing a broken one.
        //
        // THE RULE NOW: TRUST THE DRIVER'S TARGET; REPAIR ONLY PROVABLE STALENESS. A target is a real
        // moment he picked. It is only untrustworthy when it is so far in the past that it cannot
        // belong to this run (persistence from another day, an app left open overnight, a picker base
        // date). Slightly past is NOT stale — it means he is LATE, which the gauge must still say.
        //
        // VERIFIED against all seven worked cases (harness run this session, exact deltas):
        //   6 AM / 11 PM target / 1h    → −960  DORMANT  (James's case — was +480 AMBER)
        //   10 PM / 6 AM tmrw / 4h      → −240  DORMANT  (night shift, must not regress — holds)
        //   10 PM / 6 AM today (stale)  → −240  DORMANT  (same run, stale day repaired)
        //   8 AM / 4:42 PM / 3h         → −342  DORMANT
        //   3 PM / 4:42 PM / 4h         → +138  AMBER    (genuinely late — still fires)
        //   5 PM / 4:42 PM / 1h         → +78   AMBER    (already past target = late, NOT "early")
        //   target 4 days stale         → −402  DORMANT  (the 5709-min field defect, immune)
        return Int((finish.timeIntervalSince(resolvedTarget()) / 60).rounded())
    }
    // MARK: - LEAVE BY (BUG-20260819T1841-HMBY Part 2)
    //
    // James's expectation — "it won't tell me to leave right now" — assumed the app reasons about a
    // DEPARTURE. It did not: `finishDate` only ever meant "if you left this second", and although
    // `TargetMode` has a leave-by mode the picker can select, NOTHING back-solved a departure clock.
    // This is that solve.
    //
    // HONEST BY CONSTRUCTION: the latest departure that still makes the target is pure arithmetic —
    // target − drive − dwell. No policy in it, so it can ship today. The CUSHION a driver should
    // actually leave himself is doctrine James owns (Thresholds.leaveByMargin, un-ruled), so it is
    // applied only once he rules a number. Absent his ruling the app states the latest honest
    // departure and does not invent a safety margin (§11 — never a fabricated number).

    /// The LATEST departure that still finishes by the driver's target. nil when there is no target,
    /// no solve, or no dwell — never a guess.
    var leaveByLatest: Date? {
        guard targetSet, calc == .done,
              let drive = routeDriveMinutes, let dwell = dwellMinutes else { return nil }
        return resolvedTarget().addingTimeInterval(-(drive + Double(dwell)) * 60)
    }

    /// The leave-by the driver is shown: the latest departure, minus his ruled cushion when one
    /// exists. Identical to `leaveByLatest` until James rules a margin.
    var leaveBy: Date? {
        guard let latest = leaveByLatest else { return nil }
        guard let margin = Thresholds.value(.leaveByMargin) else { return latest }
        return latest.addingTimeInterval(-Double(margin) * 60)
    }

    /// "leave by 9:58p", or nil. One formatter, same clock vocabulary as every other time on screen.
    var leaveByLabel: String? { leaveBy.map(Self.clockLabel) }

    /// True when the latest honest departure has already passed — he cannot make the target by
    /// leaving now. A FACT, not a light: what it drives is Designer's, and nothing renders it yet.
    var leaveByPassed: Bool {
        guard let latest = leaveByLatest else { return false }
        return latest < Date()
    }

    /// The target as this run means it — the one resolution both the gauge and leave-by read, so the
    /// two can never disagree about which 11 PM the driver meant. See homeByDeltaMinutes for the rule.
    func resolvedTarget() -> Date {
        let cal = Calendar.current
        let now = Date()
        guard targetTime < now.addingTimeInterval(-12 * 3600) else { return targetTime }
        let hm = cal.dateComponents([.hour, .minute], from: targetTime)
        var t = cal.date(bySettingHour: hm.hour ?? 0, minute: hm.minute ?? 0, second: 0, of: now) ?? targetTime
        if t < now { t = cal.date(byAdding: .day, value: 1, to: t) ?? t }
        return t
    }

    /// HOME BY's state decision (THRESH + GRGE): amber at/after the running-late threshold, dormant
    /// under it. Reads the STORED threshold (shipped default 15, driver-movable in the Garage). No
    /// target or no finish ⇒ nothing to warn about ⇒ dormant. This is the whole gauge logic; the
    /// visible amber is Designer's Canvas-7 gauge (three signals, never colour alone), which reads
    /// exactly this bool. Amber, never red — late home is a decision, not a hazard.
    var homeByLate: Bool {
        guard let delta = homeByDeltaMinutes,
              let threshold = Thresholds.value(.runningLate) else { return false }
        return delta >= threshold
    }
    /// "4:42p" — the product's own clock format, one place so no screen types a time string.
    static func clockLabel(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "h:mm"
        return f.string(from: d) + (Calendar.current.component(.hour, from: d) < 12 ? "a" : "p")
    }

    // ── THE SOLVED ROW, WIRED v1 ──────────────────────────────────────────────────────────────────
    // Replaced the view's hardcoded "214"/"$118"/"5h 2m". "—" = no solve produced it; "SET" = a fact
    // only the driver can give is missing. Same cells, same layout — zero pixels.
    var milesLabel: String { routeMiles.map { "\(Int($0.rounded()))" } ?? "—" }
    var driveLabel: String { routeDriveMinutes.map { Self.plainDuration(Int($0.rounded())) } ?? "—" }
    /// FUEL needs MPG (Vehicle.mpg) + the driver's own fuel price. Either absent → "SET" (null, never
    /// a guess). Both exist now: the one-card vehicle ask captures them (Designer cut
    /// JRI-D-08-18-19-00-00) and the Garage Fuel row edits the price after the fact.
    var fuelLabel: String {
        guard let miles = routeMiles, let mpg = vehicle?.mpg, mpg > 0, let price = fuelPricePerGallon else { return "SET" }
        return "$\(Int((miles / mpg * price).rounded()))"
    }
    /// WIRED (Builder, per the one-card cut's confirm list): the stub returned nil forever, so trip
    /// cost read "SET" even after the driver typed a price. LOCAL FUEL PRICE is `fuelPrice` — free
    /// arithmetic from a typed number, the fuel-split doctrine's feature ONE. Nothing here fetches.
    var fuelPricePerGallon: Double? { fuelPrice }

    // MARK: the everything-button — the logic tree
    //
    // LOGIC: nil → no button. stops.count >= 1 && !blocked → green "Plan route".
    //        stops.count >= 1 && blocked → amber, blocker copy, tap opens the fix.
    var face: RouteFace? {
        if !hasStops { return nil }                    // State 0 — no button at all
        if calc == .working { return .working }
        if calc == .done { return .planned }           // State 2 — Start drive
        if let b = firstBlocker { return .blocked(b) }
        return .ready
    }

    /// The stop whose card is open. State 1's row tap and State 2's pin tap both set this, so the two
    /// paths land on the same card instead of two near-identical ones.
    // SESSION ONLY — which card is open.
    @Published var focusedStopID: UUID?
    var focusedStop: Stop? { stops.first { $0.id == focusedStopID } ?? stops.first }
    func openStop(_ id: UUID) {
        if let i = stops.firstIndex(where: { $0.id == id }), stops[i].isNew { stops[i].isNew = false }
        focusedStopID = id; showSheet(.customize)
    }
    /// The dwell sheet's target: a stop id = that stop; nil = every stop (the bar's DWELL tile).
    // SESSION ONLY — which dwell is being asked for.
    @Published var dwellTargetID: UUID?
    func openDwell(_ id: UUID?) { dwellTargetID = id; showSheet(.dwell) }

    /// Clears JUST-ADDED dimming (…-437b) once the driver has seen the list settle.
    func acknowledgeNewStops() {
        guard stops.contains(where: { $0.isNew }) else { return }
        withAnimation(DS.Motion.settle) { for i in stops.indices { stops[i].isNew = false } }
    }

    /// A return leg exists only when the driver themselves ended the route where it began — the app
    /// does not know where they started, so it is never assumed.
    var returnsToStart: Bool {
        guard stops.count > 2, let f = stops.first?.street, let l = stops.last?.street else { return false }
        return f == l
    }

    /// State 2 is reached, and left, without navigating anywhere.
    var isPlanned: Bool { calc == .done }

    /// Walks `Blocker.allCases` in declaration order — that order IS the priority. Unruled default.
    var firstBlocker: Blocker? {
        Blocker.allCases.first { isTripped($0) }
    }
    private func isTripped(_ b: Blocker) -> Bool {
        switch b {
        case .noFix:                return !hasFix
        case .nothingToRoute:       return !hasStops
        // §9D — truck-aware is HARD-BLOCKING for a qualifying vehicle. Without the purchase, HERE is
        // being asked for a route with no truck profile at all.
        // WIRED v1 (BUG-x4nq): re-keyed from truckCheckOn to the purchase itself. §9D's rule is
        // OWNERSHIP — the driver must OWN the capability to route this vehicle at all — and
        // ownership is appliedCapabilities, not a verification result nothing produces.
        case .truckAwareUnprocured: return isTruck && !appliedCapabilities.contains("Truck check")
        // RETIRED. This rung cannot trip and is not meant to: with per-capability arm-then-commit there
        // is no staged basket to be short of, so affordability is asked and answered inside Tune, where
        // the ask itself becomes the remedy. Kept as a named case only so the canonical ladder still
        // reads complete — do NOT "fix" it into a live gate without a ruling that gives it a trigger.
        case .walletGate:           return false
        }
    }

    /// WIRE: count ← active capability set for current route
    /// What the Tune coin displays. Applied-and-paid only — a staged pick isn't active yet, so it
    /// doesn't count. Zero means the tile carries no badge at all.
    var activeCapabilityCount: Int { appliedCapabilities.count }

    /// Is a paid capability shaping this route? Drives the route line's colour, which is the only
    /// at-a-glance statement the app makes about a paid route.
    var isPaidRoute: Bool { !appliedCapabilities.isEmpty }

    // ORDER-WIRE · THE SWITCHES, READ AT THE WIRE. Each is the ownership flag and nothing else — a
    // capability is real only when ON changes what goes out and OFF withholds exactly that. These are
    // the only readers the solve path needs; adding a second source of truth for any of them is how
    // `truckCheckOn` became a dead flag that nothing could set.
    var trafficOn: Bool  { appliedCapabilities.contains("Live traffic") }
    var weatherOn: Bool  { appliedCapabilities.contains("Live weather") }
    var hazardsOn: Bool  { appliedCapabilities.contains("Hazards & work zones") }
    var dynamicOn: Bool  { appliedCapabilities.contains("Dynamic routing") }

    /// THE CANONICAL PRICE LIST. One source, so a gate and a burn can never disagree about what
    /// something costs — the view reads its ◆ labels from here too, rather than carrying literals.
    static let capabilityCost: [String: Int] = [
        "Truck check": 3,
        "Live traffic": 1,
        "Live weather": 1,
        "Hazards & work zones": 1,
        "Dynamic routing": 2,
    ]

    /// Blocked → that blocker's resolution flow. Paid → the paid step. Planned → commit to the drive.
    func everythingTap() {
        switch face {
        case .none, .working: break
        case .blocked(let b):
            switch b {
            case .noFix:                break                 // nothing to open; it resolves itself
            case .nothingToRoute:       showSheet(.add)
            case .truckAwareUnprocured: tuneSpotlight = "Truck check"; showSheet(.tune)
            case .walletGate:           break              // RETIRED — unreachable, see isTripped
            }
        case .ready:   plan()
        case .planned: acceptRun()
        }
    }

    /// The TARGET control's value — an em-dash until the driver actually sets an anchor.
    var targetLabel: String { targetSet ? AppModel.clock(targetTime) : "—" }

    // MARK: block entries (Garage)
    func addBlock(_ b: BlockEntry) { blocks.append(b) }
    func removeBlock(_ id: UUID) { withAnimation(DS.Motion.settle) { blocks.removeAll { $0.id == id } } }

    // MARK: time helpers
    static func at(_ h: Int, _ m: Int) -> Date {
        Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
    }
    /// "$3.41" — the per-gallon read. One place, so no screen formats money by hand. (The datum-tray
    /// cut specced this; it lands with the tray's merge, which is now.)
    static func money2(_ v: Double) -> String { String(format: "$%.2f", v) }

    static func clock(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "h:mm"
        let hour = Calendar.current.component(.hour, from: d)
        return f.string(from: d) + (hour < 12 ? "a" : "p")
    }
    /// MOVED TO GARAGE (2026-08-12) — the fuel-cost datum is no longer a front-page ribbon slot; the
    /// Garage's Fuel row is its only home. Unset reads honestly rather than showing a national average
    /// as if the driver had set it.
    var fuelRowValue: String { fuelPrice == nil ? "Not set" : String(format: "$%.2f / gal", fuelPrice!) }

    // MARK: - the live drive clock (ARCH-20260813T234503-e8d7)
    //
    // ONE clock drives ARRIVE, MINUTES LEFT and FUEL SPENT, so the three can never disagree — arrive
    // time and minutes left are the same arithmetic read two ways, which is why they sit adjacent.
    // The leg's total minutes and miles are FIXTURES so the header can be judged in motion; the
    // arithmetic is the design. DELETE-ON-WIRE.
    // WIRE: legMinutes / legMiles ← solved leg for currentStop [HERE v8] · miles burned ← odometer delta
    static let stubLegMinutes: Double = 14
    static let stubLegMiles: Double = 12.4
    // SESSION ONLY — the run's clock. nil until the driver starts driving.
    @Published var driveStartedAt: Date?

    static func clockShort(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "h:mma"
        return f.string(from: d)
            .replacingOccurrences(of: "AM", with: "a")
            .replacingOccurrences(of: "PM", with: "p")
    }

    func driveElapsedMinutes(_ now: Date) -> Double {
        guard let s = driveStartedAt else { return 0 }
        return max(0, now.timeIntervalSince(s) / 60)
    }
    /// Minutes to this stop. Floats live — late or early moves it, and moves arrive time with it.
    func minutesLeft(_ now: Date) -> Int {
        Int(max(0, (Self.stubLegMinutes - driveElapsedMinutes(now)).rounded()))
    }
    /// §3 · short form in minutes, long form in hours — one glanceable token at speed.
    func minutesLeftLabel(_ now: Date) -> String {
        let m = minutesLeft(now)
        if m < 60 { return "\(m) min" }
        let h = (Double(m) / 60 * 10).rounded() / 10
        return h == h.rounded() ? "\(Int(h)) hr" : "\(h) hr"
    }
    func arriveClock(_ now: Date) -> String {
        Self.clockShort(now.addingTimeInterval(Double(minutesLeft(now)) * 60))
    }
    func milesBurned(_ now: Date) -> Double {
        min(Self.stubLegMiles, Self.stubLegMiles * (driveElapsedMinutes(now) / Self.stubLegMinutes))
    }
    /// FUEL SPENT — a simple public calculator over DRIVER-SUPPLIED facts only: their price per gallon
    /// and their vehicle's mpg. Either one missing and the answer DOES NOT EXIST. Standing doctrine: an
    /// engine may calculate from driver-supplied facts; it may not manufacture the facts. No per-job or
    /// personal earnings data on this screen — that stays in the Garage.
    func fuelSpent(_ now: Date) -> Double? {
        guard let price = fuelPrice, let mpg = vehicle?.mpg, mpg > 0 else { return nil }
        return milesBurned(now) / mpg * price
    }
    /// nil = we cannot know. The view then renders a prompt, never a number.
    func fuelSpentLabel(_ now: Date) -> String? { fuelSpent(now).map { String(format: "$%.2f", $0) } }
    /// Which driver fact is missing — so the prompt asks for the right one.
    var fuelMissingFact: String { fuelPrice == nil ? "SET PRICE" : "SET MPG" }

    // MARK: - arrival: sensed vs confirmed (…-b6a9)

    /// LOGIC: WIRED v1 — the geofence radius. 150m: loose enough to fire in a real GPS's normal
    /// horizontal error (10-50m typical, worse near buildings) without needing to be standing on
    /// the exact pin; tight enough not to fire from the street over. One number, one owner, so a
    /// future tune moves it here and nowhere else. UNRULED — a real value, not a designed one; flag
    /// for James/Designer if the road test shows it firing too early or too late.
    static let arrivalRadiusMeters: Double = 150

    // WIRE: ← geofence enter for currentStop (arrival radius, ruled). Offer-only: this writes NOTHING
    //       the driver owns. It records that the sensors saw us here. WIRED v1: Drive.swift's 1s tick
    //       calls this against JRLocation's real fix — see arrivalRadiusMeters above.
    func senseArrival(_ id: UUID) {
        guard let i = stops.firstIndex(where: { $0.id == id }), stops[i].sensedArrivalAt == nil else { return }
        withAnimation(DS.Motion.settle) { stops[i].sensedArrivalAt = Date() }
    }
    func sensedMinutes(_ s: Stop, now: Date) -> Int? {
        s.sensedArrivalAt.map { Int(max(0, now.timeIntervalSince($0) / 60)) }
    }
    /// THE PRESS — the only path from proposal to action. Backfills to the sensed arrival when one
    /// exists, so a late confirm records the real time rather than the time of the tap.
    func confirmArrival(_ id: UUID) {
        guard let i = stops.firstIndex(where: { $0.id == id }), stops[i].arrivedAt == nil else { return }
        withAnimation(DS.Motion.settle) { stops[i].arrivedAt = stops[i].sensedArrivalAt ?? Date() }
    }
    /// DONE HERE — arrival plus the dwell the driver set. It exists only when the dwell does.
    func doneHere(_ s: Stop, now: Date) -> String? {
        guard let d = s.dwell else { return nil }
        let base = s.arrivedAt ?? now.addingTimeInterval(Double(minutesLeft(now)) * 60)
        return Self.clockShort(base.addingTimeInterval(Double(d) * 60))
    }

    // MARK: navigation actions
    func go(_ s: Screen) { withAnimation(DS.Motion.settle) { screen = s } }
    func goRoute() { go(.route) }
    func showSheet(_ s: Sheet) { withAnimation(DS.Motion.settle) { sheet = s } }
    func hideSheet() { withAnimation(DS.Motion.settle) { sheet = nil } }
    func toggleNight() { withAnimation(.easeInOut(duration: 0.25)) { nightWatch.toggle() } }
    func openCalPrompt() { showSheet(.calSync) }

    // MARK: onboarding
    func ackDisc(_ i: Int) { if disc.contains(i) { disc.remove(i) } else { disc.insert(i) } }
    var discDone: Bool { disc.count >= 2 }   // p1 · two ideas, two acks

    // MARK: route actions (fake)
    //
    // LOGIC: this is a STATE CHANGE on one screen. No NavigationLink, no sheet, no push — the map
    //        camera is untouched from State 0 through State 2.
    // WIRE: Plan route → HERE Routing v8 truck solve
    //
    /// How long the stub "solve" takes. The route draw is bound to THIS SAME constant so the two share
    /// one clock. In the real app both come from the solve itself — never padded.
    static let stubSolveSeconds: Double = 1.6

    /// P1-1 · THE SOLVE GENERATION. Every `plan()` takes a ticket; the completion only lands if its
    /// ticket is still current. `unplan()` bumps it, so an edit made DURING a solve can never be
    /// overtaken by that solve's own completion — and a second Plan tap can't be overtaken by the
    /// first solve either, which the state check alone would have missed.
    private var solveGeneration = 0
    private var solveTask: Task<Void, Never>?

    // ── REAL SOLVE OUTPUT (WIRED v1) ──────────────────────────────────────────────────────────────
    // nil = "no solve has produced this yet" — never zero, never seeded. All cleared by unplan().
    @Published var routeMiles: Double?
    @Published var routeDriveMinutes: Double?
    @Published var routeGeometry: [RouteCoord] = []
    /// HERE actually applied truck mode (read back from its response). NOTE §9D: true here means
    /// "routed on the truck network", NOT "checked against your rig" — see rigDimensionsSupplied.
    @Published var truckModeApplied = false
    /// True only when THIS solve actually sent real rig dimensions to HERE. False for every solve
    /// today — no vehicle-setup capture surface exists (Designer's to build). `truckModeApplied` can
    /// be true while this is false: routed on the truck network, still on HERE's generic defaults,
    /// not this rig. Nothing may read `truckModeApplied` alone as "checked against your rig" — that
    /// is exactly BUG-x4nq (bb56296d), rebuilt by a prettier route.
    @Published var rigDimensionsSupplied = false
    /// §9E · the driver's explicit "Run it anyway" for a qualifying truck he hasn't given dimensions
    /// for. Per-run: any reroute (unplan) or a rig he then answers clears it, so the acceptance can
    /// never outlive the exact route+rig it was given for. R1's "can't be run past without a tap."
    @Published var rigRunAccepted = false
    @Published var routeNoticeCodes: [String] = []
    /// ORDER-WIRE · the paid truck check's delivered half. The provider's own restriction sentences,
    /// verbatim. `routeNoticeCodes` (above) already drove `urgentCondition` as a bare boolean — this
    /// is the MEANING behind that boolean, so a driver can be told WHAT was flagged rather than only
    /// THAT something was. Copy law: these are HERE's words, never re-worded into a safety claim, and
    /// never rendered as "cleared" or "verified".
    @Published var routeNotices: [JRRouteNotice] = []
    /// DRIVE · turn-by-turn from HERE, offsets indexing `routeGeometry`. The drive screen's hero
    /// instrument reads this; empty means there is nothing honest to say and the banner stays ABSENT.
    @Published var routeManeuvers: [JRManeuver] = []
    /// Why the last solve failed, if it did. Unrendered today (no designed failure face) — a symptom
    /// for Designer, not a face I invent.
    @Published var solveFailure: String?

    // LOGIC: WIRED v1 — the 1.6s timer is gone. Real HERE Routing v8 truck solve. The solve-generation
    //        ticket is unchanged and still the whole race guard. A failure drops back to UNPLANNED and
    //        records why; no fixture fallback, never a solved-looking face over an unsolved route.
    func plan() {
        guard canPlan else { return }
        solveGeneration += 1
        let ticket = solveGeneration
        solveFailure = nil
        withAnimation { calc = .working }
        // ORDER-MIND §3 · prewarm on solve START so think-time is paid before the brief's deadline.
        // The solve IS the brief's trigger, so without this the first session is always cold and
        // always falls to reflex (VERIFIED on sim: mind.fallback preTripBrief deadline). Prewarming
        // here gives generation a head start while HERE is still solving.
        Task { @MainActor in JRMind.shared.prepare(for: .preTripBrief) }

        let stopNodes: [JRRouteNode] = stops.compactMap { s in
            guard let c = s.coordinate else { return nil }   // un-located stops cannot be routed through
            return JRRouteNode(id: s.letter, lat: c.latitude, lng: c.longitude)
        }
        let truck = isTruck
        // WIRED v1: real rig, when the active vehicle has one. All four or none — a partial rig
        // (e.g. height but no weight) is not enough to trust a HERE truck constraint, so it is
        // withheld rather than sent half-true. `nil` today for every vehicle: no capture surface
        // exists yet (see HereRouting.swift's header) — this is the model-side half of that gap.
        let rig: JRRigDimensions? = {
            guard let v = vehicle, let h = v.heightInches, let w = v.weightLb,
                  let l = v.lengthFt, let a = v.axles else { return nil }
            return JRRigDimensions(heightInches: h, weightLb: w, lengthFt: l, axles: a)
        }()

        solveTask?.cancel()
        solveTask = Task { [weak self] in
            guard let self else { return }
            let fix = await MainActor.run { JRLocation.shared.fix?.coordinate }
            var nodes: [JRRouteNode] = []
            if let fix { nodes.append(JRRouteNode(id: "__origin__", lat: fix.latitude, lng: fix.longitude)) }
            nodes.append(contentsOf: stopNodes)
            do {
                // LIVE TRAFFIC · ON sends the real departure moment so HERE prices the drive against
                // traffic; OFF sends nothing and HERE's time-blind default stands. The switch is the
                // ownership flag itself — no second source of truth.
                let departAt: Date? = trafficOn ? Date() : nil
                let sol = try await HereRouting.shared.solve(nodes: nodes, isTruck: truck, rig: rig,
                                                             departAt: departAt)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    guard ticket == self.solveGeneration, self.calc == .working else { return }
                    self.routeMiles = sol.miles
                    self.routeDriveMinutes = sol.driveMinutes
                    self.routeGeometry = sol.geometry
                    self.truckModeApplied = sol.truckModeApplied
                    self.rigDimensionsSupplied = sol.rigDimensionsSupplied
                    self.routeNoticeCodes = sol.noticeCodes
                    self.routeNotices = sol.notices
                    self.routeManeuvers = sol.maneuvers
                    // R1 EVIDENCE FOR DESIGNER'S DRAWING: every solve states whether it was checked
                    // against the driver's OWN rig. Without this the night walk yields opinions about
                    // the unchecked state; with it, it yields a log. `rig=his` only when he personally
                    // answered all four dimensions; `rig=generic` means HERE routed on its defaults
                    // and NOTHING may read as checked against his truck.
                    // ORDER-MIND · MOMENT 1: the pre-trip brief. The APP decides the moment fired
                    // (a solve completed); the MIND decides whether it is worth words and what words.
                    // Facts are pushed from state the glass already shows; the answer is audited
                    // before it can reach the mouth; a miss falls to the reflex template silently.
                    self.speakPreTripBrief()
                    // ORDER-WIRE · the switch states and the notice count join the solve line, so ON
                    // vs OFF is provable from the log and a paid restriction check can be seen
                    // arriving instead of being taken on faith.
                    let caps = self.appliedCapabilities.sorted().joined(separator: "+")
                    JRFlightRecorder.log("solve.ok", String(format: "%.1fmi %.0fmin geo=%dpts truck=%@ rig=%@ caps=%@ notices=%d%@",
                                                            sol.miles, sol.driveMinutes, sol.geometry.count,
                                                            self.isTruck ? "yes" : "no",
                                                            sol.rigDimensionsSupplied ? "his" : "generic",
                                                            caps.isEmpty ? "none" : caps,
                                                            sol.noticeCodes.count,
                                                            sol.noticeCodes.isEmpty ? "" : " [" + sol.noticeCodes.joined(separator: ",") + "]"))
                    // FUEL BUDDY (Anchor ticket 2026-08-18, Part 2): fires ON ROUTE BUILD, here and
                    // only here — never in the background, never a monitor. On a recalc its own gate
                    // decides whether the corridor moved enough to spend a call. Today the engine is
                    // entitlement-gated OFF (procurement unruled) and returns honest dead ends; this
                    // call is the permanent seam, not a stub to remove.
                    _ = FuelBuddy.considerFiring(route: sol.geometry, isTruck: truck)
                    withAnimation(DS.Motion.raise) { self.calc = .done; self.routeOptimized = true }
                    // THRESH · the HOME BY decision, journalled so it is device-provable BEFORE the
                    // Canvas-7 gauge (blocked on the datum tray) can show it. dormant vs amber is the
                    // gauge half of this ticket; here is its proof on every solve. Logged AFTER
                    // calc=.done so finishDate/homeByDeltaMinutes compute.
                    // A7 · THE GAUGE SHOWS ITS ARITHMETIC. Two false-amber defects shipped because
                    // the inputs were invisible and only a driver could catch the output. The line
                    // now carries finish, the rolled target and the delta, so a wrong amber is one
                    // grep instead of a walk.
                    let fin = self.finishDate.map(Self.clockLabel) ?? "none"
                    // HMBY · log the RESOLVED target (what the gauge actually compared against) and
                    // the leave-by, not just the raw picker value. Three defects on this gauge hid
                    // because the inputs were invisible; a fourth cannot.
                    let tgt = self.targetSet ? Self.clockLabel(self.resolvedTarget()) : "unset"
                    let lv  = self.leaveByLabel ?? "none"
                    JRFlightRecorder.log("homeby.state", self.homeByLate
                        ? "amber late=\(self.homeByDeltaMinutes ?? 0)min thr=\(Thresholds.value(ruled: .runningLate))min finish=\(fin) target=\(tgt) leaveBy=\(lv)"
                        : "dormant delta=\(self.homeByDeltaMinutes.map(String.init) ?? "no-target")min thr=\(Thresholds.value(ruled: .runningLate))min finish=\(fin) target=\(tgt) leaveBy=\(lv)")
                }
            } catch {
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    guard ticket == self.solveGeneration, self.calc == .working else { return }
                    self.solveFailure = error.localizedDescription
                    self.routeMiles = nil; self.routeDriveMinutes = nil
                    self.routeGeometry = []; self.routeNoticeCodes = []; self.routeNotices = []
                    self.routeManeuvers = []
                    JRFlightRecorder.log("solve.fail", error.localizedDescription)
                    withAnimation(DS.Motion.raise) { self.calc = .idle; self.routeOptimized = false }
                }
            }
        }
    }
    /// COMMIT TO THE DRIVE — and this is the transition, in one place. The screen flag flips and the
    /// camera pushes in on the SAME map the driver was just looking at. Nothing unmounts, nothing fades
    /// through black, and the route stays drawn underneath.
    /// A qualifying truck routed without the driver's own dimensions — the §9E precondition.
    var rigUnchecked: Bool { isTruck && !rigDimensionsSupplied }

    func acceptRun() {
        // §9E PLAN-TIME CARD (Canvas turn 22) · a qualifying truck routed against a rig we never
        // checked must not roll on an assumption. Hard by STRUCTURE — a blocking card — never by
        // colour (no amber; §9E takes no new light, V17). "Run it anyway" is the explicit acceptance
        // R1 requires (can't be run past without the tap); "Check my rig" opens the dimensions.
        if rigUnchecked && !rigRunAccepted {
            JRFlightRecorder.log("rig.gate", "shown miles=\(milesLabel) finish=\(finishAnchor.time ?? "—")")
            askConfirm(
                title: "Before you run it",
                body: "Planned for a rig we haven't checked against these roads. The \(milesLabel) mi and \(finishAnchor.time ?? "—") are real. Whether \(vehicleName) clears every bridge, turn and low limit on this line isn't verified. You can run it — just run it knowing that.",
                label: "Run it anyway",
                cancelLabel: "Check my rig",
                glyph: "questionmark.circle",
                destructive: false,                       // data cream, NO new light
                onCancel: { [weak self] in self?.showSheet(.vehicle); JRFlightRecorder.log("rig.gate", "check-my-rig") },
                action:   { [weak self] in self?.rigRunAccepted = true; JRFlightRecorder.log("rig.gate", "run-anyway"); self?.acceptRun() }
            )
            return
        }
        if driveStartedAt == nil { driveStartedAt = Date() }
        earState = .ok            // re-entry re-tries the ear; the runtime re-writes if still down
        withAnimation(DS.Motion.raise) { screen = .drive }
        withAnimation(.easeInOut(duration: 1.15)) { camZoom = 1.42 }
    }
    /// Leaving the drive pulls the camera back out the same way it went in. Symmetric, so the return
    /// reads as the same move reversed rather than as a second, different transition.
    func leaveDrive() {
        withAnimation(DS.Motion.raise) { screen = .route }
        withAnimation(.easeInOut(duration: 0.9)) { camZoom = 1.0 }
    }

    /// THE ONE INVALIDATION GATE. Unconditional: any non-idle state drops to idle, so an edge made
    /// mid-solve is not silently ignored the way the old `if calc == .done` guard ignored it. Nothing
    /// may write `calc` directly — every route-input change routes through here, one law, one gate.
    // LOGIC: reroute triggers — stop set, stop order, effective dwell, vehicle, target, and any
    //        capability or objective that alters the solve request. All of them land here.
    func unplan() {
        guard calc != .idle else { return }
        solveGeneration += 1          // orphan any solve already in flight
        solveTask?.cancel()
        calc = .idle
        routeOptimized = false
        // LOGIC: WIRED v1 — the solve's OUTPUT dies with the solve. Real miles left on screen under an
        //        invalidated route is the same lie as a stale ETA.
        routeMiles = nil; routeDriveMinutes = nil
        routeGeometry = []; routeNoticeCodes = []; routeNotices = []; routeManeuvers = []
        truckModeApplied = false
        rigDimensionsSupplied = false
        rigRunAccepted = false          // §9E · acceptance was for the route just invalidated
        solveFailure = nil
    }

    // MARK: quick-add chips — the daisy-chain motion (tap, tap, tap)
    //
    // Tapping a chip drops that place into the route: A is wherever the driver physically is, B is the
    // tapped place. Removing it animates the chip back to its exact original slot.
    //
    // THERE IS DELIBERATELY NO "ROUND TRIP" / "RETURN" CONTROL, here or anywhere: the system does not
    // know where the driver started and does not need to, so claiming a round trip would be dishonest.
    // An endpoint is just the last stop they chose to add, placed with the identical mechanism as every
    // other stop — and it is never required (doctrine law 8: never force a decision they didn't ask for).
    func addChip(_ c: Chip, fromRouteScreen: Bool = true) {
        withAnimation(DS.Motion.settle) {
            let letter = String(Character(UnicodeScalar(UInt8(65 + stops.count))))
            let hrs = places.first { $0.addr == c.addr }?.hours
            stops.append(Stop(letter: letter, name: c.name, street: c.addr,
                              bizHours: hrs, hoursTone: hrs == nil ? .unknown : .provider,
                              source: "SAVED", baseProv: .driver, dwell: nil, chipID: c.id,
                              isNew: !fromRouteScreen))
            usedChipIDs.insert(c.id)
            unplan()
        }
    }
    // returnChip was retired 2026-08-19 alongside the per-row × (its only caller). It was redundant with
    // removeStop, which already returns a chip-sourced stop's chip (usedChipIDs.remove(cid)); the J4
    // swipe-to-remove and clearAllStops both go through removeStop, so chip return is fully preserved.

    /// Mint a new chip, bound to a place the driver ALREADY has — a saved place or a recent stop.
    /// HARD CONSTRAINT: no address search, no address lookup, no "help me find a place" in this flow.
    /// JRI does not find addresses. This is a line we do not cross.
    func mintChip(name: String, icon: String, addr: String) {
        withAnimation(DS.Motion.settle) {
            chips.append(Chip(icon: icon, name: name.isEmpty ? "Saved" : name, addr: addr))
        }
    }

    /// x7mb §5/§6 · clear all stops. DELIBERATELY a loop over the existing lawful paths rather than a
    /// new bulk mutation: `removeStop` already returns chips to their slots, and `removeCapability`
    /// already documents that nothing about that path may imply money comes back (v8kt: RouteFuel
    /// stays spent — the confirmation says so out loud). Clearing stops clears Tune: RULED, v8kt §4.
    func clearAllStops() {
        while let s = stops.first { removeStop(s.id) }
        for name in Array(appliedCapabilities) { removeCapability(name) }
    }

    func removeStop(_ id: UUID) {
        withAnimation(DS.Motion.settle) {
            if let i = stops.firstIndex(where: { $0.id == id }), let cid = stops[i].chipID {
                usedChipIDs.remove(cid)   // a deleted chip-stop always gives its chip back
            }
            stops.removeAll { $0.id == id }
            relabel(); unplan()
        }
    }
    /// REORDER — the driver's sequence is the route, so this is a real edit, not a cosmetic one.
    // WIRE: reorder → full re-solve in the new sequence (HERE v8/routes) [routeInputsChanged]
    func moveStop(from: Int, to: Int) {
        guard stops.indices.contains(from), to >= 0, to < stops.count, from != to else { return }
        let s = stops.remove(at: from)
        stops.insert(s, at: to)
        relabel()
        unplan()
    }
    func moveStop(_ id: UUID, up: Bool) {
        guard let i = stops.firstIndex(where: { $0.id == id }) else { return }
        let j = up ? i - 1 : i + 1
        guard stops.indices.contains(j) else { return }
        stops.swapAt(i, j); relabel(); unplan()
    }
    func setDwell(_ id: UUID, _ minutes: Int) {
        guard let i = stops.firstIndex(where: { $0.id == id }) else { return }
        stops[i].dwell = minutes
        unplan()          // the totals just changed; the solved route is stale
    }
    // ── PICKING (TICKET-20260818T2220-PICK) — mark first, commit on Done ─────────────────────────────
    //
    // Designer withdrew the illegal Model file it first shipped for this; the STATE is Builder's, and
    // here it is. A pick is a MARK, not a stop: touching a result marks it (and remembers the ORDER),
    // touching it again unmarks it, and Done commits every mark into a real stop IN MARK ORDER. Nothing
    // reaches the route until Done — so a marked place is never a stop, which is exactly why the dedup
    // James asked about "falls out": no stop card exists for a mark, and addedAddrs only filters
    // committed stops, so a place is visible in exactly one place at a time and can never appear twice.
    //
    // The letter is the mark's INDEX, so removing a mark renumbers the rest for free with no row moving:
    // unpick A and the old B is now index 0 -> "A".
    enum PickSource { case place(Place), recent(Recent), web(Recent) }
    struct Pick: Identifiable { let id: String; let source: PickSource }
    @Published var picks: [Pick] = []
    /// BUG (James, 2026-08-19): "if I add a stop then click into search to add another the original
    /// is never added." A staged web pick resolved its placeID out of `webPlaceIDs`, which
    /// `searchWeb` REPLACES wholesale on every new search — so typing a second query erased the
    /// first pick's id and it was silently dropped at commit (`pick.commit.fail`). The pick must be
    /// SELF-CONTAINED: snapshot its placeID the instant it is staged, keyed by the pick id, so a
    /// later search cannot reach back and orphan it.
    private var stagedWebIDs: [String: String] = [:]

    /// A→Z from a zero-based index (the mark's position). Beyond 26 it just keeps counting in source.
    private static func pickLetter(_ i: Int) -> String { String(Character(UnicodeScalar(UInt8(65 + min(i, 25))))) }
    /// The letter to paint on a result row, or nil if it is unmarked. Drives the whole glyph slot.
    func pickLetter(forKey key: String) -> String? {
        guard let i = picks.firstIndex(where: { $0.id == key }) else { return nil }
        return Self.pickLetter(i)
    }
    /// Mark or unmark. Order is append order; removal renumbers by virtue of being index-based.
    func togglePick(key: String, source: PickSource) {
        withAnimation(DS.Motion.settle) {
            if let i = picks.firstIndex(where: { $0.id == key }) {
                picks.remove(at: i); stagedWebIDs[key] = nil
            } else {
                picks.append(Pick(id: key, source: source))
                // Snapshot the placeID NOW, while this search's dictionary is still live.
                if case .web(let r) = source { stagedWebIDs[key] = webPlaceIDs[r.id] }
            }
        }
        JRFlightRecorder.log("pick.toggle", "\(key) n=\(picks.count)")
    }
    /// The placeID a pick was staged with — survives later searches, unlike `webPlaceIDs[r.id]`.
    private func stagedWebID(_ p: Pick) -> String? {
        if let pid = stagedWebIDs[p.id] { return pid }
        if case .web(let r) = p.source { return webPlaceIDs[r.id] }   // same-search fallback
        return nil
    }
    var hasPicks: Bool { !picks.isEmpty }

    // MARK: SITE — confirm a searched place on the map (ORDER-20260819T0848-SITE)
    //
    // Two taps: the FIRST selects a result (togglePick — it goes green); the SECOND, on an already-
    // selected result, is the commitment — the list collapses (WITHOUT committing: picks and the query
    // survive, so "back to list" returns to exactly where he was) and the map flies in and drops a
    // precise pin so he can answer one question: is this the right yard? Adding the stop is the place-
    // card's act (Designer, ticketed separately) — this half is the flight, the pin and the state a
    // card drops into. FLAGGED to Anchor: this makes retap CONFIRM rather than UNPICK, and it reshapes
    // the batch multi-pick + Done model into select→confirm; Done still commits picks as the interim
    // add path until the card lands. See the receipt's DECISION-REQUIRED.
    struct ConfirmingPlace: Identifiable { let id = UUID(); let name: String; let coord: CLLocationCoordinate2D }
    /// The place being looked at on the map. Set only once a PRECISE coordinate is in hand. nil = none.
    @Published var confirmingPlace: ConfirmingPlace?

    /// SECOND TAP on a selected result. Resolves a precise coordinate (Places Details for a web result;
    /// the stored coordinate for a saved place), then flies + pins. A place we cannot locate precisely
    /// does NOT fly — a pin "somewhere in the block" confirms nothing (§11: never a faked position).
    @MainActor func confirmPlace(key: String, source: PickSource) async {
        let name: String
        let coord: CLLocationCoordinate2D?
        switch source {
        // Only a WEB result carries a resolvable geocode (placeID → Places Details). A saved Place and a
        // Recent hold only an address STRING, so they cannot be flown to precisely yet — confirming
        // those needs a geocode step (follow-up), and until then they do not fly rather than drop a pin
        // "somewhere in the block" (§11). ORDER-SITE's core case — a fresh search — is the web path.
        case .place(let p):  name = p.name;  coord = nil
        case .recent(let r): name = r.title; coord = nil
        case .web(let r):
            name = r.title
            let pid = stagedWebIDs[key] ?? webPlaceIDs[r.id]
            if let pid, let rp = try? await PlacesService.shared.resolve(pid) {
                coord = rp.coordinate
            } else { coord = nil }
        }
        guard let c = coord else {
            if case .web = source { webSearchError = "Couldn't locate that place to show it." }
            JRFlightRecorder.log("confirm.fail", name)
            return
        }
        confirmingPlace = ConfirmingPlace(name: name, coord: c)
        addingStops = false; keyboardUp = false           // collapse the list, but PRESERVE picks + draft
        JRFlightRecorder.log("confirm.fly", String(format: "%@ %.5f,%.5f", name, c.latitude, c.longitude))
        WorldController.shared.confirmPlace(c)
    }

    /// Return to the list from a confirmation (Designer draws the control; this is the state move). The
    /// list is untouched — same query, same green selections, right where he left them.
    func backToList() {
        confirmingPlace = nil
        addingStops = true
    }

    // MARK: the customer card (PLACE-CARD-C · James, 2026-08-19: "if I click trader joes you fly me to
    // trader joes … if I double tap show me that new customer card")
    //
    // SESSION ONLY — which stop's card is up. While it is, the screen holds ONE question (the card's
    // own collision rule): the HUD and the window's controls hide, returning when he answers.
    @Published var cardStopID: UUID?
    var cardStop: Stop? { stops.first { $0.id == cardStopID } }

    /// Single tap on a drive-order chip: fly to that stop. Reuses the SITE confirm camera — same
    /// species of move ("go close and look at a place"), one implementation (ONCE). The stop's own
    /// lettered pin is already on the ground there; nothing new is drawn.
    @MainActor func flyToStop(_ id: UUID) {
        guard let s = stops.first(where: { $0.id == id }), let c = s.coordinate else {
            JRFlightRecorder.log("chip.fly.fail", "no coordinate")
            return
        }
        JRFlightRecorder.log("chip.fly", s.name)
        WorldController.shared.confirmPlace(c)
    }

    /// Double tap: the customer card, over the yard — fly AND raise the card.
    @MainActor func openCard(_ id: UUID) {
        withAnimation(DS.Motion.raise) { cardStopID = id }
        flyToStop(id)
        JRFlightRecorder.log("card.open", cardStop?.name ?? "?")
    }

    /// DONE COMMITS THE MARKS (never discards them). Web marks need a Details resolve for real coords;
    /// they are resolved FIRST, then everything is appended in strict mark order — so async never
    /// scrambles the sequence. A web resolve that fails is dropped honestly (no fake stop, §11), never
    /// silently reordered. Sync marks (saved place / recent) append directly. One unplan at the end.
    func commitPicks() {
        guard !picks.isEmpty else { return }
        let ordered = picks
        picks = []
        let ids = stagedWebIDs; stagedWebIDs = [:]     // snapshot travels with this commit
        JRFlightRecorder.log("pick.commit", "n=\(ordered.count)")
        Task { @MainActor in
            var web: [String: ResolvedPlace] = [:]
            for p in ordered {
                if case .web = p.source, let pid = ids[p.id] {
                    web[p.id] = try? await PlacesService.shared.resolve(pid)
                }
            }
            withAnimation(DS.Motion.settle) {
                for p in ordered {
                    switch p.source {
                    case .place(let pl):  self.appendCommittedPlace(pl)
                    case .recent(let r):  self.appendCommittedPlace(Place(name: r.title, addr: r.sub))
                    case .web(let r):
                        if let rp = web[p.id] { self.appendCommittedWeb(rp) }
                        else { JRFlightRecorder.log("pick.commit.fail", "web \(r.title)") }
                    }
                }
                self.unplan()
            }
        }
    }

    /// A committed saved-place/recent mark. Same shape addPlaceAsStop uses, minus its own unplan (the
    /// batch unplans once). Letter is the append position, so the route reads in mark order.
    private func appendCommittedPlace(_ p: Place) {
        let letter = Self.pickLetter(stops.count)
        stops.append(Stop(letter: letter, name: p.name, street: p.addr,
                          bizHours: p.hours, hoursTone: p.hours == nil ? .unknown : .provider,
                          source: "SAVED", baseProv: .driver, dwell: nil))
        JRFlightRecorder.log("stop.add", "pick \(p.name)")
    }
    /// A committed web mark — real provider coords, .system provenance, no silent rolodex save (§ ruled).
    private func appendCommittedWeb(_ r: ResolvedPlace) {
        let letter = Self.pickLetter(stops.count)
        stops.append(Stop(letter: letter, name: r.name, street: r.address,
                          bizHours: r.todayHours, isOpen: r.isOpenNow ?? true, phone: r.phone,
                          hoursTone: r.todayHours == nil ? .unknown : .provider,
                          source: "WEB", baseProv: .system, dwell: nil,
                          lat: r.coordinate.latitude, lon: r.coordinate.longitude))
        JRFlightRecorder.log("stop.add", "pick web \(r.name)")
    }

    /// TICKET-RECH §2 · IS THE KEYBOARD COVERING THE WINDOW. Designer's drawing needs exactly one
    /// boolean, true/false with nothing between — the window's Done face is PRESENT or ABSENT, never
    /// dimmed. How it is observed is Builder's: RouteHub owns the field's @FocusState, so it publishes
    /// the truth here and every surface reads the same value. (Not derived from a notification: the
    /// focus state IS the fact, and one source cannot disagree with itself.)
    @Published var keyboardUp = false

    /// FOCUS THE FIELD WHEN THE TRAY OPENS (the complaint that started the ticket). searchFocused is a
    /// @FocusState private to RouteHub, unreachable from the window the driver actually taps — so the
    /// window raises this flag and RouteHub, which owns the focus, honours it and clears it.
    @Published var focusSearchRequested = false

    /// hoursLine (paint value): the hours WHOLE — no "Open" prefix, no date (it is today). "No hours on
    /// file" stays verbatim (James ruled it). The provider's own time text is never reformatted (§11).
    func hoursLine(_ s: Stop) -> String { s.bizHours ?? "No hours on file" }

    /// STOP-CARD locator (paint value): appears ONLY when another stop shares this one's name, and then
    /// only the street with its house number dropped — the fragment that separates them. Unique names
    /// carry none, which is what buys the row height back.
    func stopLocator(_ s: Stop) -> String? {
        guard stops.contains(where: { $0.id != s.id && $0.name.caseInsensitiveCompare(s.name) == .orderedSame }) else { return nil }
        let street = s.street.trimmingCharacters(in: .whitespaces)
        // drop a leading house number ("233 W Santa Clara St" -> "W Santa Clara St")
        if let sp = street.firstIndex(of: " "), street[..<sp].allSatisfy(\.isNumber) {
            return String(street[street.index(after: sp)...])
        }
        return street.isEmpty ? nil : street
    }

    func addPlaceAsStop(_ p: Place, fromRouteScreen: Bool = true) {
        let letter = String(Character(UnicodeScalar(UInt8(65 + stops.count))))
        stops.append(Stop(letter: letter, name: p.name, street: p.addr,
                          bizHours: p.hours, hoursTone: p.hours == nil ? .unknown : .provider,
                          source: "SAVED", baseProv: .driver, dwell: nil, isNew: !fromRouteScreen))
        unplan()
    }
    private func relabel() {
        for i in stops.indices { stops[i].letter = String(Character(UnicodeScalar(UInt8(65 + i)))) }
    }

    // MARK: vehicles
    // WIRE: select vehicle → active vehicle profile on the route request [CDState]
    // LOGIC: a vehicle change invalidates the solve — it's in the same funnel as a stop edit.
    func selectVehicle(_ i: Int) {
        guard vehicles.indices.contains(i) else { return }
        withAnimation(DS.Motion.settle) {
            activeVehicle = i
            // WIRED v1: this line is now a no-op — truckCheckOn is never written true (see its own
            // doc comment, BUG-x4nq). Left in place rather than deleted: its ORIGINAL intent — a car
            // has no truck check to procure — may belong on appliedCapabilities instead (does
            // switching to a car un-apply a purchased "Truck check", refund-free per removeCapability's
            // own law?). That is a real product question I am not answering by assumption here.
            if !vehicles[i].isTruck { truckCheckOn = false }
            unplan()
        }
    }
    /// Onboarding picks a class rather than a saved vehicle — select the matching one if it exists,
    /// otherwise add it.
    /// The bar tile's glyph — the ACTIVE vehicle's own, never a hardcoded truck
    /// (BUG-20260813T211200-9d33). No vehicle yet = an honest question mark, not a default rig.
    var vehicleGlyph: String { vehicle?.icon ?? "questionmark.circle" }

    // FOUND AND FIXED (James, ORDER-rigdims-review): the vehicle-setup screen already captured real
    // height/weight/length/axles into session state (vHeightFt etc.) and folded them into `detail`
    // as a display string — but `detail` is just text. The four NUMBERS never reached `Vehicle`'s
    // dimension fields, so every truck solve kept running on HERE's generic defaults regardless of
    // what the driver dialed in. The surface existed; the wire from it didn't.
    func selectOrAdd(kind: String, isTruck: Bool, detail: String,
                     heightInches: Double? = nil, weightLb: Double? = nil,
                     lengthFt: Double? = nil, axles: Int? = nil) {
        if let i = vehicles.firstIndex(where: { $0.name.hasPrefix(kind) }) {
            // Re-saving an existing vehicle must also update its dimensions — a driver correcting his
            // rig's numbers is exactly the case that was silently doing nothing before this fix.
            vehicles[i].detail = detail
            vehicles[i].heightInches = heightInches
            vehicles[i].weightLb = weightLb
            vehicles[i].lengthFt = lengthFt
            vehicles[i].axles = axles
            selectVehicle(i)
            return
        }
        let icon = isTruck ? "box.truck.fill" : (kind == "Van" ? "bus" : "car.fill")
        vehicles.append(Vehicle(name: kind, icon: icon, isTruck: isTruck, detail: detail,
                                heightInches: heightInches, weightLb: weightLb,
                                lengthFt: lengthFt, axles: axles))
        selectVehicle(vehicles.count - 1)
    }

    // MARK: paid picks
    // WIRE: apply → burn from wallet, enable that capability's flag on the route request
    // LOGIC: ONE capability per transaction. The batch/basket model is deleted — there is no pending
    //        selection to accumulate, so there is nothing to "review". A tile is ON only after its own
    //        confirmed burn.
    // LOGIC: P1-3 · the wallet gate is the ONLY thing between an ask and a burn, so the burn asserts
    //        rather than clamps. Money surfaces don't get to be approximately right.
    func applyCapability(_ name: String) {
        let cost = Self.capabilityCost[name] ?? 0
        guard !appliedCapabilities.contains(name) else { return }   // never re-burn
        guard diamonds >= cost else { return }                      // never sell below price
        withAnimation(DS.Motion.settle) {
            diamonds -= cost
            appliedCapabilities.insert(name)
            // WIRED v1 (BUG-x4nq): NOT `truckCheckOn = true`. A purchase is not a verification — see
            // the field's own doc comment. §9D's hard block reads appliedCapabilities, below.
            addedPaid = appliedCapabilities
            // A capability that alters the solve request invalidates the solve — buying the truck check
            // on a planned route must not leave the non-truck plan standing as truth.
            unplan()
        }
    }
    func canAfford(_ name: String) -> Bool { diamonds >= (Self.capabilityCost[name] ?? 0) }

    /// Turn an applied capability OFF. It stops shaping the route and the solve invalidates.
    // WIRE: off → drop the capability flag from the solve request
    // LOGIC: NO REFUND. Turning something off is not a return, and refund remains an unruled money
    //        SEAM — so the wallet does not move here and the tile says so before the driver commits.
    //        Nothing about this path may imply money comes back.
    func removeCapability(_ name: String) {
        guard appliedCapabilities.contains(name) else { return }
        withAnimation(DS.Motion.settle) {
            appliedCapabilities.remove(name)
            // WIRED v1 (BUG-x4nq): truckCheckOn was never written by this path's counterpart either
            // — nothing to undo here.
            addedPaid = appliedCapabilities
            unplan()
        }
    }
    // P2-5 · `buyTruckCheck()` is deleted. It had no call sites, a hard-coded cost and no
    // already-applied guard — a double-tap on whatever surface wired to it would double-burn.
    // Anything that needs to procure goes through `applyCapabilities`, which is gated and priced
    // from the catalog.

    // MARK: target — today's single time anchor
    // WIRE: target → solver input #5. Leave-by solves forward from the start; done-by pins the LAST
    //       stop and solves backward (net-new engine work — not free).
    // LOGIC: P2-4 · the target anchors the solve in this shell, so every change invalidates. Views call
    //        these intents; nothing writes `targetMode`, `targetTime` or `targetSet` directly.
    func setTargetMode(_ m: TargetMode) {
        withAnimation(DS.Motion.settle) { targetMode = m; unplan() }
    }
    func commitTarget(_ t: Date) {
        withAnimation(DS.Motion.settle) { targetTime = t; targetSet = true; unplan() }
    }

    // MARK: arrival and completion — C5, the ruled split
    //
    // WIRE: arrive → record presence + start the dwell clock [visit record]
    // WIRE: complete → close the stop, advance the run [visit record + run coverage]
    // LOGIC: arriving does NOT complete. A driver can sit at a dock for an hour, and the stop stays open
    //        the whole time — only they say when it's done. Nothing auto-completes on a timer, on
    //        departure, or on proximity loss.

    /// The stop the driver is working right now: the first one not yet completed.
    var currentStop: Stop? { stops.first { !$0.isComplete } }
    var arrivedStop: Stop? { stops.first { $0.isArrived } }

    // `arrive(_:)` is RETIRED (…-b6a9). It wrote `arrivedAt = Date()` with no notion of the sensed
    // time, so a late confirm recorded the tap instead of the arrival. `confirmArrival` is the one door.
    /// Behind a deliberate 3-second hold in the view — never a tap.
    func complete(_ id: UUID) {
        guard let i = stops.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(DS.Motion.raise) {
            if stops[i].arrivedAt == nil { stops[i].arrivedAt = Date() }   // completing implies presence
            stops[i].completedAt = Date()
        }
        // Last stop done → the RUN is over. Not a bare hop back to the hub: a finished run is a fact
        // worth closing deliberately, and it's the only thing that can create a saved route.
        // WIRE: run end → visit records + run coverage; saving writes a reusable route [RouteLedger]
        if stops.allSatisfy({ $0.isComplete }) { endRun() }
    }
    /// The run is done. Nothing is saved yet — keeping it is the driver's choice, and declining must
    /// discard cleanly rather than leaving a half-saved route behind.
    func endRun() {
        let names = stops.map(\.name)
        finishedRun = SavedRoute(
            name: names.count > 1 ? "\(names.first!) → \(names.last!)" : (names.first ?? "Run"),
            stopCount: stops.count,
            finishedAt: Date(),
            // p2 sweep (-46): this string renders on the Run finished card — "dwell" is not a driver
            // word there either. Same plain phrase as the tile family: time at stops.
            summary: "\(stops.count) stops" + (dwellMinutes.map { " · \(Self.plainDuration($0)) at stops" } ?? "")
        )
        withAnimation(DS.Motion.settle) { screen = .route; sheet = .runComplete }
    }
    func keepRun() {
        if let r = finishedRun ?? lastRun { savedRoutes.insert(r, at: 0) }
        lastRun = nil
        clearRun()
    }
    /// The ONLY path that destroys the run, and it takes an explicit "Don't keep it".
    func discardRun() {
        lastRun = nil
        clearRun()
    }
    /// Dismissal — the ✕, a drag, anything that isn't an answer. The run parks instead of dying.
    func parkRun() {
        if let r = finishedRun { lastRun = r }
        clearRun()
    }
    /// Keep a run that was parked earlier, from Saved routes.
    func keepLastRun() {
        if let r = lastRun { savedRoutes.insert(r, at: 0); lastRun = nil }
    }
    func dropLastRun() { withAnimation(DS.Motion.settle) { lastRun = nil } }
    private func clearRun() {
        withAnimation(DS.Motion.settle) {
            finishedRun = nil
            stops.removeAll()
            usedChipIDs.removeAll()
            unplan()
            sheet = nil
        }
    }

    // MARK: the web tier
    //
    // WIRE: web row → AddressSearchService (HERE Autosuggest), bias = precise fix only [CDState.searchBias]
    // WIRE: pick → addSearchResult — lands .system with provider coords, auto-saves to places
    // LOGIC: a picked web result is BLUE/system provenance, never green. The system found it; the driver
    //        hasn't confirmed it. Only the driver's own confirmation earns green.
    // LOGIC: ARCH-072 — the wired app refuses an address it cannot geocode at ADD time. It is never
    //        stored as an unlocated place, so there is no "unlocated" state to design for here.

    /// Stand-in results. Always available for any query of 3+ characters, so a blank first run can always
    /// add its first stop — which is the entire point of this tier.
    /// Threshold for the WEB tier only — the driver's own places filter from the first character. Two,
    /// not three, so a two-letter sim search ("AS") still reaches the web row. Designer's call per §A.
    static let webMinChars = 2

    // ── REAL WEB SEARCH (WIRED v1) ────────────────────────────────────────────────────────────────
    // Designer's fixture `webCatalog` is retired. The web tier now calls Google Places Autocomplete,
    // biased to the live GPS fix when there is one. The view renders the SAME [Recent] rows; only the
    // data and its timing changed (async), so zero pixels move.
    /// Live suggestions for the web tier, published so the async result reaches the list.
    @Published var webHits: [Recent] = []
    @Published var webSearching = false
    /// The provider's own words when a search fails — surfaced, never a silent empty (§11/§13.12).
    @Published var webSearchError: String?
    /// Recent.id → Google placeID, so a pick can resolve real coordinates. Only the driver's actual
    /// pick spends a Details call; typing spends only Autocomplete.
    private var webPlaceIDs: [UUID: String] = [:]
    private var webSearchTask: Task<Void, Never>?

    /// The view still calls this each render; it now returns the async results rather than a fixture.
    /// The search itself is TRIGGERED explicitly (the driver opens the web tier / edits the query),
    /// never by this read — a network call per render would be real money per keystroke (§13A).
    func webResults(for q: String) -> [Recent] { webHits }

    /// FIRE THE REAL SEARCH. Debounced so a typing driver spends one Autocomplete call per pause, not
    /// one per keystroke. Called from the web tier when it opens and when the query changes.
    func searchWeb(_ raw: String) {
        webSearchTask?.cancel()
        let q = raw.trimmingCharacters(in: .whitespaces)
        guard q.count >= Self.webMinChars else { webHits = []; webSearching = false; webSearchError = nil; return }
        webSearching = true; webSearchError = nil
        webSearchTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)   // the pause that reads as "stopped typing"
            guard !Task.isCancelled, let self else { return }
            let fix = await MainActor.run { JRLocation.shared.fix?.coordinate }
            do {
                let sugg = try await PlacesService.shared.suggest(q, near: fix)
                guard !Task.isCancelled else { return }
                // Built functionally (not a mutating loop) so nothing mutable crosses the await below —
                // a captured `var` across an actor hop is a hard error under Swift 6 concurrency checking.
                let rows: [Recent] = sugg.map { Recent(title: $0.primary, sub: $0.secondary.isEmpty ? $0.primary : $0.secondary, metres: $0.metres) }
                let ids: [UUID: String] = Dictionary(uniqueKeysWithValues: zip(rows.map(\.id), sugg.map(\.id)))
                await MainActor.run {
                    self.webPlaceIDs = ids
                    self.webHits = rows
                    self.webSearching = false
                }
                // A8 · WHICH ENDPOINT SERVED IT. A cost claim once contradicted the code; now the
                // billed path is in the log. ranked ⇒ Text Search (one call, distance-sorted);
                // relevance ⇒ the Autocomplete fallback (no fix, or Text Search failed/empty).
                let src = rows.contains(where: { $0.metres != nil }) ? "textsearch" : "autocomplete"
                JRFlightRecorder.log("search.ok", "q=\(q) n=\(rows.count) src=\(src)")
            } catch {
                guard !Task.isCancelled else { return }
                // The failure is the answer. No fixture fallback, ever.
                await MainActor.run {
                    self.webHits = []; self.webSearching = false
                    self.webSearchError = error.localizedDescription
                }
                JRFlightRecorder.log("search.fail", error.localizedDescription)
            }
        }
    }

    // §C · The rolodex grows from where you go — auto-save stands. What was missing is the way OUT: a
    // web pick saved a place under whatever name came back, and nothing anywhere could remove it.
    // WIRE: delete place → remove from the driver's own places [CDPlaceModel]
    // LOGIC: deleting a place never touches the route. A stop already added is the driver's, and removing
    //        the shortcut they got it from must not silently edit today's work.
    func deletePlace(_ id: UUID) {
        withAnimation(DS.Motion.settle) { places.removeAll { $0.id == id } }
    }
    func deleteChip(_ id: UUID) {
        withAnimation(DS.Motion.settle) {
            chips.removeAll { $0.id == id }
            usedChipIDs.remove(id)
        }
    }

    /// A picked web result becomes a stop and joins the rolodex in one action.
    /// WIRED v1: the pick now resolves REAL coordinates (Google Places Details) before the stop exists.
    /// ARCH-072 — a stop is created ONLY once it has a geocode; an address that cannot be located is
    /// refused rather than stored as an unlocated place. Provenance is `.system` (the system found it),
    /// never `.driver` green — only the driver's own confirmation earns that.
    func addSearchResult(_ r: Recent) {
        guard let placeID = webPlaceIDs[r.id] else {
            // No placeID means we never had a real provider result for this row — refuse, don't fake.
            webSearchError = "Couldn't locate that place. Try again."
            return
        }
        Task { [weak self] in
            guard let self else { return }
            do {
                let resolved = try await PlacesService.shared.resolve(placeID)
                let hrs = resolved.todayHours
                await MainActor.run {
                    withAnimation(DS.Motion.settle) {
                        let letter = String(Character(UnicodeScalar(UInt8(65 + self.stops.count))))
                        self.stops.append(Stop(letter: letter, name: resolved.name,
                                               street: resolved.address,
                                               bizHours: hrs, isOpen: resolved.isOpenNow ?? true,
                                               phone: resolved.phone,
                                               hoursTone: hrs == nil ? .unknown : .provider,
                                               source: "WEB", baseProv: .system, dwell: nil,
                                               lat: resolved.coordinate.latitude,
                                               lon: resolved.coordinate.longitude))
                        // NO SILENT SAVE (James, ruled 2026-08-18). A web pick used to write itself
                        // into BOTH the driver's saved places and their recents without anyone asking —
                        // the app deciding on the driver's behalf what was worth keeping. A pick now
                        // adds the stop and NOTHING else; keeping a place becomes a deliberate act.
                        // The two appends that lived here are deleted, not commented-out or flagged.
                        self.unplan()
                    }
                }
                JRFlightRecorder.log("stop.add", "web \(resolved.name)")
            } catch {
                await MainActor.run { self.webSearchError = error.localizedDescription }
                JRFlightRecorder.log("stop.add.fail", error.localizedDescription)
            }
        }
    }

    /// Live dwell, from the moment presence was recorded. mm:ss while short, h:mm past an hour.
    func dwellElapsed(_ s: Stop, now: Date) -> String {
        guard let a = s.arrivedAt else { return "00:00" }
        let secs = max(0, Int(now.timeIntervalSince(a)))
        if secs >= 3600 { return String(format: "%d:%02d", secs / 3600, (secs % 3600) / 60) }
        return String(format: "%02d:%02d", secs / 60, secs % 60)
    }

    // MARK: confirm dialog
    func askConfirm(title: String, body: String, label: String, cancelLabel: String? = "Keep it",
                    glyph: String = "trash", destructive: Bool = true,
                    onCancel: (() -> Void)? = nil, action: @escaping () -> Void) {
        withAnimation(.easeInOut(duration: 0.2)) {
            confirm = Confirm(title: title, body: body, confirmLabel: label, cancelLabel: cancelLabel,
                              glyph: glyph, destructive: destructive,
                              action: action, onCancel: onCancel)
        }
    }
    func runConfirm() { let a = confirm?.action; withAnimation(.easeInOut(duration: 0.2)) { confirm = nil }; a?() }
    func cancelConfirm() {
        let c = confirm?.onCancel
        withAnimation(.easeInOut(duration: 0.2)) { confirm = nil }
        c?()
    }
}

// MARK: - deterministic fixtures

/// WHICH WALK THE PROTOTYPE OPENS ON. One word, one place.
///
/// simSeeded gives James a populated rolodex so a walk isn't spent typing. blank is the TRUE first run —
/// empty rolodex, web tier as the only way in — which is the bootstrap path and has to stay reachable
/// without hunting through declarations.
///
/// EITHER WAY THE ROUTE IS EMPTY. The landing page is clean in both modes; only the rolodex differs.
///
/// DELETE-ON-WIRE: none of this survives the transplant. Persistence fills places, recents, chips and
/// vehicles in the real app, and no demo data comes through. The seeds are not load-bearing.
enum SeedMode { case simSeeded, blank }

enum Fixtures {
    /// Flip to .blank to walk the true first run.
    static let mode: SeedMode = .simSeeded

    static var seededPlaces: [Place] { mode == .simSeeded ? places : [] }
    static var seededRecents: [Recent] { mode == .simSeeded ? recents : [] }
    static var seededChips: [Chip] { mode == .simSeeded ? chips : [] }
    static var seededVehicles: [Vehicle] { mode == .simSeeded ? vehicles : [] }

    /// Two vehicles on purpose: truck routing and car routing have to be comparable back to back, and
    /// switching between them is the fastest way to see the everything-button change face.
    static let vehicles: [Vehicle] = [
        .init(name: "Box truck · The Workhorse", icon: "box.truck.fill", isTruck: true,
              detail: "13'6\" · 26,000 lb · 26 ft · 2 axles", mpg: 8.5),
        .init(name: "Car · The Runaround", icon: "car.fill", isTruck: false,
              detail: "Truck check doesn't apply", mpg: 31),
    ]
    static let stops: [Stop] = [
        .init(letter: "A", name: "Sanctuary Warehouse", street: "18708 Devon Ave",
              bizHours: "8:00a–5:00p", hoursTone: .provider, source: "SAVED", baseProv: .driver, dwell: nil),
        .init(letter: "B", name: "Harbor Freight #241", street: "4400 Alameda Blvd",
              bizHours: nil, hoursTone: .unknown, source: "WEB", baseProv: .system, dwell: nil),
    ]
    /// Seeded from what would be the driver's OWN Garage entries — their addresses, their icons, their
    /// labels. NOT system defaults. Three to start; the plus affordance grows the row.
    // §B · SIM FIXTURE LAYER — reached only through the seeded* accessors above, so SeedMode is the one
    // switch. These seed the ROLODEX only; the route is empty in both modes.

    /// Three pre-minted quick-picks, each a real-looking full address.
    static let chips: [Chip] = [
        .init(icon: "house.fill", name: "Home", addr: "1142 Bridgeway, Sausalito, CA 94965"),
        .init(icon: "shippingbox.fill", name: "Depot", addr: "2000 Marina Blvd, San Leandro, CA 94577"),
        .init(icon: "suitcase.fill", name: "Office", addr: "555 Airport Blvd, Burlingame, CA 94010"),
    ]

    /// Faux saved places — every name contains "AS" per §B. Hours ride the seeds (DELETE-ON-WIRE):
    /// provider hours arrive with real Places data, never from a default.
    static let places: [Place] = [
        .init(name: "Ashby Yard", addr: "2901 Adeline St, Berkeley, CA 94703", hours: "7:00a–4:00p"),
        .init(name: "Cascade Distribution", addr: "1400 Marina Way S, Richmond, CA 94804", hours: "8:00a–5:00p"),
        .init(name: "Atlas Cold Storage", addr: "700 Beach St, San Francisco, CA 94109", hours: "6:00a–6:00p"),
    ]

    /// Faux recents — seeded so RECENT isn't permanently empty in sim. These need not relate to "AS".
    static let recents: [Recent] = [
        .init(title: "Pier 80 Gate", sub: "1 Cesar Chavez St, San Francisco, CA 94124"),
        .init(title: "Oakland Transfer", sub: "1100 7th St, Oakland, CA 94607"),
        .init(title: "Harbor Freight #241", sub: "4400 Alameda Blvd, Oakland, CA 94601"),
        .init(title: "Sanctuary Warehouse", sub: "18708 Devon Ave, Hayward, CA 94541"),
    ]

    /// The web catalogue the fixture search draws from — plausible places, all containing "AS".
    static let webCatalog: [Recent] = [
        .init(title: "Astor Freight Terminal", sub: "1355 Market St, San Francisco, CA 94103"),
        .init(title: "Cascade Rock & Sand", sub: "8200 Enterprise Way, Oakland, CA 94621"),
        .init(title: "Atlas Supply Co.", sub: "2410 Mariner Square Dr, Alameda, CA 94501"),
        .init(title: "Basalt Materials", sub: "3000 Hegenberger Rd, Oakland, CA 94621"),
        .init(title: "Aster Logistics", sub: "500 Forbes Blvd, South San Francisco, CA 94080"),
    ]
}
