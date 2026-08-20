//
//  PlacesService.swift
//  JRI WIRED — Builder's lane (100% behavior, 0% pixels).
//
//  REAL ADDRESS SEARCH. Google Places Autocomplete + Details over URLSession. No fixture catalogue,
//  no echoed query, no invented address.
//
//  KEY RESTRICTION, VERIFIED THE HARD WAY (2026-08-14): the Places key is iOS-bundle restricted. A
//  bare request is answered `REQUEST_DENIED — This IP, site or mobile application is not authorized`;
//  the same request carrying `X-Ios-Bundle-Identifier: com.everforwardmedia.jri` is answered OK. So
//  the header is not optional decoration — it is the authorization. (Standing gotcha, previously
//  logged against the Capacitor build; it is still true here.)
//
//  HONEST-DATA CONTRACT (§11):
//    · A failed call is a FAILURE, surfaced. It never degrades into fixture results, and it never
//      reads as an empty-but-successful search — those are different states and the driver must be
//      able to tell them apart.
//    · A result becomes a stop only once Details returns real coordinates. ARCH-072: the app refuses
//      an address it cannot geocode at ADD time rather than storing an unlocated place.
//    · Provenance is `.system` — the system found it; the driver has not confirmed it. Only their own
//      confirmation earns driver-truth.
//
//  BIAS: when a real GPS fix exists, results are biased to it (`locationbias=circle:...`), so "harbor
//  freight" means the one down the road, not one in Florida. No fix → no bias, and results are
//  nationwide rather than pretending to be local.
//

import Foundation
import CoreLocation

enum PlacesError: LocalizedError {
    case noKey
    case transport(String)
    case api(status: String, message: String?)

    var errorDescription: String? {
        switch self {
        case .noKey:                  return "No Places key in this build."
        case .transport(let m):       return m
        case .api(let s, let m):      return m ?? s
        }
    }
}

/// One real suggestion from Google. `placeID` is what Details resolves into coordinates.
struct PlaceSuggestion: Identifiable, Equatable {
    let id: String          // placeID
    let primary: String     // "Harbor Freight Tools"
    let secondary: String   // "4400 Alameda Ave, Oakland, CA"
    /// Straight-line metres from the driver's fix, when the ranking path knew it. nil = unknown
    /// (the autocomplete fallback returns no coordinates — an unknown distance is shown as nothing,
    /// never as a guess).
    var metres: Double? = nil
    var full: String { secondary.isEmpty ? primary : "\(primary), \(secondary)" }
}

/// A resolved place — has real coordinates, so it may become a stop.
struct ResolvedPlace {
    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
    /// Google's opening hours for TODAY when it has them; nil when it does not. Never invented (§11).
    let todayHours: String?
    let isOpenNow: Bool?
    /// Google's own formatted number, dial-ready. nil when Google has none on file — never invented.
    let phone: String?
}

