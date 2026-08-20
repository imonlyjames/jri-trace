//
//  Onboarding.swift
//  JRI Skin — Splash · Teaser · Disclaimer · Permissions · Vehicle setup
//
//  The pre-route gate chain, skinned. Copy is verbatim from the source screens; the drift fixed here is
//  that every CTA now comes from JRIButton and every colour/size from DS.
//

import SwiftUI
import CoreLocation
#if canImport(AVFoundation)
import AVFoundation
#endif
#if os(iOS) && canImport(CoreMotion)
import CoreMotion
#endif

// MARK: - Splash

// ORDER-20260817T1420-spl1 · THE SPLASH SETS THE PROMISE. TICKET K7QM amends it: the very first frame
// tells the driver THIS IS JRI (the design's own dark token ground) and THIS IS GLASS (a real native
// Liquid Glass frost carrying the brand). No map appears here — per James's intent no map is visible
// anywhere before the Saved Vehicle screen. The separate loader stays KILLED — no progress capsule;
// the branded glass moment IS the beat, then it hands off to the teaser (a tap does it early).
//
// GLASS STANDARD: the frost is `.glassEffect(.regular, in:)` — the native system material, not a
// hand-drawn blur. Colour law holds: neutral chrome only, no role colour, no pay.
//
// TICKET K7QM · the onboarding launch map (LaunchWorldLayer) and its cold-load still (LaunchStillLayer)
// are no longer mounted by RootView (App.swift). Splash paints Backdrop() — the same token ground the
// Disclaimer / Permissions / Vehicle screens use — with only the reading wash + glass on top.
struct SplashScreen: View {
    @EnvironmentObject private var app: AppModel
    /// The frost + brand lift in once, together (the reveal is the design).
    @State private var appear = false

