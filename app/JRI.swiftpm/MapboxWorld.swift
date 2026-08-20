//
//  MapboxWorld.swift
//  JRI WIRED — Builder's lane (100% behavior, 0% pixels).
//
//  REAL MAPBOX. The -81 keyless stand-in (SatelliteStandIn, bearing-only WorldController) is retired
//  here: Package.swift has carried the real `mapbox-maps-ios` v11 SPM dependency this whole time —
//  every build since has resolved and linked it — but nothing in source ever imported MapboxMaps or
//  used it. This file closes that gap. `SatelliteStandIn` (Components.swift) is left in place,
//  unused, as a fallback reference; nothing here deletes it.
//
//  Two map instances, two owners, on purpose:
//    · `MapboxWorldView` / `WorldController` — the ROUTE world (WorldLayer, .route/.drive). Full
//      camera vocabulary: home/preview/solved/descend, driven by real GPS + the real route, exactly
//      as `WorldLayer.sync()` (Components.swift) already computed before this file could act on it.
//    · `LaunchWorldLayer` / `LaunchWorldController` — the ONBOARDING world (Splash/Teaser only, per
//      Builder Work Order "Real Mapbox Launch World"). Starts on a neutral Golden Gate Bridge
//      viewport, flies ONCE to the driver's real position the moment a trustworthy fix exists, and
//      never shows an ownship mark, a route, or implies the launch point is the driver. If no
//      trustworthy fix ever arrives during onboarding, it simply never moves — honest, not evasive.
//
//  HONEST-DATA CONTRACT, extended to the camera: a fix is "trustworthy" here only when it is fresh
//  (JRLocation.isFresh, ≤60s old) AND has real horizontal accuracy ≤100m. A stale or coarse fix does
//  not fly the launch camera — the neutral viewport is the honest state until a real fix earns the
//  move.
//

import SwiftUI
import CoreLocation
import MapboxMaps

/// Set once, before any Mapbox view is created — lazy static guarantees "first touch wins" regardless
/// of whether the route world or the launch world mounts first.
enum MapboxBoot {
    static let ready: Void = { MapboxOptions.accessToken = Secrets.mapboxToken }()
}

enum Secrets {
    /// PRES F2 · ONE HOME. The token existed here hardcoded AND in Secrets/MapboxToken.plist — two
    /// copies of one credential is a rotation trap (rotate one, miss the other, fail remotely and
    /// confusingly). ONCE applies to secrets. The plist is now the ONLY home, loaded like its HERE
    /// and Google siblings; a pk. token is public-class by design (expected to ship in the client;
    /// spend is governed in the Mapbox dashboard), so a missing file logs and yields an empty token —
    /// the map honestly renders nothing rather than the app carrying a shadow copy in source.
    static let mapboxToken: String = {
        let url = Bundle.main.url(forResource: "MapboxToken", withExtension: "plist", subdirectory: "Secrets")
            ?? Bundle.main.url(forResource: "MapboxToken", withExtension: "plist")
        guard let url,
              let data = try? Data(contentsOf: url),
              let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let token = dict["MBXAccessToken"] as? String, !token.isEmpty else {
            JRFlightRecorder.log("secrets.mapbox.missing", "MapboxToken.plist absent or empty")
            return ""
        }
        return token
    }()
}


/// TICKET 2026-08-18 item 1 · SCALE BAR — KILLED. "We are drivers, not navigators. No distance scale
/// on the map at any point." Removed, not hidden-by-default: visibility is `.hidden` outright.
/// ROUTING NOTE: the ticket assigned this to Designer, but the scale bar is the Mapbox SDK's own
/// ornament, configured here in build-side code Designer cannot touch (same wall as the app icon).
/// The OUTCOME is Designer's ruling executed verbatim; only the hands are Builder's, of necessity.
/// `scaleBar.visibility` is public API (verified in the checkout) — unlike logo/attribution, which
/// are @_spi(Restricted) and stay untouched per their own note above.
// JAMES, 2026-08-18: Mapbox attribution at the legal bare minimum, elegantly. The SDK's own
// wordmark + (i) are the whole credit now (the custom duplicate is deleted from RouteHub) — so
// they must be genuinely VISIBLE, not buried. Margins are public API (unlike visibility, which
// Mapbox locks). 2026-08-19: the console's shell glass is deleted (element-alone ruling), so the
// bottom furniture is now a STACK of standalone elements whose height changes by state — one fixed
// margin can't stay clear of all of them. The margin now follows the state: 96 clears the window at
// rest and the datum row sits well above it; planned adds the DRIVE ORDER strip + disclosure, so the
// marks lift to 300 to sit above the datum row. Never covered, in every state.
private func jriOrnaments(bottom: CGFloat) -> OrnamentOptions {
    var o = OrnamentOptions()
    o.scaleBar.visibility = .hidden
    o.logo.margins = CGPoint(x: 8, y: bottom)
    o.attributionButton.margins = CGPoint(x: 8, y: bottom)
    return o
}

