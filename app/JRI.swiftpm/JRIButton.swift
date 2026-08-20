//
//  JRIButton.swift
//  JRI Skin
//
//  THE ONE BUTTON SOURCE. The shipped app had a primary contract (`CDPrimaryCTA`, five states, 60pt)
//  that only two screens used — every other button was hand-rolled at its own size and shape: Teaser's
//  "See my real numbers" (blue, 15pad), Permissions' "Continue" (blue, 15pad), the Disclaimer gate
//  (56pt progress fill), the Garage "DONE" capsule, the hub's "Top up" and dwell "Set" capsules, the
//  "Cancel" text taps, the confirm dialog's safe/destructive pair, Preview's back + top-up rows. Same
//  five jobs, seven different sizes.
//
//  `JRIButton` is the single control for all of them: one KIND per job, one SIZE scale, one press feel.
//    • .primary     — the CDPrimaryCTA contract + the everything-button's five faces
//                     (dull / ready / working / paid / solid / blocked / empty)
//    • .secondary   — glass fill, blue-pale label (a real alternative action)
//    • .tertiary    — plain text (Cancel, inline links)
//    • .destructive — coral tint + coral border + coral label (THE one destructive style)
//    • .chip        — capsule (DONE, Top up, small affirmatives)
//  Canonical primary action height: 60pt. Split states remain inside the same outer capsule.
//

import SwiftUI

enum JRIButtonKind { case primary, secondary, tertiary, destructive, chip }
/// The everything-button's faces live here, on the ONE button source — not as separate views.
///   • `.blocked` carries a blocker instead of offering the go action. Reads ATTENTION, stays tappable
///     (the tap goes to that blocker's resolution). NEVER painted green.
///   • `.plain` is an EXIT that is unearned but ALWAYS available — a Close/leave with nothing to
///     celebrate. Renders plain like `.dull` (no green, no check, no glow) but is NOT disabled. This is
///     the split Builder root-caused at -52: `.dull` = "nothing to COMMIT yet" (stays disabled — a
///     dwell with 0 minutes, a shortcut with no place); `.plain` = "nothing to celebrate, but you may
///     always LEAVE" (stays tappable). An exit is never a dead control (wf1a — no trapped driver).
///   • THERE IS NO EMPTY / WORDMARK FACE. It was deleted: the console is always present at the bottom
///     of the front page, brand stays quiet, and a route with no stops renders the neutral `.dull`
///     treatment like any other unavailable action.
enum JRIPrimaryState { case dull, plain, ready, working, paid, solid, blocked }
enum JRIButtonSize { case hero, floatingHero, large, regular, compact } // floatingHero is retained only as a compatibility alias.

struct JRIButton: View {
    // visualPrototypeOnly DELETED (review 2026-08-19): a constant false behind a live guard is a
    // dead switch — an off-path that can never fire but still reads as if it might.
    let title: String
    /// The second line on a hero face — the single blocker line, or the working/empty sub-copy.
    var subtitle: String?
    var icon: String?
    // x7mb §5/§6's in-slot tiles are RETIRED (review 2026-08-19): the capsule carries ONE act, whole;
    // every secondary act is a standalone circle with air (Window's hubCircles + backCircle).
    var kind: JRIButtonKind
    var state: JRIPrimaryState
    /// TICKET-20260818-FILL · LAW AMENDMENT: PROGRESSIVE FILL. A button gated on MULTIPLE conditions
    /// fills as those conditions are satisfied. `progress` is the satisfied fraction (0…1) and is
    /// meaningful ONLY on `.primary` + `.dull` — the gated-and-not-yet face. At full satisfaction the
    /// CALLER flips state to `.ready`; this control never promotes itself. nil = not a gated button,
    /// nothing new renders, every existing call site is untouched.
    var progress: Double?
    var size: JRIButtonSize
    var fullWidth: Bool
    let action: () -> Void
    /// A brief reflected edge when an attention state resolves. This is feedback on the
    /// state change, not a replacement for native Liquid Glass.
    @State private var resolutionGlint = false

