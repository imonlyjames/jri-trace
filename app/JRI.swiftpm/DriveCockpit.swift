//
//  DriveCockpit.swift — the drive screen (cut-JRI-D-08-19-DRIVE, Canvas turns 25–27)
//
//  DESIGNER OWNS THE LAYOUT HERE; BUILDER OWNS EVERY VALUE IN IT. His scaffold shipped a `DriveModel`
//  full of fixture defaults — "Turn left onto Market St", "12 mi", "Oakland Depot", speed limit 55,
//  rig `.clear`, a J.R. proposal — each correctly labelled `WIRE:`. They are placeholders by INTENT,
//  but mounting them would put invented guidance back on the safety screen, which is precisely what
//  BRIEF-PRES F1 removed ("what is not acceptable is a plausible sentence") and what §10.14 forbids
//  (`rig: .clear` asserts a clearance no provider returned).
//
//  SO THE LAW OF THIS FILE IS ABSENT-UNTIL-EARNED. Every field is OPTIONAL and driven from real state.
//  Anything with no real source today RENDERS NOTHING — no placard, no zero, no plausible sentence:
//    · MANEUVER BANNER — ABSENT. Turn-by-turn needs a guidance engine (Mapbox Nav Core + BYOR map
//      matching, per the cut). That is a separate cut carrying a COST decision and two safety
//      validations (see the receipt). Until it lands there is no honest turn instruction, so the hero
//      instrument does not render at all.
//    · SPEED LIMIT — ABSENT. Its only source is RouteStepProgress.currentSpeedLimit (Nav SDK). A sign
//      reading "55" that is not the road's real limit is a lie on a safety surface.
//    · J.R. PROPOSAL — ABSENT. The MIND lane fires no drive moments yet (V18 wired the pre-trip brief
//      only), and §6 copy law is Anchor's.
//  What IS real ships: live remaining distance/ETA off the actual HERE polyline, real GPS speed, the
//  real next stop, and the real rig state (V21's rigDimensionsSupplied).
//
//  This is exactly the slice Anchor scoped for phase three's first pass: follow camera + live route
//  line + honest remaining distance, and NO banners until the engine's data earns them.
//

import SwiftUI
import CoreLocation

// MARK: - the honest drive model

/// RIG, as the truck actually stands. `.clear` is deliberately NOT reachable from here: the app has
/// no restriction feed, so "clear" would assert a check nobody ran (§10.14). A truck with dimensions
/// reads "Checked" (HERE routed the truck-legal path against them); without them it reads "Not set".
/// v4/v5 CONCEDED `.clear`'s deletion to me — and then sharpened the reason past my own:
/// **"Clear" asserts no hazard ahead, and nothing in this stack verifies that continuously.** HERE
/// solved the PATH against his dimensions; Mapbox re-checks nothing while driving. PROVENANCE IS
/// KNOWABLE; ABSENCE OF HAZARD IS NOT. That argument also retires my "Checked" label, which implied
/// a live all-clear it cannot back: `routedOnRig` is provenance, and provenance alone is not worth a
/// tile on a moving screen. By the excuse rule, having nothing to say means the tile LEAVES.
/// So RIG speaks only on an honest absence ("Not set") or real evidence of a restriction.
enum RigState: Equatable {
    case restrictionNear(String) // real provider evidence — the one legal amber
    case notSet                  // truck, rigDimensionsSupplied == false → honest unknown
    case routedOnRig             // solved against his dimensions — renders NOTHING (see above)
    case notApplicable           // not a truck → renders NOTHING
}

/// The one value the WORLD needs from the drive model (the camera's lean, DriveCameraPlan). Kept as a
/// tiny shared read rather than handing the map a reference to the whole screen model — the map must
/// not be able to reach into drive state, only to know how close the next turn is.
@MainActor enum JRDriveShared { static var metersToTurn: Double? }

@MainActor final class DriveModel: ObservableObject {
    /// Live remaining distance along the REAL route polyline, in metres. nil until it can be computed.
    @Published var metersRemaining: Double?
    /// Real GPS speed, mph, floored at 0. nil when CoreLocation reports no valid speed.
    @Published var speedMPH: Int?
    @Published var expanded = false
    /// DRIVE v2 · ending a run is destructive and the thumb is in a moving cab, so it asks first.
    @Published var confirmingEnd = false