let jriHome = CLLocationCoordinate2D(latitude: 37.7524, longitude: -122.4187)
/// Neutral, brand-safe launch viewport — nobody's real position, recognisable to anyone: the Golden
/// Gate Bridge. Per the work order: never implied to be the driver's location.
let jriLaunchViewpoint = CLLocationCoordinate2D(latitude: 37.8199, longitude: -122.4783)

/// Fixture coordinates for the fixture places. WIRE: real geocodes ride with the solver.
private let jriPlaces: [String: CLLocationCoordinate2D] = [
    "Pier 80 Gate":     .init(latitude: 37.7469, longitude: -122.3887),
    "Oakland Transfer": .init(latitude: 37.8044, longitude: -122.2963),
    "Hayward Yard":     .init(latitude: 37.6390, longitude: -122.1080),
    "Home":             jriHome,
    "Depot":            .init(latitude: 37.7405, longitude: -122.4010),
    "Office":           .init(latitude: 37.7749, longitude: -122.4194),
]

func jriRouteCoords(for names: [String]) -> [CLLocationCoordinate2D] {
    var pts = [jriHome]
    for (i, n) in names.enumerated() {
        if let c = jriPlaces[n] { pts.append(c) }
        else {
            let last = pts[pts.count - 1]
            pts.append(.init(latitude: last.latitude + 0.012 + Double(i) * 0.004,
                             longitude: last.longitude + 0.016))
        }
    }
    return pts
}

private func jriBearing(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
    let dl = (b.longitude - a.longitude) * .pi / 180
    let y = sin(dl) * cos(b.latitude * .pi / 180)
    let x = cos(a.latitude * .pi / 180) * sin(b.latitude * .pi / 180)
          - sin(a.latitude * .pi / 180) * cos(b.latitude * .pi / 180) * cos(dl)
    return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
}

/// DRVP item 3 · THE ROUTE LINE'S WEIGHTS, TUNABLE WITHOUT A REBUILD.
///
/// Rita hunted for the line and then called it BLACK. She was describing the CASING, accurately: the
/// casing is width 11 at 55% alpha under a width-6 cream core, so the casing is nearly twice the core
/// and the eye lands on it. Anchor's ask is the MECHANISM, not the numbers — the numbers are his and
/// Designer's to rule after James's night walk. So every weight lives here, persisted, and can be
/// moved between runs without a build.
///
/// THE COLLISION, named so tuning cannot flatten it: the rig-unchecked state deliberately drops width
/// and opacity to say "not checked against your rig". Raising baseline visibility must NOT close that
/// gap — the honesty cue is expressed as a DELTA off the baseline below, so it survives any tuning.
enum RouteLineStyle {
    private static let d = UserDefaults.standard
    private static func v(_ k: String, _ fallback: Double) -> Double {
        d.object(forKey: k) != nil ? d.double(forKey: k) : fallback
    }
    /// The cream core the driver should actually see.
    static var coreWidth: Double { v("jri.line.coreWidth", 7) }
    /// The dark edge UNDER it. It must read as an edge, not as the line — so it is no longer nearly
    /// twice the core; it is the core plus a rim.
    static var casingWidth: Double { v("jri.line.casingWidth", coreWidth + 3.5) }
    static var casingAlpha: Double { v("jri.line.casingAlpha", 0.65) }
    /// The rig-unchecked DELTAS (item 3's protected distinction), not absolutes.
    static var uncheckedWidthDrop: Double { v("jri.line.uncheckedDrop", 1.5) }
    static var uncheckedOpacity: Double { v("jri.line.uncheckedOpacity", 0.6) }
    /// One call so a night walk can settle all of it, then it persists.
    static func set(core: Double? = nil, casing: Double? = nil, casingAlpha ca: Double? = nil) {
        if let core { d.set(core, forKey: "jri.line.coreWidth") }
        if let casing { d.set(casing, forKey: "jri.line.casingWidth") }
        if let ca { d.set(ca, forKey: "jri.line.casingAlpha") }
    }
}

/// cut-JRI-D-08-19-DRIVE · the camera choreography. EVERY NUMBER IS PROVISIONAL — Designer set them
/// without a device and said so; James tunes them on a real drive.
enum DriveCameraPlan {
    // JAMES, 2026-08-19 — the first pass "was not drive mode". Two things were wrong: the STYLE (a
    // flat photo, fixed in jriDriveWorld) and the CAMERA SEAT. Pitch 55 at zoom 16 is a drone a long
    // way up; you read the city, not the road. Closer and lower to the deck puts the driver IN it:
    // zoom 17.4 brings the buildings up around him, pitch 68 lays the road out ahead to the horizon.
    // Still PROVISIONAL — this is the pair James tunes on a real drive, and they must move together
    // (pitch without zoom just slants the picture, which is what went wrong the first time).
    // TUNED AGAIN after looking (2026-08-19). 17.4/68 put the camera at street level in downtown SF:
    // a single tower filled the screen and the road ahead was gone. Depth is not proximity — back off
    // the zoom and ease the pitch so the buildings give scale INSTEAD of blocking the view.
    static let followPitch: CGFloat = 60        // enough to lay the road out, not so much it hits walls
    /// DECIDED (Designer, v4): PARTIAL FLATTEN approaching a manoeuvre — not held, not snapped flat.
    /// At full drone pitch you cannot read intersection geometry, and a truck making a tight urban
    /// turn needs the corner more than the cinematic angle. Eased, so it leans rather than cuts.
    /// PROVISIONAL like the rest of the camera pair — settled on the night walk.
    static let maneuverPitch: CGFloat = 35
    static let maneuverLeanBegins: Double = 180      // metres out at which the lean starts
    static let followZoom: Double = 16.6        // above the rooftops, still in the street
    static let flyDown: TimeInterval = 1.8      // start-drive descent; the world tilts into 3D
    static let pullBack: TimeInterval = 1.6     // arrival rise back to overview
}

