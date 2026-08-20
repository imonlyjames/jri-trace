//
//  Thresholds.swift
//  JRI WIRED — Builder's lane (100% behavior, 0% pixels).
//
//  TICKET-20260818T2010-THRESH, governed by RULING-20260818T2000-GRGE.
//
//  Thresholds are the numbers that decide WHEN the app speaks. They persist, they ship with a
//  default, and (per GRGE) they are moved only in the Garage — never surfaced as a control on the
//  front. The front shows the CONSEQUENCE (a light), never the number.
//
//  NULL IS NOT A LEGAL STATE (GRGE, and THRESH restates it). This is the deliberate difference from
//  fuel price under STATIC: fuel-price null just means "no trip cost", a quiet gap. A threshold null
//  means the gauge never speaks or speaks constantly — and always-lit is worse than never-lit,
//  because it destroys what the light means. So every kind ships a default and `value(_:)` can never
//  return nil. A driver who never opens the Garage still has a working, correctly-behaving app.
//
//  EXTENSIBLE BY CONSTRUCTION (THRESH: "more are coming and they have not been named"): adding a
//  threshold is ONE new enum case carrying its own shipped default. No storage reshape, no new key
//  wiring, no call-site changes anywhere else.
//

import Foundation

/// One tunable threshold. Add a case + its shipped default to add a threshold — nothing else moves.
enum ThresholdKind: String, CaseIterable {
    /// GRGE first default: HOME BY lights amber at 15 minutes late, dormant under it.
    case runningLate = "jri.threshold.runningLate"
    /// Too-much-dwell. THRESH + GRGE: the default is JAMES'S CALL and NOT YET RULED. The value below
    /// is a PLACEHOLDER so the storage compiles and the plumbing exists — it is flagged in the
    /// Builder receipt as awaiting James, and NOTHING reads it yet (no gauge consumes dwell), so the
    /// placeholder cannot drive wrong behavior. When James rules, change this one line.
    case dwell = "jri.threshold.dwell"
    /// BUG-20260819T1841-HMBY Part 2 · the cushion subtracted from the LATEST possible departure to
    /// get the leave-by the app actually shows. The number is JAMES'S RULING and is deliberately NOT
    /// invented here (the ticket says so in its own guardrails). Until he rules, `leaveByLatest` still
    /// answers honestly — the latest departure that makes the target is arithmetic, not policy — and
    /// the cushion simply is not applied. Same shape as `dwell`: plumbing first, number on a ruling.
    case leaveByMargin = "jri.threshold.leaveByMargin"

    /// The shipped default — correct-for-the-median-driver. OPTIONAL BY DESIGN: a threshold that
    /// James has not ruled has NO default and NO number in source (TICKET-20260818T2130-DWELL:
    /// "numbers harden… make the absence structural and loud, not a plausible-looking integer").
    /// This does not contradict GRGE: GRGE forbids null for a SHIPPED threshold; dwell is not
    /// shipped — it is plumbing waiting on a ruling, and nothing consumes it.
    var shippedDefault: Int? {
        switch self {
        case .runningLate: return 15                 // RULING-20260818T2000-GRGE, verbatim.
        case .dwell:       return nil                // AWAITING JAMES — no number until he rules one.
        case .leaveByMargin: return nil              // AWAITING JAMES — cushion is doctrine, not mine.
        }
    }

    /// True once James has ruled this threshold's default. A future Garage row uses it to mark an
    /// un-ruled threshold as awaiting-a-number rather than showing a fake one.
    var isRuled: Bool { shippedDefault != nil }
}

/// The store. Same class as the permission-answered state Persist already keeps (UserDefaults),
/// so it survives everything the rest of the app's persistence survives.
enum Thresholds {
    private static let d = UserDefaults.standard

    /// The driver's value for a kind — their moved value if they set one, else the shipped default.
    /// OPTIONAL: nil only for an un-ruled threshold with no override yet (today: dwell). Every SHIPPED
    /// threshold has a non-nil default, so this never returns nil for one — GRGE's "null is not legal
    /// for a shipped threshold" holds. A consumer of an un-ruled threshold must handle nil honestly;
    /// today nothing consumes dwell, so there is no such consumer to get it wrong.
    static func value(_ k: ThresholdKind) -> Int? {
        if d.object(forKey: k.rawValue) != nil { return d.integer(forKey: k.rawValue) }
        return k.shippedDefault
    }

    /// Non-optional read for a caller that KNOWS the kind is ruled (its default is guaranteed
    /// present) — the override if set, else the shipped default, read from the enum so the number
    /// lives in exactly ONE place (no `?? 15` literal at the call site). Misuse on an un-ruled kind
    /// asserts in debug and falls back to 0 in release rather than trapping a driver's app.
    static func value(ruled k: ThresholdKind) -> Int {
        if let v = value(k) { return v }
        assertionFailure("Thresholds.value(ruled:) on un-ruled \(k) — use value(_:) and handle nil")
        return 0
    }

    /// Whether the driver has moved this threshold off its shipped default (for a Garage "· edited"
    /// affordance, and so a reset has something to reset).
    static func isMoved(_ k: ThresholdKind) -> Bool { d.object(forKey: k.rawValue) != nil }

    /// Move a threshold. The Garage's job (GRGE) — never the front's. Range/step limits are UNRULED,
    /// so this stores whatever it is handed; the Garage row owns any clamp once James rules one.
    static func set(_ k: ThresholdKind, _ minutes: Int) {
        d.set(minutes, forKey: k.rawValue)
        JRFlightRecorder.log("threshold.set", "\(k.rawValue)=\(minutes)")
    }

    /// Back to the shipped default (removes the override; `value` falls through to `shippedDefault`).
    static func reset(_ k: ThresholdKind) { d.removeObject(forKey: k.rawValue) }

    /// True-first-run parity with `Persist.wipe()`. After this every threshold reads its shipped
    /// default again — which is still a working app, because defaults are the floor.
    static func wipeAll() { ThresholdKind.allCases.forEach { d.removeObject(forKey: $0.rawValue) } }
}
