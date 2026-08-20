//
//  FlexiblePolyline.swift
//  JRI · App · Services
//
//  M4-03 (threat radar) — decoder for HERE's flexible-polyline format (Routing v8 `polyline`).
//  Reference: https://github.com/heremaps/flexible-polyline (format v1).
//  Algorithm validated against the P0 probe's real 4,828-char polyline before porting: 1,107
//  points, endpoints on the LA / San Bernardino request pair (see FlexiblePolylineTests).
//
//  Pure Swift, no SDK dependency — the decoder must be testable on macOS (SwiftPM) even though
//  the map that renders its output is Xcode-only.
//

import Foundation

/// One decoded route vertex (WGS84). A tiny value type so tests and the map layer share it
/// without importing any map SDK.
public struct RouteCoord: Equatable, Sendable, Codable {
    public let lat: Double
    public let lng: Double
    public init(lat: Double, lng: Double) { self.lat = lat; self.lng = lng }
}

public enum FlexiblePolyline {

    /// HERE's encoding alphabet (index == 6-bit value). BUGFIX 2026-08-02: the last two chars were
    /// `_-` (so `_`=62, `-`=63) — SWAPPED vs the HERE spec, which is `-`=62, `_`=63. Any polyline
    /// containing `-` or `_` decoded to corrupted deltas that drifted the whole route off the roads and
    /// off the stops (worse at precision 6, where those chars appear often). Verified against the
    /// reference `flexpolyline` library + HERE's own section departure/arrival coords.
    private static let table = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")
    private static let decoding: [Character: UInt64] = {
        var d: [Character: UInt64] = [:]
        for (i, c) in table.enumerated() { d[c] = UInt64(i) }
        return d
    }()

    /// Decode a flexible polyline into 2D coordinates. Any third dimension present in the data is
    /// consumed and discarded (we only draw). Returns `[]` on malformed/empty input — the caller
    /// treats that as "no provider geometry" (the honest dashed/none path), never a crash.
    public static func decode(_ encoded: String) -> [RouteCoord] {
        var values = encoded.unicodeScalars.makeIterator()
        var pending: [Character] = Array(encoded)
        var index = 0
        _ = values // silence — we iterate via `pending`/`index` for clarity

        // Unsigned varint: 5 data bits per char, 0x20 = continuation.
        func unsigned() -> UInt64? {
            var result: UInt64 = 0
            var shift: UInt64 = 0
            while index < pending.count {
                guard let v = decoding[pending[index]] else { return nil }   // malformed char
                index += 1
                result |= (v & 0x1F) << shift
                if v & 0x20 == 0 { return result }
                shift += 5
                if shift > 63 { return nil }                                  // overflow guard
            }
            return nil   // ran out mid-varint
        }
        // Signed = zigzag.
        func signed() -> Int64? {
            guard let u = unsigned() else { return nil }
            return (u & 1) != 0 ? ~Int64(u >> 1) : Int64(u >> 1)
        }

        guard let version = unsigned(), version == 1,
              let header = unsigned() else { return [] }
        let precision = header & 15
        let thirdDim = (header >> 4) & 7
        let factor = pow(10.0, Double(precision))

        var lat: Int64 = 0, lng: Int64 = 0
        var out: [RouteCoord] = []
        while index < pending.count {
            guard let dLat = signed(), let dLng = signed() else { break }
            lat += dLat; lng += dLng
            if thirdDim != 0 { guard unsigned() != nil else { break } }   // consume & drop z
            out.append(RouteCoord(lat: Double(lat) / factor, lng: Double(lng) / factor))
        }
        return out
    }

    /// The 3rd-dimension (elevation, metres) per vertex, or `[]` when the data carries no third
    /// dimension. ADDITIVE — the 2D `decode` above is untouched, so nav geometry is unaffected; this
    /// reader exists only for grade-fuel. Malformed/empty ⇒ `[]` (honest "no elevation", never a crash).
    public static func elevationProfile(_ encoded: String) -> [Double] {
        let pending: [Character] = Array(encoded)
        var index = 0
        func unsigned() -> UInt64? {
            var result: UInt64 = 0, shift: UInt64 = 0
            while index < pending.count {
                guard let v = decoding[pending[index]] else { return nil }
                index += 1
                result |= (v & 0x1F) << shift
                if v & 0x20 == 0 { return result }
                shift += 5
                if shift > 63 { return nil }
            }
            return nil
        }
        func signed() -> Int64? {
            guard let u = unsigned() else { return nil }
            return (u & 1) != 0 ? ~Int64(u >> 1) : Int64(u >> 1)
        }
        guard let version = unsigned(), version == 1, let header = unsigned() else { return [] }
        let thirdDim = (header >> 4) & 7
        guard thirdDim != 0 else { return [] }
        let thirdPrec = (header >> 7) & 15
        let zFactor = pow(10.0, Double(thirdPrec))
        var z: Int64 = 0
        var out: [Double] = []
        while index < pending.count {
            guard signed() != nil, signed() != nil, let dz = signed() else { break }   // lat, lng, z
            z += dz
            out.append(Double(z) / zFactor)
        }
        return out
    }

    /// Great-circle distance in miles (haversine). Used for the distance-to-threat readout.
    public static func miles(from a: RouteCoord, to b: RouteCoord) -> Double {
        let r = 3958.7613   // earth radius, miles
        let dLat = (b.lat - a.lat) * .pi / 180
        let dLng = (b.lng - a.lng) * .pi / 180
        let h = sin(dLat / 2) * sin(dLat / 2)
              + cos(a.lat * .pi / 180) * cos(b.lat * .pi / 180) * sin(dLng / 2) * sin(dLng / 2)
        return 2 * r * asin(min(1, sqrt(h)))
    }
}