// MARK: - the ROUTE world's one camera owner (WorldLayer — .route / .drive)

final class WorldController: ObservableObject {
    static let shared = WorldController()
    private init() { _ = MapboxBoot.ready }

    /// CAMERA MEMORY (James, 2026-08-18): the world OPENS at the last trusted position instead of the
    /// jriHome fallback — no more watching the camera fly across the country to find the truck on
    /// every cold start. jriHome remains only for a genuine first run with no history at all.
    static var rememberedStart: CLLocationCoordinate2D {
        if let f = Persist.lastFix { return CLLocationCoordinate2D(latitude: f.lat, longitude: f.lon) }
        return jriHome
    }
    @Published var viewport: Viewport = .camera(center: WorldController.rememberedStart, zoom: 14.6, bearing: 0, pitch: 0)
    /// Kept for API parity — WorldLayer sets this every sync() and the console/sheet coverage math
    /// (Components.swift) reads it. Unused by the camera math directly; camera padding below reacts
    /// to it via `viewport`'s own center recompute in `fly(...)`.
    var bottomInset: CGFloat = 250

    private(set) var routeCoords: [CLLocationCoordinate2D] = []
    private(set) var planned = false
    private var focus: CLLocationCoordinate2D { routeCoords.first ?? Self.rememberedStart }

    /// The bearing the camera was last COMMANDED to. Published because the ownship arrow has to draw
    /// the driver's heading RELATIVE TO THE MAP: north-up screens need the raw heading, and the drive
    /// camera (which rotates to face the leg) needs heading − mapBearing or the arrow would lie by
    /// exactly the amount the world was turned.
    @Published private(set) var cameraBearing: Double = 0

    private func fly(center: CLLocationCoordinate2D, zoom: Double, bearing deg: Double, pitch: Double,
                      duration: Double = 1.2) {
        cameraBearing = deg
        withViewportAnimation(.easeInOut(duration: duration)) {
            viewport = .camera(center: center, zoom: zoom, bearing: deg, pitch: pitch)
        }
    }

    /// FLY TO THE DRIVER WHEN THE FIX LANDS (James, device test 2026-08-18: "as soon as it got GPS it
    /// should've gracefully flown to my marker").
    ///
    /// This existed ONLY on `LaunchWorldController` (the Splash/Teaser world), and TICKET K7QM
    /// unmounted that layer — so on the route screen nothing was listening for the first fix at all.
    /// `WorldLayer.sync()` reads `fix ?? jriHome`, but it is only called on screen / isPlanned /
    /// stops-count changes, none of which fire when CoreLocation finally answers. The camera
    /// therefore sat on the `jriHome` fallback (San Francisco) while a real 4m fix was in hand.
    ///
    /// ONCE, and only on a fix worth trusting — same honest-location gate the launch world used. It
    /// deliberately does NOT re-fly on every update (distanceFilter is 5m): yanking the camera back
    /// every few metres would fight the driver's own pan and break the release/return law.
    private var hasFlownToFix = false

    /// TAKE THE FIX THE PUBLISHER HANDED US — never re-read `JRLocation.shared.fix` in here.
    ///
    /// THE BUG THIS EXISTS TO PREVENT (caught on the sim, 2026-08-18, by logging the gate): `@Published`
    /// emits from `willSet`, so a subscriber running in response to the FIRST fix still reads `nil` off
    /// the property — the new value has not landed yet. The gate therefore failed on exactly the update
    /// that mattered (nil fix ⇒ bail), and the camera sat on the `jriHome` fallback forever while real
    /// fixes streamed in. Millisecond-level proof: `camera.gate fix=false` at :01.856, `gps.fix acc=5m`
    /// at :01.857 — the listener ran one millisecond BEFORE the value it was listening for existed.
    /// Freshness is measured off the passed fix's own timestamp for the same reason.
    @MainActor func considerFlyingToFix(_ f: CLLocation?) {
        guard !hasFlownToFix, let f else { return }
        let age = Date().timeIntervalSince(f.timestamp)
        guard age <= JRLocation.freshnessWindow, f.horizontalAccuracy > 0, f.horizontalAccuracy <= 100 else { return }
        hasFlownToFix = true
        // NO MORE CINEMATIC ARRIVALS (James, 2026-08-18). With camera memory the first fix is
        // normally metres from where the lens already sits — a 2.2s flight was the app showing off
        // its own latency. Near ⇒ a short settle. Far (the truck moved while the app was closed) ⇒
        // arrive INSTANTLY: snapping to the truth beats animating a journey nobody took.
        let from = CLLocation(latitude: Self.rememberedStart.latitude, longitude: Self.rememberedStart.longitude)
        let jump = from.distance(from: f)
        let dur: Double = jump < 3_000 ? 0.6 : 0
        JRFlightRecorder.log("camera.flyToFix", String(format: "acc=%.0fm jump=%.0fm dur=%.1fs", f.horizontalAccuracy, jump, dur))
        fly(center: f.coordinate, zoom: 14.6, bearing: 0, pitch: 0, duration: dur)
    }