    init(_ title: String,
         subtitle: String? = nil,
         icon: String? = nil,
         kind: JRIButtonKind = .primary,
         state: JRIPrimaryState = .solid,
         progress: Double? = nil,
         size: JRIButtonSize = .large,
         fullWidth: Bool = true,
         action: @escaping () -> Void) {
        self.title = title; self.subtitle = subtitle; self.icon = icon; self.kind = kind
        self.state = state; self.progress = progress; self.size = size; self.fullWidth = fullWidth; self.action = action
    }

    static let largeHeight: CGFloat = 58
    /// The everything-button's height, after the bottom nav row was deleted and its space reclaimed.
    static let heroHeight: CGFloat = 64

    var body: some View {
        Button(action: {
            action()
        }) { face }
            .buttonStyle(.plain)
            // Working is display-only. Dull = nothing to COMMIT yet. An EXIT is never disabled — that
            // is `.plain`, deliberately ABSENT from this predicate (wf1a: no dead exits, ever).
            // TICKET-20260818-FILL · a partially-filled gate is `.dull` and therefore lands in this
            // predicate unchanged: partial NEVER means pressable. That is by construction, not by a
            // second check.
            .disabled(kind == .primary && (state == .dull || state == .working))
            .accessibilityLabel(title)
    }

    // MARK: face

