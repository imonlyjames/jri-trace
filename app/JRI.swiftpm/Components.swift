//
//  Components.swift
//  JRI Skin
//
//  Shared primitives every screen reuses: the night backdrop, the brand mark, the persistent brand bar
//  (with the build stamp), the glass-card treatment, the eyebrow label, the bottom-sheet shell, the
//  stat-ribbon cell, and the schematic map stand-in (a PROPOSED degraded state, not what ships). All inline-styled
//  through DS tokens — no second palette, no per-screen chrome.
//

import SwiftUI
import CoreLocation

// MARK: - backdrop (CDBackground — token-derived, one palette / Night)

// -56pre · The Garage repaint defect (Builder, 2026-08-15) is HISTORY as of ORDER-MONO. It was a
// two-palette problem: a stored-property-free view could be skipped by SwiftUI while the screen around
// it repainted into the OTHER mode, leaving night text over a stale day ground — so mode-reading views
// carried a `mode` value to force a re-run on a flip. With one palette and no mode, tokens are static
// and never change under a live view, so there is no flip to force and the carrier is gone.
struct Backdrop: View {
    var body: some View { DS.Gradient.backdrop.ignoresSafeArea() }
}

// MARK: - THE CADENCE (identity kit 05, James's pick · cut JRI-D-08-19-11-15-00-BRAND)
//
// The pin + coloured wordmark are RETIRED (deleted, not kept as fallback — one mark, everywhere).
// The mark: three strokes leaning 14° forward — the name's three beats, stress on the middle. Solid
// cream · fine dashed signal-yellow · solid cream. TWO STATES ONLY: STILL (the permanent state — a
// premium mark earns permanence by shutting up) and SPEAKING (the centre line revolves like a belt
// while the intelligence talks, stops when the sentence ends). No urgency tempo — urgency belongs to
// the instrument's amber; the mark's only motion means "I am talking to you right now."
// NEVER DRAWN UPRIGHT (the kit's own named weakness: the lean IS the silhouette at small sizes).
// The name appears in the SECONDARY lockup only — uppercase, tracked wide, smaller than the mark,
// through setup only. No initials in type anywhere: the three beats are the initials.

struct CadenceMark: View {
    var size: CGFloat = 60          // stroke height; everything derives from it
    var speaking: Bool = false
    var onLight: Bool = false       // ochre exposure on paper; yellow on dark. Never both on one surface.
    @State private var phase: CGFloat = 0

    var body: some View {
        // JAMES (icon verdict, 2026-08-19), applied to the mark EVERYWHERE (one mark, no drift):
        // dashes were too fine — at small sizes they vanish and leave two cream bars with no cadence,
        // "the whole idea gone." THREE dashes now, thicker line (0.075 vs 0.055), pattern 0.22/0.17
        // so the column runs flush top to bottom.
        let w    = size * 0.20                    // solid beat width
        let gap  = size * 0.24
        let fine = max(2.0, size * 0.075)         // the accent is LIGHTER than its neighbours, on purpose
        let dash = size * 0.22
        HStack(spacing: gap) {
            Capsule().fill(DS.Color.brandCream).frame(width: w, height: size)
            VLine().stroke(onLight ? DS.Color.brandOchre : DS.Color.brandYellow,
                           style: StrokeStyle(lineWidth: fine, lineCap: .round,
                                              dash: [dash, size * 0.17], dashPhase: phase))
                .frame(width: fine, height: size)
            Capsule().fill(DS.Color.brandCream).frame(width: w, height: size)
        }
        .rotationEffect(.degrees(14))             // the lean — never upright
        .frame(width: size * 1.35, height: size * 1.12)
        .onChange(of: speaking) { _, on in
            if on {
                // the belt: dashes travel up over the top and back beneath — a phase loop
                withAnimation(.linear(duration: 0.7).repeatForever(autoreverses: false)) {
                    phase = -(dash + size * 0.17)
                }
            } else {
                withAnimation(.linear(duration: 0.15)) { phase = 0 }
            }
        }
        .accessibilityLabel(speaking ? "J R I — speaking" : "J R I")
    }

    private struct VLine: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: r.midX, y: r.minY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
            return p
        }
    }
}

/// The mark bound to J.R.'s live voice — for any surface where the mark stands for presence. The
/// revolve starts when the voice starts and stops when the sentence ends (JRVoice.speaking, kept
/// honest by the engines' own state + the system engine's new delegate).
struct JRPresenceMark: View {
    var size: CGFloat = 24
    @ObservedObject private var voice = JRVoice.shared
    var body: some View { CadenceMark(size: size, speaking: voice.speaking) }
}

/// THE TOP WORDMARK (B-3, picked by James 11:01 — SUPERSEDES the old boot ruling: the name no longer
/// dies after setup). Bare SF caps, tracked wide (~0.22em), cream at 82%, a breath of shadow, centred
/// in the notch's dead zone. NO housing, NO press state — it is not a control. It hides with the rest
/// of the chrome when a confirmation card owns the screen, and returns with it.
/// (Brand type is Familjen Grotesk in the kit; no font asset ships and ARCH-001 rules system type, so
/// this renders in the system face — flagged to Anchor as §3.1, never faked with a lookalike.)
struct CadenceName: View {
    var size: CGFloat = 14
    var body: some View {
        Text("JUST ROUTE IT")
            .font(DS.sansFixed(size, .bold)).tracking(size * 0.22)
            .foregroundColor(DS.Color.brandCream.opacity(0.82))
            .shadow(color: .black.opacity(0.55), radius: 4, y: 1)
            .lineLimit(1).fixedSize()
            .accessibilityHidden(true)   // the app's name, not information the driver must hear
    }
}

// MARK: - build stamp
//
// COGNITIVE-LOAD DOCTRINE law 5: the persistent brand bar is DELETED. The wordmark, the placeholder
// logo, the HOME BY readout and the date chip are all off every in-app screen — brand is introduced on
// the way in (splash / teaser) and afterwards is carried by COLOUR ALONE. Law 1 is the test each of
// those failed: none of them had to be consumed cognitively, so none of them earned the space.
//
// The build stamp survives, because it is a REVIEW affordance rather than product chrome: James reads it
// off a screen-cap to know which build he is looking at. It moved to the bottom-leading corner beside the
// map credit so the top of the front page is the search field and nothing else (search ticket §1), and it
// is the quietest thing on the surface.

enum BuildStamp {
    // TICKET-20260818T2150-STMP — the build stamp becomes readable on the driver's own screen, and it
    // is GENERATED FROM THE BUILD, never typed by hand.
    //
    /// THE BUILD TOKEN, READ LIVE FROM THE BUNDLE. CFBundleName is the SwiftPM product name, which the
    /// One Version String Law binds to the version token and deploy.sh's identity guard refuses to
    /// install if it has drifted. So this is EXACTLY the build installed — it cannot display a build it
    /// is not. This replaces the old hand-typed `value`, which was precisely the lie-risk this ticket
    /// exists to close.
    static var buildToken: String {
        let name = Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "?"
        if let r = name.range(of: "B-") { return String(name[r.lowerBound...]) }   // "JRIWired-B-…" -> "B-…"
        return name
    }
    /// THE CUT ID — James's chosen readable stamp, and THE ONE STRING AUTHORED BY HAND, at cut time.
    /// The toolchain cannot emit a Builder cut identity, so this is the named manual step (see the
    /// receipt): update it on every cut, with the four version tokens. It is kept honest by riding
    /// beside the bundle-derived buildToken in the reveal and journal — a mistyped cut ID sits visibly
    /// next to the true build it shipped in, so it cannot masquerade as certainty.
    static let cutID = "JRI-B-08-19-11-20-00"   // AUTHORED PER CUT (the one manual step, TICKET-STMP)
    /// Back-compat for the launch log + accessibility — the honest, bundle-derived identity.
    static var value: String { buildToken }
    /// What the Garage reveal shows. Both when they fit; the caller falls back to `cutID` alone.
    static var reveal: String { "\(cutID)  ·  \(buildToken)" }
}