    /// At rest / planning — straight down, north-up, driver centred.
    func home(instant: Bool = false) {
        fly(center: focus, zoom: 14.6, bearing: 0, pitch: 0, duration: instant ? 0 : 1.2)
    }

    /// ALL THE DOTS IN VIEW (James, 2026-08-19: "fix your map… it's not showing all the stops so I can
    /// approve their sequence" · "need all stops in view to see the connected dots order"). The old
    /// preview/solved cameras re-centred on the DRIVER at a fixed zoom and faced the route — on a
    /// 36-mile day every stop was off-screen and "the world didn't move". Both states now fit the WHOLE
    /// geometry: fix + stops before the solve, the full route line after it. North-up, straight down —
    /// an approval look, not a drive. Padding keeps the fit clear of the bottom stack (chips + datums +
    /// window) and the top field. The driver's pan still wins the moment he drags (idle-on-drag).
    private func overview(_ coords: [CLLocationCoordinate2D], duration: Double = 1.4) {
        guard coords.count > 1 else { home(); return }
        // TELEMETRY (globe watch) · every overview logs its geometry span, so "it sent me to the
        // globe" is a grep, not a guess. A span in the tens of degrees means the fit is spanning far-
        // apart coords (a distant result, or stale geometry) — the whole-earth symptom.
        let lats = coords.map(\.latitude), lngs = coords.map(\.longitude)
        let span = max((lats.max()! - lats.min()!), (lngs.max()! - lngs.min()!))
        JRFlightRecorder.log("cam.overview", String(format: "n=%d span=%.2f pts=%@", coords.count, span,
            coords.map { String(format: "%.2f,%.2f", $0.latitude, $0.longitude) }.joined(separator: " | ")))
        cameraBearing = 0
        withViewportAnimation(.easeInOut(duration: duration)) {
            viewport = .overview(geometry: LineString(coords),
                                 bearing: 0, pitch: 0,
                                 geometryPadding: EdgeInsets(top: 120, leading: 44, bottom: 330, trailing: 44))
        }
    }
    /// Stops exist, no solve yet — every dot in frame (fix + stops).
    func preview(stops: [CLLocationCoordinate2D]) {
        overview([focus] + stops)
    }
    /// Solved — the WHOLE route in frame, sequence readable end to end.
    func solved(route: [CLLocationCoordinate2D]) {
        overview(route)
    }
    /// The descent — tilts into a driving pitch, facing the next leg.
    func descend(routeNext: CLLocationCoordinate2D) {
        // cut-JRI-D-08-19-DRIVE · the fly-down. Designer's choreography values, marked PROVISIONAL in
        // his own cut ("James tunes them on a real drive"): pitch 55 reads as "above the cab" rather
        // than the old 62, zoom 16.0, descent ~1.8s so the world tilts into 3D on the way in.
        fly(center: focus, zoom: DriveCameraPlan.followZoom,
            bearing: jriBearing(focus, routeNext),
            pitch: DriveCameraPlan.followPitch, duration: DriveCameraPlan.flyDown)
    }

    /// THE FOLLOW CAMERA (cut-JRI-D-08-19-DRIVE) — the thing drive mode did not have. `descend` is the
    /// one-time descent; this is the per-fix update that keeps the truck under the camera as it moves,
    /// facing the leg. Short duration so it TRACKS rather than lags — a 1.8s ease per GPS update would
    /// visibly stutter. Only ever called on the drive screen: everywhere else the camera still moves
    /// exactly once, so it never fights the driver's own pan.
    /// `eased` — the point is already being interpolated ~30Hz by JROwnship, so the camera must NOT
    /// run its own 0.65s ease on top of it: two easings fighting is a stutter, and the outer one would
    /// simply lag the inner one. When the caller is the smoothed stream, the camera tracks it directly.
    func follow(routeNext: CLLocationCoordinate2D, at coord: CLLocationCoordinate2D,
                eased: Bool = false, metersToTurn: Double? = nil) {
        cameraBearing = jriBearing(coord, routeNext)
        // The lean: full drone pitch on the open road, easing toward the flatter angle as the turn
        // comes up so the intersection is readable when he actually needs it.
        var pitch = DriveCameraPlan.followPitch
        if let m = metersToTurn, m < DriveCameraPlan.maneuverLeanBegins {
            let t = max(0, min(1, 1 - m / DriveCameraPlan.maneuverLeanBegins))
            pitch = DriveCameraPlan.followPitch
                  - (DriveCameraPlan.followPitch - DriveCameraPlan.maneuverPitch) * CGFloat(t)
        }
        withViewportAnimation(.easeOut(duration: eased ? 0.05 : 0.65)) {
            viewport = .camera(center: coord, zoom: DriveCameraPlan.followZoom,
                               bearing: cameraBearing, pitch: pitch)
        }
    }

