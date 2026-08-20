//
//  Location.swift
//  JRI WIRED — Builder's lane (100% behavior, 0% pixels).
//
//  REAL GPS. CoreLocation, no simulation. The ownship arrow, the heading, the distance to a stop and
//  every number derived from position now come from the device's own fix.
//
//  HONEST-DATA CONTRACT (§11) — this is the whole reason the type is shaped this way:
//    · `fix` is nil until a REAL fix arrives. There is no seeded coordinate, no "last known" city,
//      no 0,0. A screen with no fix must say so; it may never draw a position we do not have.
//    · `accuracy` and `age` ride along, because a 500m fix and a 5m fix are not the same claim, and
//      a 10-minute-old fix is `stale`, not `current` — the distinction the doctrine requires.
//    · `authorization` is surfaced, not swallowed. Denied is a state the driver must be able to see.
//
//  The wake-word/voice runtime already owns audio; this owns position. Neither invents the other.
//

import Foundation
import CoreLocation
import Combine

@MainActor
final class JRLocation: NSObject, ObservableObject {
    static let shared = JRLocation()

    /// The device's real position. nil = we genuinely do not know yet. Never a placeholder.
    @Published private(set) var fix: CLLocation?
    @Published private(set) var heading: CLLocationDirection?
    /// THE ANGLE THE ARROW ACTUALLY DRAWS (James, device test 2026-08-18: "it just snaps left to
    /// right very quickly when I'm barely moving").
    ///
    /// Two separate problems were making the raw heading unusable, and this fixes both:
    ///  1. JITTER. The magnetometer answers every tiny wobble, so a parked truck twitched. The
    ///     manager now filters at `headingFilter` degrees, and what survives is low-passed here, so
    ///     the arrow settles instead of vibrating.
    ///  2. THE WRAP. Raw heading is 0…360, so crossing north steps 359 → 1 — a 2° turn in the world
    ///     that SwiftUI animates as a 358° spin the wrong way. This value is CONTINUOUS/unwrapped:
    ///     it accumulates the shortest signed delta, so it may sit at 361° or −5°, and the rotation
    ///     always takes the short way round because the NUMBER moved a short way.
    /// Deliberately not hand-rolled sensor fusion: CoreLocation already fuses magnetometer with the
    /// gyro, and ARCH-001 says take Apple's native answer rather than reinventing it.
    @Published private(set) var smoothHeading: Double?

    /// Degrees of change before CoreLocation reports at all — the first jitter gate.
    static let headingFilter: CLLocationDegrees = 2
    /// How much of each new reading to take (0…1). Lower = steadier and lazier.
    private static let headingSmoothing: Double = 0.25
    @Published private(set) var authorization: CLAuthorizationStatus = .notDetermined
    /// Set when CoreLocation itself reports a failure — surfaced, never hidden behind a generic message.
    @Published private(set) var failure: String?

    private let mgr = CLLocationManager()

    /// How old a fix may be before it stops being "current". Beyond this the app must read it as stale.
    static let freshnessWindow: TimeInterval = 60

    var isFresh: Bool {
        guard let f = fix else { return false }
        return Date().timeIntervalSince(f.timestamp) <= Self.freshnessWindow
    }
    /// Seconds since the fix was taken — nil when there is no fix at all.
    var age: TimeInterval? { fix.map { Date().timeIntervalSince($0.timestamp) } }

    private override init() {
        super.init()
        mgr.delegate = self
        mgr.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        mgr.distanceFilter = 5
        mgr.headingFilter = Self.headingFilter
        authorization = mgr.authorizationStatus
        // FOUND AND FIXED (James, real-world test 2026-08-17): `fix` was nil for the entire life of
        // this build. Permission was granted through a SEPARATE CLLocationManager instance
        // (PermissionsService's own), so if `JRLocation.shared` is first touched (lazy singleton)
        // AFTER permission was already granted — the normal real-world order — this init ran with
        // authorization already settled, no NEW didChangeAuthorization event was coming to trigger
        // start(), and nothing anywhere else ever called request()/start() either. Every "real GPS"
        // feature (search bias, map camera anchor, arrival geofence, REMAIN distance, the solve's
        // own origin node) was silently running on its honest no-fix fallback, always. Self-healing
        // here: if we're already authorized the moment this instance exists, start immediately.
        start()
    }

    /// Called from the permissions screen's "On" and at drive time. Safe to call repeatedly.
    func request() {
        if mgr.authorizationStatus == .notDetermined { mgr.requestWhenInUseAuthorization() }
        start()
    }

    func start() {
        guard mgr.authorizationStatus == .authorizedWhenInUse || mgr.authorizationStatus == .authorizedAlways else { return }
        mgr.startUpdatingLocation()
        if CLLocationManager.headingAvailable() { mgr.startUpdatingHeading() }
    }

    func stop() {
        mgr.stopUpdatingLocation()
        mgr.stopUpdatingHeading()
    }

    /// Advance the continuous heading toward a new raw bearing by the SHORT way around. Returns the
    /// first reading unchanged so the arrow starts pointing correctly rather than sweeping in from 0.
    static func eased(_ current: Double?, toward raw: CLLocationDirection) -> Double {
        guard let current else { return raw }
        var delta = (raw - current).truncatingRemainder(dividingBy: 360)
        if delta > 180 { delta -= 360 }
        if delta < -180 { delta += 360 }
        return current + delta * headingSmoothing
    }

    /// Straight-line metres to a coordinate. nil when we have no fix — the caller must render unknown,
    /// never a fabricated distance.
    func metres(to c: CLLocationCoordinate2D) -> CLLocationDistance? {
        guard let f = fix else { return nil }
        return f.distance(from: CLLocation(latitude: c.latitude, longitude: c.longitude))
    }
}

extension JRLocation: CLLocationManagerDelegate {
    nonisolated func locationManager(_ m: CLLocationManager, didChangeAuthorization s: CLAuthorizationStatus) {
        Task { @MainActor in
            self.authorization = s
            if s == .authorizedWhenInUse || s == .authorizedAlways { self.start() }
        }
    }
    nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard let l = locs.last else { return }
        Task { @MainActor in
            self.fix = l
            self.failure = nil
            // Camera memory: the last place we truly were, so the next cold start opens THERE
            // instead of flying in from the fallback. Real fixes only — never a guess.
            Persist.lastFix = .init(lat: l.coordinate.latitude, lon: l.coordinate.longitude, t: l.timestamp)
            JRFlightRecorder.log("gps.fix", String(format: "acc=%.0fm", l.horizontalAccuracy))
        }
    }
    nonisolated func locationManager(_ m: CLLocationManager, didUpdateHeading h: CLHeading) {
        Task { @MainActor in
            // A negative accuracy means the compass is not calibrated — that is not a heading, and
            // §11 says we do not draw a direction we do not have.
            guard h.headingAccuracy >= 0 else { return }
            let raw = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
            guard raw >= 0 else { return }
            self.heading = raw
            self.smoothHeading = Self.eased(self.smoothHeading, toward: raw)
        }
    }
    nonisolated func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.failure = error.localizedDescription }
    }
}