// MARK: - glass card

// ORDER h6qc · NATIVE GLASS. The floor is iOS 26, so the approximation retires.
//
// The -66 construction (blur, tint ON TOP, sheen, graded edge) was the correct engineering answer to
// an iOS 17 floor with no native API — h6qc §1 says so and I agree with its epitaph. Its diagnosis
// survives it: NEVER an opaque fill under the material (r7qv FINDING B), which binds the native
// material identically. All four hand layers are DELETED, not stacked under the system's — a
// hand-built tint riding real glass reads as a smudge (h6qc §3).
//
// What survives: the tint parameter (a translucent darkener the system API takes directly — panels
// over the live map run lighter than panels over flat ground), and the architecture: ONE
// construction, defined here, inherited by every .glass() call site.
//
// COLOUR LAW HOLDS on the native material for the same reason as before: the tint is neutral black.
// No role colour on structural chrome; a surface wearing voice retires the signal that J.R. speaks.
// And the -71 lesson is structural now: the system material puts NOTHING in the touch path.
// -76 · THE SMEAR, and the lesson about what glassEffect IS. James's -75 caps showed every pane's
// CONTENT blurred to illegibility — the tray's rows were ghosts, the stop card unreadable. Cause:
// `content.glassEffect(...)` composites the view INTO the glass — the API is built for a small
// control that IS a piece of glass (a button, a chip), not for a panel of text to live inside a
// lens. Rows of UI do not belong inside the material.
//
// THE RULE THIS TEACHES, alongside -71's: decoration never in the touch path, and CONTENT NEVER IN
// THE GLASS. Glass is strictly a BACKGROUND layer now: the pane renders behind, the content rides
// on top, sharp, outside the glass compositor entirely.
struct GlassCard: ViewModifier {
    var radius: CGFloat = DS.Radius.panel
    var tint: Double = 0.28
    func body(content: Content) -> some View {
        content.background(
            GlassPane(shape: RoundedRectangle(cornerRadius: radius, style: .continuous), tint: tint))
    }
}

/// A free-standing pane of the same glass, for shape backgrounds (console tray, edge rail, sheets).
/// Same construction, same tint law — a second copy of the recipe is exactly what h6qc §7 forbids,
/// so this is a CALLER of the language, not a dialect of it.
/// THE MATERIAL LADDER (Designer, TINTS-GLASS.swift · M-1..M-6). Three tints, one blur, and THE LAW
/// IS THE LADDER — 58% / 34% / 20% of the map surviving — not the numbers. Re-derive the numbers ONCE
/// on device against the real blur, then freeze (A-3).
enum GlassTint {
    /// CONTROLS — every button, tray, pill and the search field. FROST: a WHITE veil, not black.
    case light
    /// Any surface carrying words to read: results, cards, the Garage. Frost, one step deeper.
    case medium
    /// The datum HUD and any surface that KEEPS A HOUSING — the dark step still governs here
    /// (FROST supersedes the dark recipe for CONTROLS only).
    case dark

    /// FROST (cut JRI-D-08-19-12-45-00) · the veil. Controls and word-carrying surfaces take WHITE —
    /// black was the old recipe and it is what made the chrome read as slabs over the map. The dark
    /// step keeps its black veil because it is a housing, not a control.
    var veil: SwiftUI.Color { self == .dark ? .black : .white }
    var value: Double {
        switch self {
        case .light:  0.10   // white 9–10%
        case .medium: 0.16   // the same frost, one step deeper for text
        case .dark:   0.80   // unchanged — the instrument reads first
        }
    }
    /// THE LIP — one bright TOP edge, never a full border. It is what makes frost read as a pane
    /// with a lit edge instead of a flat wash. Brightens when the surface is lit.
    var lip: Double { self == .dark ? 0.16 : 0.22 }

    /// M-5, THE NESTING RULE, and it is the one that bites: these values are measured against the MAP.
    /// A control cut INTO a card must be a LIGHTER fill, never more black — stacked alpha composites
    /// to ~0.80 and the well reads as a hole. Use this for wells and in-card controls.
    static let well = SwiftUI.Color.white.opacity(0.09)
    static let wellControl = SwiftUI.Color.white.opacity(0.14)
}

