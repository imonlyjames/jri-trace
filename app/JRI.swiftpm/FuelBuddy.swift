//
//  FuelBuddy.swift
//  JRI WIRED — Builder's lane (100% behavior, 0% pixels).
//
//  ANCHOR TICKET 2026-08-18 (fuel split) — THE DOCTRINE, enforced by this file existing:
//
//  There are TWO fuel things in this app and they are NOT related:
//
//    ONE · LOCAL FUEL PRICE — free, every driver. The driver types what fuel costs them
//          (`AppModel.fuelPrice`, set through the fuel day-modal and the Garage's Fuel row) and the
//          app does arithmetic with it. No lookup, no network, no third party, no subscription.
//          THAT FEATURE DOES NOT LIVE IN THIS FILE and nothing here may touch it.
//
//    TWO · FUEL BUDDY — PAID, enabled only after procurement. Hunts for the cheapest fuel along the
//          route the driver just built and reports the three cheapest inside a corridor. THIS file.
//
//  Anywhere the two get treated as one thing is a defect, per the ticket. They are named separately
//  everywhere: `fuelPrice` is the local number; `FuelBuddy` is the paid hunter.
//
//  WHAT THIS FILE IS TODAY: the real engine shape — firing rule, corridor, the recalc gate, the
//  vehicle-driven hard filter, and the top-3 report contract — with an HONEST dead end where the
//  provider belongs. The station data source is UNRULED, so `hunt()` returns `.noProvider` and the
//  engine NEVER invents a station, a price, or an access claim (§11, §13.10). When a source is
//  ruled, it lands inside `hunt()` and nothing upstream changes.
//

import Foundation
import CoreLocation

enum FuelBuddy {

    // MARK: - ruled constants

    /// RULED: three miles either side of the polyline. Deliberately a FIXED number, not a driver
    /// setting — do not build a control for it. "We are not making a driver tune a radius before
    /// they can find fuel."
    static let corridorMiles: Double = 3
    private static let corridorMeters: Double = corridorMiles * 1609.344

    /// PAID, ENABLED AFTER PROCUREMENT ONLY. How the paid state is checked is UNRULED — until that
    /// ruling lands this is a named constant false, so the engine cannot fire for anyone and no
    /// surface may pretend otherwise. The unsubscribed presentation is also unruled (Designer +
    /// Anchor); nothing here draws anything.
    static let isEntitled = false

    // MARK: - the vehicle decides what counts as a result (Part 4 — hard filter, never ranking)

    /// Fuel type is a HARD FILTER. A station the vehicle disqualifies is NOT a result — not ranked
    /// lower, not greyed, not shown. "We don't want to be sending them to the cheapest fuel that
    /// isn't theirs."
    struct Filter {
        enum Kind { case diesel, gasoline }
        let kind: Kind
        /// Trucks: DEF availability is surfaced with results.
        let surfaceDEF: Bool
        /// Trucks: the station must be one the rig can physically get into and out of.
        let requireTruckAccess: Bool

        /// NAMED GAP, routed back through Anchor: `Vehicle` has no fuel-grade field, so a car's
        /// specific grade cannot be filtered yet — the ticket's "filter to the grade that vehicle
        /// runs" needs a capture surface (part of the separate full-vehicle-spec ticket). Until
        /// then a car filters to gasoline-as-a-class, which is still a hard filter against diesel.
        static func for_(isTruck: Bool) -> Filter {
            isTruck ? Filter(kind: .diesel, surfaceDEF: true, requireTruckAccess: true)
                    : Filter(kind: .gasoline, surfaceDEF: false, requireTruckAccess: false)
        }
    }

    /// The report contract (Part 5): the three cheapest QUALIFYING stations, cheapest first. Three,
    /// not a map of pins. Presentation is Designer's; this is only the data shape it will receive.
    struct Station {
        let name: String
        let coordinate: CLLocationCoordinate2D
        let pricePerGallon: Double
        let hasDEF: Bool?          // surfaced for trucks; nil = provider didn't say (never invented)
        let truckAccessible: Bool? // nil = provider didn't say (never invented)
    }

    /// RULING 2026-08-18 (supersedes fuel-ticket Parts 1–3): results are CACHED AND STAMPED. A
    /// cached report is always handed back WITH its age — "as of three days ago" is the truth the
    /// driver ranks with, and the age line (exact wording unruled → Designer/Anchor) is what retires
    /// re-asking entirely. Never shown as if live; never refreshed behind the driver's back.
    struct CachedReport {
        let stations: [Station]     // at most three, cheapest first
        let fetchedAt: Date         // the stamp — plain-language age is derived from this, never hidden
    }

    enum Outcome {
        case notEntitled            // paid feature, not procured — the only state reachable today
        case noProvider             // entitled but no ruled data source: honest dead end, no fabrication
        case cached(CachedReport)   // recalc gate held OR driver just looking: the stamped previous answer
        case report(CachedReport)   // a fresh run the driver spent
    }

