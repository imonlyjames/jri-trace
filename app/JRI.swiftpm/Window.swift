//
//  Window.swift
//  JRI Skin — THE WINDOW (ARCH-20260814T010500-wndw, founding doctrine)
//
//  ONE surface at the bottom of every screen, for the life of the app. Not a button that appears and
//  disappears — a permanent reserve that gets POPULATED with whatever the driver needs right now, and
//  nothing else. A deterministic engine runs behind it; this is that engine's face.
//
//  TWO LIVES:
//    · hands on  — a button. One next act, one face at a time, the whole journey: See my real numbers →
//      Continue → Continue → Save vehicle → Add a stop → Done adding → Plan route → Start drive.
//    · hands free — on Start drive the window STRETCHES. The orb comes forward and parks on the LEFT;
//      the whole right side is words. The window becomes the companion — the only thing on screen
//      allowed to talk. The omnipresence is deliberately invisible: the driver never thinks "that
//      button is always there"; they meet a natural next step everywhere, and then watch it become
//      their companion. The reveal is the design.
//
//  HANDS-FREE LAW: in motion the AI TELLS, never asks; the driver may TAP (acknowledge, accept an
//  offered act), never DO (no typing, no forms, no app guts). Offer everything, commit nothing.
//
//  EMOTION LAW: urgency is real signal, never decoration. The orb globes up ONLY for conditions that
//  earn `attention`/`critical` tokens — deterministic triggers from the condition table, never the
//  LLM's opinion. The LLM composes; it never considers. If everything globes, nothing does.
//
//  GEOMETRY: the window owns the bottom edge — no dead band beneath it, same position and width
//  everywhere; HEIGHT is the one variable. Tap targets ≥60pt. Never colour alone. Tokens only.
//

import SwiftUI

// MARK: - a face (life one)

/// One populated state of the window's button life. `hold` marks the C5 class of act — a commitment
/// that must be held, never tapped (the fill is the timer).
struct WindowFace {
    var title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var state: JRIPrimaryState = .solid
    var hold: Bool = false
    // ORDER-20260817-teaser-parity · per-face size override, so ONE screen's face can render smaller
    // without moving the shared `.hero` geometry every other screen depends on (m3xk). Not a closure,
    // so it carries none of the -63/-64 trailing-closure risk.
    var buttonSize: JRIButtonSize = .hero
    // TICKET-20260818-FILL · the satisfied fraction of a multi-condition gate (0…1), passed straight
    // through to JRIButton. Meaningful only with `.dull`. NOT a closure — the -63/-64 law below is
    // untouched: `act` remains this struct's one and only closure.
    var progress: Double? = nil
    // w2np ITEM 2 · THE SPLIT IS NOT CARRIED HERE, and that is the -63/-64 lesson.
    //
    // I put a second closure on this struct twice and broke the build twice. WindowFace has ONE
    // closure, `act`, and thirteen call sites in Sheets.swift written as
    // `WindowFace(title: "Done") { close() }`. Any other closure property makes every one of those
    // trailing closures ambiguous — wherever I declared it. First attempt: ordering error plus three
    // warnings. Second attempt: ordering error moved, seven warnings.
    //
    // The split is a VIEW concern anyway: which face gets a back control is decided by the screen's
    // state, not carried on the face's data. See `backAct` in TheWindow.
    var act: () -> Void = {}
}

// MARK: - the window

struct TheWindow: View {
    @EnvironmentObject private var app: AppModel
    @State private var holdProgress: CGFloat = 0
    /// -48 · BUG-...-fcvh: the real device bottom inset, read at the ROOT (before safeAreaInset
    /// consumes it) and handed in. The window extends its material down by this so the shared surface
    /// reaches the physical edge; the control still rides above the home indicator.
    var bottomInset: CGFloat = 0