struct GlassPane<S: Shape>: View {
    var shape: S
    var tint: Double = 0.30
    /// The pigment carried IN the glass (GLAS: colour rides the material, never behind it). Black is
    /// the neutral default every existing caller keeps; the datums pass a blue-leaning cast
    /// (James, 2026-08-19: "less tint, more blue"). ONE construction, parameterised — never a second
    /// copy of the recipe (h6qc §7).
    var cast: Color = .black
    /// The richer, light-responding Liquid Glass variant — for small standalone CONTROLS (the datums,
    /// the stop chips), where the material's own specular is the point (James, 2026-08-19: "this is
    /// transparent but doesn't look like liquid glass"). Panels keep the quiet default.
    var interactive: Bool = false
    /// FROST · THE LIP — one bright TOP edge, never a full border. 0 = none.
    var lip: Double = 0
    /// FROST · THE LIT WASH — a flat colour laid INSIDE the same glass (never behind it, never
    /// solid). This is the ONLY thing that separates a lit act from a dormant one, and there is
    /// exactly ONE lit act per screen.
    var wash: SwiftUI.Color? = nil
    /// FOCS (cut JRI-D-08-19-13-05-00) · THE FEATHERED HALO — the control defocuses the map
    /// immediately around its own edge, so the eye stops drifting into a map label sitting two
    /// millimetres from a number. Belongs to THE OBJECT, not the screen: a hugged pill that resizes
    /// carries its halo with it, and drive mode needs no second rule.
    ///
    /// SHIPPED OFF (0) PENDING A REDRAW — and this is FOCS's own rule #1 being obeyed, not the cut
    /// being ignored. Built it, rendered it, and on the sim it reads as a VISIBLE SOFT PATCH around
    /// every control: SwiftUI has no pure backdrop-defocus, so the only way to blur beyond an edge is
    /// a second pane of the same material, and that material adds its OWN lightness/vibrancy on top
    /// of the blur. The result darkens/lightens where the cut says "darkening NONE", and the driver
    /// can see where the falloff ends — which the cut calls too strong by definition. Capture sent.
    /// Set >0 to re-enable once Designer redraws the strength (or if a real backdrop-blur lands).
    var halo: CGFloat = 0
    var body: some View {
        // -75 · REVIEW CATCH, accepted: `Color.clear` has dimensions but renders nothing, and a
        // glass effect hung on a view that renders nothing risks rendering nothing — which would have
        // made every pane built on this (console, sheets, rail, stat panel, EdgeTab) invisible on the
        // one build nobody gets a second look at. The shape now carries a real material fill under
        // the glass. CAVEAT, stated for the device test: material-under-glass is the direction h6qc
        // §3 warns about — if any pane reads doubled or smudged on screen, the fix is to thin THIS
        // fill, not to add layers above it.
        // FROST (cut JRI-D-08-19-12-45-00) · veil → wash → lip, in that order, ALL inside the glass.
        // The system material supplies the blur and the saturation that make this frost rather than
        // fog; the veil is the tint passed into it. Nothing here is ever solid and nothing reaches
        // full opacity — the map reads through every layer.
        let g: Glass = .regular.tint(cast.opacity(tint))
        shape.fill(.clear)
            .glassEffect(interactive ? g.interactive() : g, in: shape)
            .background {
                // FOCS · THE HALO. Implemented as ONE SHARED MECHANISM inside the single glass
                // construction — every control inherits it, so there is no second recipe (ONCE/h6qc §7)
                // and no per-call-site tuning to drift. It is an UNTINTED pane of the same material,
                // inset outward by the halo extent, masked so it is solid to ~42% and feathered to
                // nothing by the edge: it DEFOCUSES only and darkens nothing (shade is the reactive
                // layer's job). Never a visible ring — if the falloff is ever perceptible it is too
                // strong, and the honest fix is a weaker number, not a harder edge.
                if halo > 0 {
                    shape
                        .fill(.clear)
                        .glassEffect(.regular.tint(.clear), in: shape)
                        .padding(-halo)
                        .mask {
                            RadialGradient(stops: [.init(color: .black, location: 0),
                                                   .init(color: .black, location: 0.42),
                                                   .init(color: .clear, location: 1.0)],
                                           center: .center, startRadius: 0, endRadius: halo * 3.2)
                        }
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                // THE LIT WASH — a flat colour INSIDE the same glass, never a solid chip behind it.
                if let wash {
                    shape.fill(wash).allowsHitTesting(false)
                }
            }
            .overlay {
                // THE LIP — one bright top edge. Drawn as a gradient stroke that fades out by a
                // third of the way down, so it is a highlight and never a full border.
                if lip > 0 {
                    shape.stroke(
                        LinearGradient(stops: [.init(color: .white.opacity(lip), location: 0),
                                               .init(color: .clear, location: 0.34)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1)
                    .allowsHitTesting(false)
                }
            }
    }
}

extension GlassPane {
    /// M-1 convenience: name the RUNG, not the number, at every call site. In an extension so the
    /// memberwise init survives for the callers that still pass a raw tint.
    /// FROST · name the RUNG, and the recipe comes with it: the right veil colour, the veil's depth,
    /// and the lip. `lit:` adds the one flat wash inside the same glass and brightens the lip —
    /// exactly one lit act per screen (FROST's six-parts table).
    init(_ rung: GlassTint, shape: S, lit: SwiftUI.Color? = nil, interactive: Bool = false) {
        self.init(shape: shape,
                  tint: rung.value,
                  cast: rung.veil,
                  interactive: interactive,
                  lip: lit == nil ? rung.lip : 0.28,
                  wash: lit.map { $0.opacity(0.34) })
    }
}

extension View {
    func glass(_ r: CGFloat = DS.Radius.panel, tint: Double = 0.28) -> some View {
        modifier(GlassCard(radius: r, tint: tint))
    }

    /// PRES F5 / ONCE · THE ONE SEGMENT MATERIAL. Three segmented pickers (target mode, pay basis,
    /// mint-chip icon) each hand-rolled an OPAQUE cream selected state — two of them copies of the
    /// same control. Collapsed to one rule: every segment is frost; the SELECTED one carries a
    /// lighter WELL inside the same glass (M-5 — selection is an editable-state surface, NOT a lit
    /// act: FROST allows exactly one lit act per screen and a picker is never it). Ink is the
    /// caller's: bright `data` when selected, `unknown` when not.
    func segmentGlass<S: Shape>(_ shape: S, selected: Bool) -> some View {
        background {
            ZStack {
                GlassPane(.light, shape: shape, interactive: true)
                if selected { shape.fill(GlassTint.wellControl) }
            }
            .allowsHitTesting(false)
        }
    }
}

// MARK: - the world (ARCH-20260813T234501-a3f2)
//
// ONE map, ONE arrow, ONE route line, mounted once in RootView and shared by the plan screen and the
// drive screen. This is what makes the two screens continuous: they are not two scenes with a
// transition between them, they are two sets of panels over the same living world. Starting the drive
// animates the camera; it does not swap a view.
//
// The heading gesture lives here too, because the camera does — a screen that owned the gesture would
// hand a different bearing back every time it remounted.
//
// WIRE: base map layer → Mapbox satellite tiles (3D terrain/buildings where available)
// WIRE: camera bearing ← device heading, eased. No discrete snapping. The drag is a stand-in so the
//       feel can be judged on device; in the app the world turns because the truck turned.

struct WorldLayer: View {
    @EnvironmentObject private var app: AppModel

    // -72 · THE WORLD IS REAL NOW. The schematic stand-in and its drag-to-spin gesture are retired:
    // Mapbox owns its own gestures, and WorldController owns the release/return law (touch takes the
    // camera, ~30s of hands-off brings it home gradually — q4mz §2 C/D). The RouteOverlay's tap-a-stop
    // targets are NOT yet re-hung on map annotations; that loss is named in MapboxWorld.swift's WIRE
    // block, not silently dropped.
    /// What the console/sheet is covering, per state — the camera pads by this and the arrow rides
    /// the padded centre, so "dead centre" means dead centre OF WHAT THE DRIVER CAN SEE.
    private var bottomInset: CGFloat {
        if app.screen == .drive { return 170 }
        if app.isPlanned { return 470 }
        return 250
    }

    var body: some View {
        ZStack {
            // Plan/preview: the map itself carries the ownship, pinned to its real coordinate.
            MapboxWorldView(anchorOwnshipToGround: app.screen != .drive)
            // DRIVE ONLY — the HUD pointer (James's ruling, 2026-08-18). Driving is the one mode where
            // a stationary centre mark is right: the driver IS the fixed reference and the world moves
            // past them. Everywhere else this floated free of the map, which is the defect it caused.
            // LOGIC: the arrow rides the PADDED centre — (top 90, bottom inset) shifts the camera's
            // centre up by (inset − 90)/2, so the arrow shifts with it. One number, both layers.
            if app.screen == .drive {
                OwnshipArrow().frame(maxWidth: .infinity, maxHeight: .infinity)
                    .offset(y: -(bottomInset - 90) / 2)
                    .animation(.easeInOut(duration: 1.2), value: bottomInset)
            }
            DS.Gradient.topScrim
                .frame(height: 200).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .onAppear { sync(); WorldController.shared.considerFlyingToFix(JRLocation.shared.fix) }
        .onChange(of: app.screen) { _, _ in sync() }
        .onChange(of: app.isPlanned) { _, _ in sync() }
        .onChange(of: app.stops.count) { _, _ in sync() }
        // BUG (James, 2026-08-19: "sends users back to the full globe after failing to select a
        // stop"). The SITE two-tap confirm flies IN to a pin (confirmPlace); when that state ENDS
        // without a commit — the driver backs out, reopens search — nothing re-fit the camera, so it
        // sat stranded zoomed-in on one point far from the rest of the plan, which reads as "lost in
        // the map." Re-sync whenever the confirm pin appears or clears, so the camera always returns
        // to the honest overview of what is actually planned.
        .onChange(of: app.confirmingPlace?.id) { _, _ in sync() }
        // The eased point updates ~30Hz while driving; the camera has to follow IT, not just the
        // five-metre fixes, or the world still steps. This is the half that makes it read as travel.
        .onReceive(JROwnship.shared.$drawn) { c in
            guard app.screen == .drive, let c else { return }
            let next = app.stops.compactMap(\.coordinate).first ?? c
            // the lean needs to know how close the turn is — the same real distance the banner shows
            WorldController.shared.follow(routeNext: next, at: c, eased: true,
                                          metersToTurn: JRDriveShared.metersToTurn)
        }
        // THE MISSING LISTENER (James, device test 2026-08-18). Nothing on this layer was subscribed
        // to the fix, so the first real GPS answer never reached the camera — sync() only runs on
        // screen/plan/stop changes. Geometry now follows the true origin on every update (the solve,
        // REMAIN distance and arrival all read it), while the camera moves itself exactly ONCE, on
        // the first trustworthy fix, so it never fights the driver's own pan afterwards.
        .onReceive(JRLocation.shared.$fix) { newFix in
            // `newFix` — NOT `JRLocation.shared.fix`. @Published emits from willSet, so the property
            // still holds the OLD value here; re-reading it made this whole listener a no-op on the
            // one update that mattered (the first fix).
            let w = WorldController.shared
            let origin = newFix?.coordinate ?? jriHome
            w.setRoute([origin] + app.stops.compactMap(\.coordinate), planned: app.isPlanned)
            // DRIVE FOLLOWS (cut-JRI-D-08-19-DRIVE). On the plan screen the camera still moves exactly
            // once — `considerFlyingToFix` — so it never fights his pan. In DRIVE the camera must stay
            // with the truck, which is the whole point of the screen and precisely what it lacked.
            JROwnship.shared.update(fix: newFix, route: app.routeGeometry, driving: app.screen == .drive)
            // DRVP item 2 — THE CORRECTION TO MY OWN V28. I wired the smoothed position into the
            // ground-anchored annotation, but `anchorOwnshipToGround` is FALSE in drive: there the
            // arrow is a screen-space overlay pinned at centre and THE CAMERA carries the position.
            // So the smoothing never reached the screen Rita was complaining about. In drive the
            // camera centre is what "where you are" means — so it follows the SMOOTHED, confidence-
            // aware point, not the raw fix. (This does not touch the anchoring ruling itself, which
            // is item 1 and blocked on James — it only stops the centre from being a raw coordinate.)
            if app.screen == .drive, let c = JROwnship.shared.drawn ?? newFix?.coordinate {
                let next = app.stops.compactMap(\.coordinate).first ?? c
                w.follow(routeNext: next, at: c)
            } else {
                w.considerFlyingToFix(newFix)
            }
        }
    }

    // LOGIC: WIRED (Builder) — real coordinates only, no fixture data. Live GPS fix leads when one
    // exists; jriHome only as the cold-start guess before any fix has arrived.
    private func sync() {
        let w = WorldController.shared
        // DRVP item 2 · keep the drawn position fed from the same place the world is synced, so the
        // arrow and the map can never disagree about which fix they are describing.
        JROwnship.shared.update(fix: JRLocation.shared.fix, route: app.routeGeometry,
                                driving: app.screen == .drive)
        w.bottomInset = bottomInset
        let origin = JRLocation.shared.fix?.coordinate ?? jriHome
        let stopCoords = app.stops.compactMap(\.coordinate)
        let coords = [origin] + stopCoords
        if app.screen == .drive {
            w.setRoute(coords, planned: true)
            w.descend(routeNext: coords.count > 1 ? coords[1] : origin)
        } else if app.isPlanned, coords.count > 1 {
            w.setRoute(coords, planned: true)
            // Fit the PROVIDER's own polyline when it exists (the true shape of the day), else the dots.
            let routeCoords = app.routeGeometry.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lng) }
            w.solved(route: routeCoords.count > 1 ? routeCoords : coords)
        } else if coords.count > 1 {
            // Stops exist, no solve yet: rings on, line off, zoom out just enough to hold them.
            w.setRoute(coords, planned: false)
            w.preview(stops: Array(coords.dropFirst()))
        } else {
            w.setRoute([], planned: false)
            w.home()
        }
    }
}

// MARK: - the persistent bottom action (ARCH-20260813T215253-7655 — SUPERSEDED by THE WINDOW,
// ARCH-20260814T010500-wndw). Kept only as the tray-shape reference; no live call sites.
//
// ONE primary action, ONE slot: the same flush-bottom tray the hub console uses, on every full
// screen from first launch. Label and act are conditional per screen; the position never is.
// Top-right exits are retired — the finish action lives at the bottom, in thumb reach, always.

struct BottomActionBar: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var action: () -> Void
    var body: some View {
        JRIButton(title, subtitle: subtitle, icon: icon, kind: .primary, state: .solid, size: .hero) { action() }
            .padding(12)
            .background {
                // Label-order law: bottomTrailing before topTrailing, always.
                // Both top corners, matching the window (r7qv FINDING B) — a tray that rounds one side
                // reads as a box that got clipped.
                let shape = UnevenRoundedRectangle(topLeadingRadius: DS.Radius.console,
                                                   bottomLeadingRadius: 0, bottomTrailingRadius: 0,
                                                   topTrailingRadius: DS.Radius.console, style: .continuous)
                GlassPane(shape: shape, tint: 0.30)
                    .ignoresSafeArea(edges: .bottom)
            }
    }
}

// MARK: - eyebrow

struct Eyebrow: View {
    let text: String
    var color: Color = DS.Color.label
    var body: some View {
        Text(text).font(DS.mono(8, .heavy)).tracking(1.1).foregroundColor(color)
    }
}

// MARK: - bottom-sheet shell (dimmed backdrop + rounded-top card + THE WINDOW as its footer)
//
// wsh1 · THE WINDOW BELONGS TO THE TOPMOST SURFACE. A sheet is a task in flight, so the window rides
// its bottom edge carrying the task's FINISH face — Done, Save, Set. One press ends the task, the
// sheet drops, and the window returns to the screen beneath wearing that screen's face. The corner ✕
// is DEAD (same execution as the RouteHub Done-chip kill, b7f4): rows are choices, the window is the
// commitment, and there is never a second window underneath. Scrim-tap and drag still leave.

struct SheetShell<Content: View>: View {
    let title: String
    var face: WindowFace?
    var content: () -> Content
    init(_ title: String, face: WindowFace? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title; self.face = face; self.content = content
    }
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(DS.Color.stroke).frame(width: 36, height: 5).padding(.top, 9)
            HStack {
                Text(title).font(DS.sans(19, .heavy)).foregroundColor(DS.Color.data)
                Spacer()
            }.padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 4)
            ScrollView(showsIndicators: false) { content().padding(.horizontal, 16).padding(.bottom, 24) }
                .scrollBounceBehavior(.basedOnSize)
            if let f = face {
                VStack(spacing: 0) {
                    Rectangle().fill(DS.Color.hairOverlay).frame(height: 1)
                    JRIButton(f.title, subtitle: f.subtitle, icon: f.icon, kind: .primary, state: f.state, size: .hero) { f.act() }
                        .padding(12)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // h6qc §6, RULED HERE: SHEETS ARE GLASS, deliberately. A sheet is a task in flight over the
        // live map, and the map staying legible behind it is the point of keeping sheets at all —
        // the argument that beat full-page navigation. Opaque `DS.Color.sheet` was the largest share
        // of "there's no glass at all": every sheet was a flat card. Same construction as every other
        // pane, heavier tint for dark-cab text legibility. If night-cab reading suffers on device,
        // the ONE number to move is this tint — not a retreat to opaque.
        .background(GlassPane(shape: Rectangle(), tint: 0.42).ignoresSafeArea())
        // ORDER-MONO: one palette (Night), so the sheet's appearance is pinned dark like the root.
        .preferredColorScheme(.dark)
    }
}

// MARK: - onboarding map veil (Builder Work Order "Real Mapbox Launch World")
//
// Structural legibility, not a fake sheet: charcoal at the reading edge, resolving to clear where the
// persistent bottom action should sit over the living map beneath (LaunchWorldLayer, MapboxWorld.swift).
// The native glass components above it retain their own real material and interaction.

struct OnboardingMapVeil: View {
    var body: some View {
        DS.Gradient.topScrimDeep
            .ignoresSafeArea()
            .allowsHitTesting(false)
    }
}

// MARK: - satellite stand-in (front page base layer)
//
// WIRE: base map layer → Mapbox satellite tiles (3D terrain/buildings where available)
// WIRE: none yet — static satellite stand-in. Real tiles are a Builder wiring task.
//
// The real front page carries high-resolution satellite imagery, full bleed, 3D where the tiles support
// it — the reference is Apple Maps' satellite view. That's a truth-first call: a stylized abstract map
// is a prettier lie, so the driver gets the real world, recognizable against what's out the windshield.
//
// This prototype can't fetch live tiles, so this draws a deterministic satellite-LIKE scene at roughly
// the right scale and density. Its ONLY job is to let the composition and legibility be judged honestly
// against busy imagery — it is not a design for a map style, and nothing here should be carried into
// the real layer.

struct SatelliteStandIn: View {
    var bearing: Double = 0