    var body: some View {
        ZStack {
            // TICKET K7QM · no map before Saved Vehicle — Splash paints the design's own opaque token
            // ground instead of looking through a launch map (the launch map + still are no longer
            // mounted; see App.swift).
            Backdrop()
            // Legibility wash, kept so the frosted brand holds its contrast against the ground below.
            LinearGradient(colors: [DS.Color.bg.opacity(0.30), DS.Color.bg.opacity(0.58)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            // THIS IS GLASS — a real native Liquid Glass frost carrying the centered brand + badge.
            VStack(spacing: 0) {
                // BRAND (Cadence): the mark from boot. Name below it — the secondary lockup, setup only.
                // IDENTITY (ruled 2026-08-19): THE CADENCE. Splash is the symbol ALONE — .brand is
                // legal here because no gauge can light on this surface; the wordmark is secondary
                // and does not ride the splash (symbol-first, per the kit).
                JRIMark(height: 64, accent: .brand)
                Text("VERIFY BEFORE YOU ROLL")
                    .font(DS.mono(10)).tracking(10 * 0.18)
                    .foregroundColor(DS.Color.label)
                    .padding(.top, 12)
            }
            .padding(.horizontal, 46).padding(.vertical, 42)
            .glassEffect(.regular, in: .rect(cornerRadius: 36))
            .scaleEffect(appear ? 1 : 0.92)
            .opacity(appear ? 1 : 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { app.go(.teaser) }
        .onAppear {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.82)) { appear = true }
            // LOADER KILLED — no fraction to fill. Rest on the branded map+glass moment, then advance.
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { if app.screen == .splash { app.go(.teaser) } }
        }
    }
}

// MARK: - Teaser (value payoff — sample clearly amber-labelled)

struct TeaserScreen: View {
    @EnvironmentObject private var app: AppModel
    var body: some View {
        VStack(spacing: 0) {
            JRILockup(markHeight: 20, accent: .brand)   // IDENTITY: the secondary lockup, kit-drawn
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Know when you're done and what it costs.")
                        .font(DS.sans(26, .black)).tracking(26 * -0.02).foregroundColor(DS.Color.data)
                        .lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                    Text("Add your stops, and JRI shows when you'll be done and what fuel will cost.")
                        .font(DS.sans(14)).foregroundColor(DS.Color.unknown).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, 12)
                    sampleCard.padding(.top, 20)
                }.padding(.horizontal, 24).padding(.vertical, 14)
            }
            .scrollBounceBehavior(.basedOnSize)
            // CTA → THE WINDOW ("See my real numbers" is the journey's first face).
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Backdrop())   // TICKET K7QM · no map before Saved Vehicle
    }

    // ORDER-20260817T1530-smp2 · icon-chip restructure toward the target mockup: three parallel rows
    // (clock / fuel / pencil), each a round `attention`-tinted glyph chip + one line — a single scan
    // pattern instead of the old mixed prose+pill layout. Still ONE role colour on the card: amber,
    // because every glyph here is flagging the same thing (this data is a placeholder, not yet real).
    private var sampleCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Circle().fill(DS.Color.attention).frame(width: 6, height: 6)
                Text("SAMPLE · WE DON'T KNOW YOUR NUMBERS YET")
                    .font(DS.mono(8, .bold)).tracking(8 * 0.12).foregroundColor(DS.Color.attention)
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 15).padding(.vertical, 9)
            .background(DS.Color.surface2.opacity(0.55))
            .overlay(Rectangle().fill(DS.Color.hair).frame(height: 1), alignment: .bottom)

            // JRI GPT V3: one promise, one visual phrase. The time no longer floats at the far edge
            // as though it were unrelated to "You'd be home by".
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text("You'd be home by")
                    .font(DS.sans(14, .semibold)).foregroundColor(DS.Color.data)
                Text("4:42")
                    .font(DS.sans(27, .black)).tracking(27 * -0.03).foregroundColor(DS.Color.data)
                Text("PM")
                    .font(DS.sans(13, .heavy)).foregroundColor(DS.Color.unknown)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16).padding(.top, 15).padding(.bottom, 14)
            Rectangle().fill(DS.Color.hair).frame(height: 1)

            sampleRow(icon: "clock") {
                Text("Your day is about 7 hours total. You'll drive about 5 hours and 214 miles.")
                    .font(DS.sans(11.5)).foregroundColor(DS.Color.unknown).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Rectangle().fill(DS.Color.hair).frame(height: 1).padding(.leading, 16 + 26 + 10)

            sampleRow(icon: "fuelpump.fill") {
                Text("\(Text("Fuel would cost about ").foregroundColor(DS.Color.unknown))\(Text("$118").bold().foregroundColor(DS.Color.data))")
                    .font(DS.sans(11.5))
            }
            Rectangle().fill(DS.Color.hair).frame(height: 1).padding(.leading, 16 + 26 + 10)

            sampleRow(icon: "pencil") {
                Text("Add your stops and I'll turn these into your real numbers.")
                    .font(DS.sans(11.5)).foregroundColor(DS.Color.unknown).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .glass(DS.Radius.panel)
    }

    private func sampleRow<Content: View>(icon: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle().fill(DS.Color.attention.opacity(0.16)).frame(width: 26, height: 26)
                Image(systemName: icon).font(.system(size: 12, weight: .semibold)).foregroundColor(DS.Color.attention)
            }
            content()
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }
}

// MARK: - Disclaimer (two acks → gate)

// D-ticket "Disclaimer Negative Space" · RULED: the two headlines were wrapping (19pt black text
// fighting a trailing 32pt checkmark ring for the same row width), and the screen sat mostly empty
// underneath. Wording is untouched — James's lines, verbatim, same two acks, same gate. What changed
// is the composition: each ack now leads with ONE large glyph tile that carries the whole idea (a
// locked phone for "your data stays put," a steering wheel for "you're the one driving"), so the
// headline gets its own full-width row and never has to share it with the ack ring. The ack ring
// moves onto the glyph tile itself as a corner badge — the acknowledgement completes the icon,
// instead of floating as an unrelated dot at the far edge. Disclosure copy stays exactly where it
// was: small print beneath the headline, present but not the price of entry.
private let discItems: [(Int, String, String, String)] = [
    (1, "lock.iphone", "Data stays on your phone.", "No ads, no selling your location. Hours and place facts come from providers like Google when you ask for them. Sharing a route is your call."),
    (2, "steeringwheel", "We advise, you drive. Your call.", "We never call a road \u{201C}truck-safe\u{201D} or \u{201C}crash-proof.\u{201D} You decide what's safe."),
]