    /// THE NEXT TURN, and how far to it — REAL, from HERE's own turn-by-turn (verified live: the
    /// routing call already returns actions + span road names). nil only when the route genuinely has
    /// no next turn, and then the banner stays absent rather than inventing one.
    @Published var next: JRManeuver?
    @Published var metersToTurn: Double?
    /// DRIVE v2 state 4 · the manoeuvre AFTER next. Shown only when the second turn is CLOSE, and it
    /// leaves once it is not — a chip that never leaves is decoration, not guidance.
    @Published var then: JRManeuver?

    // THE EXCUSE RULE (DRIVE v2): a tile renders ONLY when it has something to say, and the row
    // re-flows around it — never a gap, never a placeholder, never a dash where a tile was.
    //
    // SPEED is the one that changes from my V27: v2 defines it as `speed > speedLimit` — it exists
    // ONLY when he is actually over. This build has NO posted-limit source (HERE's routing response
    // carries none), so "over" is unknowable and the tile is EXCUSED ENTIRELY rather than showing a
    // bare speed the rule does not ask for. That is the honest reading of the rule, not a shortcut:
    // the tile earns its place by saying "you are over", and we cannot say it.
    var showsSpeed: Bool { false }

    /// The values with NO honest source in this build.
    let speedLimit: Int? = nil             // no source: HERE's routing response carries no posted limit
    let mindProposal: String? = nil        // MIND lane fires no drive moments yet

    /// ETA = now + remaining drive time, scaled to how much of the route is actually left. Honest:
    /// derived from the same solve the plan screen showed, not a second opinion.
    func etaText(total: Double?, driveMinutes: Double?) -> String? {
        guard let m = metersRemaining, let total, total > 0, let driveMinutes else { return nil }
        let mins = driveMinutes * (m / total)
        return Date().addingTimeInterval(mins * 60).formatted(date: .omitted, time: .shortened)
    }
    /// Distance to the next turn, split so the banner can size the number big and the unit small.
    var turnParts: (num: String, unit: String)? {
        guard let m = metersToTurn else { return nil }
        let meters = Measurement(value: m, unit: UnitLength.meters)
        if Locale.current.measurementSystem == .us {
            let mi = meters.converted(to: .miles)
            if mi.value >= 0.1 { return (String(format: "%.1f", mi.value), "mi") }
            return ("\(Int((meters.converted(to: .feet).value / 10).rounded()) * 10)", "ft")
        }
        let km = meters.converted(to: .kilometers)
        if km.value >= 0.1 { return (String(format: "%.1f", km.value), "km") }
        return ("\(Int(m.rounded()))", "m")
    }

    /// APPLE REUSE (Designer's note kept): Measurement + Locale choose mi/ft vs km/m.
    var milesLeftText: String? {
        guard let m = metersRemaining else { return nil }
        let meters = Measurement(value: m, unit: UnitLength.meters)
        if Locale.current.measurementSystem == .us {
            let mi = meters.converted(to: .miles)
            return mi.value >= 0.1 ? String(format: "%.1f mi", mi.value)
                                   : "\(Int((meters.converted(to: .feet).value / 10).rounded()) * 10) ft"
        }
        let km = meters.converted(to: .kilometers)
        return km.value >= 0.1 ? String(format: "%.1f km", km.value) : "\(Int(m.rounded())) m"
    }