    var body: some View {
        GeometryReader { g in
            let d = max(g.size.width, g.size.height) * 1.7   // oversized so rotation never shows a corner
            Canvas { ctx, size in draw(&ctx, size) }
                .frame(width: d, height: d)
                .rotationEffect(.degrees(-bearing))
                .position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .background(DS.MapArt.ground)
        .ignoresSafeArea()
        .drawingGroup()
    }

    /// Deterministic so the scene is identical every launch — a review surface that reshuffles itself
    /// isn't a review surface.
    private struct RNG {
        var s: UInt64
        mutating func next() -> Double {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return Double((s >> 33) % 100_000) / 100_000
        }
        mutating func range(_ a: Double, _ b: Double) -> Double { a + (b - a) * next() }
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize) {
        var r = RNG(s: 20260812)
        let w = Double(size.width), h = Double(size.height)

        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(DS.MapArt.ground))

        // Vegetation / open ground
        let greens = DS.MapArt.vegetation
        for _ in 0..<70 {
            let x = r.range(0, w), y = r.range(0, h)
            let rw = r.range(40, 190), rh = r.range(40, 190)
            let tone = greens[min(greens.count - 1, Int(r.range(0, 4)))]
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: rw, height: rh)),
                     with: .color(tone.opacity(0.85)))
        }

        // Water — a river running the diagonal
        var river = Path()
        river.move(to: CGPoint(x: -20, y: h * 0.16))
        river.addCurve(to: CGPoint(x: w + 20, y: h * 0.46),
                       control1: CGPoint(x: w * 0.35, y: h * 0.05),
                       control2: CGPoint(x: w * 0.62, y: h * 0.62))
        ctx.stroke(river, with: .color(DS.MapArt.waterDeep), lineWidth: 46)
        ctx.stroke(river, with: .color(DS.MapArt.waterShallow), lineWidth: 34)

        // Road grid, slightly off-axis so it never reads as a UI grid
        let ang = 8.0 * .pi / 180
        ctx.drawLayer { layer in
            layer.translateBy(x: size.width / 2, y: size.height / 2)
            layer.rotate(by: .radians(ang))
            layer.translateBy(x: -size.width / 2, y: -size.height / 2)
            var rr = RNG(s: 99118822)
            var x = -80.0
            while x < w + 80 {
                let major = rr.next() > 0.72
                var p = Path(); p.move(to: CGPoint(x: x, y: -80)); p.addLine(to: CGPoint(x: x, y: h + 80))
                layer.stroke(p, with: .color(major ? DS.MapArt.roadMajor : DS.MapArt.roadMinor), lineWidth: major ? 7 : 3.5)
                x += rr.range(52, 118)
            }
            var y = -80.0
            while y < h + 80 {
                let major = rr.next() > 0.75
                var p = Path(); p.move(to: CGPoint(x: -80, y: y)); p.addLine(to: CGPoint(x: w + 80, y: y))
                layer.stroke(p, with: .color(major ? DS.MapArt.roadMajor : DS.MapArt.roadMinor), lineWidth: major ? 7 : 3.5)
                y += rr.range(58, 132)
            }
        }

        // Buildings — the busy part, and the real legibility test for anything floating over it
        let roofs = DS.MapArt.roofs
        ctx.drawLayer { layer in
            layer.translateBy(x: size.width / 2, y: size.height / 2)
            layer.rotate(by: .radians(ang))
            layer.translateBy(x: -size.width / 2, y: -size.height / 2)
            var rr = RNG(s: 5150319)
            for _ in 0..<520 {
                let x = rr.range(0, w), y = rr.range(0, h)
                let bw = rr.range(9, 34), bh = rr.range(9, 30)
                let tone = roofs[min(roofs.count - 1, Int(rr.range(0, 6)))]
                let rect = CGRect(x: x, y: y, width: bw, height: bh)
                // roof + a hint of a cast shadow, which is what makes real imagery read as 3D
                layer.fill(Path(rect.offsetBy(dx: 2.5, dy: 3)), with: .color(.black.opacity(0.35)))
                layer.fill(Path(rect), with: .color(tone))
            }
        }

        // Haze, so the scene doesn't read as flat graphics
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(DS.MapArt.haze))
    }
}