actor PlacesService {
    static let shared = PlacesService()

    private let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 12
        c.waitsForConnectivity = false
        return URLSession(configuration: c)
    }()

    /// Bundle-restricted key: the header IS the authorization. See the note at the top of this file.
    private static let bundleID = "com.everforwardmedia.jri"

    /// `.copy("Secrets")` preserves the folder in the bundle, so look inside it first and fall back to
    /// the flat location — a build that reorganises resources must not silently lose the key.
    private lazy var key: String? = { Self.loadKey("GooglePlacesApiKey") }()

    static func loadKey(_ name: String) -> String? {
        let url = Bundle.main.url(forResource: name, withExtension: "txt", subdirectory: "Secrets")
            ?? Bundle.main.url(forResource: name, withExtension: "txt")
        guard let url, let raw = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let k = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return k.isEmpty ? nil : k
    }

    private func get(_ url: URL) async throws -> [String: Any] {
        var r = URLRequest(url: url)
        r.setValue(Self.bundleID, forHTTPHeaderField: "X-Ios-Bundle-Identifier")
        do {
            let (data, _) = try await session.data(for: r)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw PlacesError.transport("Unreadable response")
            }
            let status = json["status"] as? String ?? "UNKNOWN"
            guard status == "OK" || status == "ZERO_RESULTS" else {
                throw PlacesError.api(status: status, message: json["error_message"] as? String)
            }
            return json
        } catch let e as PlacesError {
            throw e
        } catch {
            throw PlacesError.transport(error.localizedDescription)
        }
    }

    /// FUZZY SEARCH — real autocomplete. Typos and partials are Google's job, not a prefix match.
    func suggest(_ query: String, near fix: CLLocationCoordinate2D?) async throws -> [PlaceSuggestion] {
        guard key != nil else { throw PlacesError.noKey }
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { return [] }

        // PRES F3 · ONE BILLED CALL, NOT TWO. As first landed, this fired Autocomplete AND Text
        // Search on every fixed search and threw the Autocomplete result away — paid, parsed,
        // discarded. Anchor caught the receipt overclaiming ("no extra provider call") against the
        // code's arithmetic. Now: with a fix, Text Search runs FIRST and is usually the ONLY call;
        // Autocomplete fires only when there is no fix, or Text Search fails/returns empty. Same
        // behaviour, half the bill, and the receipt's sentence is finally true.
        if let f = fix, let ranked = try? await nearestFirst(q, near: f), !ranked.isEmpty {
            return ranked
        }
        return try await autocomplete(q, near: fix)
    }

    /// Relevance-ranked Autocomplete — the no-fix path and the Text Search fallback.
    private func autocomplete(_ q: String, near fix: CLLocationCoordinate2D?) async throws -> [PlaceSuggestion] {
        guard let key else { throw PlacesError.noKey }
        var c = URLComponents(string: "https://maps.googleapis.com/maps/api/place/autocomplete/json")!
        var items = [URLQueryItem(name: "input", value: q), URLQueryItem(name: "key", value: key)]
        if let f = fix {
            // FIXED (James, real-world test 2026-08-17): "Trader Joe's" returned one a week away
            // instead of the one ~1 mile from home. `locationbias=circle:` is documented by Google as
            // a SOFT hint — for a well-known chain, global relevance can still beat it. Switched to
            // `location`+`radius`+`strictbounds=true`, which Google documents as an actual hard
            // restriction: only results genuinely inside the radius come back at all. 50km (~31mi) —
            // wide enough to plan a stop across town, tight enough that "Trader Joe's" can only mean
            // a real nearby one. No fix ⇒ no bias at all (unchanged): nationwide, honestly.
            items.append(URLQueryItem(name: "location", value: "\(f.latitude),\(f.longitude)"))
            items.append(URLQueryItem(name: "radius", value: "50000"))
            items.append(URLQueryItem(name: "strictbounds", value: "true"))
        }
        c.queryItems = items

        let json = try await get(c.url!)
        let preds = json["predictions"] as? [[String: Any]] ?? []
        return preds.compactMap { p -> PlaceSuggestion? in
            guard let id = p["place_id"] as? String else { return nil }
            let sf = p["structured_formatting"] as? [String: Any]
            let main = sf?["main_text"] as? String ?? (p["description"] as? String ?? "")
            let sec = sf?["secondary_text"] as? String ?? ""
            return PlaceSuggestion(id: id, primary: main, secondary: sec)
        }
    }

    /// One Text Search call → results WITH coordinates → sorted by true distance from the driver.
    /// BOUNDS ASYMMETRY, stated (PRES F3): Text Search treats `radius` as a BIAS — there is no
    /// `strictbounds` on this endpoint, unlike the Autocomplete path's hard restriction. The true-
    /// distance sort mostly rescues it (a far result sinks rather than being excluded), so the two
    /// paths do NOT carry the same locality guarantee and a future reader should not assume they do.
    private func nearestFirst(_ q: String, near f: CLLocationCoordinate2D) async throws -> [PlaceSuggestion] {
        guard let key else { throw PlacesError.noKey }
        var c = URLComponents(string: "https://maps.googleapis.com/maps/api/place/textsearch/json")!
        c.queryItems = [
            URLQueryItem(name: "query", value: q),
            URLQueryItem(name: "location", value: "\(f.latitude),\(f.longitude)"),
            URLQueryItem(name: "radius", value: "50000"),
            URLQueryItem(name: "key", value: key),
        ]
        let json = try await get(c.url!)
        let results = json["results"] as? [[String: Any]] ?? []
        let me = CLLocation(latitude: f.latitude, longitude: f.longitude)
        let scored: [(PlaceSuggestion, CLLocationDistance)] = results.compactMap { r in
            guard let id = r["place_id"] as? String,
                  let name = r["name"] as? String,
                  let geo = r["geometry"] as? [String: Any],
                  let loc = geo["location"] as? [String: Any],
                  let lat = loc["lat"] as? Double, let lng = loc["lng"] as? Double else { return nil }
            let addr = (r["formatted_address"] as? String) ?? ""
            let d = me.distance(from: CLLocation(latitude: lat, longitude: lng))
            return (PlaceSuggestion(id: id, primary: name, secondary: addr, metres: d), d)
        }
        return scored.sorted { $0.1 < $1.1 }.map(\.0)
    }

    /// DETAILS — the coordinates and (when Google has them) today's hours. A stop is only created
    /// from this, never from a suggestion alone.
    func resolve(_ placeID: String) async throws -> ResolvedPlace {
        guard let key else { throw PlacesError.noKey }
        var c = URLComponents(string: "https://maps.googleapis.com/maps/api/place/details/json")!
        c.queryItems = [
            URLQueryItem(name: "place_id", value: placeID),
            URLQueryItem(name: "fields", value: "name,formatted_address,geometry/location,opening_hours,formatted_phone_number"),
            URLQueryItem(name: "key", value: key)
        ]
        let json = try await get(c.url!)
        guard let r = json["result"] as? [String: Any],
              let geo = r["geometry"] as? [String: Any],
              let loc = geo["location"] as? [String: Any],
              let lat = loc["lat"] as? Double, let lng = loc["lng"] as? Double else {
            throw PlacesError.api(status: "NO_GEOMETRY", message: "That place has no coordinates.")
        }
        let name = r["name"] as? String ?? "Stop"
        let addr = r["formatted_address"] as? String ?? ""

        // Hours: Google's claim, only when present. Absent stays absent — the row says "No hours on
        // file" rather than the app inventing a window.
        var today: String? = nil
        var openNow: Bool? = nil
        if let oh = r["opening_hours"] as? [String: Any] {
            openNow = oh["open_now"] as? Bool
            if let weekday = oh["weekday_text"] as? [String] {
                // Sunday=1 in Calendar; weekday_text starts Monday.
                let idx = (Calendar.current.component(.weekday, from: Date()) + 5) % 7
                if idx < weekday.count {
                    let line = weekday[idx]
                    today = line.contains(": ") ? String(line.split(separator: ":", maxSplits: 1)[1])
                        .trimmingCharacters(in: .whitespaces) : line
                }
            }
        }
        let phone = r["formatted_phone_number"] as? String   // absent stays absent — never invented

        return ResolvedPlace(name: name, address: addr,
                             coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng),
                             todayHours: today, isOpenNow: openNow, phone: phone)
    }
}
