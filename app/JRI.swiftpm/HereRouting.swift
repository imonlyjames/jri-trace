//
//  HereRouting.swift
//  JRI WIRED — Builder's lane (100% behavior, 0% pixels).
//
//  REAL ROUTE SOLVE — HERE Routing v8, behind a thin adapter.
//
//  RULING-20260816T1030-hr7q: ADAPTER, NOT IMPORT. `Model.swift`'s `Stop`/`Vehicle` stay the single
//  source of truth; the donor's `RouteRequest`/`RouteCoord`/`ThreatObject` type system does not come
//  into this module.
//
//  WHY THIS FILE TALKS TO HERE DIRECTLY RATHER THAN CALLING THE DONOR'S `HereRoutingService`
//  (deviation from the ruling's literal wording, reported not hidden): the donor service's request
//  type is `RouteRequest { stops: [Stop], vehicle: Vehicle? }` — the DONOR's `Stop` and `Vehicle`
//  (`JRI/App/Models/Stop.swift:14`, `Vehicle.swift:18`, both `public struct`). Wired declares its own
//  `Stop` (`Model.swift:198`) and `Vehicle` (`:173`). Porting the donor service drags both donor types
//  into this module, where they collide with wired's by name — the build cannot hold two `Stop`s. So
//  the translation lands here instead: wired's types in, HERE's wire format out, HERE's JSON in,
//  wired-native values out. The ruling's REASON is preserved exactly — one checkable translator, no
//  merged type system — and its verified request shape and unit contract are carried over verbatim
//  from `HereRoutingService.swift` rather than re-derived.
//
//  CARRIED VERBATIM FROM THE DONOR'S PROVEN CONTRACT (do not "tidy" these):
//    · transportMode = truck | car        (never Tour Planning — §13.1, manual order is preserved)
//    · origin / destination / repeated `via` in the driver's own order
//    · summary.length metres ÷ 1609.344 → miles · summary.duration seconds ÷ 60 → minutes
//    · polyline = HERE flexible polyline v1 → `FlexiblePolyline.decode` (ported alongside this file)
//
//  HONEST-DATA CONTRACT (§11, §13.8):
//    · A failed or empty solve THROWS. It never degrades into the old 1.6s fake, and a provider
//      failure never reads as a successful refresh. The caller drops back to unplanned and says so.
//    · No key ⇒ `.noKey`, surfaced. The app keeps every local manual utility (§13.8); it simply
//      cannot claim a solved route it did not get.
//
//  RIG DIMENSIONS — CURRENT AS OF 2026-08-19 (this block was STALE and cost two wrong reviews in one
//  day; both a third-party reviewer and Anchor trusted it over the code. Comments are claims that
//  expire — RULING-20260819T1605-VETT §FIRST).
//  THE CAPTURE SURFACE EXISTS: Onboarding asks height/weight/length/axles for truck classes and
//  stores them on the Vehicle; `solve(rig:)` sends them as truck[height]/[grossWeight]/[length]/
//  [axleCount] when present.
//  WHAT GOVERNS NOW (R1): those numbers must be ANSWERED, never assumed. The steppers open on
//  starting values, but a value the driver never touched is not his — `AppModel.rigComplete` gates
//  storage, so an untouched rig stores nil and this solve runs on HERE's generic truck defaults.
//  `rigDimensionsSupplied` is a stored field precisely so no caller can forget: it is true ONLY when
//  real dimensions were sent. NOTHING may read a solve as "restrictions checked against your rig"
//  unless that flag is true — the defect BUG-x4nq removed, and it must not be re-earned by a
//  prettier route.
//

import Foundation

enum HereRoutingError: LocalizedError, Equatable {
    case noKey
    case notEnoughLocatedStops
    case providerUnavailable(String)

    var errorDescription: String? {
        switch self {
        case .noKey:                    return "No routing key in this build."
        case .notEnoughLocatedStops:    return "Two located stops are needed to work out a route."
        case .providerUnavailable(let m): return m
        }
    }
}

/// One routable node, already located. Plain values so the whole request crosses the actor boundary
/// as `Sendable` — wired's `Stop` never leaves the main actor.
struct JRRouteNode: Sendable, Equatable {
    /// The stop's own letter ("A"), or `__origin__` for the driver's live position.
    let id: String
    let lat: Double
    let lng: Double
}