struct DisclaimerScreen: View {
    @EnvironmentObject private var app: AppModel
    // Finding 1 (The17Pro): this screen SCROLLED on device — the sim frame hid it. The double
    // safe-area dance (manual inset + ignoresSafeArea) is gone, the header tightened, the cards
    // compacted. Both acks and the header now sit inside one hardware screen.
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                Text("BEFORE YOU START").font(DS.mono(9, .bold)).tracking(9 * 0.18).foregroundColor(DS.Color.data)
                Text("Two things.").font(DS.sans(22, .black)).tracking(22 * -0.02).foregroundColor(DS.Color.data).padding(.top, 9)
                Text("Tap each one you agree with.").font(DS.sans(13)).foregroundColor(DS.Color.unknown).padding(.top, 5)
            }
            // D-ticket · the two cards now carry real visual weight (80pt glyph tiles, taller
            // padding), so they occupy the negative space themselves rather than needing a Spacer
            // or a third element invented to fill the screen.
            VStack(spacing: 14) { ForEach(discItems, id: \.0) { discCard($0) } }
            Spacer(minLength: 0)
            // CTA → THE WINDOW (TICKET-20260818-FILL Part 1: the gate face is now the progressive
            // fill — dormant at zero acks, half green at one, full live green at two. Ruled in the
            // face table (Window.swift); nothing changes on this screen's own body.)
        }
        .padding(.horizontal, 22).padding(.top, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Backdrop())
    }

    private func discCard(_ item: (Int, String, String, String)) -> some View {
        let acked = app.disc.contains(item.0)
        return Button { withAnimation(.easeInOut(duration: 0.18)) { app.ackDisc(item.0) } } label: {
            HStack(alignment: .center, spacing: 16) {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                        .fill(DS.Color.surface2)
                        .frame(width: 80, height: 80)
                    Image(systemName: item.1)
                        .font(.system(size: 34, weight: .medium))
                        .foregroundColor(DS.Color.data)
                        .frame(width: 80, height: 80)
                    // The ack ring lives ON the glyph now — acknowledging completes the icon
                    // instead of competing with the headline for row width.
                    ZStack {
                        Circle().fill(acked ? DS.Color.truth : DS.Color.surface1)
                        Circle().stroke(acked ? Color.clear : DS.Color.stroke, lineWidth: 1.5)
                        Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
                            .foregroundColor(acked ? DS.Color.ink : DS.Color.label)
                    }
                    .frame(width: 24, height: 24)
                    .offset(x: 8, y: -8)
                    .symbolEffect(.bounce, value: acked)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(item.2).font(DS.sans(20, .black)).foregroundColor(DS.Color.data)
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Text(item.3).font(DS.sans(11.5)).foregroundColor(DS.Color.unknown).lineSpacing(1.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(16).glass(18)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(acked ? DS.Color.truth.opacity(0.35) : Color.clear, lineWidth: 1.5))
        }.buttonStyle(.plain)
    }
}

// MARK: - Permissions (three asks; skin toggles are local/fake)

