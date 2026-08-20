//
//  ColorSampler.swift
//  JRI Skin — COLOR LAW v2 SAMPLER HARNESS (dev-only, throwaway)
//
//  TICKET-20260814T064500-s8mz. This is NOT a product surface. It ships to nobody, earns no
//  acceptance-ladder pass, and gets DELETED when James signs the palette. Its only job: show truthful
//  colour on glass so the hues can be judged in a cab, not from a table of hex codes.
//
//  THE ONE RULE: every swatch resolves through a live `DS.Color` token. There is not one hex literal
//  in this file — the printed hex and WCAG ratio are COMPUTED from the resolved token at render time,
//  so what James sees is definitionally what ships. Verify by grepping this file for `#`.
//

// NAMING WARNING (review 2026-08-19): despite the name, this file SAMPLES NOTHING. It is a dev
// swatch harness — it computes WCAG ratios off the static tokens. The REACTIVE map-luminance sampler
// FROST/FOCS spec (16×16 snapshot → shade/focus, hysteresis ±0.06, ≤2Hz, frozen in drive) is NOT
// BUILT anywhere in this package; the hand-applied fallback shade is what ships, per the cut's own
// design. When the reactive sampler lands it will NOT live here. Named so nobody loses an hour.
import SwiftUI

struct ColorSampler: View {
    @EnvironmentObject private var app: AppModel

    // The nine roles, ordered by how often a driver sees them (ticket §2.2). Role sentences are the
    // live DesignSystem role sentences, verbatim.
    private var roles: [(String, Color, String)] {
        [ ("data",      DS.Color.data,      "engine output — ETAs, miles, times, every calculated number"),
          ("truth",     DS.Color.truth,     "what the driver set, confirmed, or lived"),
          ("attention", DS.Color.attention, "needs a decision, and nothing else, ever"),
          ("unknown",   DS.Color.unknown,   "stale, or nobody's yet"),
          ("provider",  DS.Color.provider,  "not yours, not our engine — bought or fetched"),
          ("critical",  DS.Color.critical,  "stop the truck"),
          ("voice",     DS.Color.voice,     "J.R. speaking, and only J.R."),
          ("chrome",    DS.Color.chrome,    "hairlines and structure — never text"),
          ("bg",        DS.Color.bg,        "the panel itself") ]
    }
    // The chromatic fills for the ink-on-fill matrix (§2.4).
    private var fills: [(String, Color)] {
        [ ("data", DS.Color.data), ("truth", DS.Color.truth), ("attention", DS.Color.attention),
          ("critical", DS.Color.critical), ("provider", DS.Color.provider), ("voice", DS.Color.voice) ]
    }

