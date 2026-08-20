//
//  Ownship.swift — where the truck is DRAWN (ORDER-20260819T2033-DRVP item 2)
//
//  RITA, first use, live drive, unprompted: the arrow "looks like it's driving through buildings",
//  and "it moves sideways and shit". Both are one root cause, verified in source before this file
//  existed: `JRLocation` assigned `locs.last` straight to `fix` and the map drew that raw coordinate.
//  No smoothing, no accuracy gate, no route awareness — while the HEADING path right next to it was
//  properly disciplined (accuracy-gated, eased, unwrapped). Position got none of that care, and
//  `distanceFilter = 5` meant the arrow TELEPORTED five metres at a time instead of travelling.
//
//  ANCHOR'S FRAMING, which is the right one: when JRI says "this is where you are", the screen has to
//  behave as though that statement is true. A driver reads the lie instantly — nobody needs to be told
//  an arrow just drove through a warehouse.
//
//  THREE THINGS THIS DOES, and one it refuses to do:
//    1. TRAVELS, never teleports. The drawn point eases toward the truth continuously, so between two
//       five-metre fixes the arrow moves like a vehicle instead of hopping.
//    2. TRUSTS ACCURACY THAT WAS ALREADY BEING MEASURED. `horizontalAccuracy` was logged and then
//       ignored — a 60-metre fix was drawn with exactly the same confidence as a 4-metre one. Now a
//       loose fix is approached more slowly and is never allowed to snap.
//    3. MATCHES THE ROUTE ONLY ON EVIDENCE. When the truck is demonstrably running the planned line,
//       the provider's own geometry stabilises what is drawn.
//
//  WHAT IT REFUSES — JAMES'S HARD CONSTRAINT, VERBATIM IN SPIRIT: matching is CONFIDENCE-AWARE, NEVER
//  BLIND. If the driver has genuinely left the route, THE ARROW LEAVES THE LINE. An arrow glued to a
//  polyline the truck is not on is a worse lie than a wandering one — it is exactly the failure that
//  makes consumer nav insist you are on the highway while you sit in a parking lot. §11 governs:
//  where confidence is absent, draw LESS, never draw a comfortable fiction.
//

import Foundation
import CoreLocation
import Combine

@MainActor
final class JROwnship: ObservableObject {
    static let shared = JROwnship()
    private init() {}

    /// The coordinate the map should draw. nil until a first real fix exists — never a guess.
    @Published private(set) var drawn: CLLocationCoordinate2D?
    /// True when `drawn` is the route-matched point rather than the raw fix. Published so a surface can
    /// be honest about it if it ever needs to be; nothing is allowed to render it as "confirmed".
    @Published private(set) var matched = false

    private var target: CLLocationCoordinate2D?
    private var ticker: Timer?
    private var lastAccuracy: Double = .greatestFiniteMagnitude

    /// How far off the line the truck may be and still be considered ON it. Built from the fix's OWN
    /// accuracy, so a loose fix does not get snapped by a wide envelope — it just is not matched.
    /// The floor keeps a perfect fix from being rejected by ordinary lane-width offset; the ceiling is
    /// the honesty limit: past it we do not claim to know he is on the route.
    private static func envelope(for accuracy: Double) -> Double? {
        guard accuracy > 0 else { return nil }              // negative = invalid fix, per CoreLocation
        guard accuracy <= 50 else { return nil }            // too loose to claim anything — draw raw
        return max(12, min(accuracy * 1.5, 35))
    }

    /// Feed the truth in. `route` is the provider's own polyline (never a synthesised path).
    func update(fix: CLLocation?, route: [RouteCoord], driving: Bool) {
        guard let fix else { stop(); drawn = nil; matched = false; return }
        lastAccuracy = fix.horizontalAccuracy

        var t = fix.coordinate
        matched = false
        // ROUTE MATCHING — only while driving, only with a real route, only on evidence.
        if driving, route.count > 1, let env = Self.envelope(for: fix.horizontalAccuracy) {
            if let p = Self.project(fix.coordinate, onto: route), p.distance <= env {
                t = p.point                                  // the truck is demonstrably on the line
                matched = true
            }
            // else: he is off the line by more than his own accuracy explains — so the arrow LEAVES
            // the line. That is the ruling, and it is the whole difference between honest and glued.
        }
        target = t
        if drawn == nil { drawn = t }                        // first fix lands where it is, no slide
        driving ? start() : stop()
        if !driving { drawn = t }                            // outside drive, no interpolation needed
    }

    // MARK: the travel

    private func start() {
        guard ticker == nil else { return }
        // ~30Hz while driving only. Off the drive screen this never runs, so it costs nothing on the
        // plan screen and cannot quietly drain a parked phone.
        ticker = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.step() }
        }
    }
    private func stop() { ticker?.invalidate(); ticker = nil }

    private func step() {
        guard let t = target, let d = drawn else { return }
        // A loose fix is approached MORE SLOWLY: the drawn point drifts toward a 50-metre fix instead
        // of lunging at it, which is what "accuracy informs how much the drawn position is trusted"
        // means in practice. A tight fix converges quickly and reads as responsive.
        let k: Double = lastAccuracy <= 10 ? 0.28 : (lastAccuracy <= 25 ? 0.16 : 0.08)
        let lat = d.latitude  + (t.latitude  - d.latitude)  * k
        let lon = d.longitude + (t.longitude - d.longitude) * k
        // Close enough that further easing is invisible — land exactly, so the arrow never jitters
        // around the target forever.
        let done = abs(t.latitude - lat) < 1e-7 && abs(t.longitude - lon) < 1e-7
        drawn = done ? t : CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    // MARK: geometry

    /// Perpendicular projection of a point onto the nearest SEGMENT of the route, with the distance to
    /// it. Segment-wise (not nearest-vertex) so a long straight leg does not pull the arrow to a distant
    /// shape point — that would reintroduce the very sideways hop this file exists to remove.
    static func project(_ p: CLLocationCoordinate2D,
                        onto route: [RouteCoord]) -> (point: CLLocationCoordinate2D, distance: Double)? {
        guard route.count > 1 else { return nil }
        // Local flat-earth metres: at driving scale the error is far below GPS noise, and it avoids a
        // trig call per segment on a 4000-point polyline every tick.
        let latRad = p.latitude * .pi / 180
        let mPerLat = 111_132.0, mPerLon = 111_320.0 * cos(latRad)
        func xy(_ c: CLLocationCoordinate2D) -> (Double, Double) {
            ((c.longitude - p.longitude) * mPerLon, (c.latitude - p.latitude) * mPerLat)
        }
        var best: (CLLocationCoordinate2D, Double)?
        for i in 0..<(route.count - 1) {
            let a = CLLocationCoordinate2D(latitude: route[i].lat, longitude: route[i].lng)
            let b = CLLocationCoordinate2D(latitude: route[i + 1].lat, longitude: route[i + 1].lng)
            let (ax, ay) = xy(a), (bx, by) = xy(b)
            let dx = bx - ax, dy = by - ay
            let len2 = dx * dx + dy * dy
            var t = 0.0
            if len2 > 0 { t = max(0, min(1, -(ax * dx + ay * dy) / len2)) }
            let cx = ax + dx * t, cy = ay + dy * t
            let dist = (cx * cx + cy * cy).squareRoot()
            if best == nil || dist < best!.1 {
                let lat = p.latitude + cy / mPerLat
                let lon = p.longitude + cx / mPerLon
                best = (CLLocationCoordinate2D(latitude: lat, longitude: lon), dist)
            }
        }
        return best.map { (point: $0.0, distance: $0.1) }
    }
}