// TICKET-20260818-FILL Part 3 · TWO CHANGES ONLY on this screen, both on the row ICONS: much larger,
// AMBER on arrival (amber = unknown, not answered), GREEN once the row is ANSWERED — either answer,
// On or Later alike (green = answered, NOT granted). Copy, labels, and the On/Later controls are
// explicitly untouched (Anchor mis-stated this on voice; James corrected it — nothing removed).
//
// p1x2 · NO BLOW-PAST. Denny went straight to green Continue and skipped all three explanations.
// RULED: each permission is answered — On or Later — before the screen releases. "Later" is a
// legitimate answer; skipping-without-seeing is not. Copy is James's, verbatim, one line each.
struct PermissionsScreen: View {
    @EnvironmentObject private var app: AppModel
    @State private var granted: Set<String> = []
    /// Rows the driver has ANSWERED (either way). The gate counts these, not the grants.
    @State private var answered: Set<String> = []
    @State private var service = PermissionsService()
    private let rows: [(String, String, String, String)] = [
        ("location.north.line.fill", "location", "Live position", "Show where you are when driving."),
        ("figure.walk.motion", "motion", "Motion", "Knows when you're moving."),
        ("doc.text.viewfinder", "camera", "Camera", "Take a quick pic of paperwork."),
    ]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("PERMISSIONS · ONE SCREEN").font(DS.mono(9, .bold)).tracking(9 * 0.18).foregroundColor(DS.Color.label)
            Text("Turn on what you want").font(DS.sans(27, .black)).tracking(27 * -0.02).foregroundColor(DS.Color.data).padding(.top, 12)
                .onAppear {
                    publishGate()
                    readCurrentStatus()
                    service.onResult = { kind, status in
                        switch status {
                        case .granted:
                            granted.insert(kind.rawValue); answer(kind.rawValue)
                            if kind == .location { JRLocation.shared.request() }
                        case .denied:  granted.remove(kind.rawValue); answer(kind.rawValue)
                        case .unavailable:
                            // "LATER IS A TRAP" walk, second mechanism: on the SIMULATOR motion has no
                            // activity manager, so On used to fall through here and do NOTHING — a
                            // dead control ("I can't press On"). The driver DID answer; the platform
                            // just can't grant. Answered-not-granted is exactly the ruled distinction,
                            // so record the answer honestly and say so in the journal.
                            answer(kind.rawValue)
                            JRFlightRecorder.log("perm.unavailable", kind.rawValue)
                        case .notDetermined: break
                        }
                    }
                }
                .onChange(of: answered) { _, _ in publishGate() }
                // -47 · owner-keyed: a stale clear can no longer kill the NEXT screen's fresh publish.
                .onDisappear { app.clearOverride(from: "permissions") }
            VStack(spacing: 12) { ForEach(rows, id: \.1) { permRow($0) } }.padding(.top, 22)
            Spacer(minLength: 0)
            // p1x2 · the iOS-Settings paragraph shrinks to legal small print.
            Text("Turn any of these off later in iOS Settings.")
                .font(DS.mono(8)).foregroundColor(DS.Color.label.opacity(0.8))
                .frame(maxWidth: .infinity).padding(.bottom, 12)
            // CTA → THE WINDOW ("Continue").
        }
        .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(Backdrop())
    }
    // Finding 2 (The17Pro): "words MOVE. That is deplorable." The On/Later chips were different
    // widths, so granting a permission reflowed its neighbours. The trailing slot is FIXED-WIDTH now —
    // state change is never layout change. Finding 3: the icon acknowledges the moment (bounce + the
    // ring filling truth), because a grant is the driver's own act landing.
    /// p1x2 · the gate: "Answer All Three (n/3)" → Continue when every row is answered.
    /// TICKET-20260818-FILL Parts 1+3 · the gate face follows the progressive-fill amendment: dormant
    /// at zero answered, a third of green per answer, FULL live green (`.ready`) at three. The amber
    /// `.blocked` face is retired from THIS GATE ONLY — amber now lives on the unanswered row icons,
    /// which is where the "this needs you" actually is. Words unchanged. The Garage revisit is not an
    /// onboarding gate and keeps its plain solid "Done".
    private func publishGate() {
        // -47 · Builder F4: the gate binds ONBOARDING only. From the Garage this is a revisit — the
        // exit is a plain "Done" back to where the driver came from, and unanswered rows stay
        // visibly unanswered (neither chip lit) rather than claiming answers we didn't keep.
        let revisit = app.permissionsReturn != nil
        let done = revisit || answered.count >= rows.count
        app.publishOverride(WindowFace(title: done ? (revisit ? "Done" : "Continue") : "Answer All Three",
                                       subtitle: done ? nil : "\(answered.count) of 3 answered",
                                       icon: "chevron.right",
                                       state: done ? (revisit ? .solid : .ready) : .dull,
                                       progress: revisit ? nil : Double(answered.count) / Double(rows.count)) {
            guard done else { return }
            self.app.clearOverride(from: "permissions")
            if let back = self.app.permissionsReturn { self.app.permissionsReturn = nil; self.app.go(back) }
            else { self.app.go(.vehicleSetup) }
        }, from: "permissions")
    }

    private func permRow(_ r: (String, String, String, String)) -> some View {
        let on = granted.contains(r.1)
        // TICKET-20260818-FILL Part 3 · the icon keys on ANSWERED, not granted: amber while the row is
        // an open question, `truth` the moment the driver answers it — "On" and "Later" identically.
        let isAnswered = answered.contains(r.1)
        return HStack(spacing: 12) {
            // MUCH LARGER: 30pt ring → 56pt (exact size was left unruled; 56 nearly doubles it, makes
            // the icon the row's dominant object, and still clears the fixed-width chip slot without
            // wrapping the copy on a mini-width device). Glyph scales with it, ring thickens to hold
            // its weight at the new size. The bounce stays keyed to the same moment the colour flips.
            ZStack {
                Circle().stroke(isAnswered ? DS.Color.truth : DS.Color.attention, lineWidth: 2.5)
                Image(systemName: r.0).font(.system(size: 23, weight: .heavy))
                    .foregroundColor(isAnswered ? DS.Color.truth : DS.Color.attention)
                    .symbolEffect(.bounce, value: isAnswered)
            }
            .frame(width: 56, height: 56)
            .animation(DS.Motion.settle, value: isAnswered)
            VStack(alignment: .leading, spacing: 3) {
                Text(r.2).font(DS.sans(15, .bold)).foregroundColor(DS.Color.data)
                Text(r.3).font(DS.sans(12)).foregroundColor(DS.Color.unknown).lineSpacing(1).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            // p1x2 · the answer is EXPLICIT: two fixed-width choices, both always visible, selection
            // carried by fill + ink (never color alone). Unanswered = neither lit. Same-width slots,
            // so answering never reflows (the -41 law holds).
            HStack(spacing: 6) {
                answerChip("On", lit: answered.contains(r.1) && on) {
                    guard let kind = PermissionKind(rawValue: r.1) else { return }
                    service.request(kind) { }
                }
                answerChip("Later", lit: answered.contains(r.1) && !on) {
                    granted.remove(r.1); answer(r.1)
                }
            }
        }
        .padding(14).glass(15).contentShape(Rectangle())
    }

    /// One writer for "this row is answered": updates the view AND the persistent record, so an
    /// answer survives the screen being rebuilt (the Later trap). Reversibility is untouched by
    /// persistence: the chips never disable, so an answered row can always be answered again — the
    /// green means ANSWERED, never locked.
    private func answer(_ key: String) {
        answered.insert(key)
        Persist.permAnswered = Persist.permAnswered.union([key])
    }

    private func readCurrentStatus() {
        // The driver's own past answers come back first — Later leaves no system trace, so without
        // this a Later'd row reads as never-asked (amber) on every revisit.
        answered.formUnion(Persist.permAnswered)
        let loc = CLLocationManager().authorizationStatus
        if loc == .authorizedWhenInUse || loc == .authorizedAlways { granted.insert("location"); answered.insert("location") }
        else if loc == .denied || loc == .restricted { answered.insert("location") }
        #if canImport(AVFoundation)
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: granted.insert("camera"); answered.insert("camera")
        case .denied, .restricted: answered.insert("camera")
        default: break
        }
        #endif
        #if os(iOS) && canImport(CoreMotion)
        switch CMMotionActivityManager.authorizationStatus() {
        case .authorized: granted.insert("motion"); answered.insert("motion")
        case .denied, .restricted: answered.insert("motion")
        default: break
        }
        #endif
    }

    private func answerChip(_ label: String, lit: Bool, _ act: @escaping () -> Void) -> some View {
        Button { withAnimation(.easeInOut(duration: 0.18)) { act() } } label: {
            Text(label).font(DS.sans(12, .bold))
                .foregroundColor(lit ? DS.Color.ink : DS.Color.unknown)
                .frame(width: 52).padding(.vertical, 8)
                .background(Capsule().fill(lit ? DS.Color.data : Color.clear))
                .overlay(Capsule().stroke(lit ? Color.clear : DS.Color.stroke, lineWidth: 1))
                .contentShape(Capsule())
        }.buttonStyle(.plain)
    }
}