    var body: some View {
        ScrollView(showsIndicators: true) {
            VStack(alignment: .leading, spacing: 18) {
                Text("COLOR LAW v2 · SAMPLER")
                    .font(DS.mono(9, .bold)).tracking(9 * 0.2).foregroundColor(DS.Color.label)
                Text("Every swatch reads a live token. Hex + ratio are computed on glass.")
                    .font(DS.sans(13)).foregroundColor(DS.Color.unknown).fixedSize(horizontal: false, vertical: true)

                ForEach(roles, id: \.0) { roleCard($0.0, $0.1, $0.2) }

                sectionLabel("SURFACE RAMP — three steps carry every surface")
                surfaceRamp

                sectionLabel("INK ON FILL — where a bad pairing shows first")
                inkMatrix

                sectionLabel("IN SITU — do the hues survive next to each other")
                stopRow

                sectionLabel("TYPE FLOOR — provenance eyebrow at real size (do not change)")
                Text("PROVIDER · GOOGLE PLACES").font(DS.mono(8, .bold)).tracking(8 * 0.18)
                    .foregroundColor(DS.Color.unknown)

                Color.clear.frame(height: 12)
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(DS.Color.bg.ignoresSafeArea())
        // §2.1 · the mode toggle (modeBar) is REMOVED — ORDER-20260819T0810-MONO. There is one colour
        // schema now, so there is nothing to flip; the sampler shows that single palette's swatches. No
        // toggle on any surface, dev included. (The whole sampler is throwaway by its own note and dies
        // when the palette is signed — killing it entirely is a separate call for James's word.)
    }

    private func sectionLabel(_ s: String) -> some View {
        Text(s).font(DS.mono(9, .bold)).tracking(9 * 0.16).foregroundColor(DS.Color.label)
            .padding(.top, 6)
    }

    // §2.2 — one card per role token.
    private func roleCard(_ name: String, _ token: Color, _ role: String) -> some View {
        let onFill = name == "bg" ? DS.Color.data : DS.Color.ink   // bg is a ground, not a text fill
        return VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Rectangle().fill(token)
                Text("SAMPLE 4:42 PM · 214 mi").font(DS.mono(23, .bold)).foregroundColor(onFill)
            }
            .frame(maxWidth: .infinity, minHeight: 92)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(name).font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                    Spacer()
                    Text("\(hexString(token)) · \(ratioString(token)):1")
                        .font(DS.mono(10, .bold)).foregroundColor(DS.Color.unknown)
                }
                Text(role).font(DS.sans(13)).foregroundColor(DS.Color.unknown)
                    .fixedSize(horizontal: false, vertical: true)
                // §2.2.5 — the token as TEXT on bg, since most tokens live as ink, not fill.
                Text("the quick brown fox · 4:42 PM").font(DS.sans(13, .semibold)).foregroundColor(token)
            }
            .padding(12).background(DS.Color.surface1)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(DS.Color.stroke, lineWidth: 1))
    }

    // §2.3 — bg · surface1 · surface2 · surface3 as four labelled bands.
    private var surfaceRamp: some View {
        VStack(spacing: 0) {
            ramp("bg", DS.Color.bg)
            ramp("surface1", DS.Color.surface1)
            ramp("surface2", DS.Color.surface2)
            ramp("surface3", DS.Color.surface3)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(DS.Color.stroke, lineWidth: 1))
    }
    private func ramp(_ name: String, _ c: Color) -> some View {
        HStack {
            Text(name).font(DS.sans(13, .heavy)).foregroundColor(DS.Color.data)
            Spacer()
            Text("a line of data text").font(DS.sans(13)).foregroundColor(DS.Color.data)
        }
        .padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .background(c)
    }

    // §2.4 — chromatic fills with ink on them, compact grid.
    private var inkMatrix: some View {
        let cols = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
        return LazyVGrid(columns: cols, spacing: 8) {
            ForEach(fills, id: \.0) { f in
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(f.1)
                    VStack(spacing: 2) {
                        Text("Aa 42").font(DS.mono(15, .bold)).foregroundColor(DS.Color.ink)
                        Text(f.0).font(DS.mono(8, .bold)).foregroundColor(DS.Color.ink.opacity(0.8))
                    }
                }.frame(height: 62)
            }
        }
    }

    // §2.5 — one honest stop row, real geometry, new tokens.
    private var stopRow: some View {
        HStack(spacing: 0) {
            Rectangle().fill(Prov.driver.edge).frame(width: 4)
            HStack(spacing: 12) {
                Text("A").font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(DS.Color.surface3))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pier 80 Gate").font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                    Text("No hours on file").font(DS.sans(12)).foregroundColor(DS.Color.unknown)
                }
                Spacer()
                HStack(spacing: 4) {
                    Text("STAY").font(DS.mono(8, .heavy)).tracking(0.8).foregroundColor(DS.Color.label)
                    Text("—").font(DS.mono(10.5, .bold)).foregroundColor(DS.Color.unknown)
                }
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(Capsule().fill(DS.Color.surface2))
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
        }
        .background(DS.Color.surface1)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(DS.Color.stroke, lineWidth: 1))
    }

    // MARK: - live colour math (resolves the token's current-mode value; no literals)

    private func rgb(_ c: Color) -> (Double, Double, Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(c).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
    }
    private func hexString(_ c: Color) -> String {
        let (r, g, b) = rgb(c)
        return String(format: "#%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
    }
    private func relLum(_ c: Color) -> Double {
        let (r, g, b) = rgb(c)
        func lin(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    }
    private func ratioString(_ c: Color) -> String {
        let l1 = relLum(c), l2 = relLum(DS.Color.bg)
        let ratio = (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
        return String(format: "%.1f", ratio)
    }
}