// MARK: - the left-edge tab (§E)
//
// Two words in one shared frame — PLACES over GARAGE, no icons (ARCH-20260813T211200-a4f7 §A). Both open full PAGES —
// browsing your own things deserves a page, not a sheet you're holding open.
//
// EASTER EGG: press and hold ~5 seconds and the tab releases, then drags up and down the edge. It's the
// driver's screen; if the tab sits where their thumb doesn't, they can move it. Release is deliberate and
// slow because nothing about this should happen by accident while reaching for a control.
// WIRE: none yet — tab position is view-local; persist it with the driver's preferences when wired.

struct EdgeTab: View {
    @Binding var offset: CGFloat
    /// The build ID's home. EdgeTab owns the 10-second re-home (§D) because only it knows when the
    /// tab has genuinely come to rest.
    @Binding var idOffset: CGFloat
    /// The ID's visibility (…-1e2e): revealed by the unlock, readable ~10s at rest, then hidden —
    /// "so it's not an eyesore". RouteHub renders it; this tab owns the clock.
    @Binding var idShown: Bool
    /// The uncovered badge is BIG for a beat, then normal, then gone (ticket item 3). EdgeTab owns the
    /// clock because only it knows when the rail has actually come to rest.
    @Binding var idSwollen: Bool
    var onGarage: () -> Void
    var onPlaces: () -> Void

