//
//  JRIMark.swift
//  JRI Skin — the identity mark, in code (THE CADENCE, ruled by James 2026-08-19)
//
//  Built from the canonical kit: `JRI Identity - The Cadence.dc.html`. Do not redraw from memory.
//
//  THE MARK: three strokes at a 14° lean — the name's three beats, stress on the middle. Two solid
//  outer strokes, a fine dashed centre. Symbol-first: the symbol alone is the primary lockup; the
//  wordmark is secondary and always smaller. No initials in type, anywhere.
//
//  TWO STATES, AND ONLY TWO:
//    · .still     — the permanent state. Whole days pass like this. A premium mark earns permanence
//                   by shutting up.
//    · .speaking  — the centre accent revolves while the voice talks, and stops when it stops.
//  There is NO urgency tempo. The mark's only motion means "I am talking to you right now."
//  Urgency belongs to the instrument's amber; presence belongs to the mark. One channel, one meaning.
//
//  TWO RULES DESIGNED INTO THE TYPES, not left to discipline:
//   1. YELLOW CONTAINMENT. `accent` defaults to `.matched` (NO yellow). Brand yellow #F2C230 sits close
//      to interface amber #FFB000, and amber is load-bearing in this product. So brand yellow must be
//      opted INTO, and only on a surface where interface amber can never light — splash, onboarding,
//      app icon, letterhead, store. Drive / plan / Garage / any gauge surface get `.matched`.
//   2. NEVER UPRIGHT. The skew is load-bearing: at small sizes it is the only thing separating this
//      from three plain bars. There is deliberately NO parameter to straighten it.
//

import SwiftUI

struct JRIMark: View {

    enum Exposure {            // which ground the mark is standing on
        case onDark            // cream strokes
        case onLight           // blue strokes
    }
    enum Accent {
        case matched           // DEFAULT — accent matches the strokes. Safe beside interface amber.
        case brand             // #F2C230 on dark / #C9971B ochre on light. Amber-free surfaces ONLY.
    }
    enum Motion { case still, speaking }

    var height: CGFloat
    var exposure: Exposure = .onDark
    var accent: Accent = .matched
    var motion: Motion = .still

    // Geometry, proportional to height so one drawing serves every size (kit ratios).
    private var strokeW: CGFloat { height * 0.216 }
    private var gap: CGFloat     { height * 0.186 }
    private var dashW: CGFloat   { height * 0.083 }
    private var dashH: CGFloat   { height * 0.115 }
    private var dashGap: CGFloat { height * 0.186 }

    private static let lean: CGFloat = 14 * .pi / 180
    private static var skew: CGAffineTransform {
        CGAffineTransform(a: 1, b: 0, c: -CGFloat(tan(lean)), d: 1, tx: 0, ty: 0)
    }

    private var strokeInk: Color {
        exposure == .onDark ? JRIBrand.cream : JRIBrand.blue
    }
    private var accentInk: Color {
        switch accent {
        case .matched: return strokeInk
        case .brand:   return exposure == .onDark ? JRIBrand.signal : JRIBrand.ochre
        }
    }

    var body: some View {
        HStack(spacing: gap) {
            bar
            AccentColumn(width: strokeW, dashW: dashW, dashH: dashH, dashGap: dashGap,
                         ink: accentInk, revolving: motion == .speaking)
                .frame(width: strokeW, height: height)
                .transformEffect(Self.skew)
            bar
        }
        // The skew shifts geometry left; give it back so lockups align on the optical centre.
        .padding(.leading, height * tan(Self.lean) * 0.5)
        .accessibilityLabel("Just Route It")
    }

    private var bar: some View {
        Capsule()
            .fill(strokeInk)
            .frame(width: strokeW, height: height)
            .transformEffect(Self.skew)
    }
}

// MARK: - the accent, and its one legal motion

private struct AccentColumn: View {
    let width: CGFloat, dashW: CGFloat, dashH: CGFloat, dashGap: CGFloat
    let ink: Color
    let revolving: Bool

    @State private var phase: CGFloat = 0

    var body: some View {
        let period = dashH + dashGap
        GeometryReader { g in
            let count = Int((g.size.height / period).rounded(.up)) + 2
            VStack(spacing: dashGap) {
                ForEach(0..<count, id: \.self) { _ in
                    Capsule().fill(ink).frame(width: dashW, height: dashH)
                }
            }
            .frame(width: g.size.width, alignment: .center)
            // Revolving = the belt turning forward: up over the top, back in underneath.
            .offset(y: revolving ? phase - period : centeredOffset(g.size.height, period, count))
            .clipped()
            .onAppear { if revolving { start(period) } }
            .onChange(of: revolving) { _, on in on ? start(period) : stop() }
        }
        .clipped()
    }

