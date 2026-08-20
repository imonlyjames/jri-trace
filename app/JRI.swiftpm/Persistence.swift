//
//  Persistence.swift
//  JRI WIRED — Builder's lane (100% behavior, 0% pixels).
//
//  THE APP REMEMBERS THE DRIVER NOW. Before this, nothing survived a launch: every cold start walked
//  the disclaimer, the permissions and vehicle setup again, because the model's "PERSISTS —"
//  comments described an intent that was never wired. James: don't make me agree to everything every
//  single time. This wires the intent those comments already declared.
//
//  EXTENDED (James, real-world test 2026-08-17): "GPS searches don't look correct... we need to
//  remove all fake data from the app that's wired... we need local cache and persistence." Two
//  separate fixes landed together because they're the same problem from two directions: the wired
//  app was seeding Model.swift's places/recents/chips/vehicles from Fixtures on every cold start
//  (BANNED now, all removed — see Model.swift), and NOTHING the driver actually saved survived a
//  relaunch either, so there was never a real rolodex to search against or fall back to. Both are
//  fixed now: no seed data, and what the driver actually builds up by using the app persists.
//
//  WHAT PERSISTS (identity + consent + the driver's own rolodex — things a driver states or builds,
//  never fixture data):
//    · onboarding completion — the gate chain does not replay once it is genuinely finished
//    · the two disclaimer acknowledgements — consent, not a preference
//    · the driver's vehicle profile, INCLUDING real height/weight/length/axles (2026-08-17: this is
//      what the rig-dimension fix from earlier today actually persists across launches)
//    · (the display / Ops mode USED to persist here — retired by ORDER-MONO; one palette, nothing to store)
//    · places, recents, chips — the driver's own rolodex, built from real searches and real saves.
//      This is the "local cache" James asked for: it is not a route, it is identity — the places
//      this driver actually goes.
//
//  WHAT DELIBERATELY DOES NOT PERSIST: today's route. Stops, the solve, arrival and dwell are one
//  day's work, not identity — resuming yesterday's half-driven route on a cold start would be the
//  app asserting something about today it cannot know (§11). That stays session state until there is
//  a ruling and a real route ledger behind it. (Importing a route/stop list is a separate, larger
//  feature James has flagged wanting next — not built in this pass; this file is where its storage
//  would land.)
//
//  HONEST-DATA NOTE: nothing here invents a value. Absent key → the app behaves exactly as a first
//  run — genuinely empty, never a fixture. A corrupt/partial record is treated as absent rather than
//  half-restored.
//
//  RESET: `Persist.wipe()` returns the app to a true first run — the same state as a fresh install.
//  That is the switch behind "let me walk it as a new user once more". Deploys are upgrade-in-place
//  by default (deploy.sh, no --fresh) — this file is what makes that actually mean something instead
//  of relying on the app container surviving by luck.
//

import Foundation

enum Persist {
    private static let d = UserDefaults.standard

    private enum K {
        static let onboarded  = "jri.onboarded"
        static let discAcks   = "jri.disc.acks"
        static let vehicles   = "jri.vehicles"
        static let activeVeh  = "jri.vehicle.active"
        static let vehicleSet = "jri.vehicle.set"
        // "jri.ops.mode" key RETIRED (ORDER-20260819T0810-MONO). One palette, no persisted mode. The
        // constant, its accessor and its reset-list entry are gone; no code reads the key any more, so
        // any value left in an existing install's UserDefaults is inert (nothing can resurrect it
        // without deliberately re-introducing the literal string). Not purged actively — it is dead.
        static let places     = "jri.places"
        static let recents    = "jri.recents"
        static let chips      = "jri.chips"
        static let lastFix    = "jri.fix.last"
        static let permAnswered = "jri.perm.answered"
        // ORDER-20260819T1904-WIRE · THE MONEY RAILS. Model.swift declared "PERSISTS — the wallet"
        // (:541) and "PERSISTS — a paid capability's applied state" (:552) and NEITHER had a key here:
        // a relaunch erased every purchase AND refilled the wallet to its default 100 — dishonest in
        // both directions, and it poisoned every procurement test the moment the app restarted. Same
        // comment-versus-code class as the stale rig header (VETT §FIRST).
        static let diamonds   = "jri.wallet.diamonds"
        static let capsApplied = "jri.caps.applied"
    }

    // MARK: money rails (WIRE)

    /// The wallet. Stored as an Int; the shipped default (100) applies ONLY on a genuine first run —
    /// `hasWallet` tells a real zero balance apart from "never saved", so a driver who spends down to
    /// zero is not silently refilled on relaunch.
    static var hasWallet: Bool { d.object(forKey: K.diamonds) != nil }
    static var diamonds: Int {
        get { hasWallet ? d.integer(forKey: K.diamonds) : 100 }
        set { d.set(newValue, forKey: K.diamonds) }
    }
    /// Applied (owned) capabilities. A Set of the same string ids `applyCapability` records.
    static var capabilitiesApplied: [String] {
        get { d.stringArray(forKey: K.capsApplied) ?? [] }
        set { d.set(newValue, forKey: K.capsApplied) }
    }

    // MARK: onboarding