    /// TICKET 2026-08-18 · RAIL DRAG — HOLD, THEN DRAG. The ~5s brightness ramp is GONE: no
    /// five-second hold, no brightness-as-progress. Arming is now ~1s and the driver is told by a
    /// HAPTIC THUMP, not by a bar of light creeping up the edge. `holdProgress` and every visual that
    /// read from it are deleted rather than left dormant.
    /// Tap still opens the item — that is why a hold is required at all: a rail that dragged on contact
    /// would turn every tap into a one-pixel drag and nothing would ever open.
    /// The hold completed: the frame is unlocked and STAYS lit through the drag and the idle window.
    @State private var lit = false
    /// The visual glow level, split from `lit` so the dim-out can MIRROR the ramp-in (…-bd89):
    /// ~5s up on hold, ~5s down after 5s of rest. Symmetric by construction.
    @State private var glow: CGFloat = 0
    @State private var dragStart: CGFloat = 0
    /// Any new touch or drag bumps this, invalidating a pending re-home (§D).
    @State private var parkGen = 0

    // Label-order law: bottomTrailing before topTrailing, always.
    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(bottomTrailingRadius: 14, topTrailingRadius: 14, style: .continuous)
    }
    private var unlockGlow: CGFloat { lit ? glow : 0 }

    /// Is the version badge still hidden behind the rail? The badge is drawn at `idOffset + badgeDrop`
    /// (RouteHub) and the rail spans its own height from `offset`. Uncovering is what fires the easter
    /// egg, so it is measured, not guessed at from the drag distance.
    /// The badge extent is approximate — it is a rotated text run and Designer owns its exact metrics;
    /// a few points either way only shifts when the swell triggers, never whether it does.
    private static let badgeDrop: CGFloat = 150
    private static let badgeExtent: CGFloat = 60
    private static let railExtent: CGFloat = 169
    private func badgeCovered(offset o: CGFloat, id: CGFloat) -> Bool {
        let badgeTop = id + Self.badgeDrop, badgeBottom = badgeTop + Self.badgeExtent
        return !(badgeBottom < o || badgeTop > o + Self.railExtent)
    }

    var body: some View {
        VStack(spacing: 0) {
            button("PLACES", action: onPlaces)
            Rectangle().fill(DS.Color.stroke).frame(width: 30, height: 1)
            button("GARAGE", action: onGarage)
        }
        .frame(width: 34)
        .background(GlassPane(shape: shape, tint: 0.38))
        // §B · the unlock accruing, drawn as a border around the ENTIRE frame — both words, one
        // unlock. Faint at first touch, fully lit at ~5s, and it stays lit until the tab parks.
        // Releasing early decays it back to nothing.
        // -54 · Amendment 1 · MY CLASSIFICATION: chrome / affordance feedback, NOT J.R. presence. This
        // glow is the driver's own 5-second hold accruing on a mechanical unlock — triggered by a finger,
        // not by J.R. speaking, so it is not a presence surface. Active feedback takes `data`.
        .overlay(shape.stroke(DS.Color.data.opacity(unlockGlow), lineWidth: lit ? 2 : 1))
        .shadow(color: DS.Color.data.opacity(unlockGlow * 0.55), radius: lit ? 10 : 0)
        .shadow(color: .black.opacity(lit ? 0.5 : 0.25), radius: lit ? 12 : 6, x: 3)
        .scaleEffect(lit ? 1.05 : 1)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .offset(y: offset)
        .animation(DS.Motion.settle, value: lit)
        // §B · ~5 seconds of CONTINUOUS hold. Deliberate friction: an accidental brush while driving
        // must not be able to unlock a movable control.
        // WIRE: none — tab + ID positions are view-local; persist with driver preferences when wired.
        // TICKET 2026-08-18 Part 3 · THE RAIL IS DEAD — and DRAG's arm/drag died with it, by ruling.
        // The hold-to-arm, the haptic, the free drag, and the park clock are REMOVED, not disabled:
        // this rail is tap-only for the short remainder of its life, until Designer's replacement
        // (Garage + Places as two circular glass buttons in the add-a-stop row) lands and this whole
        // view retires. The badge easter egg survives the rail's death by ruling but its new home is
        // UNRULED — until Anchor rules one, `idSwollen` simply never flips and the badge stays hidden.
        .onAppear { dragStart = offset }
        .accessibilityLabel("Places and Garage. Hold about five seconds to unlock, then drag up or down to move this tab.")
    }

    /// The rest clock, one staged timeline, generation-counted so a stale timer can never fire against
    /// a live hand. Rewritten for ticket item 3 — the badge easter egg:
    ///   rest        · the glow begins its dim (arming feedback is done, the rail is parked).
    ///   rest +10s   · the swollen badge SHRINKS back to its normal size. Ten seconds is the ruled hold.
    ///   +0.6s       · the badge walks under the rail's NEW resting position and hides again, so it is
    ///                 covered by wherever the driver actually left the rail — not where it started.
    /// The clock starts when the rail COMES TO REST, because "re-hide under the rail's new resting
    /// position" cannot be honoured until there is a resting position to hide under.
    private func park() {
        parkGen += 1
        let gen = parkGen
        Task { @MainActor in
            withAnimation(.linear(duration: 1.2)) { glow = 0 }
            try? await Task.sleep(nanoseconds: 10_000_000_000)   // the ruled ~10s hold
            guard gen == parkGen else { return }
            withAnimation(DS.Motion.settle) { idSwollen = false } // shrink back to normal
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard gen == parkGen else { return }
            lit = false
            withAnimation(DS.Motion.raise) {
                idOffset = offset                                 // re-home under the new resting spot
                idShown = false                                   // and hide again
            }
        }
    }

    /// §A · words only — the truck and bookmark glyphs are gone. Both words share the one frame.
    private func button(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(DS.mono(7.5, .heavy)).tracking(1)
                .foregroundColor(DS.Color.label)
                .rotationEffect(.degrees(-90)).fixedSize()
                .frame(width: 14, height: 60)
                .padding(.vertical, 12).frame(width: 34)
                .contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(lit)
    }
}

// MARK: - scrim tap = Done (BUG-20260813T211200-c8e2)
//
// SwiftUI's detent sheets dim what's behind them but swallow taps on the dimmed area. This attaches
// ONE recognizer to the sheet's presentation container so the scrim answers, firing only for touches
// OUTSIDE the sheet card. Dismissal routes through the same close the sheet's Done uses — one path.

