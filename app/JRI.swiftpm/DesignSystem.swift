//
//  DesignSystem.swift
//  JRI Skin
//
//  THE ONE TOKEN SOURCE. Was two-mode (ARCH-20260813T202554-77d3); the Day Ops palette was RETIRED by
//  ORDER-20260819T0810-MONO — JRI now has ONE colour schema (Night). The role derivations below still
//  stand; only the day branch is gone. The two-mode history in this header is kept as rationale, not as
//  a description of the current build. See the "Ops mode — RETIRED" note further down.
//
//  Before this pass the skin carried one night palette whose hues had been chosen by taste and had
//  drifted: several different blues doing four different jobs, amber leaking into decoration, and a
//  handful of raw `Color(hex:)` literals at call sites. This file replaces that with NINE ROLE TOKENS
//  derived twice — once for a charcoal display at night, once for a paper display in sunlight — and
//  every other name in here is a documented derivation of one of the nine. Zero raw hexes ship at a
//  call site; a colour that had no role got deleted rather than renamed.
//
//  THE ROLES ARE UNCHANGED. What each colour MEANS is doctrine and survives this pass untouched:
//  driver-truth · engine-output · unknown · provider/paid stay visibly distinct, amber means attention
//  and nothing else ever, and no state is carried by colour alone. Only the HUES playing each role are
//  re-derived. The one structural change: blue is no longer the default ink. It is demoted to the
//  lowest-stakes role (J.R.'s voice) because blue is the worst-performing hue at night, and a new
//  `critical` tier is split out of the old coral/red pair.
//
//  EVIDENCE (full write-up in README FIRST.md §Evidence):
//    · Night — long-wavelength colours are recognised more accurately at low luminance and preserve
//      dark adaptation; blue performs worst (Okabayashi et al. 2006, via Mantiuk). MIL-STD-3009 cockpit
//      semantics: green/white normal, amber caution, red warning.
//    · Day  — positive polarity (dark ink on light ground) is more legible, and that advantage grows
//      under daylight-like illumination (Dobres et al. 2017); sunlight-readable military displays are
//      specified by contrast ratio (MIL-PRF-22885).
//    · Both — luminance contrast, not hue, drives glanceable legibility, so the most-read token
//      (`data`) is the highest-contrast token in each mode.
//  Claims fence: we build TO these principles. Never "certified", "compliant", or "MIL-STD-tested".
//
//  Spacing rides the 8-grid. Radii/motion are the shipped constants, unchanged.
//

import SwiftUI

// ═══════════════════════════════════════════════════════════════════════════════════════════════
// LAW — DECORATION IS NEVER IN THE TOUCH PATH. (x7mb §8, made binding here.)
//
// Any layer that exists to be seen — a sheen, a tint, a stroke, a scrim, a glow, a glass pane —
// must be provably incapable of receiving a touch. Concretely:
//   · every decorative `.overlay` carries `.allowsHitTesting(false)`, no exceptions;
//   · anything hidden with `.opacity(0)` carries a matching `.allowsHitTesting(false)` — an
//     invisible view still eats taps (`-69`, the window over every sheet);
//   · a ScrollView may not be one pixel taller than its content when things below it must be
//     tappable (`b7f4`, the rail that ate the tap-off catcher);
//   · content never renders INSIDE a glass material — glass is a background (`-76`, the smear).
// Three days, four bugs, one family. If you are adding a layer whose job is to look good, the
// first property you write after it is the one that takes it out of the touch path.
// ═══════════════════════════════════════════════════════════════════════════════════════════════