    // -55 · BUG-...-k8vt (supersedes p2wn). THE FINDING: the two bottom paddings are NOT independently
    // necessary. They conflate two different jobs on one shared container:
    //   · the MATERIAL must span the device inset (that is the fcvh fix at the padding below — remove it
    //     and the dark home-indicator strip comes straight back on every screen);
    //   · the CONTROL only has to clear the HOME INDICATOR, which is ~13pt, not the whole ~34pt inset.
    // The old code pushed the control up by the entire inset because the same modifier did both jobs,
    // and -55's first pass only removed the smaller inner band. So: keep the inset padding EXACTLY as
    // fcvh left it, and lower the control back down into that band with an OFFSET. An offset is a
    // render-time transform — it does not change layout bounds, so the background geometry, and
    // therefore the material at the physical edge, is provably untouched. That is the answer to "check
    // what it does to the material": nothing, by construction.
    /// ONE deliberate margin between the primary control and the home indicator.
    ///
    /// KILL 5 (ORDER q4mz §4): James wants the button as close to the physical bottom edge as the
    /// device allows. 22 → 12. The home indicator is ~13pt of height sitting in a ~34pt inset, so
    /// 12pt of clearance below the control still leaves it visually clear of the bar without a band
    /// of nothing under it.
    ///
    /// THE CONSTRAINT I DID NOT TOUCH, and the reason this is the only number that moved: the
    /// SURFACE keeps `.padding(.bottom, bottomInset)`. That is the fcvh fix. Shrink the surface to
    /// pull the control down and the dark home-indicator strip comes back on EVERY screen, because
    /// this is the one shared window. Reduce the CONTROL's padding, never the surface's reach.
    private static let bottomGap: CGFloat = 12
    /// How far to lower the control into the inset band. Zero on home-button devices (inset ~0).
    private var controlDrop: CGFloat { max(bottomInset - Self.bottomGap, 0) }
    /// On a home-button device there is no inset to borrow, so the gap has to be real padding instead.
    private var controlFloor: CGFloat { max(Self.bottomGap - bottomInset, 0) }

    /// JAMES, ON THE -17 SCREENSHOT (2026-08-18, this session) · the trash and U-turn tiles were
    /// still FUSED INSIDE the green Plan capsule — kept there by the cockpit ruling's DO-NOT-TOUCH
    /// list "until James says otherwise." He said otherwise, pointing at them: "why would we do
    /// that?" So: NOTHING lives inside the capsule on the hub anymore. The row's circles are THE
    /// ACTS FOR WHAT IS HAPPENING —
    ///   · no stops yet   → where a stop comes from:  [Garage] [Places]        + Add-a-Stop capsule
    ///   · stops on board → what you do with stops:   [+ Add] [↩ Return] [🗑]  + Plan-Route capsule
    /// The + circle also fixes the hole James's screen exposed: once stops existed, Add a Stop had
    /// no surface at all (it hid behind the U-turn tile's double duty). Garage and Places yield in
    /// that state — they live inside the add tray the + opens, which is where sources belong once
    /// building has begun. Tray open → no circles; the tray owns the screen.
    ///
    /// SIZING · three circles beside a capsule cannot all hold 64pt with 26pt air on a 393pt phone —
    /// physics, not taste. ONE size for every hub circle: 56pt with 14pt air (Control Center's own
    /// scale). The NCAP floor arithmetic bends here and I am saying so rather than hiding it; the
    /// FROZEN law (discrete, own object, real air) holds untouched.
    private struct HubCircle: Identifiable {
        let id: String
        let glyph: String
        let label: String
        var destructive = false
        var dot = false
        let act: () -> Void
    }
    private var hubCircles: [HubCircle] {
        guard app.screen == .route, !app.isPlanned, !app.addingStops else { return [] }
        if app.hasStops {
            return [
                HubCircle(id: "add", glyph: "plus", label: "Add a stop") {
                    withAnimation(DS.Motion.raise) { app.addingStops = true; app.focusSearchRequested = true }
                },
                HubCircle(id: "return", glyph: "arrow.uturn.left", label: "Return trip",
                          dot: app.hasReturnLeg) {
                    withAnimation(DS.Motion.raise) { app.addingStops = true; app.focusSearchRequested = true }
                },
                HubCircle(id: "clear", glyph: "trash", label: "Clear all stops", destructive: true) {
                    confirmClear = true
                },
            ]
        }
        return [
            HubCircle(id: "garage", glyph: "door.garage.closed", label: "Garage") { app.go(.garage) },
            HubCircle(id: "places", glyph: "mappin.and.ellipse", label: "Places") {
                app.pageReturn = .route
                app.go(.places)
            },
        ]
    }

