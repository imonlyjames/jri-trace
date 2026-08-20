//
//  JRWindow.swift
//  JRI Skin — the J.R. window (portrait Drive)
//
//  J.R. is stuck behind glass, communicating out. This is the intelligence layer made visible, and it is
//  deliberately a different SPECIES of object from everything else in the app: every other surface here
//  is a flat glass panel floating on the background. This one is hardware. It has a housing, a recessed
//  screen, a curve that catches light, and an image that is being generated rather than laid out.
//
//  Left — presence, not a face. A Lissajous trace: two sine waves plotted against each other, which is
//  what an actual CRT in X-Y mode draws. It is a real instrument artifact rather than an assistant
//  avatar, and it earns its place by carrying state honestly — the FIGURE changes shape when J.R. does
//  something, so you can read idle / listening / speaking from across the cab without reading a word.
//
//  Right — words, as a teleprompter. One or two lines, present tense, then gone. Lines lift in out of
//  a soft blur rather than typing on: typing is the obvious CRT move and reads older than J.R. is.
//
//  Colour: VOICE (#6FA8DC) anchors it, and this is the ONE surface where voice gets to be big. Amber
//  keeps its single meaning and does not appear. No purple.
//
//  TWO JOBS, NEVER THE SAME GESTURE (ARCH-20260813T234505-f1c8). The orb narrates AND is the press
//  surface, which is a lot of meaning on one element — so the two are separated by STATE and dressed
//  differently, never overlapped:
//    · no offer  — the orb is NOT a control. Flat trace, no bezel, no ring, no shadow, no label. The
//                  whole tube is the Ask-J.R. tap target, and the orb is just the thing that lives in it.
//    · offer live — the orb grows a bezel, a lit ring, a cast shadow and a WORD naming the act. It
//                  becomes the only hit target in the tube: the words go inert and Ask J.R. is
//                  unreachable until the driver answers. One decision at a time.
//  So "does pressing it confirm or open J.R.?" has one answer at any instant, and the orb looks like a
//  button exactly when it is one.
//
//  EVERYTHING GLASS still governs: scanlines sit at 5% and never cross the text at full strength, the
//  vignette pulls in from the corners only, and the roll band is dim enough to read as refresh rather
//  than as flicker. If any of it costs a word, the effect loses.
//

import SwiftUI

/// ONE OFFER AT A TIME. The orb may propose anything and commit nothing: this carries the words and
/// the act, and the driver's press is the only path between them (ARCH-20260813T234505-f1c8).
struct JROffer {
    var label: String
    var glyph: String
    var action: () -> Void
}

enum JRPresence {
    // .thinking (ORDER-MIND SURFACE 2, Designer's call "B, the gather") — the beat where Apple
    // Intelligence composes on the Ask J.R. path and the words are not formed yet. A contained,
    // unhurried figure that reads as a DIFFERENT beat from speaking, not a busier one. The breath
    // (slow ~4s amplitude oscillation) is an ELEVATION held back: it would touch shared LissajousTrace
    // timing, and the packet says the static 3:2 is already a legal distinct read — so it ships static.
    // The ASSIGNMENT of .thinking rides the Ask J.R. mind lane (§5), not yet wired (V18 did the
    // proactive moment only); flow when it lands: listening → thinking → speaking, failing silently.
    case idle, listening, speaking, thinking, offering

    /// The Lissajous frequency pair. Idle is a slow, near-circular wander; listening tightens to a
    /// held ellipse; speaking opens into a complex figure that visibly works.
    var ratio: (Double, Double) {
        switch self {
        case .idle:      return (2, 3)
        case .listening: return (1, 1)
        case .speaking:  return (3, 4)
        case .thinking:  return (3, 2)   // contained — unlike speaking's open 3:4
        // Offering holds a taut, insistent figure — urgency carried by MOTION, never by colour.
        case .offering:  return (5, 4)
        }
    }
    var speed: Double {
        switch self {
        case .idle: return 0.28
        case .listening: return 0.5
        case .speaking: return 1.15
        case .thinking: return 0.7       // unhurried; composing, not racing
        case .offering: return 0.85
        }
    }
    var amplitude: Double {
        switch self {
        case .idle: return 0.62
        case .listening: return 0.74
        case .speaking: return 0.9
        case .thinking: return 0.70      // never fills the tube the way speaking does
        case .offering: return 0.82
        }
    }
    var glow: Double {
        switch self {
        case .idle: return 0.35
        case .listening: return 0.6
        case .speaking: return 1.0
        case .thinking: return 0.7       // engaged, below speaking's 1.0 — the mouth is not open
        case .offering: return 1.0
        }
    }
    /// ACCESSIBILITY ONLY since the cut-words directive — VoiceOver has no trace to read, so the state
    /// still has to be sayable. It renders nowhere on screen.
    var caption: String {
        switch self {
        case .idle: return "STANDING BY"
        case .listening: return "LISTENING"
        case .speaking: return "SPEAKING"
        case .thinking: return "THINKING"
        case .offering: return "WAITING ON YOU"
        }
    }
}

