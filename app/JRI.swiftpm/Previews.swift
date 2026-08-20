//
//  Previews.swift
//  JRI Skin — the review catalogue.
//
//  Each screen as its own Xcode canvas tab, on a clean iPhone frame. Set the canvas device to
//  iPhone 17 Pro Max. Previews are interactive (press ▶) so every control is tappable without launching.
//

import SwiftUI

private func model(_ s: Screen, night: Bool = false, calc: CalcState = .idle, truck: Bool = true) -> AppModel {
    let a = AppModel(); a.screen = s; a.nightWatch = night; a.calc = calc
    // The app launches EMPTY now, so previews load fixtures themselves. Previews are the only
    // remaining consumer of Fixtures.stops / Fixtures.vehicles.
    a.vehicles = Fixtures.vehicles
    a.activeVehicle = truck ? 0 : 1
    a.vehicleSet = true
    a.stops = Fixtures.stops
    a.places = Fixtures.places
    a.recents = Fixtures.recents
    if calc == .done { a.routeOptimized = true }
    // The route line and the camera live in AppModel now, so previews can set them — which is why the
    // solved line finally DRAWS in a preview instead of only after a live solve.
    a.drawProgress = calc == .done ? 1 : 0
    if s == .drive { a.camZoom = 1.42; a.driveStartedAt = Date().addingTimeInterval(-260) }
    return a
}

#Preview("01 · Splash") { SplashScreen().environmentObject(model(.splash)).preferredColorScheme(.dark) }
#Preview("02 · Teaser") { TeaserScreen().environmentObject(model(.teaser)).preferredColorScheme(.dark) }
#Preview("03 · Disclaimer") { DisclaimerScreen().environmentObject(model(.disclaimer)).preferredColorScheme(.dark) }
#Preview("04 · Permissions") { PermissionsScreen().environmentObject(model(.permissions)).preferredColorScheme(.dark) }
#Preview("05 · Vehicle setup") { VehicleSetupScreen().environmentObject(model(.vehicleSetup)).preferredColorScheme(.dark) }

// The route hub. The build stamp is bottom-leading now, beside the map credit.
#Preview("06 · Front page") { RootView().environmentObject(model(.route)).preferredColorScheme(.dark) }
#Preview("07 · Front page · planned") { RootView().environmentObject(model(.route, calc: .done)).preferredColorScheme(.dark) }
#Preview("08 · Front page · night watch") { RootView().environmentObject(model(.route, night: true)).preferredColorScheme(.dark) }
// Empty route — the everything-button carries the no-stops blocker and there is no endpoint prompt.
#Preview("06a · Front page · empty") {
    let a = model(.route); a.stops = []
    return RootView().environmentObject(a).preferredColorScheme(.dark)
}
#Preview("06c · Front page · clean (Plan Route)") {
    let a = model(.route); a.truckCheckOn = true
    return RootView().environmentObject(a).preferredColorScheme(.dark)
}

#Preview("10 · Drive") { RootView().environmentObject(model(.drive, calc: .done)).preferredColorScheme(.dark) }
// C5 — the two halves of the split, as separate states.
#Preview("10a · Drive · arrived (dwell running)") {
    let a = model(.drive, calc: .done)
    a.stops[0].arrivedAt = Date().addingTimeInterval(-412)
    return RootView().environmentObject(a).preferredColorScheme(.dark)
}
// THE OFFER STATE — the geofence has sensed us, nothing has committed, and the orb is the only press.
#Preview("10c · Drive · orb offering (sensed, not confirmed)") {
    let a = model(.drive, calc: .done)
    a.stops[0].sensedArrivalAt = Date().addingTimeInterval(-740)
    a.fuelPrice = 5.80
    return RootView().environmentObject(a).preferredColorScheme(.dark)
}
#Preview("10b · Drive · stop 1 finished") {
    let a = model(.drive, calc: .done)
    a.stops[0].arrivedAt = Date().addingTimeInterval(-900)
    a.stops[0].completedAt = Date().addingTimeInterval(-60)
    return RootView().environmentObject(a).preferredColorScheme(.dark)
}

