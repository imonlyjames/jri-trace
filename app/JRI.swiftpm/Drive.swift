//
//  Drive.swift
//  JRI Skin — portrait Drive + landscape Cockpit, REBUILT ON NATIVE iOS 26 LIQUID GLASS (-82)
//
//  ORDER (James, 2026-08-17, voice): "once you get to the map, throw everything away and start from
//  scratch." The old hand-built overlay (GlassPane rectangles, the companion orb rig, the five-panel
//  stat/hours stack) is retired to _old/Drive.swift.old and is NOT compiled. This surface is rebuilt
//  from nothing on the ACTUAL system APIs the floor now provides:
//
//    · GlassEffectContainer  — groups the floating controls so the system samples the live map ONCE
//      and lets neighbours morph into one shape (the real merge, not a stack of blurs).
//    · .glassEffect(.regular, in:)         — the maneuver readout IS a piece of glass, not a card.
//    · .buttonStyle(.glass) / .glassProminent — the driver's controls are SYSTEM glass buttons, so
//      press, highlight, shape and material are Apple's, identical to every other iOS 26 control.
//    · .tint(...)            — the only place role colour touches a control: green on the go act.
//
//  The map, ownship arrow, ROUTE LINE and STOP PINS are the persistent `WorldLayer` (mounted once in
//  RootView). R1 (2026-08-19): this sentence was FALSE until that cut — WorldLayer drew no line and no
//  pins, on this screen or the planned map. It draws both now, from app.routeGeometry and each stop's
//  own coordinate, so the claim is finally true.
//  This view is only the floating glass over it. The shared window (Window.swift) yields the drive
//  screen to us — there is one action surface here and it is native.
//
//  Pixels only. The camera that follows the truck and the real HERE guidance are Builder's wiring;
//  the maneuver text below is fixture copy on that surface.
//

import SwiftUI

struct DriveScreen: View {
    @EnvironmentObject private var app: AppModel
    @Namespace private var glassNS
    @State private var holdProgress: CGFloat = 0

    private var stop: Stop { app.currentStop ?? app.stops.first ?? Stop.none }
    private var arrived: Bool { stop.isArrived }
    private var offering: Bool { stop.sensedArrivalAt != nil && stop.arrivedAt == nil }

    var body: some View {
        VStack(spacing: 0) {
            maneuver
                .padding(.horizontal, 16)
                .padding(.top, 12)
            Spacer(minLength: 0)
            controls
                .padding(.horizontal, 16)
                .padding(.bottom, 22)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .cdNight(app.nightWatch)
        // PRES F6, ANSWERED: this timer is per SCREEN, not per stop row — exactly one DriveScreen
        // mounts at a time, so it is one 1s tick and one distance computation regardless of stop
        // count, not N timers at stop twenty. Thermal note stands regardless (JREY made headroom a
        // live topic): when drive is actually built, arrival sensing should ride CoreLocation region
        // monitoring or the existing distanceFilter callback instead of a wall-clock tick.
        // LOGIC: WIRED (Builder, 2026-08-17) — real geofence, same fix as B-2026.08.17-06/07. Runs on
        // a 1s tick against the live GPS fix vs. the current stop's real coordinate; inside
        // AppModel.arrivalRadiusMeters it calls senseArrival — still offer-only, only the driver's own
        // press (confirmArrival, wired above) commits. No fix or an un-located stop ⇒ never fires.
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            guard let c = stop.coordinate, let d = JRLocation.shared.metres(to: c),
                  d <= AppModel.arrivalRadiusMeters else { return }
            app.senseArrival(stop.id)
        }
    }

    // MARK: - the maneuver readout — one piece of native glass over the moving map

    // BRIEF-20260819T1520-PRES F1 · THE FIXTURE MANOEUVRE IS DELETED, BOTH PATHS. "0.4 mi · Turn
    // right on Harrison St" was hardcoded and rendered — VoiceOver included — as if it were live
    // guidance, on a build installed on James's phone. Anchor's correction stands and is recorded:
    // FROZEN MEANS NOBODY BUILDS IT; IT DOES NOT MEAN IT IS UNREACHABLE. A frozen screen wired to a
    // live button is shipped. A plausible sentence on the most safety-critical surface is the exact
    // failure the north star names — worse than a missing feature, because a missing feature does
    // not lie (§11). The element is ABSENT (Anchor's stated preference; the HUD's own
    // absent-until-earned law) until real guidance exists to draw. Do NOT put a placeholder here.
    private var maneuver: some View {
        EmptyView()
    }