struct ScrimTapDismiss: UIViewRepresentable {
    var onTap: () -> Void
    func makeUIView(context: Context) -> UIView { Catcher(onTap: onTap) }
    func updateUIView(_ v: UIView, context: Context) { (v as? Catcher)?.onTap = onTap }

    final class Catcher: UIView, UIGestureRecognizerDelegate {
        var onTap: () -> Void
        private weak var installedOn: UIView?
        private var recognizer: UITapGestureRecognizer?
        init(onTap: @escaping () -> Void) { self.onTap = onTap; super.init(frame: .zero); isUserInteractionEnabled = false }
        required init?(coder: NSCoder) { fatalError("unused") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window == nil { detach() } else { DispatchQueue.main.async { [weak self] in self?.attach() } }
        }
        private func attach() {
            guard recognizer == nil,
                  let container = hostViewController()?.presentationController?.containerView else { return }
            let r = UITapGestureRecognizer(target: self, action: #selector(fired))
            r.cancelsTouchesInView = false
            r.delegate = self
            container.addGestureRecognizer(r)
            recognizer = r
            installedOn = container
        }
        private func detach() {
            if let r = recognizer, let v = installedOn { v.removeGestureRecognizer(r) }
            recognizer = nil; installedOn = nil
        }
        private func hostViewController() -> UIViewController? {
            var r: UIResponder? = self
            while let next = r?.next {
                if let vc = next as? UIViewController { return vc }
                r = next
            }
            return nil
        }
        @objc private func fired() { onTap() }
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard let presented = hostViewController()?.presentationController?.presentedView else { return false }
            return !presented.bounds.contains(touch.location(in: presented))
        }
    }
}

// MARK: - route overlay (front page, State 2)
//
// WIRE: route polyline → HERE v8 solved geometry (fake for now, road-following)
// WIRE: route draw → starts on `calculating`, completes on `done`. No progress fraction exists.
// WIRE: pin tap → open that stop's card (same card the stop row opens in State 1)
//
// THE POINT OF THE REVIEW STATE IS SEEING THE WHOLE ROUTE. Every stop is laid out inside the region
// that is actually visible — inset for the console at the bottom and the search field's band at the
// top — so nothing is off-screen and nothing hides behind the tray. The line starts at the driver's
// own arrow (screen centre), runs through every stop in order, and turns on right angles so it reads
// as roads rather than as a chord.
//
// The RETURN LEG is drawn in a different colour, dashed, only when the route genuinely ends where it
// started. It is never assumed: the app doesn't know where the driver began, so a return only exists
// when the driver themselves added that place again at the end.

struct RouteOverlay: View {
    var progress: Double
    var stops: [Stop]
    var returnsToStart: Bool
    /// The route line is money-coloured when a paid capability is shaping this route. It carries the
    /// MONEY axis only. It is deliberately NOT the safety disclosure: §9D.8 requires the truck-check
    /// state to be stated in WORDS wherever a route is handed over, because silence there reads as
    /// "cleared". The words live above Start drive; this line is the at-a-glance money signal beside them.
    var paid: Bool = false
    var bottomInset: CGFloat
    var onTapStop: (Stop) -> Void

    // -54 · Amendment 1 · MY CLASSIFICATION: map/engine art, NOT J.R. presence. The route line is the
    // engine's drawn plan, not J.R. speaking, so the outbound (unpaid) line loses voice and becomes
    // `data` (engine output). The paid branch stays `provider` — the money axis, unchanged.
    private var line: Color { paid ? DS.Color.provider : DS.Color.data }

    var body: some View {
        GeometryReader { g in
            let L = Self.layout(size: g.size, count: stops.count, bottomInset: bottomInset)
            ZStack(alignment: .topLeading) {
                // Outbound — `data` line (was voice; Amendment 1), with a dark casing so it holds over bright imagery.
                RoadPath(points: L.points).trim(from: 0, to: progress)
                    .stroke(.black.opacity(0.55), style: StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round))
                RoadPath(points: L.points).trim(from: 0, to: progress)
                    .stroke(line, style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round))

                if returnsToStart, let ret = L.returnPoints {
                    RoadPath(points: ret).trim(from: 0, to: progress)
                        .stroke(.black.opacity(0.5), style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
                    RoadPath(points: ret).trim(from: 0, to: progress)
                        .stroke(DS.Color.data.opacity(0.85),
                                style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round, dash: [7, 6]))
                }

                ForEach(Array(stops.enumerated()), id: \.element.id) { i, stop in
                    if i < L.anchors.count {
                        let reached = progress >= L.fractions[i]
                        pin(stop: stop, number: i + 1)
                            .position(L.anchors[i])
                            .opacity(reached ? 1 : 0)
                            .scaleEffect(reached ? 1 : 0.7)
                            .animation(DS.Motion.settle, value: reached)
                    }
                }
            }
        }
    }

    private func pin(stop: Stop, number: Int) -> some View {
        Button { onTapStop(stop) } label: {
            ZStack {
                Circle().fill(.black.opacity(0.55)).frame(width: 38, height: 38).blur(radius: 4)
                Circle().fill(DS.Color.surface1).frame(width: 30, height: 30)
                    .overlay(Circle().stroke(stop.baseProv.edge, lineWidth: 2))
                Text("\(number)").font(DS.mono(12, .bold)).foregroundColor(DS.Color.data)
            }
            .frame(width: 44, height: 44)          // 44pt hit target, per the minimum
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Stop \(number), \(stop.name). Open its card.")
    }

    // MARK: layout — fit every stop inside what the driver can actually see

    struct Layout {
        var points: [CGPoint]
        var anchors: [CGPoint]
        var fractions: [Double]
        var returnPoints: [CGPoint]?
    }

    static func layout(size: CGSize, count: Int, bottomInset: CGFloat) -> Layout {
        let start = CGPoint(x: size.width / 2, y: size.height / 2)   // the driver's own arrow
        guard count > 0 else { return Layout(points: [start], anchors: [], fractions: [], returnPoints: nil) }

        // The visible field: clear of the search band above and the console below.
        let left = size.width * 0.16, right = size.width * 0.84
        let top = max(96, size.height * 0.14)
        let bottom = max(top + 60, size.height - bottomInset - 40)

        // Serpentine down the field so the order reads top-to-bottom, which is how the stop list reads.
        var anchors: [CGPoint] = []
        for i in 0..<count {
            let t = count == 1 ? 0.5 : Double(i) / Double(count - 1)
            let y = top + (bottom - top) * t
            let x = i % 2 == 0 ? left : right
            anchors.append(CGPoint(x: x, y: y))
        }

        // Right-angle connections — the line turns like a street grid instead of cutting corners.
        var pts: [CGPoint] = [start]
        var prev = start
        for a in anchors {
            pts.append(CGPoint(x: prev.x, y: a.y))   // travel on the cross street first
            pts.append(a)
            prev = a
        }
        let total = max(pts.count - 1, 1)
        let fractions = (0..<count).map { Double(2 + $0 * 2) / Double(total) }

        var ret: [CGPoint]? = nil
        if let last = anchors.last {
            ret = [last, CGPoint(x: start.x, y: last.y), start]
        }
        return Layout(points: pts, anchors: anchors, fractions: fractions, returnPoints: ret)
    }

    struct RoadPath: Shape {
        let points: [CGPoint]
        func path(in rect: CGRect) -> Path {
            var p = Path()
            guard let first = points.first else { return p }
            p.move(to: first)
            for pt in points.dropFirst() { p.addLine(to: pt) }
            return p
        }
    }
}