/// The rig's real dimensions, if the driver has ever supplied them. Plain values, not wired's
/// `Vehicle` — same reason the request/result types here are wired-native: a donor type would drag
/// donor `Vehicle`/`Stop` in and collide by name. Units match wired's `Vehicle` fields exactly
/// (inches / lb / ft) so the caller passes them through unconverted; THIS file does the HERE-unit
/// conversion, the one place it should happen.
struct JRRigDimensions: Sendable, Equatable {
    let heightInches: Double
    let weightLb: Double
    let lengthFt: Double
    let axles: Int
}

/// One leg of the solved route, attributed to the nodes it runs between.
struct JRRouteLeg: Sendable, Equatable {
    let fromId: String
    let toId: String
    let miles: Double
    let minutes: Double
}

/// What a real solve returns. Wired-native values only — no donor types.
struct JRRouteSolution: Sendable {
    let miles: Double
    let driveMinutes: Double
    let legs: [JRRouteLeg]
    /// The provider's real road geometry, in order. Empty ⇒ HERE returned no polyline; the map must
    /// then draw nothing rather than a straight stand-in claiming to be a road.
    let geometry: [RouteCoord]
    /// Truck mode was ASKED for (the active vehicle is a truck).
    let truckModeRequested: Bool
    /// Truck mode was APPLIED — read back from `section.transport.mode`, the provider's own answer,
    /// never assumed from the request.
    let truckModeApplied: Bool
    /// True only when a real rig was both captured AND sent. False today for every solve this build
    /// can produce — no capture surface exists yet. See the rig-dimension note at the top of this file.
    let rigDimensionsSupplied: Bool
    /// Provider restriction/notice codes, verbatim. Surfaced, never re-worded into a safety claim.
    let noticeCodes: [String]
    /// The same notices WITH the meaning HERE actually sent. Verbatim provider words — never our own
    /// phrasing, never upgraded into "cleared"/"verified" (copy law, SynthesisLint precedent).
    let notices: [JRRouteNotice]
    /// Turn-by-turn, in route order, offsets indexing `geometry`.
    let maneuvers: [JRManeuver]
    /// HERE's TYPICAL (historical, time-of-day) drive time in minutes — the personal-fusion baseline
    /// for `HERELive − HERETypical`. Present only when HERE returned it for EVERY leg; one missing leg
    /// ⇒ nil, because a partial sum would understate a multi-stop run. nil means "no baseline", never
    /// zero — the predictor must guard on it. Nothing consumes this yet (Phase 0 plumbing only).
    let typicalDriveMinutes: Double?
    /// HERE's BASE (free-flow, non-time-aware) drive time in minutes, same leg-complete rule, else nil.
    let baseDriveMinutes: Double?
}

/// One restriction/notice as HERE reported it. `title` is the provider's own sentence; `severity` is
/// the provider's own word. Both optional because HERE does not guarantee either, and an absent one
/// stays absent.
/// One turn, as HERE reported it. `offset` indexes the route polyline, which is what lets the drive
/// screen say HOW FAR to this turn from wherever the driver actually is. `road` is the street being
/// turned ONTO, taken from HERE's own span names — never parsed out of prose.
struct JRManeuver: Equatable {
    let offset: Int
    let action: String            // depart · turn · ramp · exit · arrive · continue · roundaboutEnter…
    let direction: String?        // left · right · slightLeft…
    let road: String?             // HERE's own span name for the road entered here
    let instruction: String       // HERE's full sentence, verbatim — never re-worded

    /// SF Symbol for the turn (ARCH-001: one icon family, no custom art). Falls back to a plain
    /// arrow rather than inventing a glyph that implies a manoeuvre HERE did not describe.
    var glyph: String {
        switch (action, direction) {
        case ("arrive", _):                return "flag.checkered"
        case ("depart", _):                return "location.north.fill"
        case ("roundaboutEnter", _),
             ("roundaboutExit", _):        return "arrow.triangle.turn.up.right.circle"
        case ("uTurn", _):                 return "arrow.uturn.left"
        case ("merge", _):                 return "arrow.merge"
        case (_, "left"), (_, "slightLeft"), (_, "sharpLeft"):   return "arrow.turn.up.left"
        case (_, "right"), (_, "slightRight"), (_, "sharpRight"):return "arrow.turn.up.right"
        default:                           return "arrow.up"
        }
    }
    /// The short act, in driver words (§23C: plain, one idea). Derived from HERE's own action and
    /// direction — never invented, and never softened into a claim about the road ahead.
    var kind: String {
        let d = (direction ?? "").replacingOccurrences(of: "slight", with: "")
                                 .replacingOccurrences(of: "sharp", with: "")
        let side = d.isEmpty ? "" : " " + d.lowercased()
        switch action {
        case "arrive":          return "Arrive"
        case "depart":          return "Start"
        case "ramp":            return "Take the ramp" + side
        case "exit":            return "Take the exit" + side
        case "merge":           return "Merge" + side
        case "uTurn":           return "Make a U-turn"
        case "roundaboutEnter": return "Enter the roundabout"
        case "roundaboutExit":  return "Exit the roundabout"
        case "continue":        return "Keep going"
        default:                return "Turn" + side
        }
    }
}