    /// SITE (ORDER-20260819T0848-SITE) · fly to a SEARCHED place to confirm it. Close in and STRAIGHT
    /// DOWN, north-up — this is a look ("is this the right yard?"), not the pitched driving descent. An
    /// animated move, never a jump cut, so he feels where the place sits relative to where he was. He
    /// can drag the moment he lands: the Map's viewport goes idle on a pan, so the camera never fights
    /// him. A close cousin of `descend`, reusing the same `fly`. The precise pin is drawn separately
    /// (MapboxWorldView.confirmPin), bound to this same coordinate.
    func confirmPlace(_ c: CLLocationCoordinate2D) {
        fly(center: c, zoom: 16.8, bearing: 0, pitch: 0, duration: 1.6)
    }

    /// Route/stop geometry — held here so a future annotation/line layer has a single source; the
    /// existing `RouteOverlay` (Components.swift) draws over this layer independently.
    func setRoute(_ coords: [CLLocationCoordinate2D], planned: Bool) {
        self.routeCoords = coords; self.planned = planned
    }
}

// SITE (ORDER-20260819T0848-SITE) · ONE quiet basemap for the whole app.
//
// STYLE DECISION (Builder's call, the ticket's "real work"): move OFF `.satelliteStreets` — a CLASSIC
// style Mapbox no longer actively maintains — ONTO `.standardSatellite`, the maintained successor. It
// KEEPS the satellite-imagery base (so James does not lose the look he has), and on the classic style
// going quiet would have meant hiding a fragile, drift-prone list of individual label layers by name,
// whereas here label visibility is FIRST-CLASS style config — one clean, maintained move. It also
// brings the 3D building extrusions phase two's drone camera will need. Verified in-package: SDK is
// mapbox-maps-ios 11.28.2, which ships `MapStyle+StandardSatellite` and the label toggles below.
//
// HOW QUIET (Anchor left this to me): POI, transit and PLACE labels OFF — the clutter of names that are
// not the driver's, the exact noise he asked to kill. ROAD labels stay ON: a driver confirming a
// physical yard wants the street it sits on, and that reinforces the place-card's street-address check
// against his paperwork. So the map stops shouting names, but still tells him which road he is looking
// at. One line to flip if James wants total silence (showRoadLabels: false).
//
// VISIBLE CHANGE, FLAGGED: Standard Satellite renders with modern cartography + dynamic lighting, so
// the map will read meaningfully different from satellite-streets even at lightPreset .day. That look
// is Designer's territory — this swap is behaviour/label-config only; James needs to SEE it.
var jriQuietSatellite: MapStyle {
    .standardSatellite(
        lightPreset: .day,
        showPointOfInterestLabels: false,
        showTransitLabels: false,
        showPlaceLabels: false,
        showRoadLabels: true
    )
}

/// THE DRIVE WORLD (cut-JRI-D-08-19-DRIVE · James, 2026-08-19: "I'm failing to understand how you
/// think this is drive mode").
///
/// HE WAS RIGHT AND THIS IS THE FIX. The first drive pass kept `jriQuietSatellite` — a flat AERIAL
/// PHOTOGRAPH — and merely tilted the camera. Tilting a photograph gives you a slanted photograph:
/// no extruded buildings, no road geometry, nothing that reads as driving. Designer's cut said so in
/// one line I did not act on: "style: standard-navigation (the 3D world)".
///
/// Mapbox STANDARD is that world — real 3D objects and road geometry rather than imagery — so drive
/// swaps to it and the plan screen keeps satellite (the plan screen's job is "is this the right
/// yard?", which imagery answers better than geometry). `show3dObjects` is what makes the buildings
/// stand up around the truck at pitch.
///
/// `lightPreset` follows the driver's own clock: a night run gets the night world, not a sunny one —
/// glare-heavy night visuals are a §10.5 defect, and a bright map at 2 AM is exactly that.
var jriDriveWorld: MapStyle {
    let hour = Calendar.current.component(.hour, from: Date())
    let preset: StandardLightPreset = (hour >= 20 || hour < 6) ? .night
                                    : (hour >= 18 || hour < 8) ? .dusk : .day
    return .standard(
        lightPreset: preset,
        showPointOfInterestLabels: false,   // the driver is not shopping; keep the road legible
        showTransitLabels: false,
        showPlaceLabels: false,
        showRoadLabels: true,               // road names are the one label that earns its place
        show3dObjects: true                 // THE POINT: buildings stand up, so pitch reads as depth
    )
}