// MARK: - the orb as a control, standalone (THE WINDOW's companion uses this directly)
//
// Same physics as the in-tube orb button: raised bezel, cast shadow, a rim highlight that dies on
// press, the trace still running inside. THE PRESS IS THE ONLY PATH TO ACTION.

struct OrbControl: View {
    var presence: JRPresence
    var label: String
    var glyph: String
    var act: () -> Void
    @State private var pressed = false

    var body: some View {
        GeometryReader { g in
            let d = min(g.size.width, g.size.height) - 6
            Button {
                UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                act()
            } label: {
                ZStack {
                    Circle().fill(DS.Color.voice.opacity(0.10)).frame(width: d + 10, height: d + 10)
                        .blur(radius: 6).opacity(pressed ? 0.3 : 1)
                    Circle()
                        .fill(LinearGradient(colors: [DS.Color.voice.opacity(pressed ? 0.30 : 0.46),
                                                      DS.Color.voice.opacity(pressed ? 0.10 : 0.16)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay(Circle().stroke(DS.Color.voice.opacity(pressed ? 0.5 : 0.9), lineWidth: 1.5))
                        .overlay(
                            Circle().trim(from: 0.55, to: 0.95)
                                .stroke(Color.white.opacity(pressed ? 0.05 : 0.30), lineWidth: 1.5)
                                .rotationEffect(.degrees(180))
                        )
                        .frame(width: d, height: d)
                    LissajousTrace(presence: presence).frame(width: d * 0.62, height: d * 0.62).opacity(0.9)
                    VStack(spacing: 2) {
                        Spacer(minLength: 0)
                        Image(systemName: glyph).font(.system(size: d * 0.20, weight: .bold))
                        Text(label).font(DS.mono(7.5, .heavy)).tracking(0.9)
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .foregroundColor(DS.Color.data)
                    .frame(width: d * 0.8, height: d * 0.78)
                }
                .scaleEffect(pressed ? 0.94 : 1)
                .shadow(color: .black.opacity(pressed ? 0.15 : 0.55), radius: pressed ? 3 : 10, y: pressed ? 1 : 5)
                .frame(width: g.size.width, height: g.size.height)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .simultaneousGesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in if !pressed { withAnimation(.easeOut(duration: 0.09)) { pressed = true } } }
                .onEnded { _ in withAnimation(.easeOut(duration: 0.16)) { pressed = false } })
            .accessibilityLabel(label)
        }
    }
}

struct JRWindow: View {
    var presence: JRPresence
    var line: String
    /// When an offer is live the ORB ITSELF becomes the confirm button — no separate button, no extra
    /// real estate. Nil = narration only.
    var offer: JROffer? = nil
    var onTap: () -> Void
    @State private var pressed = false

    var body: some View {
        // 19:6 — a widescreen tube. The ratio is doing real work: it is the only element in the app
        // that is wider than anything else is tall, which is most of why it reads as a screen.
        GeometryReader { g in
            let h = g.size.height
            HStack(spacing: 0) {
                if let o = offer { orbButton(side: h, offer: o) } else { eye(side: h) }
                prompter
            }
            .padding(7)
            .background(screen(h: h))
            .overlay(glassArtifacts(h: h))
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .padding(6)
            .background(housing)
        }
        // Offering opens the tube taller so the orb clears the 60pt driver-control floor with margin —
        // it is the primary control on the screen when it is live.
        .aspectRatio(offer == nil ? 19.0 / 6.0 : 19.0 / 7.4, contentMode: .fit)
        .contentShape(Rectangle())
        // WIRE: tap → Ask J.R., and ONLY when nothing is being offered. With an offer live this
        // recognizer is not installed at all, so there is no gesture to lose a race with the orb's:
        // a stray tap on the words does nothing rather than doing the other thing.
        .onTapGesture { if offer == nil { onTap() } }
        .allowsHitTesting(true)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(offer.map { "J.R. — \(line). \($0.label). Double tap to confirm." }
                            ?? "J.R. — \(presence.caption). \(line)")
    }

    // MARK: - the orb AS the button (ARCH-20260813T234505-f1c8)
    //
    // Physical, old-style depress: a raised bezel, a cast shadow, a highlight that dies on press, and
    // the whole disc sinking into the housing. The trace keeps running inside it — this is the same
    // orb, morphed, not a button that replaced it. THE PRESS IS THE ONLY PATH TO ACTION: the orb can
    // offer everything and commit nothing.
    private func orbButton(side: CGFloat, offer o: JROffer) -> some View {
        let d = side - 8
        return Button {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            o.action()
        } label: {
            ZStack {
                Circle().fill(DS.Color.voice.opacity(0.10)).frame(width: d + 10, height: d + 10)
                    .blur(radius: 6).opacity(pressed ? 0.3 : 1)
                Circle()
                    .fill(LinearGradient(colors: [DS.Color.voice.opacity(pressed ? 0.30 : 0.46),
                                                  DS.Color.voice.opacity(pressed ? 0.10 : 0.16)],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay(Circle().stroke(DS.Color.voice.opacity(pressed ? 0.5 : 0.9), lineWidth: 1.5))
                    // The rim highlight is the light source; on press it dies, which is what sells depth.
                    .overlay(
                        Circle().trim(from: 0.55, to: 0.95)
                            .stroke(Color.white.opacity(pressed ? 0.05 : 0.30), lineWidth: 1.5)
                            .rotationEffect(.degrees(180))
                    )
                    .frame(width: d, height: d)
                LissajousTrace(presence: presence).frame(width: d * 0.62, height: d * 0.62).opacity(0.9)
                VStack(spacing: 2) {
                    Spacer(minLength: 0)
                    Image(systemName: o.glyph).font(.system(size: d * 0.20, weight: .bold))
                    Text(o.label).font(DS.mono(7.5, .heavy)).tracking(0.9)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                .foregroundColor(DS.Color.data)
                .frame(width: d * 0.8, height: d * 0.78)
            }
            .scaleEffect(pressed ? 0.94 : 1)
            .shadow(color: .black.opacity(pressed ? 0.15 : 0.55), radius: pressed ? 3 : 10, y: pressed ? 1 : 5)
            .frame(width: side, height: side)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in if !pressed { withAnimation(.easeOut(duration: 0.09)) { pressed = true } } }
            .onEnded { _ in withAnimation(.easeOut(duration: 0.16)) { pressed = false } })
        .accessibilityLabel(o.label)
    }

    // MARK: - the housing (this is hardware, not a card)

    private var housing: some View {
        RoundedRectangle(cornerRadius: 19, style: .continuous)
            .fill(
                LinearGradient(colors: [DS.Color.surface2, DS.Color.surfaceDeep],
                               startPoint: .top, endPoint: .bottom)
            )
            .overlay(
                // A single light source above, catching the top edge of the case.
                RoundedRectangle(cornerRadius: 19, style: .continuous)
                    .stroke(
                        LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0.02), .black.opacity(0.4)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.6), radius: 14, y: 6)
    }

    // MARK: - the screen surface

    private func screen(h: CGFloat) -> some View {
        ZStack {
            DS.Color.surfaceDeep
            // The tube's own glow, brighter behind the trace and falling off across the glass.
            RadialGradient(colors: [DS.Color.voice.opacity(0.16 * presence.glow), .clear],
                           center: UnitPoint(x: 0.13, y: 0.5), startRadius: 2, endRadius: h * 1.5)
        }
    }

    private func glassArtifacts(h: CGFloat) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            ZStack {
                // Scanlines — 5%, fixed. Legibility law: they never darken a glyph enough to matter.
                Canvas { ctx, size in
                    var y: CGFloat = 0
                    while y < size.height {
                        ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)),
                                 with: .color(.black.opacity(0.05)))
                        y += 3
                    }
                }
                // Refresh roll — one soft band drifting down the tube. Dim on purpose: this should read
                // as a screen being a screen, never as a fault.
                GeometryReader { gg in
                    let period = 7.0
                    let p = (t.truncatingRemainder(dividingBy: period)) / period
                    LinearGradient(colors: [.clear, .white.opacity(0.045), .clear],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: gg.size.height * 0.5)
                        .offset(y: gg.size.height * (p * 1.6 - 0.4))
                }
                // Corner vignette — the curve of the glass, implied rather than warped.
                RadialGradient(colors: [.clear, .black.opacity(0.55)],
                               center: .center, startRadius: h * 0.35, endRadius: h * 1.25)
                // The specular streak across the top of the tube.
                LinearGradient(colors: [.white.opacity(0.07), .clear],
                               startPoint: .top, endPoint: .center)
            }
            .allowsHitTesting(false)
        }
    }

    // MARK: - left: the trace

    private func eye(side: CGFloat) -> some View {
        ZStack {
            // Containment ring — breathes at idle, holds when he's working.
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                let breathe = 0.5 + 0.5 * sin(t * (presence == .idle ? 0.9 : 2.2))
                Circle()
                    .stroke(DS.Color.voice.opacity(0.16 + 0.22 * breathe * presence.glow), lineWidth: 1)
                    .padding(3)
            }
            LissajousTrace(presence: presence)
                .padding(side * 0.16)
        }
        .frame(width: side, height: side)
    }

    // MARK: - right: the prompter

    // CUT THE WORDS (ARCH-20260813T235900-cut1). The STANDING BY / LISTENING / SPEAKING caption is
    // DELETED. It restated in words what the trace was built to carry without them — "you can read
    // idle / listening / speaking from across the cab without reading a word" was this component's
    // own premise, and the caption was the component arguing with itself. The state dot survives as
    // the icon form of the same signal.
    private var prompter: some View {
        VStack(alignment: .leading, spacing: 5) {
            // Teleprompter: present tense, one or two lines, then gone. The id() forces a fresh view per
            // line so each one lifts in rather than the text mutating in place.
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Circle().fill(DS.Color.voice.opacity(presence == .idle ? 0.4 : 1))
                    .frame(width: 4, height: 4).offset(y: -4)
                Text(line)
                    .font(DS.sans(16.5, .semibold))
                    .foregroundColor(DS.Color.voice)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
                    .id(line)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .offset(y: 7)),
                        removal: .opacity
                    ))
                Caret()
            }
            .animation(.easeOut(duration: 0.34), value: line)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 12).padding(.trailing, 10).padding(.top, 10)
    }
}