// MARK: - Vehicle setup
//
// §2 — picking "Box truck" or "Tractor-trailer" now asks HOW BIG. Height, weight, length and axles are
// the entire basis of truck-legal routing; asking what you drive and never asking its dimensions leaves
// the truck check with nothing to check against. A car and a van don't need them, so they aren't asked.

struct VehicleSetupScreen: View {
    @EnvironmentObject private var app: AppModel
    /// TICKET (Anchor, 2026-08-18, Part 4) · NOTHING IS PRE-SELECTED. This used to arrive with
    /// "Box truck" already chosen and the save button already green — the app picking the driver's
    /// truck for him and declaring it good to go. James: he should pick his own vehicle. nil until
    /// the driver's own tap says otherwise.
    @State private var picked: String? = nil
    // WALK Part 2 · "I wanted that all at once." The moment a type is picked, ONE CARD asks for
    // everything the app needs about the vehicle — name, fuel economy, fuel price. One breath, one
    // card, one save. The -12 after-save fuel modal is retired; its ask lives here as a field.
    @State private var vName = ""
    @State private var vMpg = ""
    @State private var vPrice = ""
    private let types = ["Car", "Van", "Box truck", "Tractor-trailer"]
    private var needsDims: Bool { picked == "Box truck" || picked == "Tractor-trailer" }
    private var mpgValue: Double? { Double(vMpg).flatMap { $0 > 0 ? $0 : nil } }
    private var priceValue: Double? { Double(vPrice).flatMap { $0 > 0 ? $0 : nil } }
    /// The gate's conditions: the pick, the name, the economy. THREE, so the save face is a natural
    /// progressive fill (FILL amendment). Fuel price is deliberately NOT counted — STATIC rules it
    /// skippable, and a skippable field must be invisible to the gate: it never blocks and never
    /// fills. Skipped price → trip cost sits null, amber, tappable (the recovery path, unchanged).
    private var answeredCount: Int {
        var n = 0
        if picked != nil { n += 1 }
        if !vName.trimmingCharacters(in: .whitespaces).isEmpty { n += 1 }
        if mpgValue != nil { n += 1 }
        return n
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("YOUR RIG").font(DS.mono(9, .bold)).tracking(9 * 0.18).foregroundColor(DS.Color.label)
                    Text("What are you driving?").font(DS.sans(27, .black)).tracking(27 * -0.02).foregroundColor(DS.Color.data).padding(.top, 12)
                    // p1 · Denny skipped the prose and trusted the numbers. One line, under ten words.
                    Text("Change it any time in the Garage.")
                        .font(DS.sans(13.5)).foregroundColor(DS.Color.unknown).lineSpacing(2).fixedSize(horizontal: false, vertical: true).padding(.top, 8)

                    VStack(spacing: 10) {
                        ForEach(types, id: \.self) { t in
                            Button { withAnimation(DS.Motion.settle) { picked = t } } label: {
                                HStack(spacing: 13) {
                                    Image(systemName: t == "Car" ? "car.fill" : (t == "Van" ? "bus" : "box.truck.fill"))
                                        .font(.system(size: 18)).foregroundColor(picked == t ? DS.Color.data : DS.Color.unknown).frame(width: 26)
                                    Text(t).font(DS.sans(16, .bold)).foregroundColor(DS.Color.data).frame(maxWidth: .infinity, alignment: .leading)
                                    Image(systemName: picked == t ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 20)).foregroundColor(picked == t ? DS.Color.truth : DS.Color.label)
                                }
                                .padding(14).glass(DS.Radius.card)
                                .overlay(RoundedRectangle(cornerRadius: DS.Radius.card).stroke(picked == t ? DS.Color.stroke : .clear, lineWidth: 1.5))
                            }.buttonStyle(.plain)
                        }
                    }.padding(.top, 22)