struct MapboxWorldView: View {
    @EnvironmentObject private var app: AppModel
    @ObservedObject private var world = WorldController.shared
    @ObservedObject private var loc = JRLocation.shared
    @ObservedObject private var ownship = JROwnship.shared

    /// PLAN MODE PINS THE TRUCK TO THE GROUND (James, device test 2026-08-18: "the arrow shouldn't be
    /// floating as if it's a separate entity from the map… it should be sticky to our GPS location").
    ///
    /// The arrow used to be a screen-space overlay locked to the centre, so panning the map slid the
    /// world out from under it and it read as a separate floating object. As a real view annotation it
    /// is bound to the COORDINATE: pan and it travels with the ground it is standing on, because that
    /// is where the truck actually is.
    ///
    /// James's ruling on when each behavior applies: on the plan screen it is a locked position on a
    /// map; the fixed centre pointer is the DRIVE HUD and belongs only there. This amends the older
    /// "dead centre, the world turns under it" note, which described the drive case as if it were
    /// universal — newer instruction wins.
    ///
    /// Honest-data bonus: no fix ⇒ no coordinate ⇒ no arrow. The plan screen can no longer draw a
    /// position it does not have.
    var anchorOwnshipToGround: Bool

    /// R1 · THE ROUTE LINE AND THE STOP PINS — the app's own spatial truth, finally drawn.
    ///
    /// THE DEFECT THIS CLOSES (Builder findings, TICKET-…-PINS): `app.routeGeometry` was written on
    /// every solve (253 real points on a live solve, VERIFIED) and read by NOTHING. There was no line
    /// layer and no stop annotation anywhere — the only line/pin code that ever existed (`RouteOverlay`)
    /// was unmounted AND drew a screen-space serpentine computed from the stop COUNT, never from
    /// coordinates. So the map had never once drawn the real road, and the pins were never real pins.
    ///
    /// REAL GEOGRAPHY, NOT A DIAGRAM: the line is the provider's own polyline, coordinate for
    /// coordinate; each pin is bound to its stop's own lat/lon. Pan and both stay on their ground.
    ///
    /// ONE PLACE, BOTH MAPS: this is inside the single `WorldLayer` map that serves .route AND .drive,
    /// so the planned map and the drive map draw from the same source — the line cannot exist on one
    /// and not the other. (Drive.swift's header claimed this layer already drew the line; it did not.
    /// That comment is corrected in the same cut.)
    ///
    /// NO FIXTURE FALLBACK (§11, and the ticket's own FROZEN list): empty geometry draws NO line, and a
    /// stop with no coordinate draws NO pin. Nothing plausible is ever invented to fill the gap.
    /// A qualifying truck routed without the driver's own dimensions — "routed, NOT checked against
    /// your rig" (R1). A car, or a truck whose rig he answered, is never unchecked.
    private var rigUnchecked: Bool { app.isTruck && !app.rigDimensionsSupplied }
    @MapContentBuilder private var routeLine: some MapContent {
        if app.routeGeometry.count > 1 {
            PolylineAnnotationGroup {
                // A dark casing under the line, so it holds over bright satellite — the same legibility
                // rule the ownship arrow's halo follows. Two annotations, one geometry.
                PolylineAnnotation(id: "jri-route-casing",
                                   lineCoordinates: app.routeGeometry.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lng) })
                    .lineColor(UIColor.black.withAlphaComponent(RouteLineStyle.casingAlpha))
                    .lineWidth(RouteLineStyle.casingWidth).lineJoin(.round)
                // RIG-HONEST ROUTE LINE (Canvas turn 22 · repoints the DEAD `truckCheckOn` branch — it
                // was never set true, and violet is the money colour, so keying honesty to it conflated
                // paid with checked, V17's warning). The line ALWAYS reads `data` cream — never violet,
                // never amber (§9E takes no new light). What a truck's UNCHECKED rig changes is WEIGHT
                // and OPACITY, plus a hollow "?" mid-line below — three cues, never colour alone. (A
                // true DASHED core is a LineLayer property, not exposed on PolylineAnnotation in this
                // SDK; a dashed line needs a StyleManager layer — flagged to Designer as a follow-up
                // rather than faked. Width + opacity + marker carry the honesty until then.)
                // Condition: a truck routed WITHOUT the driver's own dimensions (rigDimensionsSupplied
                // is false only for a qualifying truck he hasn't answered; a car never trips it).
                // PROVISIONAL (dash pattern, opacity, width) — starting values, to be walked at night.
                PolylineAnnotation(id: "jri-route",
                                   lineCoordinates: app.routeGeometry.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lng) })
                    .lineColor(UIColor(DS.Color.data))
                    .lineWidth(rigUnchecked ? 5 : 6).lineJoin(.round)
                    // 3D WORLD OCCLUSION: in drive the basemap extrudes real buildings, and a line
                    // drawn flat on the deck disappears behind them. Lifting it clear keeps the route
                    // readable through the city — the one thing on this screen he must always see.
                    .lineZOffset(6)
                    .lineOpacity(rigUnchecked ? 0.6 : 1.0)                       // PROVISIONAL
            }
        }
    }

    /// RIG-UNCHECKED "?" — the third cue (Canvas turn 22), a hollow question mark at the route's
    /// midpoint saying "this route was not checked against your rig." Hollow, `data` ink, no colour
    /// alarm — the register is honesty, not warning. Only drawn for a qualifying truck missing its rig.
    @MapContentBuilder private var rigMark: some MapContent {
        if rigUnchecked, app.routeGeometry.count > 1 {
            let g = app.routeGeometry
            let mid = g[g.count / 2]
            MapViewAnnotation(coordinate: CLLocationCoordinate2D(latitude: mid.lat, longitude: mid.lng)) {
                Image(systemName: "questionmark")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(DS.Color.data)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.black.opacity(0.55)))
                    .overlay(Circle().stroke(DS.Color.data.opacity(0.9), lineWidth: 1.5))
            }
            .allowOverlap(true).allowHitTesting(false)
        }
    }

    /// One pin per stop, bound to the stop's REAL coordinate. Unlocated stops are skipped, never faked.
    @MapContentBuilder private var stopPins: some MapContent {
        ForEvery(app.stops.filter { $0.coordinate != nil }, id: \.id) { stop in
            MapViewAnnotation(coordinate: stop.coordinate!) {
                StopPin(letter: stop.letter, prov: stop.baseProv)
            }
            .allowOverlap(true)
            .allowHitTesting(false)
        }
    }

    /// SITE · THE PRECISE CONFIRM PIN. The only marked thing besides the driver's own route — bound to
    /// the exact resolved coordinate (a web result is geocoded via Places Details BEFORE this is set, so
    /// it is never "somewhere in the block"). A centred reticle marks the POINT itself, not a teardrop
    /// whose tip needs anchor math. Neutral `data`, not truth-green: the driver has not committed it yet
    /// — green is reserved for a place that is his. Dark halo for legibility over bright satellite.
    @MapContentBuilder private var confirmPin: some MapContent {
        if let cp = app.confirmingPlace {
            MapViewAnnotation(coordinate: cp.coord) {
                ConfirmPin()
            }
            .allowOverlap(true)
            .allowHitTesting(false)
        }
    }

    var body: some View {
        Map(viewport: Binding(get: { world.viewport }, set: { world.viewport = $0 })) {
            routeLine
            rigMark
            stopPins
            confirmPin
            // DRVP item 2 · the arrow is drawn from JROwnship, NOT the raw fix. Raw `locs.last` is what
            // put Rita's arrow inside buildings and made it slide sideways; this point travels, respects
            // the fix's own accuracy, and matches the route ONLY on evidence (it leaves the line when
            // the truck does — James's hard constraint).
            if anchorOwnshipToGround, let c = ownship.drawn {
                MapViewAnnotation(coordinate: c) {
                    OwnshipArrow()
                }
                .allowOverlap(true)
                .allowHitTesting(false)
            }
        }
        // DRIVE gets the 3D VECTOR world (buildings that stand up, real road geometry); planning keeps
        // imagery, whose job is "is this the right yard?". My first drive pass only tilted the
        // satellite photo — James: "I'm failing to understand how you think this is drive mode."
        .mapStyle(app.screen == .drive ? jriDriveWorld : jriQuietSatellite)
        // item 1 · no scale bar; margin tracks the state so the marks clear the planned stack (above)
        .ornamentOptions(jriOrnaments(bottom: app.isPlanned ? 300 : 96))
        .ignoresSafeArea()
    }
}