// MARK: - the trace itself
//
// A Lissajous figure with a comet tail: 140 samples across a moving window, opacity ramping toward the
// head, and a bright point where the beam is right now. Drawn per frame in a Canvas — this is the one
// thing in the app that is generated rather than laid out, which is the point.

struct LissajousTrace: View {
    let presence: JRPresence

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate * presence.speed
            Canvas { ctx, size in
                let (a, b) = presence.ratio
                let amp = presence.amplitude
                let cx = size.width / 2, cy = size.height / 2
                let rx = size.width / 2 * amp, ry = size.height / 2 * amp
                let samples = 140
                let window = 2.6                       // radians of curve visible behind the head
                let phase = t * 0.55

                func point(_ u: Double) -> CGPoint {
                    CGPoint(x: cx + rx * sin(a * u + phase),
                            y: cy + ry * sin(b * u))
                }

                var prev = point(t - window)
                for i in 1...samples {
                    let f = Double(i) / Double(samples)          // 0 = tail, 1 = head
                    let u = t - window + window * f
                    let p = point(u)
                    var seg = Path()
                    seg.move(to: prev); seg.addLine(to: p)
                    let o = pow(f, 2.2) * (0.35 + 0.65 * presence.glow)
                    ctx.stroke(seg, with: .color(DS.Color.voice.opacity(o)),
                               style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    prev = p
                }
                // The beam head — the brightest point on the whole window.
                let head = point(t)
                ctx.fill(Path(ellipseIn: CGRect(x: head.x - 2.6, y: head.y - 2.6, width: 5.2, height: 5.2)),
                         with: .color(.white.opacity(0.9)))
                ctx.fill(Path(ellipseIn: CGRect(x: head.x - 6, y: head.y - 6, width: 12, height: 12)),
                         with: .color(DS.Color.voice.opacity(0.22 * presence.glow)))
            }
        }
    }
}

private struct Caret: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 6.0, paused: false)) { tl in
            let on = Int(tl.date.timeIntervalSinceReferenceDate * 1.6) % 2 == 0
            RoundedRectangle(cornerRadius: 1)
                .fill(DS.Color.voice.opacity(on ? 0.85 : 0.12))
                .frame(width: 7, height: 2)
                .offset(y: -2)
        }
    }
}