    // MARK: - the driver's controls — SYSTEM glass buttons, grouped so they share one sampling

    private var controls: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                Button {
                    app.leaveDrive()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .frame(width: 56, height: 62)
                }
                .buttonStyle(.glass)
                .glassEffectID("back", in: glassNS)
                .accessibilityLabel("Back to the route")

                primaryAct
                    .glassEffectID("primary", in: glassNS)
            }
        }
    }

    @ViewBuilder private var primaryAct: some View {
        if arrived {
            finishHold
        } else if offering {
            // The geofence sensed us; this is the one press that matters — the go act, green.
            Button {
                app.confirmArrival(stop.id)
            } label: {
                actLabel(icon: "hand.tap.fill", title: "I'm here", sub: stop.name)
            }
            .buttonStyle(.glassProminent)
            .tint(DS.Color.truth)
        } else {
            Button {
                app.confirmArrival(stop.id)
            } label: {
                actLabel(icon: "mappin.and.ellipse", title: "I'm here",
                         sub: app.finishAnchor.time.map { "Done by \($0)" } ?? stop.name)
            }
            .buttonStyle(.glass)
        }
    }

    private func actLabel(icon: String, title: String, sub: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 20, weight: .semibold))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(DS.sans(18, .heavy))
                if let sub {
                    Text(sub).font(DS.sans(12.5, .medium)).opacity(0.8).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 62)
        .padding(.horizontal, 18)
    }

    // C5 · COMPLETE is a held commitment, never a tap — the fill is the timer. Built on the native
    // glass button; the progress rides as a tinted overlay inside the same capsule.
    private var finishHold: some View {
        Button { } label: {
            HStack(spacing: 10) {
                Image(systemName: "flag.checkered").font(.system(size: 18, weight: .semibold))
                Text("Finish stop").font(DS.sans(18, .heavy))
                Spacer(minLength: 0)
                Text("HOLD").font(DS.mono(9, .heavy)).tracking(1.3)
                    .foregroundStyle(DS.Color.unknown)
                    .opacity(holdProgress > 0 ? 0 : 1)
            }
            .frame(maxWidth: .infinity, minHeight: 62)
            .padding(.horizontal, 18)
            .background(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(DS.Color.truth.opacity(0.45))
                        .frame(width: g.size.width * holdProgress)
                }
            }
        }
        .buttonStyle(.glass)
        .tint(DS.Color.truth)
        .clipShape(Capsule())
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 3)
                .onChanged { _ in
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    withAnimation(.linear(duration: 3)) { holdProgress = 1 }
                }
                .onEnded { _ in
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    holdProgress = 0
                    app.complete(stop.id)
                }
        )
        .onDisappear { holdProgress = 0 }
        .accessibilityLabel("Finish this stop. Hold three seconds.")
    }
}

// MARK: - Cockpit (landscape) — same native glass language, full-bleed map behind

struct CockpitScreen: View {
    @EnvironmentObject private var app: AppModel
    @Namespace private var glassNS

    private var stop: Stop { app.currentStop ?? app.stops.first ?? Stop.none }

    var body: some View {
        ZStack {
            // The world layer is only mounted for portrait .drive in RootView; landscape shows the
            // schematic behind the glass so the cockpit is never a blank field.
            SchematicMap()
            OwnshipPuck().frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack {
                // PRES F1 · the hardcoded manoeuvre banner is DELETED here too — and THIS is the path
                // a real driver takes (portrait lock ⇒ vClass == .compact ⇒ CockpitScreen). Absent
                // until real guidance exists; never a plausible sentence (§11).
                Spacer()
                HStack {
                    Spacer()
                    Button {
                        app.confirmArrival(stop.id)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "mappin.and.ellipse").font(.system(size: 18, weight: .semibold))
                            Text("I'm here").font(DS.sans(17, .heavy))
                        }
                        .frame(minHeight: 60).padding(.horizontal, 24)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(DS.Color.truth)
                }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .cdNight(app.nightWatch)
    }
}