    /// At rest the dashes sit centred and evenly — a still mark must look composed, not paused mid-loop.
    private func centeredOffset(_ h: CGFloat, _ period: CGFloat, _ count: Int) -> CGFloat {
        let content = CGFloat(count) * dashH + CGFloat(count - 1) * dashGap
        return (h - content) / 2
    }

    private func start(_ period: CGFloat) {
        phase = 0
        withAnimation(.linear(duration: 1.05).repeatForever(autoreverses: false)) {
            phase = period
        }
    }
    private func stop() {
        withAnimation(.easeOut(duration: 0.2)) { phase = 0 }
    }
}

// MARK: - palette (identity only — NOT the app's DS tokens, and never mixed with them)

enum JRIBrand {
    static let blue   = Color(red: 0.086, green: 0.251, blue: 0.420)   // #16406B
    static let cream  = Color(red: 0.957, green: 0.937, blue: 0.894)   // #F4EFE4
    static let signal = Color(red: 0.949, green: 0.761, blue: 0.188)   // #F2C230  dark grounds only
    static let ochre  = Color(red: 0.788, green: 0.592, blue: 0.106)   // #C9971B  light grounds only
    static let ground = Color(red: 0.043, green: 0.086, blue: 0.141)   // #0B1624
}

// MARK: - lockup (secondary — the symbol alone is primary)

struct JRILockup: View {
    var markHeight: CGFloat = 28
    var exposure: JRIMark.Exposure = .onDark
    var accent: JRIMark.Accent = .matched

    var body: some View {
        HStack(spacing: markHeight * 0.55) {
            JRIMark(height: markHeight, exposure: exposure, accent: accent, motion: .still)
            // UPPERCASE, tracked wide, ALWAYS smaller than the mark. It introduces; it never headlines.
            Text("JUST ROUTE IT")
                .font(.system(size: markHeight * 0.62, weight: .bold))
                .tracking(markHeight * 0.086)
                .foregroundColor(exposure == .onDark ? JRIBrand.cream : JRIBrand.blue)
        }
    }
}

// MARK: - app icon (one drawing, two exposures — no second artwork to drift)

struct JRIIconTile: View {
    var size: CGFloat
    var exposure: JRIMark.Exposure = .onDark

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.226, style: .continuous)
            .fill(exposure == .onDark ? JRIBrand.blue.opacity(0.5) : Color(white: 0.98).opacity(0.62))
            .overlay {
                // The icon IS the cadence — same strokes, same lean. Amber cannot light here, so the
                // brand accent is legal.
                JRIMark(height: size * 0.69, exposure: exposure, accent: .brand, motion: .still)
            }
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.226, style: .continuous)
                    .strokeBorder(exposure == .onDark ? JRIBrand.cream.opacity(0.18)
                                                      : JRIBrand.blue.opacity(0.14), lineWidth: 1)
            }
            .frame(width: size, height: size)
    }
}

// MARK: - WIRE NOTES
//
//  WHERE IT LANDS (amber-free surfaces get `.brand`; everything else `.matched`):
//   · Splash / boot          — JRIMark(height: 132, accent: .brand), .still. Symbol alone.
//   · Onboarding first card  — JRILockup(markHeight: 34, accent: .brand).
//   · App icon               — JRIIconTile, both exposures (dark tile cream+signal, light tile
//                              blue+ochre). Export from ONE drawing.
//   · About / legal / print  — JRILockup, exposure per ground; ochre on paper, never signal.
//
//  WHERE IT DOES NOT GO: Drive, plan, Garage, any gauge or datum surface. Interface amber lights on
//  those, and the working screen is not a place for identity. If a mark is ever needed there it is
//  `.matched` and small — but the default answer is no mark.
//
//  SPEAKING vs THE TUBE: the mark's `.speaking` state and J.R.'s tube are the SAME FACT. They must
//  never both animate for one utterance. On any surface showing the tube, the tube wins and the mark
//  stays `.still`. Practically: only the splash/onboarding mark ever animates.
//
//  REMOVALS THIS SUPERSEDES (from cut-JRI-D-08-19-DRIVE v5, decided before an identity existed):
//   · DriveScreen.swift — DELETE the gold specular edge on `maneuverBanner`.
//   · DriveMap+Camera.swift — the ownship ring drops brandGold; use `DS.Color.data` at low alpha.
//   · Canvas turn 29's trip-line brand home is void (that bar was already deleted).
//
//  LICENSING: Familjen Grotesk + Spline Sans Mono are Google Fonts (OFL). Confirm before print use.
//  The lockup above uses the system face as a stand-in — swap to Familjen Grotesk once bundled.