    @ViewBuilder private var face: some View {
        content
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(height: height)
            .padding(.horizontal, size == .compact ? 18 : 0)
            // FROST (cut JRI-D-08-19-12-45-00) · THE OPAQUE PANES ARE DEAD. Two constructions used to
            // paint a 100%-opaque fill ABOVE the native glass — an amber pod for a blocker (#FFB000)
            // and a cream pane for a live face (#F2F1EC). They were the app's largest solid objects
            // and they blanked the material and the map completely: FROST retires "green slabs, red
            // squares, opaque cream" by name, and its three laws (nothing solid · nothing at full
            // opacity · the map always reads through) each forbid them on their own.
            //
            // BOTH now ride as ONE FLAT WASH INSIDE the same glass, at the lit strength, exactly like
            // every other lit act — the material stays visible through them. The pod's hand-drawn
            // white sheen goes with it: the lip is the only highlight this recipe allows, and a
            // second hand-built sheen over real glass is the smear h6qc §3 already outlawed.
            .background {
                shape
                    .fill(DS.Color.attention.opacity(0.34))
                    .opacity(isAttentionPod ? 1 : 0)
            }
            .background {
                shape
                    .fill(DS.Color.data.opacity(0.30))
                    .opacity(isSolidPane ? 1 : 0)
            }
            // TICKET-20260818-FILL · the progressive fill. Construction notes:
            //   · VERTICAL, bottom-up, full width. Deliberately NOT the leading-edge horizontal fill —
            //     that is this product's HOLD-TIMER idiom (Window.finishHold, the disclaimer gate of
            //     old). A fraction of satisfied conditions must not read as a hold in progress. A
            //     vessel filling from the bottom is a different physics and carries the right story:
            //     the button is being EARNED, not pressed.
            //   · GHOSTLY by construction: `truth` at 0.34 — under the .ready light's 0.60, above
            //     decoration. It sits in the background layer beneath the native glass (same layer
            //     the amber pod uses), so the material frosts it: a light rising under the glass,
            //     never a painted green bar on top of it.
            //   · Exact rendering was left UNRULED (Designer's call) — this is that call.
            .background {
                // REVIEW 2026-08-19 · GHOST SITS UNDER LIVE. The ruling was TWO strengths — partial =
                // ghost green under the material, full = live green — distinguishable at a glance in a
                // cab. As built, both were 0.34 and a driver at 60mph saw a green button either way.
                // Ghost is now 0.20 against live's 0.34, and the mask's terminus is a soft gradient
                // edge, not a hard rectangle line drawn across the glass.
                shape
                    .fill(DS.Color.truth.opacity(0.20))
                    .mask {
                        GeometryReader { g in
                            VStack(spacing: 0) {
                                LinearGradient(colors: [.clear, .black],
                                               startPoint: .top, endPoint: .bottom)
                                    .frame(height: min(12, g.size.height * fillFraction))
                                Rectangle()
                            }
                            .frame(height: g.size.height * fillFraction)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                        }
                    }
                    .opacity(isPartialFill ? 1 : 0)
            }
            .glassEffect(nativeGlass, in: shape)
            .overlay {
                shape
                    .stroke(Color.white.opacity(isAttentionPod ? 0.32 : (resolutionGlint ? 0.42 : 0)), lineWidth: 1.5)
                    .blur(radius: resolutionGlint ? 0.35 : 1.2)
                    .allowsHitTesting(false)
            }
            .animation(.easeOut(duration: 0.72), value: state)
            .animation(.spring(response: 0.55, dampingFraction: 0.85), value: fillFraction)
            .animation(.easeOut(duration: 0.18), value: resolutionGlint)
            .contentShape(shape)
            .onChange(of: state) { oldState, newState in
                guard oldState == .blocked, newState != .blocked else { return }
                resolutionGlint = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    resolutionGlint = false
                }
            }
    }

    private var isHeroFamily: Bool { kind == .primary && size != .compact }
    private var isAttentionPod: Bool { kind == .primary && state == .blocked }
    /// COCKPIT Part 4 · WAY B (Anchor's call, standing per James this session). The MATERIAL axis:
    /// clear is dead, solid is live. A live-and-neutral primary face is a SOLID pane — the cream
    /// data-fill with ink text that .solid painted before the light law folded it into dormant.
    /// Clear glass is reserved for the states that are actually disabled, which is exactly the
    /// existing disabled predicate (.dull, .working). Paint and behaviour are one statement.
    private var isSolidPane: Bool { kind == .primary && (state == .solid || state == .plain) }
    /// TICKET-20260818-FILL · the satisfied fraction, valid only on the gated dormant face.
    private var fillFraction: CGFloat {
        guard kind == .primary, state == .dull, let p = progress else { return 0 }
        return min(max(CGFloat(p), 0), 1)
    }
    private var isPartialFill: Bool { fillFraction > 0 }
    private var heroLabelSize: CGFloat { 16 }
    private var heroSubtitleSize: CGFloat { 11 }
    private var heroArrowSize: CGFloat { 21 }
    private var heroHolderSize: CGFloat { 38 }
    private var heroHStackSpacing: CGFloat { 10 }

    @ViewBuilder private var content: some View {
        if isHeroFamily {
            HStack(spacing: 0) {
                // JRI GPT V2: gallery parity. Hero actions are one continuous 60pt capsule.
                // Single actions have no invented leading status disc. Split actions reserve fixed
                // leading segments separated by hairlines inside the SAME outer glass shape.
                Spacer(minLength: 12)

                VStack(alignment: .trailing, spacing: 1) {
                    Text(title)
                        .font(DS.sans(heroLabelSize, .heavy))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .multilineTextAlignment(.trailing)
                    if let subtitle {
                        Text(subtitle)
                            .font(DS.sans(heroSubtitleSize, .medium))
                            .opacity(0.75)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                }

                if state == .working {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.12)).frame(width: 38, height: 38)
                        ProgressView().progressViewStyle(.circular).tint(foreground).scaleEffect(0.78)
                    }
                    .padding(.leading, 10)
                } else {
                    // TICKET-20260818-FILL · an arrow is an invitation to press. While the gate is
                    // partially filled it hides (opacity, not removal — state change is never layout
                    // change, the -41 law). It returns with full green.
                    Image(systemName: "arrow.right")
                        .font(.system(size: heroArrowSize, weight: .bold))
                        .padding(.leading, 12)
                        .opacity(isPartialFill ? 0 : 1)
                }
            }
            .foregroundColor(foreground)
            .padding(.leading, 20)
            .padding(.trailing, 18)
        } else {
            HStack(spacing: 9) {
                Text(title).font(DS.sans(labelSize, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                if let icon { Image(systemName: icon).font(.system(size: labelSize, weight: .semibold)) }
            }
            .foregroundColor(foreground)
            .padding(.horizontal, size == .compact ? 4 : 12)
        }
    }

    // MARK: geometry

    private var height: CGFloat? {
        switch size {
        case .hero:          return Self.heroHeight
        case .floatingHero:  return Self.heroHeight
        case .large:         return kind == .primary ? Self.heroHeight : Self.largeHeight
        case .regular:       return kind == .primary ? Self.heroHeight : 48
        case .compact:       return nil
        }
    }
    private var labelSize: CGFloat {
        switch size {
        case .hero:         return 17
        case .floatingHero: return 15
        case .large:        return 16
        case .regular:      return 15
        case .compact:      return 13
        }
    }
    // JRI GPT V2: every canonical action is its own continuous Liquid Glass capsule.
    // `hero` and the legacy `floatingHero` alias intentionally render the same geometry.
    private var shape: RoundedRectangle {
        RoundedRectangle(
            cornerRadius: (kind == .primary || kind == .secondary || kind == .destructive || kind == .chip) ? 30 : DS.Radius.card,
            style: .continuous
        )
    }

    // MARK: colour law
    //
    // Each colour means exactly one thing, and they are named by ROLE now, not by hue, so the meaning
    // survives the Day/Night swap: `truth` = go / the driver's own confirmed truth · `attention` =
    // attention and only attention · `provider` = money and provider-derived · `critical` = stop the
    // truck · neutral = empty and working. No raw hexes — tokens only, which is what keeps the
    // amber-one-meaning rule enforceable by grep.

    /// State colour is an accent inside native material, except for `.blocked`: an unresolved
    /// requirement is a full amber pod. Its real colour lives above the normal glass surface so it
    /// cannot be muddied by whatever world is underneath; clearing it reveals glass again.
    /// RULING-20260818T1230-LGHT · THE LIGHT LAW, AND THE INVERSION.
    ///
    /// Nothing here is rebuilt: same tokens, same amber, same green, same purple, same materials, same
    /// pod construction. The ONLY thing that changed is WHEN a light is on.
    ///
    /// A light is on for exactly two reasons: something NEEDS THE DRIVER (amber), or the action is
    /// READY TO ADVANCE (green — purple where money is involved, carrying the same authority green
    /// carries when it is not). Every other state sits DARK. Absence of light is the default and the
    /// majority state, so this switch removes far more colour than it adds.
    ///
    /// AMENDMENT (frozen): the light PERSISTS. Amber stays lit until its demand is satisfied, green
    /// stays lit until the action is taken. Nothing below decays, times out, or fades to dormant on its
    /// own — a light goes out only because `state` changed. Dormant therefore always means nothing is
    /// being asked of you, and never means you missed something.
    ///
    /// TICKET-20260818-FILL · AMENDMENT 2: A GREEN MAY ARRIVE IN STAGES. On a button gated on multiple
    /// conditions, the green light fills progressively (`progress`, rendered in `face`) while `state`
    /// stays `.dull`. This changes NOTHING about what the three lights mean — amber still means needs
    /// you, green still means go, purple still replaces green for money. It only lets a green arrive a
    /// third at a time instead of all at once.
    private var semanticTint: Color? {
        switch kind {
        case .primary:
            switch state {
            // LIT · READY TO ADVANCE. Real green and real purple — not the washed 0.22 tint James
            // rejected on the plan-route button. Same role tokens as before, applied at a strength that
            // actually reads as a light under the material. Green and purple sit at the SAME value, so
            // the money variant carries identical brightness and authority.
            // FROST (cut JRI-D-08-19-12-45-00): the lit act is ONE FLAT WASH INSIDE the glass at
            // ~34%, ink near-white — never a saturated slab. 0.60 was the "solid green Plan Route"
            // FROST retires by name; it read as paint on top of the material, not light under it.
            case .ready:   return DS.Color.truth.opacity(0.34)
            case .paid:    return DS.Color.provider.opacity(0.34)

            // LIT · NEEDS THE DRIVER. Amber's construction is deliberately untouched: it is painted as
            // the opaque pod above the glass in `face`, so nothing is tinted here.
            case .blocked: return nil

            // COCKPIT Part 4 · WAY B · SOLID = LIVE. .solid and .plain are painted as the opaque
            // data pane in `face` (like the amber pod), so nothing is tinted here. This reverses the
            // single line of the light law that folded them into dormant; everything else stands.
            case .solid, .plain: return nil

            // DARK · CLEAR = DEAD. Only the actually-disabled states keep unlit glass — the same
            // pair the disabled predicate names, so see-through and unpressable are one fact.
            // TICKET-20260818-FILL · a partially-filled `.dull` keeps this dormant tint; the partial
            // green is a separate under-glass layer, so removing `progress` provably restores the
            // exact prior render.
            case .dull, .working: return dormantTint
            }
        // Never a light: a secondary action, a chip and a plain text tap advance nothing on their own.
        case .secondary:   return dormantTint
        case .tertiary:    return nil
        // OUT OF SCOPE · `critical` is "stop the truck", not one of the three lights. Left exactly as
        // delivered rather than folded into a law that does not describe it.
        case .destructive: return DS.Color.critical.opacity(0.18)
        case .chip:        return dormantTint
        }
    }

    /// The one dormant treatment. Neutral black, so unlit glass reads as dead and drop-shadowed rather
    /// than as a faint colour — no role token, no hue, nothing that could be mistaken for a light.
    /// This is the single number to tune on device if dormant reads too heavy or too light.
    private var dormantTint: Color { Color.black.opacity(0.18) }

    /// Regular glass is the default because this control spans a large footprint and must remain
    /// legible over maps, satellite imagery, and matte screens. Clear glass is intentionally not mixed
    /// into this component.
    private var nativeGlass: Glass {
        Glass.regular
            .tint(semanticTint)
            .interactive(true)
    }

    private var foreground: Color {
        switch kind {
        case .primary:
            // RULING-20260818T1230-LGHT · DARK MEANS NO LIGHT — NOT GREYED-OUT FADED TEXT. A dormant
            // control is fully drawn and fully legible; only the light goes away. `.dull` no longer
            // fades its label to `unknown`, which was exactly the disabled look the law rejects.
            // (Interactivity is untouched — `.dull` stays disabled as delivered. That is behaviour,
            // not paint, and not this ruling's business.)
            //
            // TICKET-20260818-FILL · the TEXT carries "not yet" vs "go" (James's steer, verbatim in
            // the ticket): while the gate is partially filled the label runs DARK (`ink` — the same
            // dark the amber pod's label uses, riding the rising green the same way); at full green
            // (`.ready`) it goes to the BRIGHTEST WHITE. `.paid` takes the same white — purple carries
            // identical authority to green by the light law, so its full face cannot be dimmer.
            // Flagged in the README as the one inference beyond the ticket's letter.
            switch state {
            // FROST · the panes went translucent, so near-black ink on them would now sit over a dark
            // map and vanish. Lit faces take the recipe's near-white ink (#EAFBF0).
            case .blocked: return DS.Color.litInk
            case .ready:   return .white
            case .paid:    return .white
            case .dull:    return isPartialFill ? DS.Color.ink : DS.Color.data
            case .solid, .plain: return DS.Color.litInk
            default:       return DS.Color.data
            }
        case .secondary:   return DS.Color.data
        case .tertiary:    return DS.Color.data
        case .destructive: return DS.Color.critical
        case .chip:        return DS.Color.data
        }
    }

    // MARK: press
    // Native Liquid Glass owns press response in V3 via `.interactive(true)`.
}

// SKIN-TIGHTEN fix 2 (2026-08-12): the private `slate` duplicate that used to live here is DELETED.
// It re-declared #6B7585 — the exact hex `DS.Color.label` already carries — which is the same one-hex-
// two-names drift this whole pass exists to remove. The three call sites above now point at `faint`.
//
// The equalizer bars that used to live here are gone too: the working face now carries a quiet circular
// spinner (§2, state 3 — "calm"), so the animated bar rig no longer had a caller.


// REVIEW 2026-08-19 · SlotTile / SlotTileFace DELETED. The tile system was the "glass circle inside
// a divided cell inside one continuous glass capsule" the discrete law killed — three material layers
// and a hairline-divided row. Every act it carried now lives as a standalone circle with air:
// destructive + U-turn moved out earlier (hubCircles), and the planned-state back moved out with this
// review (Window.backCircle). Nothing renders inside the capsule but the capsule's own act.