    /// Distance still to run along the polyline from the driver's nearest point on it. Real geometry,
    /// real position — no estimate, and nil rather than a guess when either is missing.
    func recompute(route: [(lat: Double, lng: Double)], fix: CLLocation?, maneuvers: [JRManeuver] = []) {
        guard route.count > 1, let fix else {
            metersRemaining = nil; next = nil; metersToTurn = nil; then = nil; return
        }
        let pts = route.map { CLLocation(latitude: $0.lat, longitude: $0.lng) }
        var bestIdx = 0, bestDist = Double.greatestFiniteMagnitude
        for (i, p) in pts.enumerated() {
            let d = fix.distance(from: p)
            if d < bestDist { bestDist = d; bestIdx = i }
        }
        var remaining = 0.0
        if bestIdx < pts.count - 1 {
            for i in bestIdx..<(pts.count - 1) { remaining += pts[i].distance(from: pts[i + 1]) }
        }
        metersRemaining = remaining
        let s = fix.speed
        speedMPH = s >= 0 ? Int((s * 2.23694).rounded()) : nil     // negative = invalid, per CoreLocation

        // THE NEXT TURN — the first manoeuvre whose polyline offset is still ahead of the driver, and
        // the distance to it measured ALONG the route (not as the crow flies, which would under-read
        // every turn). Arrival is skipped as a "turn" only when it is the thing left; then it IS the
        // instruction, which is honest.
        if let m = maneuvers.first(where: { $0.offset > bestIdx }) {
            var d = 0.0
            let end = min(m.offset, pts.count - 1)
            if bestIdx < end { for i in bestIdx..<end { d += pts[i].distance(from: pts[i + 1]) } }
            next = m; metersToTurn = d; JRDriveShared.metersToTurn = d
            // "Then" earns its place only when the pair is tight: the second turn within ~250m of the
            // first. Real HERE data — the next action after this one, never an invented follow-up.
            if let t = maneuvers.first(where: { $0.offset > m.offset }) {
                var gap = 0.0
                let a = min(m.offset, pts.count - 1), b = min(t.offset, pts.count - 1)
                if a < b { for i in a..<b { gap += pts[i].distance(from: pts[i + 1]) } }
                then = gap <= 250 ? t : nil
            } else { then = nil }
        } else { next = nil; metersToTurn = nil; then = nil; JRDriveShared.metersToTurn = nil }
    }
}

// MARK: - the screen (Designer's layout, cut-JRI-D-08-19-DRIVE; tokens repointed per his README)

struct DriveCockpitScreen: View {
    @EnvironmentObject private var app: AppModel
    @StateObject private var drive = DriveModel()
    @ObservedObject private var loc = JRLocation.shared
    @Namespace private var clusterNS      // the calm line and the cluster are ONE morphing surface