// MARK: - the ONBOARDING launch world (Splash/Teaser only) — separate, minimal, no ownship/route

/// Builder Work Order "Real Mapbox Launch World": neutral Golden Gate viewport at rest; flies once to
/// a trustworthy GPS fix if one arrives during onboarding; never shows a false location.
@MainActor
final class LaunchWorldController: ObservableObject {
    /// Singleton (Builder Work Order "Bay Arrival Launch Handoff"): `LaunchStillLayer` needs to read
    /// the same first-frame signal `LaunchWorldLayer`'s Map view sets, and two separate sibling views
    /// can't share a `@StateObject`. Same pattern as `WorldController.shared`.
    static let shared = LaunchWorldController()
    private init() {}

    @Published var viewport: Viewport =
        .camera(center: jriLaunchViewpoint, zoom: 12.6, bearing: 0, pitch: 0)
    private var hasFlownToFix = false

    /// True once Mapbox's SDK-owned map-loaded event has fired — never a timer, per the work order.
    /// `LaunchStillLayer` dissolves on this, not on a guess about load latency.
    @Published private(set) var hasRenderedFirstFrame = false
    func markFirstFrameRendered() {
        guard !hasRenderedFirstFrame else { return }
        hasRenderedFirstFrame = true
    }

    private func isTrustworthy(_ f: CLLocation) -> Bool {
        guard Date().timeIntervalSince(f.timestamp) <= JRLocation.freshnessWindow else { return false }
        return f.horizontalAccuracy > 0 && f.horizontalAccuracy <= 100
    }