                    if picked != nil { rigCard.padding(.top, 22) }
                    if needsDims { dimensions.padding(.top, 22) }
                }
                .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 18)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(Backdrop())
        // This screen's act depends on view-local state (the pick), so it PUBLISHES its face — the
        // window override, the one sanctioned door for screens the face table can't compute.
        .onAppear { publishFace() }
        .onChange(of: picked) { _, _ in publishFace() }
        .onChange(of: vName)  { _, _ in publishFace() }
        .onChange(of: vMpg)   { _, _ in publishFace() }
        .onDisappear { app.clearOverride(from: "vehicleSetup") }
    }

    private func publishFace() {
        // WALK Part 2 · the save gates on the one card, so this is a natural progressive fill:
        // pick → a third, name → two thirds, economy → FULL live green. Fuel price never counts
        // (skippable per STATIC — see answeredCount). Part 4.2's law still holds inside this shape:
        // nothing is pre-lit; every third of green is the driver's own answer landing.
        guard let pick = picked, answeredCount >= 3, let mpg = mpgValue else {
            app.publishOverride(WindowFace(title: "Save Vehicle", icon: "chevron.right", state: .dull,
                                           progress: Double(answeredCount) / 3.0) {},
                                from: "vehicleSetup")
            return
        }
        let name = vName.trimmingCharacters(in: .whitespaces)
        let price = priceValue
        app.publishOverride(WindowFace(title: "Save Vehicle", icon: "chevron.right", state: .ready) {
            // WALK Part 2 · the -12 after-save fuel modal is RETIRED — its ask is the card's price
            // field. THE FIRST-SAVE GUARD'S FATE, plainly: it dies with the modal; there is no
            // separate fuel event left to guard. A skipped price nags nothing — trip cost sits
            // null, amber, tappable (STATIC), and the Garage Fuel row remains.
            let truck = needsTruck(pick)
            app.selectOrAdd(kind: pick, isTruck: truck,
                            // R1 · a dimension the driver never touched is NOT his. Unanswered ⇒ nil,
                            // so `rigDimensionsSupplied` can finally tell the truth and no surface can
                            // claim the route was checked against a rig he never described.
                            detail: truck ? (app.rigComplete ? app.dimsSummary : "Rig not set — truck check off")
                                          : "Truck check doesn't apply",
                            heightInches: truck && app.rigComplete ? Double(app.vHeightFt * 12 + app.vHeightIn) : nil,
                            weightLb:     truck && app.rigComplete ? Double(app.vWeightLb) : nil,
                            lengthFt:     truck && app.rigComplete ? Double(app.vLengthFt) : nil,
                            axles:        truck && app.rigComplete ? app.vAxles : nil)
            // selectOrAdd leaves the saved vehicle ACTIVE, so the card's remaining answers land on
            // it directly — no Model signature change. Name keeps the seed convention
            // ("Box truck · The Workhorse"), so selectOrAdd's hasPrefix(kind) matching survives.
            if app.vehicles.indices.contains(app.activeVehicle) {
                if !name.isEmpty { app.vehicles[app.activeVehicle].name = "\(pick) · \(name)" }
                app.vehicles[app.activeVehicle].mpg = mpg
            }
            if let price { app.fuelPrice = price }   // typed, once, skippable — never seeded (STATIC)
            app.vehicleSet = true
            Persist.isOnboarded = true
            app.clearOverride(from: "vehicleSetup")
            app.go(.route)
        }, from: "vehicleSetup")
    }

    // WALK Part 2 · THE ONE CARD. Everything the app needs about the rig, in one breath: what you
    // call it, what it drinks, what fuel costs you. Price is visibly OPTIONAL — asking inside the
    // card does not make it mandatory (STATIC). Fields ride the same glass mini-cards as the
    // dimension dials, so the card reads as one family, not three inventions.
    private var rigCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TELL ME ABOUT IT").font(DS.mono(9, .bold)).tracking(9 * 0.18).foregroundColor(DS.Color.label)
            askField("NAME", prompt: "What do you call it?") {
                TextField("", text: $vName, prompt: Text("What do you call it?").foregroundColor(DS.Color.unknown))
                    .font(DS.sans(15, .bold)).foregroundColor(DS.Color.data)
                    .textInputAutocapitalization(.words).autocorrectionDisabled()
            }
            HStack(spacing: 10) {
                askField("FUEL ECONOMY", prompt: "0") {
                    HStack(spacing: 6) {
                        TextField("", text: $vMpg, prompt: Text("0").foregroundColor(DS.Color.unknown))
                            .font(DS.mono(15, .bold)).foregroundColor(DS.Color.data)
                            .keyboardType(.decimalPad)
                        Text("MPG").font(DS.mono(8.5, .heavy)).tracking(1).foregroundColor(DS.Color.label)
                    }
                }
                askField("FUEL PRICE · OPTIONAL", prompt: "0.00") {
                    HStack(spacing: 6) {
                        Text("$").font(DS.mono(15, .bold)).foregroundColor(DS.Color.label)
                        TextField("", text: $vPrice, prompt: Text("0.00").foregroundColor(DS.Color.unknown))
                            .font(DS.mono(15, .bold)).foregroundColor(DS.Color.data)
                            .keyboardType(.decimalPad)
                        Text("/GAL").font(DS.mono(8.5, .heavy)).tracking(1).foregroundColor(DS.Color.label)
                    }
                }
            }
        }
    }

    private func askField<Content: View>(_ eyebrow: String, prompt: String,
                                         @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(eyebrow).font(DS.mono(8.5, .heavy)).tracking(1).foregroundColor(DS.Color.label)
            content()
                .padding(.horizontal, 12).padding(.vertical, 11)
                .glass(DS.Radius.card)
        }
        .frame(maxWidth: .infinity)
    }

    private func needsTruck(_ t: String) -> Bool { t == "Box truck" || t == "Tractor-trailer" }

    // The four numbers the truck check actually routes against.
    private var dimensions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("HOW BIG IS IT?").font(DS.mono(9, .bold)).tracking(9 * 0.18).foregroundColor(DS.Color.label)
            // p1 · the numbers ARE the interface; the paragraph is gone.

            // Height reads in feet and inches, because that's how a driver reads it off the cab card.
            HStack(spacing: 10) {
                dimField("HEIGHT", value: "\(app.vHeightFt)'\(app.vHeightIn)\"",
                         down: { stepHeight(-1) }, up: { stepHeight(1) })
                dimField("LENGTH", value: "\(app.vLengthFt) ft",
                         down: { app.vLengthFt = max(10, app.vLengthFt - 1); app.answeredRig("l") },
                         up:   { app.vLengthFt = min(80, app.vLengthFt + 1); app.answeredRig("l") })
            }
            HStack(spacing: 10) {
                dimField("WEIGHT", value: "\(app.vWeightLb.formatted()) lb",
                         down: { app.vWeightLb = max(3000, app.vWeightLb - 1000); app.answeredRig("w") },
                         up:   { app.vWeightLb = min(105000, app.vWeightLb + 1000); app.answeredRig("w") })
                dimField("AXLES", value: "\(app.vAxles)",
                         down: { app.vAxles = max(2, app.vAxles - 1); app.answeredRig("a") },
                         up:   { app.vAxles = min(9, app.vAxles + 1); app.answeredRig("a") })
            }
        }
    }

    private func dimField(_ eyebrow: String, value: String,
                          down: @escaping () -> Void, up: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(eyebrow).font(DS.mono(8.5, .heavy)).tracking(1).foregroundColor(DS.Color.label)
            HStack(spacing: 8) {
                Button(action: down) {
                    Image(systemName: "minus").font(.system(size: 13, weight: .bold)).foregroundColor(DS.Color.data)
                        .frame(width: 34, height: 34).background(Circle().fill(DS.Color.fillSubtle))
                }.buttonStyle(.plain).accessibilityLabel("Less \(eyebrow)")
                Text(value).font(DS.mono(15, .bold)).foregroundColor(DS.Color.data)
                    .frame(maxWidth: .infinity).lineLimit(1).minimumScaleFactor(0.6)
                Button(action: up) {
                    Image(systemName: "plus").font(.system(size: 13, weight: .bold)).foregroundColor(DS.Color.data)
                        .frame(width: 34, height: 34).background(Circle().fill(DS.Color.fillSubtle))
                }.buttonStyle(.plain).accessibilityLabel("More \(eyebrow)")
            }
            .padding(.horizontal, 8).padding(.vertical, 8)
            .glass(DS.Radius.card)
        }
        .frame(maxWidth: .infinity)
    }

    private func stepHeight(_ d: Int) {
        var total = app.vHeightFt * 12 + app.vHeightIn + d
        total = min(max(total, 60), 192)          // 5'0" – 16'0"
        app.vHeightFt = total / 12
        app.vHeightIn = total % 12
        app.answeredRig("h")     // R1 · the driver just told us his height; now it is his
    }
}