// MARK: - hex initializer (the app's existing Color(hex:) — kept once, here)

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r, g, b, a: Double
        switch s.count {
        case 8: r = Double((v & 0xFF000000) >> 24)/255; g = Double((v & 0x00FF0000) >> 16)/255; b = Double((v & 0x0000FF00) >> 8)/255; a = Double(v & 0xFF)/255
        default: r = Double((v & 0xFF0000) >> 16)/255; g = Double((v & 0x00FF00) >> 8)/255; b = Double(v & 0x0000FF)/255; a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

// MARK: - Ops mode — RETIRED (ORDER-20260819T0810-MONO)
//
// Day Ops is deleted as a concept. JRI has ONE colour schema — Night — and no mode. The OpsMode enum,
// the OpsModeBox singleton, the DS.Color.mode accessor and the two-argument `t(night, day)` fork that
// sat under every token are all gone. Each token below now resolves DIRECTLY to its night value: no
// fork, no runtime lookup, no mode state, no persisted key, no writer, no box, no toggle. Nothing
// remains that could reintroduce a second palette by accident. (James, verbatim: "Night ops is the
// default. We're not working on a second colour schema… we only have one colour schema.")

// MARK: - DS — one design system, one palette (Night Ops)

enum DS {

    enum Color {

        // ═══════════════════════════════════════════════════════════════════════════════════════
        // THE NINE ROLE TOKENS — COLOR LAW v2 (COCKPIT DERIVATION, 2026-08-14). Hues re-derived from
        // FAA AC 25-11B / §25.1322 electronic-flight-display assignments + peer legibility research;
        // ROLE MEANINGS UNCHANGED. Ratios are WCAG contrast vs `bg`, computed 2026-08-14.
        // Every text token clears AA (4.5:1); `chrome` is deliberately below AA (structure, not text).
        // Claims fence: built TO these principles — never certified/compliant/MIL-STD-tested.
        // REVIEW 2026-08-19: the historical "night · day" ratio pairs are GONE from the token docs —
        // nine tokens carrying a retired half is how a second palette comes back. Ratios below are the
        // live palette vs `bg`; the day measurements live only in MONO's receipt, as record.
        // ═══════════════════════════════════════════════════════════════════════════════════════

        /// Screen background. Charcoal, never pure black (pure black + bright text halates at night).
        /// (The retired day palette used warm paper here; ORDER-MONO — one schema, night only.)
        static var bg: SwiftUI.Color { SwiftUI.Color(hex: "#0B0D10") }

        /// ENGINE OUTPUT — ETAs, miles, times, every calculated number. AC: current data/values, and
        /// scales/figures = WHITE. The primary read, highest-contrast token in each mode.
        /// 17.2:1 vs bg.
        static var data: SwiftUI.Color { SwiftUI.Color(hex: "#F2F1EC") }

        /// DRIVER TRUTH — what the driver set, confirmed, or lived. Never a calculated value.
        /// AC: engaged modes / normal conditions / selected values = GREEN. 10.6:1 vs bg.
        static var truth: SwiftUI.Color { SwiftUI.Color(hex: "#5DD68A") }

        /// J.R.'s VOICE — and only J.R. AC: sky / armed modes = CYAN, the lowest-stakes chromatic.
        /// Blue stays demoted (worst hue at night); cyan is its long-wavelength replacement.
        /// 10.1:1 vs bg.
        static var voice: SwiftUI.Color { SwiftUI.Color(hex: "#5AC8E8") }

        /// ATTENTION / caution — needs a decision, and nothing else, ever. AC: cautions / abnormal
        /// sources = AMBER, pulled off yellow so it never desensitises. 10.6:1 vs bg.
        static var attention: SwiftUI.Color { SwiftUI.Color(hex: "#FFB000") }

        /// CRITICAL — stop the truck. AC: warnings = RED. Never decorative. 5.7:1 vs bg.
        static var critical: SwiftUI.Color { SwiftUI.Color(hex: "#FF4436") }

        /// PROVIDER-DERIVED **and** PAID — Google Places hours/phone, HERE facts, all RouteFuel. AC:
        /// pilot-selectable references / active route = MAGENTA — a third party's fact the system is
        /// honouring, not yours and not our engine's. Settles violet=money-only: one token, both
        /// meanings. 8.7:1 vs bg.
        static var provider: SwiftUI.Color { SwiftUI.Color(hex: "#E88FE0") }

        /// UNKNOWN / stale / nobody's yet. AC: units, divisor lines, inactive soft-button labels =
        /// LIGHT GRAY. 7.6:1 vs bg.
        static var unknown: SwiftUI.Color { SwiftUI.Color(hex: "#9AA3AC") }

        /// CHROME — hairlines, dividers, non-text structure. Neutralised off blue. Deliberately below
        /// AA: it is NOT for reading. Body text riding chrome is a bug — file it.
        /// 3.0:1 vs bg.
        static var chrome: SwiftUI.Color { SwiftUI.Color(hex: "#55606B") }

        // ═══════════════════════════════════════════════════════════════════════════════════════
        // DERIVATIONS. Tint steps of a role token — not new hues. Each says which role it derives
        // from, so the nine stay the whole vocabulary.
        // ═══════════════════════════════════════════════════════════════════════════════════════

        /// `data` at a second read weight: units, subheads, the smaller half of a number pair.
        static var dataDim: SwiftUI.Color { data.opacity(0.74) }
        /// `data` at label weight — the ALL-CAPS mono eyebrows over a value. Still clears AA.
        static var label: SwiftUI.Color { data.opacity(0.60) }
        /// `unknown` one step back: disabled affordances, placeholder glyphs.
        static var unknownDim: SwiftUI.Color { unknown.opacity(0.76) }
        /// Text/glyph ON a solid role fill. Night fills are light, so ink is the charcoal background —
        /// `ink` equals `bg`, and that is not a coincidence.
        static var ink: SwiftUI.Color { bg }
        /// A real $ fact is engine output, not a trust colour. Never green, never amber.
        static var money: SwiftUI.Color { data }
        /// Alias kept because the money surfaces read better saying "paid".
        static var paid: SwiftUI.Color { provider }

        // Surfaces — COLLAPSED to THREE steps (Color Law v2). Eleven near-identical charcoals no eye
        // separates in a cab are gone; three carry every surface. Old names stay as ALIASES onto the
        // three so no call site changes this pass (one variable per pass). Delete an alias once no
        // call site uses it. Structural — they carry no role meaning.
        static var surface1    : SwiftUI.Color { SwiftUI.Color(hex: "#12151A") }   // cards, sheets, screen, bgLift, inset
        static var surface2    : SwiftUI.Color { SwiftUI.Color(hex: "#191E24") }   // chips, disabled
        static var surface3    : SwiftUI.Color { SwiftUI.Color(hex: "#222831") }   // raised fills, the stop-letter disc
        // aliases → surface1
        static var bgLift      : SwiftUI.Color { surface1 }
        static var screen      : SwiftUI.Color { surface1 }
        static var surfaceDeep : SwiftUI.Color { surface1 }
        static var sheet       : SwiftUI.Color { surface1 }
        static var inset       : SwiftUI.Color { surface1 }
        // aliases → surface2
        static var chip        : SwiftUI.Color { surface2 }
        static var chip2       : SwiftUI.Color { surface2 }
        static var disabled    : SwiftUI.Color { surface2 }
        // alias → surface3 (raised chip/badge fill — the stop-letter disc)
        static var fillRaised  : SwiftUI.Color { surface3 }

        // Overlay fills — what used to be bare `.white.opacity(…)`, which vanishes on paper.
        static var fillSubtle  : SwiftUI.Color { SwiftUI.Color.white.opacity(0.06) }
        static var fillFaint   : SwiftUI.Color { SwiftUI.Color.white.opacity(0.04) }
        static var hairOverlay : SwiftUI.Color { SwiftUI.Color.white.opacity(0.07) }
        /// Modal scrims. Black behind a sheet. (Night only — ORDER-MONO.)
        static var scrim       : SwiftUI.Color { SwiftUI.Color.black.opacity(0.70) }
        static var scrimSoft   : SwiftUI.Color { SwiftUI.Color.black.opacity(0.50) }

        // Chrome derivations — all one token at opacity steps, so a chrome change is one edit.
        static var hair        : SwiftUI.Color { chrome.opacity(0.30) }
        static var hairFaint   : SwiftUI.Color { chrome.opacity(0.18) }
        static var hairline2   : SwiftUI.Color { chrome.opacity(0.22) }
        static var border      : SwiftUI.Color { chrome.opacity(0.46) }
        static var borderCtl   : SwiftUI.Color { chrome.opacity(0.62) }
        /// THE card/dialog stroke.
        static var stroke      : SwiftUI.Color { chrome.opacity(0.42) }
        static var glassStroke : SwiftUI.Color { SwiftUI.Color.white.opacity(0.08) }

        // ═══════════════════════════════════════════════════════════════════════════════════════
        // BRAND MARK — the logo is explicitly out of scope for this ticket, so these two do NOT
        // swap with the mode and are legal ONLY inside the wordmark and the pin. Not text colours.
        // ═══════════════════════════════════════════════════════════════════════════════════════
        static let brandBlue = SwiftUI.Color(hex: "#2B8FFF")
        static let brandGold = SwiftUI.Color(hex: "#F2C63C")

        // THE CADENCE (identity kit 05, James's pick — cut JRI-D-08-19-11-15-00-BRAND). The mark's own
        // palette: cream strokes, signal-yellow accent (the fine centre line — STRUCTURAL, there since
        // boot, never on anything pressable; interface amber stays the instrument's), deep night
        // ground. Ochre is the accent's exposure on light grounds only (yellow vanishes on cream) —
        // never both exposures on one surface.
        /// FROST · the ink a LIT act wears. Near-white, not saturated — the wash carries the colour,
        /// the label carries the reading. Legible over a translucent wash on any ground.
        static let litInk = SwiftUI.Color(hex: "#EAFBF0")

        static let brandCream  = SwiftUI.Color(hex: "#F4EFE4")
        static let brandYellow = SwiftUI.Color(hex: "#F2C230")
        static let brandOchre  = SwiftUI.Color(hex: "#C9971B")
        static let brandNight  = SwiftUI.Color(hex: "#0B1624")
    }

    // MARK: map art
    //
    // The schematic stand-in that renders with no Mapbox key. IMAGERY, not chrome. It once carried a
    // day branch (a sun-washed set) alongside the night set; ORDER-MONO retired the day palette, so
    // this is the night art only — the original set, resolved directly, no fork.
    enum MapArt {
        // Color Law v2: five BASE hues; every shade is that base at an opacity, never a new hex.
        // Vegetation's four shades and roofs' six were decoration a driver never decodes.
        static var ground: SwiftUI.Color { SwiftUI.Color(hex: "#1B1E17") }
        private static var vegBase: SwiftUI.Color { SwiftUI.Color(hex: "#242A1C") }
        static var vegetation: [SwiftUI.Color] { [1.0, 0.88, 0.76, 0.64].map { vegBase.opacity($0) } }
        static var waterDeep: SwiftUI.Color { SwiftUI.Color(hex: "#16232B") }
        static var waterShallow: SwiftUI.Color { waterDeep.opacity(0.78) }
        static var roadMajor: SwiftUI.Color { SwiftUI.Color(hex: "#3C3B34") }
        static var roadMinor: SwiftUI.Color { roadMajor.opacity(0.74) }
        private static var roofBase: SwiftUI.Color { SwiftUI.Color(hex: "#4A473F") }
        static var roofs: [SwiftUI.Color] { [1.0, 0.92, 0.84, 0.76, 0.68, 0.60].map { roofBase.opacity($0) } }
        static var haze: SwiftUI.Color { DS.Color.bg.opacity(0.18) }
    }

    // MARK: spacing — the 8-grid
    enum Space {
        static let xxs: CGFloat = 4    // icon-internal optical nudge ONLY
        static let sm:  CGFloat = 8
        static let md:  CGFloat = 12
        static let lg:  CGFloat = 16
        static let xl:  CGFloat = 24
    }

    // MARK: radii
    enum Radius {
        static let chip: CGFloat = 12
        static let card: CGFloat = 14
        static let panel: CGFloat = 18
        static let console: CGFloat = 24
        static let sheet: CGFloat = 22
    }

    // MARK: motion
    enum Motion {
        static let settle = Animation.spring(response: 0.34, dampingFraction: 0.9)
        static let raise  = Animation.spring(response: 0.42, dampingFraction: 0.86)
        // readyGlow DELETED (review 2026-08-19): a repeatForever pulse with zero callers. The light
        // law says lights PERSIST and nothing pulses — keeping an unused pulse in the vocabulary is
        // how one comes back.
        static let pressScale: CGFloat = 0.99
        static let press  = Animation.easeOut(duration: 0.12)
    }

    // MARK: gradients
    //
    // Multi-stop compositions, so not flat DS.Color entries — but they live here, not as literals in
    // screens, and every stop is a token or a token derivation. One palette (Night) — ORDER-MONO.
    enum Gradient {
        /// The backdrop. Color Law v2: derived from tokens, no literals. The old night navy lift
        /// (the last uncontrolled blue under everything) is gone.
        static var backdrop: LinearGradient {
            LinearGradient(stops: [.init(color: DS.Color.bg, location: 0.0),
                                   .init(color: DS.Color.bg, location: 0.38),
                                   .init(color: DS.Color.surface1, location: 0.70),
                                   .init(color: DS.Color.surface2, location: 1.0)],
                startPoint: .top, endPoint: .bottom)
        }
        /// Top scrim so floating chrome stays legible over bright map tiles.
        static var topScrim: LinearGradient {
            LinearGradient(colors: [Color.scrimSoft, .clear], startPoint: .top, endPoint: .bottom)
        }
        /// Deeper top scrim (the preview receipt sits in this one).
        static var topScrimDeep: LinearGradient {
            LinearGradient(colors: [Color.scrim, .clear], startPoint: .top, endPoint: .bottom)
        }
        /// Bottom tray scrim over map imagery.
        static var trayScrim: LinearGradient {
            LinearGradient(colors: [.clear, Color.bg.opacity(0.95)], startPoint: .top, endPoint: .bottom)
        }
        /// Splash logo bloom.
        static var splashGlow: RadialGradient {
            RadialGradient(colors: [Color.voice.opacity(0.10), .clear],
                           center: UnitPoint(x: 0.5, y: 0.46), startRadius: 0, endRadius: 340)
        }
        /// Drive's ambient lift behind the title block.
        static var driveLift: RadialGradient {
            RadialGradient(colors: [Color.chrome.opacity(0.13), .clear],
                           center: .center, startRadius: 0, endRadius: 170)
        }
        /// Schematic-map field (what renders with no Mapbox key).
        static var mapField: RadialGradient {
            RadialGradient(colors: [Color.inset, Color.bg],
                           center: UnitPoint(x: 0.5, y: 0.4), startRadius: 0, endRadius: 460)
        }
        /// Splash progress fill — engine output, so it fills in `data`.
        static var progress: LinearGradient {
            LinearGradient(colors: [Color.data.opacity(0.55), Color.data], startPoint: .leading, endPoint: .trailing)
        }
    }
}

// MARK: - Provenance edge (§5 — the thin leading edge on every stop row)
//
// A provenance edge is a CATEGORY marker, not a call for attention, so nothing here rides amber. The
// inferred stop's real ATTENTION surface (the "X is a guess — open it to check" banner) keeps
// `attention`; the edge itself reads `unknown`.

enum Prov { case driver, system, inferred
    /// COLOR LAW v2, APPLIED (James, 2026-08-19: "apply color law v2"; HYBR is the governing ruling).
    /// This edge USED to say WHERE a stop came from — driver green, engine white, inferred grey. That
    /// is PROVENANCE-AS-COLOUR, and James rejected the whole scheme: colour is a LIGHT saying act or
    /// advance (dormant / amber needs-you / green go / purple money), never a label for a source.
    /// Green on a stop the driver typed was a "go" light that never meant go.
    ///
    /// What survives is the one edge that is a STATE rather than a source: an INFERRED stop is a
    /// guess the driver has not confirmed — genuinely "nobody's yet" — so it keeps `unknown`, which
    /// the law defines as unset-or-stale and explicitly NEVER amber. Driver-entered and engine-found
    /// stops are equally settled facts, so they carry no light at all: structural `chrome`.
    var edge: Color {
        switch self {
        case .driver, .system: return DS.Color.chrome    // settled — structure, not a light
        case .inferred:        return DS.Color.unknown   // nobody's yet (never amber)
        }
    }
}

// MARK: - Hours tone (was a stored `Color` on Stop — see Model.swift)
//
// A stored colour freezes at construction and cannot follow a mode swap, so the model stores the ROLE
// and the view resolves it. This is the pattern for any colour that has to survive in data.

enum HoursTone { case known, unknown, provider
    /// COLOR LAW v2, APPLIED: `.provider` no longer paints hours MAGENTA. Where a fact came from is
    /// not an act — the source rides a readable "· HERE" tag beside the value (FROST), and the value
    /// itself reads as ordinary engine output. `.unknown` still reads unknown, because absent IS a
    /// state the driver must see.
    var color: Color {
        switch self {
        case .known:    return DS.Color.data
        case .unknown:  return DS.Color.unknown
        case .provider: return DS.Color.data
        }
    }
}