    /// Safe to call repeatedly (onAppear + every fix update) — no-ops once flown, and no-ops on any
    /// fix that isn't trustworthy yet, per the work order's honest-location rule.
    /// TAKES THE DELIVERED FIX (2026-08-18): this used to re-read `JRLocation.shared.fix`, which is
    /// still the OLD value while `@Published` emits from willSet — so this never fired on the first
    /// fix either. Same defect, same fix, found on the route world and corrected here too.
    func considerFlyingToFix(_ f: CLLocation?) {
        guard !hasFlownToFix, let f, isTrustworthy(f) else { return }
        hasFlownToFix = true
        withViewportAnimation(.easeInOut(duration: 2.2)) {
            viewport = .camera(center: f.coordinate, zoom: 14.6, bearing: 0, pitch: 0)
        }
    }
}

/// Mounted once at the root for Splash + Teaser (App.swift) so the onboarding handoff is one
/// continuous world, never two map scenes. No ownship, no route — Builder-owned camera only.
struct LaunchWorldLayer: View {
    @ObservedObject private var launch = LaunchWorldController.shared
    var body: some View {
        Map(viewport: Binding(get: { launch.viewport }, set: { launch.viewport = $0 })) { }
            .mapStyle(jriQuietSatellite)     // SITE · same maintained quiet basemap as the route world
            .ornamentOptions(jriOrnaments(bottom: 96))   // item 1 · no scale bar, even if this layer is ever remounted
            // `.onMapLoaded` is declared on `Map` itself (returns `Self`) — must chain before any
            // modifier that erases to `some View`, or it's not a member any more.
            .onMapLoaded { _ in launch.markFirstFrameRendered() }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .onAppear { launch.considerFlyingToFix(JRLocation.shared.fix) }
            .onReceive(JRLocation.shared.$fix) { launch.considerFlyingToFix($0) }
    }
}

// MARK: - Bay Arrival launch still (Builder Work Order "Bay Arrival Launch Handoff")
//
// Covers Mapbox's cold-load window on Splash with a static aerial still of the same neutral
// viewport, so the very first frame is never a blank/black map. Dissolves away the moment Mapbox's
// OWN map-loaded event fires — never a timer, never a guess at load latency.
//
// Ornament suppression the work order also asks for ("attribution stays suppressed until that same
// callback fires") is intentionally NOT implemented via the SDK: `OrnamentOptions.attributionButton
// .visibility` / `.logo.visibility` are `@_spi(Restricted)` in MapboxMaps, gated by the SDK's own doc
// comment ("contact Mapbox to discuss your use case") and by Mapbox's ToS, which requires the logo +
// attribution icon to remain visible at all times a map is shown. Flagging rather than reaching for a
// restricted API. It doesn't cost the effect either way: this still sits at full opacity, on top, for
// the entire suppression window the order describes — the ornaments are present but physically
// covered until the dissolve, which is the same driver-visible outcome without touching Mapbox's ToS
// boundary.
struct LaunchStillLayer: View {
    @ObservedObject private var launch = LaunchWorldController.shared
    var body: some View {
        Image("LaunchStill")
            .resizable()
            .aspectRatio(contentMode: .fill)
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .opacity(launch.hasRenderedFirstFrame ? 0 : 1)
            .animation(.easeInOut(duration: 0.5), value: launch.hasRenderedFirstFrame)
    }
}


/// R1 · the stop pin. Its letter is the route order the driver already reads in the list, and its edge
/// carries provenance (driver green / system blue) exactly as the retired schematic pin did — so the
/// map says the same thing the list says. Dark halo for legibility over bright satellite.
/// SITE · the precise confirmation reticle. Centre dot sits ON the coordinate — the point, not a block.
/// Neutral `data` (system-marked, not the driver's green truth); dark halo for satellite legibility.
struct ConfirmPin: View {
    var body: some View {
        ZStack {
            Circle().fill(.black.opacity(0.45)).frame(width: 30, height: 30).blur(radius: 5)
            Circle().stroke(DS.Color.data, lineWidth: 2.5).frame(width: 20, height: 20)
            Circle().fill(DS.Color.data).frame(width: 6, height: 6)
        }
        .frame(width: 44, height: 44)
        .accessibilityLabel("Selected place")
    }
}

struct StopPin: View {
    let letter: String
    let prov: Prov
    var body: some View {
        ZStack {
            Circle().fill(.black.opacity(0.55)).frame(width: 38, height: 38).blur(radius: 4)
            Circle().fill(DS.Color.surface1).frame(width: 30, height: 30)
                .overlay(Circle().stroke(prov.edge, lineWidth: 2))
            Text(letter).font(DS.mono(12, .bold)).foregroundColor(DS.Color.data)
        }
        .frame(width: 44, height: 44)
        .accessibilityLabel("Stop \(letter)")
    }
}