    var body: some View {
        ZStack(alignment: .top) {
            // THE MAP IS ALREADY MOUNTED. Designer's scaffold wrapped a NavigationMapView; this build
            // has a living Mapbox world behind every screen (WorldLayer, mounted once at the root so a
            // screen change never tears it down). Wrapping a second map here would fight it — so the
            // drive screen is a PANEL over the world, exactly as the plan screen is, and the camera
            // choreography rides WorldController.descend() (pitch + zoom + faces the leg).

            // HERO BANNER — now REAL and at the TOP, where the one loud instruction belongs.
            // DEFECT #2 (Designer, from James's device): "the screen doesn't tell him anything… the
            // biggest element is trip-distance-remaining — it answers a question the driver didn't ask
            // while omitting the only one that matters: what do I do next?" Correct, and the hierarchy
            // is now right: the manoeuvre is the hero, trip-remaining is a quiet datum below.
            // Still ABSENT rather than invented when HERE gives no next turn.
            VStack(alignment: .leading, spacing: 7) {
                if let m = drive.next { maneuverBanner(m) }
                if let t = drive.then { thenChip(t) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 0) {
                Spacer(minLength: 0)
                // Apple's home for the speed limit — bottom-leading, above the trip bar (James, turn
                // 27). Rendered only when a real limit exists; today it never does.
                if let limit = drive.speedLimit {
                    HStack { speedLimitSign(limit); Spacer() }.padding(.bottom, 12)
                }
                if drive.expanded { expandedCluster } else { calmTripLine }
            }
            .padding(.horizontal, 14).padding(.bottom, 18)
            .animation(DS.Motion.settle, value: drive.expanded)
            .sensoryFeedback(.impact(weight: .light), trigger: drive.expanded)
        }
        .onAppear { tick() }
        .onReceive(loc.$fix) { _ in tick() }
        // DRIVE v2 · Apple's own pattern for a destructive act, and the right one here: a run is a
        // day's work and a jostled thumb must not end it. The camera pulls back out the way it went
        // in (leaveDrive is symmetric), so ending reads as the reverse of starting.
        .confirmationDialog("End this drive?", isPresented: $drive.confirmingEnd, titleVisibility: .visible) {
            Button("End drive", role: .destructive) { app.leaveDrive() }
            Button("Keep driving", role: .cancel) { }
        }
    }

    private func tick() {
        drive.recompute(route: app.routeGeometry.map { (lat: $0.lat, lng: $0.lng) },
                        fix: loc.fix, maneuvers: app.routeManeuvers)
    }

    // MARK: hero — the one loud instruction (gold specular top = prestige)
    private func maneuverBanner(_ m: JRManeuver) -> some View {
        let card = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 14) {
                Image(systemName: m.glyph)                      // SF Symbols only (ARCH-001)
                    .font(.system(size: 26, weight: .bold)).foregroundColor(DS.Color.data)
                    .frame(width: 50, height: 50)
                    .background { RoundedRectangle(cornerRadius: 15).fill(.white.opacity(0.06)) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(m.kind.uppercased())
                        .font(DS.mono(9, .heavy)).tracking(1.4).foregroundColor(DS.Color.unknown)
                        .lineLimit(1)
                    // The road he is turning ONTO — HERE's own span name. The NAME wins the row
                    // (the truncation law): decoration yields, identity never does.
                    if let road = m.road {
                        Text(road).font(DS.sans(22, .heavy)).foregroundColor(DS.Color.data)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
            }
            if let t = drive.turnParts {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(t.num).font(DS.sans(30, .black).monospacedDigit())
                        .foregroundColor(DS.Color.data).contentTransition(.numericText())
                    Text(t.unit).font(DS.mono(13, .bold)).foregroundColor(DS.Color.unknown)
                }
            }
        }
        .padding(EdgeInsets(top: 15, leading: 16, bottom: 13, trailing: 16))
        .frame(width: 240, alignment: .leading)
        .background { GlassPane(.dark, shape: card).allowsHitTesting(false) }
        // GOLD EDGE REMOVED (cut-JRI-D-08-19-IDENTITY): the identity is THE CADENCE, and the working
        // screen is not a place for identity. The banner is an instrument; instruments carry no brand.
        .padding(.horizontal, 12).padding(.top, 8)
    }

    /// DRIVE v2 state 4 · "then" — the second turn, quiet, beside the hero and never competing with it.
    private func thenChip(_ m: JRManeuver) -> some View {
        HStack(spacing: 7) {
            Text("THEN").font(DS.mono(8.5, .heavy)).tracking(1.2).foregroundColor(DS.Color.unknown)
            Image(systemName: m.glyph).font(.system(size: 12, weight: .bold)).foregroundColor(DS.Color.data)
            if let road = m.road {
                Text(road).font(DS.sans(13, .semibold)).foregroundColor(DS.Color.data)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
        }
        .padding(.horizontal, 12).frame(height: 34)
        .background { GlassPane(.dark, shape: Capsule()) }
        .padding(.leading, 12)
    }

    private func speedLimitSign(_ limit: Int) -> some View {
        let over = (drive.speedMPH ?? 0) > limit
        return Text("\(limit)")
            .font(DS.sans(16, .black)).foregroundColor(.black)
            .frame(width: 36, height: 42)
            .background { RoundedRectangle(cornerRadius: 8).fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(
                    over ? DS.Color.critical : Color(red: 0.77, green: 0.19, blue: 0.16), lineWidth: 2.5)) }
    }

    // MARK: calm bottom — DISCRETE glass datums, never a shared box
    //
    // DEFECT #3 (Designer): "7:31 PM · 1.6 mi · Co…" — three unrelated facts crammed into one mono
    // line with the last cut off mid-word, matching nothing else in the app. Killed. Each fact is its
    // own housing with air around it, so nothing shares a box and nothing can truncate.
    private var calmTripLine: some View {
        HStack(spacing: 10) {
            if let eta = drive.etaText(total: totalMeters, driveMinutes: app.routeDriveMinutes) {
                datum("ETA", eta)
            }
            if let left = drive.milesLeftText { datum("LEFT", left) }
            Spacer(minLength: 0)
            roundControl("chevron.up") { withAnimation(DS.Motion.settle) { drive.expanded = true } }
        }
    }