// MARK: - ownship arrow (front page)
//
// WIRE: arrow heading → device heading (real fix, not the ≤150m display gate)
// LOGIC: arrow position is fixed at screen center. Never translates.
//
// A directional arrow in the voice-blue token, dead centre, STATIC. It does not slide, drift or
// recenter — it is the fixed point of the screen and the world turns under it. The dark halo is what
// keeps it readable over bright satellite imagery; glass never costs legibility.

/// BRAND HOME — DECIDED (cut-JRI-D-08-19-DRIVE v3, Designer): the thin gold ring at the arrow's base
/// IS the brand's permanent home. It is the one element present on EVERY map surface, plan and drive;
/// it can never be crammed or truncated; and it means the right thing — THE DRIVER IS THE GOLD. With
/// the single gold specular edge on the hero manoeuvre banner, that is the whole brand presence in
/// drive. No wordmark on the working screen (it lives on splash / Garage / onboarding).
struct OwnshipArrow: View {
    /// WIRED (James, device test 2026-08-18: "my marker should orient the direction since you have
    /// every sensor"). This file's own `WIRE: arrow heading → device heading` marker had never been
    /// run: `JRLocation.heading` was published on every CoreLocation update and read by NOTHING, so
    /// the arrow drew a fixed shape that silently implied due north no matter which way the truck
    /// faced. Position still never moves — the arrow is the fixed point of the screen (that law is
    /// untouched); only its FACING is now the truck's real facing.
    @ObservedObject private var loc = JRLocation.shared
    @ObservedObject private var world = WorldController.shared

    /// Heading as drawn ON SCREEN: true heading minus however far the world itself has been turned,
    /// so the arrow stays honest in the north-up plan camera AND in the rotated drive camera.
    /// No heading yet ⇒ no rotation and no claim — §11: we do not draw a direction we do not have.
    private var screenHeading: Double {
        // The SMOOTHED, unwrapped heading — see JRLocation. Raw heading snapped (magnetometer jitter)
        // and spun the long way across north; this one is continuous, so the rotation below is short
        // and steady. Minus the camera bearing so the arrow stays true when the world itself is turned.
        guard let h = loc.smoothHeading else { return 0 }
        return h - world.cameraBearing
    }

    var body: some View {
        ZStack {
            Circle().fill(.black.opacity(0.35)).frame(width: 46, height: 46).blur(radius: 6)
            Circle().fill(.black.opacity(0.28)).frame(width: 34, height: 34)
            // RING KEPT, BRAND REMOVED (IDENTITY supersedes DRIVE v3's "brand home"): the identity is
            // THE CADENCE and it does not ride the working screen. The ring stays as quiet structure —
            // data ink at low alpha — because it still helps the arrow sit on satellite; it just no
            // longer claims to be the brand. Does not rotate: a ring has no direction to tell.
            Circle().stroke(DS.Color.data.opacity(0.30), lineWidth: 1.5)
                .frame(width: 34, height: 34)
            ArrowShape()
                // -54 · Amendment 1 · MY CLASSIFICATION: map art — the DRIVER's position, not J.R. presence.
                // Loses voice → `data`. The arrow SHAPE + white stroke + heading rotation carry "this is you";
                // no role hue needed. (If `data` line and `data` ownship blur on device, that's a symptom to
                // raise — shape/motion should separate them, but I can't prove it from the desk.)
                .fill(DS.Color.data)
                .overlay(ArrowShape().stroke(.white.opacity(0.85), lineWidth: 1.2))
                .frame(width: 22, height: 26)
                .rotationEffect(.degrees(screenHeading))
                // Eased, not snapped. The value arriving here is already low-passed, so this only has
                // to carry it the last short distance.
                .animation(.easeOut(duration: 0.28), value: screenHeading)
                .shadow(color: .black.opacity(0.5), radius: 3, y: 1)
        }
        .accessibilityLabel("Your position and heading")
    }

    struct ArrowShape: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: r.midX, y: r.minY))                     // nose
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))                  // right tail
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY - r.height * 0.28)) // notch
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))                  // left tail
            p.closeSubpath()
            return p
        }
    }
}

// MARK: - schematic map stand-in (plan preview · drive · cockpit)
//
// PROPOSED degraded state — NOT what ships. With no key, production renders the plain dark gradient and
// makes no map claim at all; there is no schematic in the app today. This is offered as a change,
// because a grid that obviously isn't a map reads as "we can't show you the world right now" rather
// than as a map. If that crosses the §11 no-claim-without-a-map line, it goes.

struct SchematicMap: View {
    var body: some View {
        ZStack {
            DS.Gradient.mapField
            // -54 · Amendment 1 · MY CLASSIFICATION: neutral map scaffolding, not presence → `chrome`.
            GridShape().stroke(DS.Color.chrome.opacity(0.06), lineWidth: 1)
        }.ignoresSafeArea()
    }
    struct GridShape: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path(); let step: CGFloat = 34
            var x: CGFloat = 0; while x < rect.width { p.move(to: .init(x: x, y: 0)); p.addLine(to: .init(x: x, y: rect.height)); x += step }
            var y: CGFloat = 0; while y < rect.height { p.move(to: .init(x: 0, y: y)); p.addLine(to: .init(x: rect.width, y: y)); y += step }
            return p
        }
    }
}

/// The anchored ownship puck — amber dot, no map key required (the amber pulse is a warm colour no
/// stop marker uses, so "that's me" can never be read as "that's a stop").
struct OwnshipPuck: View {
    var body: some View {
        ZStack {
            Circle().fill(DS.Color.attention.opacity(0.18)).frame(width: 22, height: 22)
            Circle().fill(DS.Color.attention).frame(width: 9, height: 9)
                .overlay(Circle().stroke(.white.opacity(0.6), lineWidth: 2).frame(width: 20, height: 20))
        }
    }
}

// MARK: - Mapbox credit ornament (placeholder mark — reachable + unobstructed, ToS)

struct MapCredit: View {
    var onInfo: () -> Void = {}
    var body: some View {
        HStack(spacing: 7) {
            HStack(spacing: 3) {
                // Tokens, not white: over the daylit map a hardcoded white credit vanished (James's
                // day walk). `data` flips with the mode and holds on both worlds.
                Image(systemName: "mountain.2.circle.fill").font(.system(size: 13)).foregroundColor(DS.Color.data.opacity(0.92))
                Text("mapbox").font(DS.sans(11, .semibold)).foregroundColor(DS.Color.data.opacity(0.92)).tracking(-0.2)
            }
            Text("© Mapbox  © OpenStreetMap").font(DS.sans(8.5)).foregroundColor(DS.Color.data.opacity(0.5))
            Button(action: onInfo) {
                Image(systemName: "info.circle").font(.system(size: 12)).foregroundColor(DS.Color.data.opacity(0.8))
            }.buttonStyle(.plain).accessibilityLabel("Map data attribution")
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Capsule().fill(.black.opacity(0.34)))
    }
}