    /// One standalone glass act. Discrete by construction: its own shape, its own air, nothing
    /// shared. The destructive act keeps its CLASS distinction (x7mb §6) — a hollow coral SQUARE
    /// among filled discs, readable in a dark cab before the glyph is — but as its OWN object now,
    /// not a tile carved out of someone else's. The return act keeps its truth dot when a return
    /// leg is set: driver-set fact, not decoration.
    private func hubCircleView(_ c: HubCircle) -> some View {
        Button(action: c.act) {
            ZStack(alignment: .bottomTrailing) {
                ZStack {
                    // FROST · "solid red trash → a quiet third circle in the tray; destruction still
                    // belongs to swipe-and-latch." This SUPERSEDES x7mb §6's hollow-coral-square:
                    // a TRAY holds SAME-CLASS circles, each keeping its own edge, and the coral fill
                    // + coral border made the loudest object on the surface out of an act that is not
                    // even the primary way to remove a stop. Every circle now wears the same white
                    // frost veil; the destructive one is distinguished by its GLYPH, not by shouting.
                    Circle().fill(.clear)
                        .glassEffect(.regular.tint(Color.white.opacity(0.10)).interactive(true), in: Circle())
                    Image(systemName: c.glyph)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(c.destructive ? Color.white.opacity(0.62) : .white)
                }
                if c.dot { Circle().fill(DS.Color.truth).frame(width: 8, height: 8).offset(x: -4, y: -4) }
            }
            .frame(width: 56, height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(c.label)
    }

    /// x7mb §5 · the slot's tiles, decided here (the -65 lesson holds: no closures on WindowFace).
    /// Solved face: back only. Unplanned-with-stops: clear-all (destructive, hollow square) and the
    /// U-turn (return trip — opens the SAME add-stop tray, carrying set/unset on the tile itself).
    @State private var confirmClear = false
    // TICKET-20260818T2150-STMP · the build-stamp reveal. Press-and-hold Done in the Garage and the
    // build ID appears at the LEFT of the same bar, Done at the right — same font/size, not a control.
    // Behaviour is Builder's (the ticket left it to me): ~0.7s hold to arm (deliberate, never an
    // accident, never a failed-menu feel), a rigid haptic thump, the stamp reads for ~5s then fades.
    // The string is bundle-derived (BuildStamp.buildToken) beside the authored cut ID.
    @State private var stampShown = false
    @State private var stampGen = 0
    /// Set when a hold just revealed the stamp, so the tap that ends the hold does NOT also fire Done.
    @State private var stampJustHeld = false
    // REVIEW 2026-08-19 · slotTiles is DELETED, finishing the ruling it half-obeyed. James pulled the
    // destructive + U-turn tiles out of the capsule ("nothing else may move back in") — but the
    // planned-state BACK tile stayed inside: a 44pt glass circle fused into the lit capsule, behind a
    // hairline. That is exactly the shape the discrete law kills (glass-in-glass, shared housing,
    // hairline-divided). The back act is now `backCircle` — a standalone circle with air, same class
    // as the hub circles — and the capsule carries ONE act, whole.
    private var showsBackCircle: Bool {
        app.screen == .route && !app.addingStops && app.isPlanned
    }
    private func backCircle() -> some View {
        Button { withAnimation(DS.Motion.raise) { app.unplan() } } label: {
            ZStack {
                Circle().fill(.clear)
                    .glassEffect(.regular.tint(Color.white.opacity(0.10)).interactive(true), in: Circle())
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .bold)).foregroundColor(.white)
            }
            .frame(width: 56, height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back to planning")
    }

    /// The reveal's clock (Builder's call, named for ruling): arm on a ~0.7s hold, thump, read ~5s,
    /// fade. Generation-guarded so a second hold restarts the clock cleanly.
    private func revealStamp() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        withAnimation(.easeInOut(duration: 0.35)) { stampShown = true }
        JRFlightRecorder.log("stamp.reveal", "\(BuildStamp.cutID) / \(BuildStamp.buildToken)")
        stampGen += 1; let gen = stampGen
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            guard gen == stampGen else { return }
            withAnimation(.easeInOut(duration: 0.6)) { stampShown = false }
            stampJustHeld = false
        }
    }