    private func datum(_ label: String, _ value: String) -> some View {
        VStack(spacing: 1) {
            Text(label).font(DS.mono(9, .bold)).tracking(1.2).foregroundColor(DS.Color.unknown)
            Text(value).font(DS.sans(19, .black).monospacedDigit()).foregroundColor(DS.Color.data)
                .contentTransition(.numericText()).lineLimit(1)
        }
        .padding(.horizontal, 14).frame(minHeight: 54)
        .background { GlassPane(.dark, shape: RoundedRectangle(cornerRadius: 16, style: .continuous)) }
    }

    private func roundControl(_ glyph: String, tint: Color = DS.Color.data,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: glyph).font(.system(size: 15, weight: .bold)).foregroundColor(tint)
                .frame(width: 62, height: 62)      // v2's driver target, up from 54
                .background { GlassPane(.medium, shape: Circle()) }
                // DEFECT #4 ANSWER (Designer asked what the chevron is bound to): it expands the
                // cluster and nothing else — but it was DEAD. A Button's hit area is its label's drawn
                // content, so only the 15pt glyph was tappable, not the 54pt circle; a thumb aiming at
                // the disc mostly missed. `contentShape` makes the whole disc the target, which also
                // satisfies the 60pt-class driver tap-target rule (§23C).
                .contentShape(Circle())
        }.buttonStyle(.plain)
    }

    private var totalMeters: Double? { app.routeMiles.map { $0 * 1609.34 } }

    // MARK: expanded — depth on demand, and THE WAY OUT
    //
    // DEFECT #1 (Designer, blocking): THERE WAS NO EXIT. A driver could not leave the drive screen —
    // he would force-quit and lose the run. `leaveDrive()` existed in the model the whole time; I
    // mounted the screen without ever wiring a control to it. That is my miss, not a design gap.
    // End lives HERE, in the expanded cluster, never loose on the map where a hand could hit it at
    // 60mph: one tap to open, one to end. Critical-tinted because ending IS a destructive act — that
    // is an ACTION, not a status light, so the colour is legal (§9E).
    private var expandedCluster: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                if drive.showsSpeed, let sp = drive.speedMPH { datum("SPEED", "\(sp)") }
                if let left = drive.milesLeftText { datum("LEFT", left) }
                rigDatum
                Spacer(minLength: 0)
            }
            HStack(spacing: 10) {
                Button { drive.confirmingEnd = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "stop.fill").font(.system(size: 13, weight: .bold))
                        Text("End drive").font(DS.sans(15, .heavy))
                    }
                    .foregroundColor(DS.Color.critical)
                    .padding(.horizontal, 18).frame(height: 54)
                    .background { GlassPane(.medium, shape: RoundedRectangle(cornerRadius: 16, style: .continuous)) }
                    .contentShape(Rectangle())      // same dead-hit-area fix as the round control
                }.buttonStyle(.plain)
                Spacer(minLength: 0)
                roundControl("chevron.down") { withAnimation(DS.Motion.settle) { drive.expanded = false } }
            }
        }
    }

    /// RIG — never "Clear": no restriction feed exists, so a confident clearance would assert a check
    /// nobody ran (§10.14 / R1). Absent entirely for a car.
    @ViewBuilder private var rigDatum: some View {
        switch rigState {
        case .restrictionNear(let what): datum("RIG", what)
        case .notSet:                    datum("RIG", "Not set")
        case .routedOnRig, .notApplicable: EmptyView()   // nothing to say ⇒ the tile leaves
        }
    }
    /// The rig's honest state. A real HERE restriction notice outranks everything; then absence of
    /// dimensions; then provenance (which says nothing) and not-a-truck (which says nothing).
    private var rigState: RigState {
        guard app.isTruck else { return .notApplicable }
        if let n = app.routeNotices.first { return .restrictionNear(n.readable) }
        return app.rigDimensionsSupplied ? .routedOnRig : .notSet
    }

}