// THE J.R. WINDOW — all three presence states, stacked. Tap the window on Drive to walk them live.
#Preview("System · J.R. window") {
    VStack(spacing: 18) {
        JRWindow(presence: .idle, line: "Next stop Harbor Freight #241. Arrive 9:32a. 12.4 mi out.") {}
        JRWindow(presence: .listening, line: "Go ahead.") {}
        JRWindow(presence: .speaking, line: "Arrive 9:32a — window 10:00a–9:00p. Watching: hours, arrival time.") {}
        // THE ORB AS THE ACTION SURFACE — narration morphed into the one press that commits.
        JRWindow(presence: .offering, line: "Stopped 12 min. Start the clock?",
                 offer: JROffer(label: "ARRIVED", glyph: "checkmark") {}) {}
    }
    .padding(18).frame(maxWidth: .infinity, maxHeight: .infinity).background(Backdrop())
}
#Preview("11 · Cockpit (landscape)", traits: .landscapeLeft) { CockpitScreen().environmentObject(model(.cockpit, calc: .done)).preferredColorScheme(.dark) }

#Preview("12 · Garage") { RootView().environmentObject(model(.garage)).preferredColorScheme(.dark) }
#Preview("13 · Saved routes") { RootView().environmentObject(model(.routes)).preferredColorScheme(.dark) }
#Preview("14 · Saved places") { RootView().environmentObject(model(.places)).preferredColorScheme(.dark) }
#Preview("15 · Pay") { RootView().environmentObject(model(.pay)).preferredColorScheme(.dark) }

// Sheets, opened directly.
#Preview("Sheet · Tune") { TuneSheet().environmentObject(model(.route)).preferredColorScheme(.dark) }
#Preview("Sheet · Store") { StoreSheet().environmentObject(model(.route)).preferredColorScheme(.dark) }
#Preview("Sheet · Add stop") { AddStopSheet().environmentObject(model(.route)).preferredColorScheme(.dark) }
#Preview("Sheet · Customize") { CustomizeSheet().environmentObject(model(.route)).preferredColorScheme(.dark) }
#Preview("Sheet · Fuel finder") { FuelFinderSheet().environmentObject(model(.route)).preferredColorScheme(.dark) }
#Preview("Sheet · Vehicles") { VehicleSheet().environmentObject(model(.route)).preferredColorScheme(.dark) }

// The three route-setup value controls' own surfaces, and the relocated personal data.
#Preview("Modal · Target (Leave by / Done by)") { DayModalCard(kind: .target).environmentObject(model(.route)).preferredColorScheme(.dark) }
#Preview("Sheet · Dwell (one stop)") { DwellSheet().environmentObject(model(.route)).preferredColorScheme(.dark) }
#Preview("Modal · Fuel (from Garage)") { DayModalCard(kind: .fuel).environmentObject(model(.garage)).preferredColorScheme(.dark) }
#Preview("Sheet · Block (Garage)") { BlockSheet().environmentObject(model(.garage)).preferredColorScheme(.dark) }
#Preview("Sheet · Save this as a shortcut") { MintChipSheet().environmentObject(model(.route)).preferredColorScheme(.dark) }

// THE EVERYTHING BUTTON — the five faces. There is no wordmark face: with no stops the button is
// inert (.dull) and the console stays put.
#Preview("System · Everything button · five faces") {
    VStack(spacing: 14) {
        JRIButton("Plan route", subtitle: "All systems go", icon: "checkmark.circle.fill", state: .ready, size: .hero) {}
        JRIButton("Truck check required", subtitle: "Fix height issue to continue", icon: "exclamationmark.triangle.fill", state: .blocked, size: .hero) {}
        JRIButton("Working out your route", state: .working, size: .hero) {}
        JRIButton("Start drive", subtitle: "2 stops · done by 4:42p", icon: "location.north.fill", state: .ready, size: .hero) {}
    }
    .padding(20).frame(maxWidth: .infinity, maxHeight: .infinity).background(Backdrop())
}