    /// The one cached report, stamped. In-memory only until a provider exists — persisting an empty
    /// cache would be persisting nothing.
    private static var cache: CachedReport?

    /// DRIVER-INITIATED REFRESH — the only path to a fresh check outside a route build, and it
    /// SPENDS A RUN. The confirm-before-spend surface ("this spends a Fuel Buddy run") and the
    /// no-runs-left state are unruled → Designer/Anchor; this entry exists so no other path can be
    /// wired by accident. Never called by a timer, a listener, or any invalidation logic — those are
    /// ruled DEAD.
    @discardableResult
    static func driverRequestedRefresh(route: [RouteCoord], isTruck: Bool) -> Outcome {
        guard isEntitled else { return .notEntitled }
        lastFiredRoute = route
        JRFlightRecorder.log("fuelbuddy.refresh", "driver-initiated, spends a run")
        return hunt(route: route, filter: Filter.for_(isTruck: isTruck))
    }

    // MARK: - firing rule (Part 2)

    /// The corridor Fuel Buddy last searched, kept ONLY to answer "did the corridor meaningfully
    /// move" on a recalc. Never runs in the background, never polls — this fires inside the route
    /// build and nowhere else.
    private static var lastFiredRoute: [RouteCoord] = []

    /// Called from `AppModel.plan()` when a solve lands. `isRecalc` is true when a previous solve's
    /// corridor exists for this session.
    @discardableResult
    static func considerFiring(route: [RouteCoord], isTruck: Bool) -> Outcome {
        guard isEntitled else {
            JRFlightRecorder.log("fuelbuddy.consider", "not-entitled")
            return .notEntitled
        }
        if let c = cache, !lastFiredRoute.isEmpty, !corridorMeaningfullyMoved(from: lastFiredRoute, to: route) {
            // The gate held: the stamped previous answer stands, no call spent. The caller shows it
            // WITH its age — that is the ruling's whole cost model.
            JRFlightRecorder.log("fuelbuddy.consider", "corridor-unchanged, cached report (age \(Int(-c.fetchedAt.timeIntervalSinceNow))s) stands")
            return .cached(c)
        }
        lastFiredRoute = route
        let f = Filter.for_(isTruck: isTruck)
        JRFlightRecorder.log("fuelbuddy.fire", "corridor=\(Int(corridorMiles))mi kind=\(f.kind) def=\(f.surfaceDEF) access=\(f.requireTruckAccess)")
        return hunt(route: route, filter: f)
    }

    /// PROPOSED GATE — the exact test is UNRULED and routed back through Anchor; this is Builder's
    /// proposal, deliberately biased toward FIRING (James: "a wrong fuel price is worse than an
    /// extra call"): the corridor has meaningfully moved if ANY sampled point of the new route
    /// strays more than one corridor-width (3mi) from the old polyline — i.e. the new route reaches
    /// ground the old search never covered. Same start/end with a lane-level rewiggle stays quiet;
    /// a different highway fires.
    private static func corridorMeaningfullyMoved(from old: [RouteCoord], to new: [RouteCoord]) -> Bool {
        guard old.count > 1, new.count > 1 else { return true }
        let stride = max(1, new.count / 40)                    // ~40 samples, cheap and sufficient
        for i in Swift.stride(from: 0, to: new.count, by: stride) {
            if distanceToPolyline(new[i], old) > corridorMeters { return true }
        }
        return false
    }

    /// Great-circle distance from a point to the nearest vertex of a polyline. Vertex-resolution is
    /// enough here: HERE polylines are dense (metres apart), and the gate compares against a
    /// 4,800m threshold — segment interpolation would change nothing at that scale.
    private static func distanceToPolyline(_ p: RouteCoord, _ line: [RouteCoord]) -> Double {
        let pl = CLLocation(latitude: p.lat, longitude: p.lng)
        var best = Double.greatestFiniteMagnitude
        let step = max(1, line.count / 200)
        for i in Swift.stride(from: 0, to: line.count, by: step) {
            let d = pl.distance(from: CLLocation(latitude: line[i].lat, longitude: line[i].lng))
            if d < best { best = d }
        }
        return best
    }

    // MARK: - the hunt (Part 4/5 — awaiting a ruled data source)

    /// The seam where the ruled station source lands. Until that ruling exists this is an HONEST
    /// dead end: no provider means NO RESULT, never a plausible one (§13.10 — do not fabricate
    /// provider capability). What happens when fewer than three stations qualify is also unruled
    /// and belongs to whoever rules the source.
    private static func hunt(route: [RouteCoord], filter: Filter) -> Outcome {
        JRFlightRecorder.log("fuelbuddy.hunt", "no ruled data source — returning noProvider honestly")
        return .noProvider
    }
}