    var body: some View {
        Group {
            if app.screen == .drive {
                EmptyView()
            } else if app.addingStops && app.keyboardUp {
                // TICKET-RECH §2 · THE TWO DONES ARE SEQUENTIAL, NEVER SIMULTANEOUS. While the keyboard
                // is up it wears the Done (the field's return key, same act), so this face is ABSENT —
                // not dimmed, not disabled. It returns to the space the keyboard vacates.
                EmptyView()
            } else if app.cardStopID != nil {
                // PLACE-CARD-C collision rule: while the customer card is up the screen holds ONE
                // question, so this face goes the same way the Done face goes under the keyboard —
                // absent, returning when he answers.
                EmptyView()
            } else if let f = app.windowOverride ?? app.windowFace {
                // COCKPIT Part 1 · DISCRETE, NOTHING FUSED. Garage and Places are two STANDALONE
                // circular glass buttons in the add-a-stop row — their own objects with air around
                // them, never tiles inside the capsule with hairlines (that shape is outlawed).
                // Sizing (Designer's call, drawn on Canvas 4-I): 64pt — the NCAP 10mm floor and the
                // window's own height are the same number, so the circles simply take the row's
                // height; air is 26pt, the 4mm floor. THE BEND, drawn for James to judge by eye:
                // the circles live ONLY on the unplanned hub, where adding stops is the job; on
                // every other screen and once a route is planned the window runs full width exactly
                // as founded. Faces swap inside the same 64pt row, so words never move.
                HStack(spacing: 14) {
                    ForEach(hubCircles) { hubCircleView($0) }
                    if showsBackCircle { backCircle() }
                    JRIButton(
                        f.title,
                        subtitle: f.subtitle,
                        icon: f.icon,
                        kind: .primary,
                        state: f.state,
                        progress: f.progress,
                        size: .hero
                    ) {
                    // TICKET-STMP · a hold that just revealed the stamp must not also navigate. The
                    // long press below is simultaneous (it coexists with the Button's tap rather than
                    // losing to it, which is why a plain .onLongPressGesture on a Button is unreliable);
                    // this consumes the tap that ends that hold, once.
                    if stampJustHeld { stampJustHeld = false; return }
                    f.act()
                }
                    .id(f.title)
                    .transition(.opacity.combined(with: .offset(y: 6)))
                    // THE STAMP REVEAL — Garage only. Left in the same bar as Done, same font and size
                    // (heroLabelSize 16, .heavy), ink on the solid Done capsule. Not a control
                    // (allowsHitTesting false). Shows the CUT ID alone: both cut ID + bundle token do
                    // not fit at Done's size (verified on sim — the token truncated), so per the ticket
                    // the cut ID ships and the bundle-derived build token stays the honest anchor in the
                    // a11y label and the stamp.reveal journal (which logs BOTH). One-word swap to show
                    // the build token instead if James wants the can't-lie one visible.
                    .overlay(alignment: .leading) {
                        if app.screen == .garage, stampShown {
                            Text(BuildStamp.cutID)
                                .font(DS.sans(16, .heavy)).foregroundColor(DS.Color.ink)
                                .lineLimit(1).minimumScaleFactor(0.7)
                                .padding(.leading, 20).padding(.trailing, 96)
                                .transition(.opacity)
                                .allowsHitTesting(false)
                                .accessibilityLabel("Build \(BuildStamp.cutID), bundle \(BuildStamp.buildToken)")
                        }
                    }
                    .simultaneousGesture(
                        LongPressGesture(minimumDuration: 0.7).onEnded { _ in
                            guard app.screen == .garage else { return }
                            stampJustHeld = true
                            revealStamp()
                        }
                    )
                }
                // JRI GPT V3: the button is the glass. There is deliberately no parent
                // bottom tray, no faux-glass console, and no gradient/card behind it.
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 8)
            }
        }
        .confirmationDialog("Clear all stops?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Clear all stops", role: .destructive) {
                withAnimation(DS.Motion.settle) { app.clearAllStops() }
            }
            Button("Keep my stops", role: .cancel) {}
        } message: {
            Text("Removes every stop and turns off tuned capabilities. RouteFuel stays spent.")
        }
        .frame(maxWidth: .infinity)
        .opacity(app.sheet == nil && app.dayModal == nil ? 1 : 0)
        .allowsHitTesting(app.sheet == nil && app.dayModal == nil)
        .animation(.easeOut(duration: 0.22), value: app.sheet == nil && app.dayModal == nil)
        .animation(DS.Motion.raise, value: app.screen)
        .animation(DS.Motion.settle, value: app.windowFace?.title)
    }

    // MARK: life two — the companion (orb left, words right, acts below)

    private var stop: Stop { app.currentStop ?? app.stops.first ?? Stop.none }
    private var earDown: Bool { app.earState != .ok }
    private var offering: Bool { stop.sensedArrivalAt != nil && stop.arrivedAt == nil }
    private var arrived: Bool { stop.isArrived }

    private var companion: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                orbZone.frame(width: 112, height: 112)
                // The whole right side is text — the one place words live. NO greedy frames in here:
                // sim screenshot 89E02A71 caught `maxHeight: .infinity` making the window eat the
                // whole screen — and the leftover area went wider-than-tall, so the LANDSCAPE cockpit
                // rendered in portrait. An inset's content must hug; the height law lives on the
                // companion, not on its children.
                // THE EAR'S FAILURE FACES (Builder -42 review). When the ear is down, the surface
                // says so honestly: the presence dot yields to a slashed mic in UNKNOWN (a capability
                // fact, never amber — attention stays caution-only), and the sticky line names what
                // happened and what still works. A live offer still outranks it — the ear being down
                // never hides the one press that matters. Distinctness rides glyph + words, not color.
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if earDown && !offering {
                        Image(systemName: "mic.slash.fill").font(.system(size: 10, weight: .bold))
                            .foregroundColor(DS.Color.unknown).offset(y: -1)
                    } else {
                        Circle().fill(DS.Color.voice.opacity(app.presence == .idle && !offering ? 0.4 : 1))
                            .frame(width: 4, height: 4).offset(y: -3)
                    }
                    Text(offering ? app.offerLine(stop) : (app.earState.line ?? app.jrLine))
                        .font(DS.sans(16.5, .semibold))
                        .foregroundColor(earDown && !offering ? DS.Color.unknown : DS.Color.voice)
                        .lineLimit(3).minimumScaleFactor(0.8)
                        .fixedSize(horizontal: false, vertical: true)
                        .id(offering ? "offer" : (app.earState.line ?? app.jrLine))
                        .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 7)), removal: .opacity))
                }
                .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
                .padding(.top, 6)
                .contentShape(Rectangle())
                // WIRE: tap → Ask J.R. — and ONLY when nothing is offered (hands-free law: a tap may
                // acknowledge or accept; it may never race the one press that commits).
                .onTapGesture { if !offering { app.advanceVoice() } }
            }
            // -55 · J.R. GIVEN REAL PHYSICAL PRESENCE (ORDER m5tp, composition item 6). The reference's
            // emotional centre is a large luminous orb in a framed, lit block — and this is the ONE place
            // Amendment 1 protects `voice`, so the drama relocates here at full strength and legitimately.
            // The orb stays in THE WINDOW rather than being duplicated onto the arrival screen: two orbs
            // would be two voices, which is the exact defect the one-window architecture exists to stop.
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(DS.Color.voice.opacity(0.05)))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(DS.Color.voice.opacity(0.28), lineWidth: 1))
            .animation(.easeOut(duration: 0.34), value: app.jrLine)
            actStrip
        }
        // -55 · p2wn: bottom band removed here too (was 10pt) — same one-gap rule as the CTA path.
        .padding(.horizontal, 14).padding(.top, 12)
    }

    /// The orb: quiet furniture at idle, lit with the line when speaking, THE press when offering, and
    /// globed-up only when the condition table says so (emotion law — real state, truthfully rendered).
    private var orbZone: some View {
        ZStack {
            if offering {
                // §6.7 (ORDER q4mz, re-diagnosed by CORRECTION r7bv §3) — THE LABEL WAS PAST TENSE.
                //
                // r7bv's diagnosis is better than the order's and it is the one I built to. The orb
                // IS the control and always was; nothing was unwired. But "ARRIVED" + a checkmark is
                // how every other surface in this app renders a state that is already TRUE, so the
                // driver read it as a status badge the system had set — then went looking for the
                // control that answers "Stopped here. Start the clock?", and the only thing that
                // could answer it was the thing he had already filed as a label.
                //
                // The fix is copy and affordance, not plumbing. The press now reads as an act HE is
                // taking, present tense, matched to the question beside it (Model.swift:388). The
                // glyph is a tap, not a check: a checkmark on an unpressed control is a receipt for
                // something that has not happened.
                //
                // LAW, stated so it is not lost again: "ARRIVED" may only ever render on a state
                // that is already true. This is my own line from JRWindow.swift's header —
                // "the orb looks like a button exactly when it is one" — and here it looked like a
                // receipt.
                OrbControl(presence: .offering, label: "I'M HERE", glyph: "hand.tap.fill") {
                    app.confirmArrival(stop.id)
                }
            } else {
                // The mockup's presence, honestly rendered: a lit sphere, not a thin ring — bloom
                // behind the trace, a double containment ring, all of it breathing with the state.
                ZStack {
                    RadialGradient(colors: [DS.Color.voice.opacity(0.20 + 0.18 * app.presence.glow), .clear],
                                   center: .center, startRadius: 4, endRadius: 52)
                    Circle().stroke(DS.Color.voice.opacity(0.30 + 0.35 * app.presence.glow), lineWidth: 1.2).padding(2)
                    Circle().stroke(DS.Color.voice.opacity(0.10 + 0.15 * app.presence.glow), lineWidth: 1).padding(8)
                    LissajousTrace(presence: app.presence).padding(13)
                        // An ear that is down does not pretend to listen: the trace stills and dims.
                        .opacity(earDown ? 0.35 : 1)
                }
                // THE WAKE WORD, finally taught on screen (-37 made the caption accessibility-only
                // and took the teaching with it). Renders only when saying it would WORK: ear ok,
                // nothing offered, J.R. idle.
                .overlay(alignment: .bottom) {
                    if !earDown && !offering && app.presence == .idle {
                        Text("SAY \u{201C}J-R-I\u{201D}")
                            .font(DS.mono(7.5, .heavy)).tracking(1.1)
                            .foregroundColor(DS.Color.voice.opacity(0.75))
                            .padding(.bottom, 5)
                    }
                }
            }
        }
        // WIRE: urgent ← the condition table ONLY (`attention`/`critical` states). Deterministic.
        .scaleEffect(app.urgentCondition ? 1.16 : 1)
        .shadow(color: DS.Color.voice.opacity(app.urgentCondition ? 0.55 : 0), radius: 12)
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: app.urgentCondition)
    }

    /// The driver's own acts, absorbed from the old Drive bottom bar (doctrine §6). The orb never
    /// yields: while it offers, no committing act renders here — one path to any commitment.
    @ViewBuilder private var actStrip: some View {
        HStack(spacing: 10) {
            // -55 · ONE QUIET CONTROL, not two competing ones (ORDER m5tp, composition item 7). The
            // reference's discipline is a single deliberately quiet back control; the back tap is now
            // chrome-quiet (`unknown`, no fill) so the driver's own act is the only prominent thing on
            // the row. 60pt target NOT reduced to buy the quiet.
            actButton(icon: "chevron.left", label: "Route", quiet: true) { app.leaveDrive() }
                .frame(maxHeight: 60)
            if arrived {
                finishHold.frame(height: 60)
            } else if !offering {
                actButton(icon: "mappin.and.ellipse", label: "I'm here", full: true) {
                    app.askConfirm(title: "Are you here?",
                                   body: "We haven't sensed you here. Only you can say you are.",
                                   label: "I'm here", cancelLabel: "Not yet", glyph: "mappin.and.ellipse",
                                   destructive: false) { app.confirmArrival(stop.id) }
                }
            } else {
                Spacer(minLength: 0)
            }
        }
    }

    private func actButton(icon: String, label: String, full: Bool = false, quiet: Bool = false,
                           _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            HStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 15, weight: .semibold))
                Text(label).font(DS.sans(15.5, .bold))
            }
            .foregroundColor(quiet ? DS.Color.unknown : DS.Color.ink)
            .frame(maxWidth: full ? .infinity : nil, minHeight: 60)
            .padding(.horizontal, full ? 0 : (quiet ? 16 : 22))
            // ORDER-20260817-liquid-glass · the committing act rides REAL glass now, same tint law as
            // JRIButton's `.solid` face (data fill, ink text) — not the flat fillSubtle slab this used
            // to be. The quiet back control stays exactly as m5tp ruled it: no fill, no glass, chrome
            // text only — that distinction is deliberate and untouched.
            .background {
                if !quiet { GlassPane(shape: RoundedRectangle(cornerRadius: 16, style: .continuous), tint: 0.02) }
            }
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(quiet ? DS.Color.stroke : Color.clear, lineWidth: 1).opacity(quiet ? 0.55 : 0))
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    // C5 · the 3-second hold survives inside the window — the fill IS the timer, letting go abandons.
    // WIRE: hold complete → complete(stop) — closes the stop, advances the run [visit record]
    // ORDER-20260817-liquid-glass \u00b7 hold-to-confirm rides the same construction as the gallery's
    // `.isHold` face: real glass base (GlassPane, not a flat fillSubtle card), the fill itself IS the
    // timer in `truth`, ink text \u2014 no new local button treatment, same tint law as JRIButton.
    private var finishHold: some View {
        ZStack {
            GlassPane(shape: RoundedRectangle(cornerRadius: 16, style: .continuous), tint: 0.24)
            GeometryReader { g in
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(DS.Color.truth.opacity(0.65))
                    .frame(width: g.size.width * holdProgress)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            HStack(spacing: 8) {
                Image(systemName: "flag.checkered").font(.system(size: 15, weight: .semibold))
                Text("Finish stop").font(DS.sans(15.5, .bold))
                Text("HOLD").font(DS.mono(9, .heavy)).tracking(1.3)
                    .foregroundColor(DS.Color.unknown).opacity(holdProgress > 0 ? 0 : 1)
            }
            .foregroundColor(DS.Color.ink)
        }
        .frame(maxWidth: .infinity, minHeight: 60)
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(DS.Color.truth.opacity(0.5), lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onLongPressGesture(minimumDuration: 3, maximumDistance: 40, pressing: { pressing in
            if pressing {
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                withAnimation(.linear(duration: 3)) { holdProgress = 1 }
            } else {
                withAnimation(.easeOut(duration: 0.2)) { holdProgress = 0 }
            }
        }, perform: {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            holdProgress = 0
            app.complete(stop.id)
        })
        .accessibilityLabel("Finish this stop. Hold three seconds.")
    }
}

// MARK: - the face table (life one)

extension AppModel {
    /// THE ONE NEXT ACT, per screen and phase. Deterministic — the window is an engine's face, and this
    /// is the engine. Screens with view-local state (vehicle setup) publish `windowOverride` instead.
    var windowFace: WindowFace? {
        switch screen {
        case .splash: return nil
        case .teaser:
            // TICKET-20260818-FILL Part 2 · COLD BOOT ARRIVES FULL GREEN. Nothing on this screen is
            // being asked of the driver and nothing blocks the act — it is ready by default, so the
            // first face of the journey is a live green light, not dormant glass. (`.ready`, the same
            // token at the same strength as every other earned green — no special cold-boot paint.)
            return WindowFace(title: "See My Real Numbers", icon: "chevron.right", state: .ready, buttonSize: .hero) { self.go(.disclaimer) }
        case .disclaimer:
            // TICKET-20260818-FILL Part 1 · the two-ack gate is the two-card shape named in the
            // amendment: dormant at zero, half-filled green at one, FULL live green at both. The
            // amber `.blocked` face is retired FROM THIS GATE ONLY — the pod construction and the
            // route blockers that use it are untouched. Words unchanged; the act guard unchanged.
            return WindowFace(title: discDone ? "Got It" : "Tap Both",
                              subtitle: discDone ? nil : "\(disc.count) of 2 answered",
                              icon: "chevron.right",
                              state: discDone ? .ready : .dull,
                              progress: discDone ? nil : Double(disc.count) / 2.0) { if self.discDone { self.go(.permissions) } }
        case .permissions:
            return nil                                     // p1x2 — published by the screen (gate counts answers)
        case .vehicleSetup:
            return nil                                     // published by the screen (local pick state)
        case .route:
            if addingStops {
                // ORDER q4mz §3.1 — THE ONE BUTTON. One object, one position, one geometry, for the
                // whole life of the app; only the LABEL changes. The words on this face are
                // "Done adding stops", ALWAYS — at zero stops as well.
                //
                // THIS OVERRULES ea3c, WHICH WAS MINE. ea3c degraded the face to "Close / No stops yet"
                // on the reasoning that a finish face must be proportional to what the task produced.
                // James ruled the words constant and the order names ea3c by tag. I am not re-litigating
                // it and I have not softened it into a collapse-on-empty.
                //
                // What I KEPT of ea3c, because the order left the treatment to me (§3.1: "keep the
                // green/checkmark treatment honest if you like — that part is yours"): at zero stops the
                // face stays plain and earns no checkmark. Green and a check still mean something was
                // produced. The WORDS are constant; the CELEBRATION is not.
                // RULING m3xk §2 — ONE ELEMENT, CONTINUOUS IDENTITY. Anchor's two caps caught this face
                // rendering as a different object from the one beside it: filled cream pill with a
                // subtitle and a plus on the hub, then no fill, no subtitle and an empty glyph with the
                // tray open. Same slot, same job, two objects. Ruled wrong, and correctly.
                //
                // THIS COSTS THE LAST OF ea3c, WHICH WAS MINE, AND I AM SAYING SO RATHER THAN LETTING IT
                // LOOK LIKE AN OVERSIGHT. -59 kept one remnant: at zero stops the face stayed `.plain`
                // so green would not decorate an empty act. §2c ends that — TREATMENT IS CONSTANT. The
                // filled pill is the pill on every screen, this one included. A control the driver has
                // to re-find is worth less than a finish face that is proportional.
                //
                // `.solid` is the right constant, not `.ready`: solid-neutral is the data fill with ink
                // text (-47/F6), confident and mode-safe, and it is NOT green. Green stays earned — it
                // still means the driver set or lived something. So the object never changes character,
                // and the one thing green means is not spent on closing a tray.
                //
                // §2d — THE SUBTITLE ROW IS STRUCTURAL. It renders in every state, so the object's height
                // never collapses. At zero stops it says what is true rather than going blank.
                //
                // GLYPH PRESENCE IS CONSTANT; GLYPH IDENTITY IS NOT. §2c binds presence. A checkmark on a
                // face closing an empty tray is exactly the lie ea3c was guarding against, so the mark is
                // a collapse chevron when nothing was added and a check when something was. The circle is
                // never empty again.
                // JAMES 2026-08-18 (4:34 screenshot) · THE WINDOW SPEAKS IN GLYPHS AND SINGLE WORDS.
                // "Done Adding Stops / Nothing added yet" truncated on device — a driver was handed a
                // cut-off sentence. This face is now ONE WORD plus the glyph; the subtitle is a DATUM
                // (a count), never a sentence, and renders only when there is something to count.
                // This SUPERSEDES q4mz §3.1's constant "Done adding stops" wording by James's own
                // newer word. Kept from q4mz/m3xk: one object, constant treatment, glyph presence.
                return WindowFace(title: "Done",
                                  subtitle: hasStops ? (stopCount == 1 ? "1 stop" : "\(stopCount) stops") : nil,
                                  icon: hasStops ? "checkmark" : "chevron.down",
                                  // -53 · wf1a fix: at zero stops this is an EXIT, not a commit — it must
                                  // stay tappable. `.plain` renders exactly as plain/unearned as `.dull`
                                  // (no green, no check) but is not disabled. A driver who opens the sheet
                                  // and adds nothing can always leave. `.ready` still earns the green check.
                                  // m3xk §2c: one treatment, both states. `.plain` is retired from this
                                  // face — it was the tonal inversion Anchor read as a different control.
                                  // wf1a still holds by construction: `.solid` is not in the disabled
                                  // predicate, so the exit stays tappable at zero stops.
                                  state: .solid) { withAnimation(DS.Motion.raise) { self.commitPicks(); self.addingStops = false; self.stopDraft = "" } }
            }
            guard let f = face else {
                // m3xk §2 — the same object as the face above it: `.solid`, subtitle present, glyph
                // present. Stated explicitly rather than left to the default, so a future edit to the
                // default cannot silently break the continuity this ruling exists to protect.
                // COCKPIT Part 1 / WALK Part 3 · THE COPY COLLAPSES. "Quick-picks, your places, or
                // the web" is deleted — the two places a stop can come from ARE the two circles
                // sitting beside this face now. The row says ADD A STOP and nothing else.
                return WindowFace(title: "Add a Stop",
                                  icon: "plus", state: .solid) { withAnimation(DS.Motion.raise) { self.addingStops = true; self.focusSearchRequested = true } }
            }
            return WindowFace(title: f.windowTitle, subtitle: f.windowSubtitle(self), icon: f.windowIcon,
                              state: f.windowState) { self.everythingTap() }
        case .garage:
            // ea3c scope note: Garage/pages "Done" is a plain exit from a browse surface, not a task
            // finish — it never claimed production, so it renders solid-neutral, not truth-green, and
            // keeps no checkmark it didn't earn. (JRIButton .solid is the neutral fill; .ready is the
            // go-green. These were already .solid — the glyph was the lie. Removed. -47 made the
            // neutral claim TRUE in JRIButton: .solid no longer borrows truth-green.)
            return WindowFace(title: "Done") { self.goRoute() }
        case .routes, .places, .pay, .reminders:
            return WindowFace(title: "Done") { self.go(self.pageReturn) }
        case .sampler:
            return WindowFace(title: "Done") { self.go(.garage) }   // -51 dev harness exit
        case .drive, .cockpit:
            return nil                                     // life two — the companion
        }
    }
}

extension RouteFace {
    var windowTitle: String {
        switch self {
        case .ready:          return "Plan Route"
        case .blocked(let b): return b.title
        // JAMES (4:34) · glyphs and single words. The spinner carries "working"; one word names it.
        case .working:        return "Routing"
        case .planned:        return "Start Drive"
        }
    }
    /// True only on the solved face. Used to decide whether the window's slot splits (w2np ITEM 2).
    var isPlanned: Bool { if case .planned = self { return true }; return false }

    func windowSubtitle(_ app: AppModel) -> String? {
        switch self {
        // JAMES (4:34) · the subtitle is a DATUM or it is nothing. "All systems go" was the green
        // light said again in a sentence — deleted. Blocked lines stay: a blocker must name its
        // demand (they are Model copy; shortening them is Anchor's, flagged in the cut README).
        case .ready:          return nil
        case .blocked(let b): return b.line
        case .working:        return nil    // -47 · F3: one phrasing per state — the ribbon carries the detail
        // x7mb §4 — DONE BY lives HERE now. The hero is deleted, so KILL 3's "one number, one place"
        // still holds: this subtitle is the number's ONE place, on the element the driver is already
        // reaching for. "Home by" only when a return trip is actually set — with no return leg the
        // route ends at the last stop and "home" would be a lie. Wording flagged as ruled-thin in the
        // README (x7mb §4 UNRULED).
        case .planned:        return "\(app.hasReturnLeg ? "Home by" : "Done by") \(app.finishAnchor.time ?? "—")"
        }
    }
    var windowIcon: String? {
        switch self {
        case .ready:   return "checkmark.circle.fill"
        case .blocked: return "exclamationmark.triangle.fill"
        case .working: return nil
        case .planned: return "location.north.fill"
        }
    }
    var windowState: JRIPrimaryState {
        switch self {
        case .ready, .planned: return .ready
        case .blocked:         return .blocked
        case .working:        return .working
        }
    }
}