// The same five, in situ on the front page — the logic tree picks the face; nothing is hand-set.
#Preview("Face 1 · ready") {
    let a = model(.route); a.truckCheckOn = true
    return RootView().environmentObject(a).preferredColorScheme(.dark)
}
#Preview("Face 2 · blocked") { RootView().environmentObject(model(.route)).preferredColorScheme(.dark) }
#Preview("Face 3 · working") {
    let a = model(.route, calc: .working); a.truckCheckOn = true
    return RootView().environmentObject(a).preferredColorScheme(.dark)
}
// STATE 0 — no stops: no action button at all. The console is the floor.
#Preview("State 0 · empty") {
    let a = model(.route); a.stops = []; a.vehicles = []; a.vehicleSet = false
    return RootView().environmentObject(a).preferredColorScheme(.dark)
}
// STATE 2 — planned. Same screen, same map camera; the top region is gone and the console carries the
// plan totals.
#Preview("State 2 · planned") {
    let a = model(.route, calc: .done); a.truckCheckOn = true
    return RootView().environmentObject(a).preferredColorScheme(.dark)
}
// Tune, with one capability already on — so the ON tile's inert state and the coin are both visible.
#Preview("Sheet · Tune (one applied)") {
    let a = model(.route); a.appliedCapabilities = ["Truck check"]; a.truckCheckOn = true
    return TuneSheet().environmentObject(a).preferredColorScheme(.dark)
}
// Tune with a drained wallet — every tile raises the not-enough ask instead of the spend ask.
#Preview("Sheet · Tune (wallet ◆2)") {
    let a = model(.route); a.diamonds = 2
    return TuneSheet().environmentObject(a).preferredColorScheme(.dark)
}

// THE NINE ROLE TOKENS, against the app's real surfaces. One palette (Night) — ORDER-MONO; the old
// Garage → DISPLAY mode toggle and the Day Ops derivation are retired.
#Preview("System · Role tokens") {
    VStack(alignment: .leading, spacing: 0) {
        ForEach([("DATA", "engine output — the primary read", DS.Color.data),
                 ("TRUTH", "the driver's own, set or lived", DS.Color.truth),
                 ("VOICE", "J.R. speaking, and only J.R.", DS.Color.voice),
                 ("ATTENTION", "caution — one meaning, ever", DS.Color.attention),
                 ("CRITICAL", "stop-the-truck warnings only", DS.Color.critical),
                 ("PROVIDER", "Google / HERE / paid states", DS.Color.provider),
                 ("UNKNOWN", "unknown or stale", DS.Color.unknown),
                 ("CHROME", "hairlines — never body text", DS.Color.chrome)], id: \.0) { t in
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 10).fill(t.2).frame(width: 56, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.0).font(DS.mono(11, .heavy)).tracking(1.2).foregroundColor(t.2)
                    Text(t.1).font(DS.sans(12.5)).foregroundColor(DS.Color.unknown)
                }
                Spacer()
                Text("NIGHT").font(DS.mono(10, .bold)).foregroundColor(DS.Color.label)   // ORDER-MONO: one palette
            }.padding(.vertical, 12)
            Rectangle().fill(DS.Color.hairline2).frame(height: 1)
        }
        Text("Sample data on each surface").font(DS.mono(9, .bold)).tracking(1).foregroundColor(DS.Color.label).padding(.top, 18)
        HStack(spacing: 10) {
            ForEach([("bg", DS.Color.bg), ("surface1", DS.Color.surface1), ("sheet", DS.Color.sheet)], id: \.0) { s in
                VStack(spacing: 6) {
                    Text("214").font(DS.sans(20, .black)).foregroundColor(DS.Color.data)
                    Text(s.0).font(DS.mono(9)).foregroundColor(DS.Color.unknown)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 10).fill(s.1))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(DS.Color.stroke, lineWidth: 1))
            }
        }.padding(.top, 8)
    }
    .padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background(Backdrop())
}

// The one button source, every state in one place.
#Preview("System · JRIButton") {
    VStack(spacing: 12) {
        JRIButton("Plan Route", state: .dull) {}
        JRIButton("Plan Route", icon: "arrow.right", state: .ready) {}
        JRIButton("Working out your route", state: .working) {}
        JRIButton("Accept & start · ◆3", state: .paid) {}
        JRIButton("Save a copy", kind: .secondary) {}
        HStack(spacing: 10) {
            JRIButton("Cancel", kind: .tertiary, size: .compact, fullWidth: false) {}
            JRIButton("Remove", kind: .destructive, size: .large) {}
            JRIButton("DONE", kind: .chip, size: .compact, fullWidth: false) {}
        }
    }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity).background(Backdrop())
}