struct JRRouteNotice: Equatable {
    let code: String
    let title: String?
    let severity: String?
    /// What a driver would be shown: the provider's sentence when it sent one, else the bare code.
    /// Never a sentence we wrote about a restriction we did not observe.
    var readable: String { title ?? code }
}

actor HereRouting {
    static let shared = HereRouting()

    private let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 15     // a hung provider must not hang the cockpit
        c.waitsForConnectivity = false
        return URLSession(configuration: c)
    }()

    /// `.copy("Secrets")` preserves the folder inside the bundle, so look there first and fall back to
    /// the flat location — same dual lookup as `PlacesService`, for the same reason.
    ///
    /// PRES F2 · RESTRICTION STATUS: **UNKNOWN, and that is a live risk.** The Google key beside this
    /// one is demonstrably bundle-restricted (PlacesService documents REQUEST_DENIED without the
    /// X-Ios-Bundle-Identifier header — verified behaviour). NOTHING equivalent is known about this
    /// HERE key: whether it is bundle/domain-restricted in the HERE console has never been checked
    /// from this seat, and Builder cannot check it (console access is James's). If it is
    /// unrestricted — the common default — anyone holding a shipped/zipped copy can spend the HERE
    /// quota, and HERE v8 is the truck-legal solve JRI cannot lose. ACTION FOR JAMES: open the HERE
    /// console, check this key's restrictions, rotate if it has travelled, then replace this
    /// paragraph with the answer so the next reader does not have to wonder.
    private lazy var key: String? = {
        let url = Bundle.main.url(forResource: "HereApiKey", withExtension: "txt", subdirectory: "Secrets")
            ?? Bundle.main.url(forResource: "HereApiKey", withExtension: "txt")
        guard let url, let raw = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let k = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return k.isEmpty ? nil : k
    }()

    /// Solve in the driver's own node order. Never reorders (§13.1): `via` goes out exactly as given.
    /// `rig` is nil until a capture surface exists (see the file header) — when present, the truck
    /// params below actually constrain the route to THIS vehicle instead of HERE's generic truck.
    /// `departAt` — ORDER-WIRE, the LIVE TRAFFIC switch reaching the wire.
    ///
    /// Until now this request carried NO time parameter of any kind, so HERE returned time-blind
    /// durations and the paid tile changed nothing: James proved it live — San Jose→LA came back
    /// identical at 10 AM and 10 PM. HERE Routing v8 takes `departureTime` and prices the route
    /// against traffic for that moment, evaluating each section at the time the vehicle would
    /// actually reach it — so one timestamp gives correct traffic PROGRESSION along the drive.
    ///
    /// nil ⇒ the parameter is omitted entirely and HERE's time-blind default stands. That is the
    /// switch OFF, and it withholds exactly what ON sends: no timestamp leaves the device.
    ///
    /// WHAT ONE TIMESTAMP DOES NOT MODEL: a HOLD. A route that waits two days at a stop needs the
    /// return leg priced for THAT night, which means solving legs separately with each leg's own
    /// departure = previous arrival + dwell. Named here so it is not mistaken for delivered.
    func solve(nodes: [JRRouteNode], isTruck: Bool, rig: JRRigDimensions? = nil,
               departAt: Date? = nil) async throws -> JRRouteSolution {
        guard let key else { throw HereRoutingError.noKey }
        guard nodes.count >= 2 else { throw HereRoutingError.notEnoughLocatedStops }

        var c = URLComponents(string: "https://router.hereapi.com/v8/routes")!
        var items: [URLQueryItem] = [
            .init(name: "transportMode", value: isTruck ? "truck" : "car"),
            .init(name: "origin", value: "\(nodes.first!.lat),\(nodes.first!.lng)"),
            .init(name: "destination", value: "\(nodes.last!.lat),\(nodes.last!.lng)"),
            // DRIVE DEFECT #2 (Designer, from James's device): the drive screen told the driver
            // NOTHING — no turn, no road, no distance-to-turn. Designer proposed wiring it from the
            // Mapbox Nav SDK's RouteProgress/VisualInstructionBanner. It does not need that, and this
            // is better: HERE ALREADY returns full turn-by-turn in the very call we make. Verified
            // live against our own key — `actions` carries action/direction/severity/offset/length/
            // instruction, and `spans=names` carries the structured road name at each offset.
            // SAME REQUEST, RICHER RESPONSE: no new dependency, no new endpoint, NO NEW PER-CALL COST.
            .init(name: "return", value: "summary,polyline,actions,instructions"),
            .init(name: "spans", value: "names"),
            .init(name: "apikey", value: key),
        ]
        for via in nodes.dropFirst().dropLast() {
            items.append(.init(name: "via", value: "\(via.lat),\(via.lng)"))
        }
        // LIVE TRAFFIC · the switch, at the wire. ISO-8601 with the device's offset, which is what
        // v8 expects; absent when the capability is off.
        if let departAt {
            let f = ISO8601DateFormatter()
            f.formatOptions = [.withInternetDateTime]
            f.timeZone = TimeZone.current
            items.append(.init(name: "departureTime", value: f.string(from: departAt)))
        }
        // Unit conversions carried verbatim from the donor's verified contract (HereRoutingService.swift,
        // HERE Integration.md §5): inches→cm ×2.54, lb→kg ×0.4536, ft→cm ×30.48. Convert ONLY here, at
        // the HERE boundary — wired's Vehicle stores the driver's own units untouched.
        if isTruck, let rig {
            items.append(.init(name: "truck[height]", value: "\(Int((rig.heightInches * 2.54).rounded()))"))
            items.append(.init(name: "truck[grossWeight]", value: "\(Int((rig.weightLb * 0.4536).rounded()))"))
            items.append(.init(name: "truck[length]", value: "\(Int((rig.lengthFt * 30.48).rounded()))"))
            items.append(.init(name: "truck[axleCount]", value: "\(rig.axles)"))
        }
        c.queryItems = items

        var request = URLRequest(url: c.url!)
        request.timeoutInterval = 15

        let data: Data, response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw HereRoutingError.providerUnavailable(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw HereRoutingError.providerUnavailable("No response from the routing service.")
        }
        guard http.statusCode == 200 else {
            // Surface the provider's own words when it sent any — a generic message hides diagnostics
            // exactly when they are needed (§13.12).
            let detail = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])
                .flatMap { $0?["title"] as? String }
            throw HereRoutingError.providerUnavailable(detail ?? "Routing service returned \(http.statusCode).")
        }
        return try Self.map(data: data, nodes: nodes, truckRequested: isTruck, rigSupplied: isTruck && rig != nil)
    }

    // MARK: - response mapping

    private struct Response: Decodable { let routes: [Route] }
    private struct Route: Decodable { let sections: [Section] }
    private struct Section: Decodable {
        let summary: Summary
        let polyline: String?
        let transport: Transport
        let notices: [Notice]?
        let actions: [Action]?
        let spans: [Span]?
    }
    private struct Action: Decodable {
        let action: String; let direction: String?; let offset: Int?; let instruction: String?
    }
    private struct Span: Decodable {
        let offset: Int?
        let names: [SpanName]?
    }
    private struct SpanName: Decodable { let value: String }
    /// `duration` is HERE's live/dynamic drive time (traffic-aware when `departureTime` was sent).
    /// `typicalDuration` (historical, time-of-day) and `baseDuration` (free-flow) are what the
    /// JRI-learns-the-run fusion needs (`HERELive − HERETypical`); HERE returns them only when
    /// available, so they decode as OPTIONALS and stay nil when absent — the fusion layer treats nil
    /// as "no HERE baseline", never as zero. Populating `typicalDuration` needs a time-aware request
    /// (a `departureTime`, already sent conditionally); `baseDuration` rides the summary regardless.
    private struct Summary: Decodable {
        let duration: Double
        let length: Double
        let typicalDuration: Double?
        let baseDuration: Double?
    }
    private struct Transport: Decodable { let mode: String }
    /// ORDER-WIRE · HERE returns `title` and `severity` alongside `code` on every notice, and this
    /// struct decoded ONLY the code — so the paid truck check's own promise ("every violation
    /// flagged") arrived on the wire, was paid for, and had its meaning thrown away at the parser.
    /// All three are optional-tolerant: a notice HERE sends without a title stays a bare code rather
    /// than getting a manufactured description (§11 — never invent a meaning we were not given).
    private struct Notice: Decodable {
        let code: String
        let title: String?
        let severity: String?
    }

    /// Sections run origin → via… → destination, so section *i* is the leg from node *i* to node *i+1*.
    static func map(data: Data, nodes: [JRRouteNode], truckRequested: Bool, rigSupplied: Bool = false) throws -> JRRouteSolution {
        let decoded: Response
        do { decoded = try JSONDecoder().decode(Response.self, from: data) }
        catch { throw HereRoutingError.providerUnavailable("Unreadable routing response.") }

        guard let route = decoded.routes.first, !route.sections.isEmpty else {
            // An empty result is NOT a clean route of zero miles. Refuse it (§11).
            throw HereRoutingError.providerUnavailable("The routing service returned no route.")
        }

        var totalMeters = 0.0, totalSeconds = 0.0
        var legs: [JRRouteLeg] = []
        var geometry: [RouteCoord] = []
        var codes: [String] = []
        var decodedNotices: [JRRouteNotice] = []
        var maneuvers: [JRManeuver] = []
        // HERE's typical/base durations are optional per section; a run total is honest only when
        // EVERY leg reports one, so collect the parts and require a full set before summing (below).
        var typicalParts: [Double] = []
        var baseParts: [Double] = []

        for (i, section) in route.sections.enumerated() {
            totalMeters += section.summary.length
            totalSeconds += section.summary.duration
            if let t = section.summary.typicalDuration { typicalParts.append(t) }
            if let b = section.summary.baseDuration { baseParts.append(b) }
            let fromId = i < nodes.count ? nodes[i].id : (nodes.first?.id ?? "")
            let toId = (i + 1) < nodes.count ? nodes[i + 1].id : (nodes.last?.id ?? "")
            legs.append(JRRouteLeg(fromId: fromId, toId: toId,
                                   miles: section.summary.length / 1609.344,
                                   minutes: section.summary.duration / 60))
            let sectionStart = geometry.count
            if let p = section.polyline { geometry.append(contentsOf: FlexiblePolyline.decode(p)) }
            // TURN-BY-TURN. Each action's `offset` is an index into THIS section's polyline; the
            // route's geometry is the sections concatenated, so the running base makes them global.
            // The road entered at a turn is the span name at (or first after) that same offset —
            // HERE's own words, never scraped out of the instruction sentence.
            let spans = (section.spans ?? []).compactMap { sp -> (Int, String)? in
                guard let o = sp.offset, let n = sp.names?.first?.value else { return nil }
                return (o, n)
            }.sorted { $0.0 < $1.0 }
            for a in (section.actions ?? []) {
                let off = a.offset ?? 0
                let road = spans.first(where: { $0.0 >= off })?.1 ?? spans.last(where: { $0.0 <= off })?.1
                maneuvers.append(JRManeuver(offset: sectionStart + off,
                                            action: a.action,
                                            direction: a.direction,
                                            road: road,
                                            instruction: a.instruction ?? ""))
            }
            codes.append(contentsOf: (section.notices ?? []).map(\.code))
            decodedNotices.append(contentsOf: (section.notices ?? []).map {
                JRRouteNotice(code: $0.code, title: $0.title, severity: $0.severity)
            })
        }

        // The provider's own answer about what it actually applied — not an echo of what we asked.
        let applied = route.sections.allSatisfy { $0.transport.mode == "truck" }

        // Leg-complete rule: a typical/base TOTAL is honest only when EVERY leg reported one; a single
        // missing leg ⇒ nil, never a partial sum that would understate a multi-stop run.
        let typicalMinutes: Double? = typicalParts.count == route.sections.count
            ? typicalParts.reduce(0, +) / 60 : nil
        let baseMinutes: Double? = baseParts.count == route.sections.count
            ? baseParts.reduce(0, +) / 60 : nil

        return JRRouteSolution(miles: totalMeters / 1609.344,
                               driveMinutes: totalSeconds / 60,
                               legs: legs,
                               geometry: geometry,
                               truckModeRequested: truckRequested,
                               truckModeApplied: applied,
                               rigDimensionsSupplied: rigSupplied,   // true only when `rig` was actually sent
                               noticeCodes: codes,
                               notices: decodedNotices,
                               maneuvers: maneuvers,
                               typicalDriveMinutes: typicalMinutes,
                               baseDriveMinutes: baseMinutes)
    }
}