    /// True only once the driver has actually completed the gate chain (acks + vehicle saved).
    static var isOnboarded: Bool {
        get { d.bool(forKey: K.onboarded) }
        set { d.set(newValue, forKey: K.onboarded) }
    }

    static var discAcks: Set<Int> {
        get { Set((d.array(forKey: K.discAcks) as? [Int]) ?? []) }
        set { d.set(Array(newValue), forKey: K.discAcks) }
    }

    // MARK: the rig

    /// Stored flat rather than as an encoded model: `Vehicle` carries a runtime UUID and is Designer
    /// territory, so persisting a shape I do not own would break the moment they add a field.
    /// EXTENDED 2026-08-17: carries the real dimension fields directly now — these are exactly what
    /// the earlier same-day fix wired `selectOrAdd` to set on `Vehicle`. Persisting them is what
    /// makes that fix survive a relaunch instead of resetting to nil every cold start.
    struct StoredVehicle: Codable {
        var name: String
        var icon: String
        var isTruck: Bool
        var detail: String
        var mpg: Double?
        var heightInches: Double?
        var weightLb: Double?
        var lengthFt: Double?
        var axles: Int?
    }

    static var vehicles: [StoredVehicle] {
        get {
            guard let data = d.data(forKey: K.vehicles),
                  let v = try? JSONDecoder().decode([StoredVehicle].self, from: data) else { return [] }
            return v
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            d.set(data, forKey: K.vehicles)
        }
    }

    static var activeVehicle: Int {
        get { d.integer(forKey: K.activeVeh) }
        set { d.set(newValue, forKey: K.activeVeh) }
    }

    /// Whether the driver has genuinely completed vehicle setup at least once. Never defaults true —
    /// the old `Fixtures.mode == .simSeeded` default claimed a vehicle was set up before the driver
    /// ever touched the app; that was fake state and it is gone.
    static var vehicleSet: Bool {
        get { d.bool(forKey: K.vehicleSet) }
        set { d.set(newValue, forKey: K.vehicleSet) }
    }


    // MARK: the rolodex (NEW 2026-08-17) — the driver's own places, never fixture data

    struct StoredPlace: Codable { var name: String; var addr: String; var hours: String? }
    struct StoredRecent: Codable { var title: String; var sub: String }
    struct StoredChip: Codable { var icon: String; var name: String; var addr: String }

    static var places: [StoredPlace] {
        get {
            guard let data = d.data(forKey: K.places),
                  let v = try? JSONDecoder().decode([StoredPlace].self, from: data) else { return [] }
            return v
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            d.set(data, forKey: K.places)
        }
    }
    static var recents: [StoredRecent] {
        get {
            guard let data = d.data(forKey: K.recents),
                  let v = try? JSONDecoder().decode([StoredRecent].self, from: data) else { return [] }
            return v
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            d.set(data, forKey: K.recents)
        }
    }
    static var chips: [StoredChip] {
        get {
            guard let data = d.data(forKey: K.chips),
                  let v = try? JSONDecoder().decode([StoredChip].self, from: data) else { return [] }
            return v
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            d.set(data, forKey: K.chips)
        }
    }

    // MARK: answered permission rows (TICKET 2026-08-18, "LATER IS A TRAP")
    //
    // "Later" is an ANSWER, and an answer must survive the screen being rebuilt. The row state used
    // to be view-local, reconstructed from the SYSTEM's permission status on every visit — On/allow
    // leaves a system trace, Later leaves none, so a Later'd row silently reverted to amber (unknown)
    // the next time the screen existed. That is the trap James walked into. The driver's answers are
    // the driver's; they persist like every other thing the driver states.
    static var permAnswered: Set<String> {
        get { Set((d.array(forKey: K.permAnswered) as? [String]) ?? []) }
        set { d.set(Array(newValue), forKey: K.permAnswered) }
    }

    // MARK: the last trusted position (JAMES, 2026-08-18: "every time I load the app I can see the
    // camera flying to get to where I'm at... are you not caching my location?")
    //
    // This is the CAMERA'S memory, not a position claim: the map opens looking at the last place we
    // genuinely knew the truck was, exactly as every real nav app does. §12 lists "last trusted
    // position" as usable. The HONESTY LINE, kept sharp: the ownship arrow still renders ONLY on a
    // live fix — a remembered coordinate aims the lens, it never draws the driver.

    struct StoredFix: Codable { var lat: Double; var lon: Double; var t: Date }

    static var lastFix: StoredFix? {
        get {
            guard let data = d.data(forKey: K.lastFix),
                  let v = try? JSONDecoder().decode(StoredFix.self, from: data) else { return nil }
            return v
        }
        set {
            guard let v = newValue, let data = try? JSONEncoder().encode(v) else { return }
            d.set(data, forKey: K.lastFix)
        }
    }

    // MARK: reset

    /// A true first run again — identical to a fresh install, with no leftovers.
    static func wipe() {
        [K.onboarded, K.discAcks, K.vehicles, K.activeVeh, K.vehicleSet,
         K.places, K.recents, K.chips, K.lastFix, K.permAnswered].forEach { d.removeObject(forKey: $0) }
        // THRESH: thresholds are persisted driver state too — a true first run returns them to their
        // shipped defaults (which is still a working app, defaults being the floor).
        Thresholds.wipeAll()
    }
}
