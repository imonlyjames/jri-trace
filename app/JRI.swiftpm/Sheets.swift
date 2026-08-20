//
//  Sheets.swift
//  JRI Skin — the sheet host content (Tune · Store · Add stop · Customize · Fuel finder · Vehicles ·
//  Backup · Calendar) and the centered day-modals (Finish · Fuel · Hold).
//
//  All lean, faithful skins wired through SheetShell + JRIButton + DS. Tune and Store are the paid
//  surfaces (violet money axis); everything else is free.
//

import SwiftUI

// MARK: - Tune (paid — truck-aware routing + à-la-carte kits)

struct TuneSheet: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    /// The tile the driver has just pressed, waiting on its confirmation. Local and transient — there is
    /// no basket to keep, because a capability is one self-contained transaction.
    @State private var armed: String?

    private struct Capability: Identifiable {
        let id: String
        let icon: String
        let what: String
        var draftCost: Bool = false
        var cost: Int { AppModel.capabilityCost[id] ?? 0 }
    }

    // WIRE: Truck check → HERE Routing v8, read `notices[]` against saved vehicle dims (5k/mo free cap —
    //       the tightest in the app)
    // LOGIC: HERE avoids restrictions where a legal way through exists, then flags what it can't avoid.
    //        Copy must never say "cleared" or "verified" — SynthesisLint retired a spoken reroute claim
    //        for exactly this reason.
    // WIRE: Live traffic → HERE Traffic v7. Feeds stop order + ETA. Does NOT dodge a jam mid-leg.
    // WIRE: Live weather → HERE Destination Weather v3. Informational only; never reroutes.
    // WIRE: Hazards → PROVIDER UNDECIDED. USDOT WZDx (free, flag-only, cannot carry a price surface) or
    //       HERE incidents (paid, feeds the solve). See NOTE FOR BUILDER.
    // WIRE: Dynamic routing → detection is app-side geometry (GPS fix vs solved polyline, no provider,
    //       no cost); the re-solve is one HERE solve. Split pricing awaiting ruling.
    private let capabilities: [Capability] = [
        .init(id: "Truck check", icon: "shield.lefthalf.filled",
              what: "Routes with your real truck profile and avoids restrictions where a legal way through exists. Where none does, you get the route with every violation flagged."),
        .init(id: "Live traffic", icon: "car.2.fill",
              what: "Stop order and arrival times are worked out against live traffic. It does not dodge a jam once you\u{2019}re in it — that\u{2019}s Dynamic routing."),
        .init(id: "Live weather", icon: "cloud.sun.fill",
              what: "Weather along your route as you'll hit it — not what it's doing right now where you are. Information only: it never reroutes you."),
        .init(id: "Hazards & work zones", icon: "exclamationmark.triangle.fill",
              what: "A map layer of reported closures and construction along your route. Information only: it never reroutes you."),
        .init(id: "Dynamic routing", icon: "arrow.triangle.branch",
              what: "Catches it when you miss a turn, tells you, and re-solves from where you actually are.",
              draftCost: true),
    ]

    // TUNE IS A ROW OF SWITCHES, NOT A STORE. The checkout is gone: no checkboxes, no basket, no
    // accumulated total, no "Review & apply". Each tile is one whole transaction — tap to arm, confirm
    // to burn, decline to revert. Nothing is procured; a capability is just turned on.
    //
    // The permanent explainer block that used to live here is removed. A disclaimer the driver has
    // already read, shown on every visit, is furniture.
    var body: some View {
        VStack(spacing: 0) {
            SheetShell("Tune this route", face: WindowFace(title: "Done") { close() }) {
                VStack(alignment: .leading, spacing: 12) {
                    balance
                    ForEach(capabilities) { tile($0) }
                    // Tap-off disarms: the empty space below the tiles is a real target, so a driver who
                    // changes their mind never has to hunt for the way out of an armed state.
                    Color.clear.frame(height: 60).contentShape(Rectangle())
                        .onTapGesture { withAnimation(DS.Motion.settle) { armed = nil } }
                }
                .padding(.top, 6).padding(.bottom, 8)
            }
            // DONE SURVIVES EVERYTHING — now as the window (wsh1). The sheet's footer is the one
            // always-present exit, and a purchase can never replace it: buys live in the content
            // tiles; the window on a money surface is always the neutral Done.
                .overlay(Rectangle().fill(DS.Color.hairline2).frame(height: 1), alignment: .top)
        }
        .background(GlassPane(shape: Rectangle(), tint: 0.42).ignoresSafeArea())
    }

    private func close() {
        armed = nil
        app.hideSheet()
        dismiss()
    }

    // MARK: the tile — the tile IS the confirm
    //
    // NO MODAL, NO DIALOG, EVER, in the purchase path. If a dialog were needed, the control didn't do
    // its job upfront. The ask lives inside the tile:
    //   tap one  → ARM. The tile lights (glow authorized here only; Tune is used parked) and states in
    //              place exactly what committing does.
    //   tap two  → COMMIT. The burn happens now, the coin ticks, the tile settles into ON.
    //   tap else → DISARM. Silent, free, no residue. Leaving the sheet disarms too.
    //
    // Two taps rather than one because toggle-off/refund is an unruled money SEAM: until it exists, a
    // single-tap burn makes an accidental tap unrecoverable. Two taps on the same control keeps "easy to
    // spend your money" without the trap.
    // WIRE: tap two → applyCapability(name) — burns for that one capability [CDMoneyModel]
    private func tile(_ c: Capability) -> some View {
        let applied = app.appliedCapabilities.contains(c.id)
        let isArmed = armed == c.id
        let spotlit = app.tuneSpotlight == c.id
        let afford = app.canAfford(c.id)
        return Button { press(c) } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: c.icon).font(.system(size: 22, weight: .semibold))
                        .foregroundColor(applied ? DS.Color.provider : (isArmed ? DS.Color.provider : DS.Color.unknown))
                        .frame(width: 30)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Text(c.id).font(DS.sans(16, .heavy)).foregroundColor(DS.Color.data)
                            if applied {
                                Text("ON").font(DS.mono(8, .bold)).tracking(0.9).foregroundColor(DS.Color.provider)
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .overlay(Capsule().stroke(DS.Color.provider.opacity(0.6), lineWidth: 1))
                            }
                        }
                        Text(c.what).font(DS.sans(11.5)).foregroundColor(DS.Color.unknown).lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    // The price stays on the tile, and it is large — the driver never has to open
                    // something to find out what a thing costs.
                    Text("◆\(c.cost)")
                        .font(DS.mono(22, .heavy))
                        .foregroundColor(DS.Color.provider)
                        .fixedSize()
                }
                // The armed state's own line, in place of a dialog. Duration wording stays neutral —
                // how long a paid pick persists is an open ruling, so it claims neither "this route"
                // nor "permanently".
                if isArmed {
                    Rectangle().fill(DS.Color.provider.opacity(0.35)).frame(height: 1)
                        .padding(.top, 15).padding(.bottom, 13)
                    HStack(spacing: 10) {
                        Text(armedLine(c, applied: applied, afford: afford))
                            .font(DS.sans(12.5, .semibold))
                            .foregroundColor(applied ? DS.Color.unknown : (afford ? DS.Color.provider : DS.Color.attention))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Image(systemName: applied ? "power.circle.fill"
                                                 : (afford ? "arrow.right.circle.fill" : "chevron.right.circle.fill"))
                            .font(.system(size: 22))
                            .foregroundColor(applied ? DS.Color.unknown : (afford ? DS.Color.provider : DS.Color.attention))
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(fill(applied: applied, armed: isArmed)))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(stroke(applied: applied, armed: isArmed), lineWidth: applied || isArmed ? 1.5 : 1))
            // Finding 6 · the gate's promise lands HERE: the tile the blocker sent the driver for
            // pulses on arrival — amber, honestly, because it is the one thing asking for them.
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(DS.Color.attention.opacity(spotlit ? 0.9 : 0), lineWidth: 2)
                .scaleEffect(spotlit ? 1.0 : 1.02))
            .animation(spotlit ? .easeInOut(duration: 0.55).repeatCount(5, autoreverses: true) : .default,
                       value: spotlit)
            .shadow(color: spotlit ? DS.Color.attention.opacity(0.35) : DS.Color.provider.opacity(isArmed ? 0.55 : 0), radius: 16)
            .animation(DS.Motion.settle, value: isArmed)
            .animation(DS.Motion.settle, value: applied)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(applied ? "\(c.id), on. Tap to turn off."
                                    : (isArmed ? "\(c.id), armed. Tap again to turn on for ◆\(c.cost)."
                                               : "\(c.id), ◆\(c.cost). Tap to arm."))
    }

    /// The armed tile's own line, in place of a dialog. The OFF case states plainly that the money does
    /// not come back, because turning something off is not a return and refund is an unruled SEAM.
    private func armedLine(_ c: Capability, applied: Bool, afford: Bool) -> String {
        if applied { return "Tap again to turn it off. Your ◆\(c.cost) stays spent — this isn't a refund." }
        if afford { return "Tap again to turn it on and deduct ◆\(c.cost) RouteFuel. We'll leave it on for you." }
        return "You have ◆\(app.diamonds). Tap again to top up."
    }

    private func fill(applied: Bool, armed: Bool) -> Color {
        if applied { return DS.Color.provider.opacity(0.12) }
        if armed { return DS.Color.provider.opacity(0.22) }
        return Color.white.opacity(0.04)
    }
    private func stroke(applied: Bool, armed: Bool) -> Color {
        if applied { return DS.Color.provider.opacity(0.55) }
        if armed { return DS.Color.provider }
        return DS.Color.stroke
    }

    // MARK: arm → commit, entirely in-tile

    private func press(_ c: Capability) {
        if app.tuneSpotlight == c.id { app.tuneSpotlight = nil }   // the promise landed; the pulse rests
        if armed == c.id {
            // Tap two on the same tile: turn off, commit, or take the top-up path. A priced control
            // always does something — never a silent no-op.
            withAnimation(DS.Motion.settle) { armed = nil }
            if app.appliedCapabilities.contains(c.id) { app.removeCapability(c.id) }
            else if app.canAfford(c.id) { app.applyCapability(c.id) }
            else { app.showSheet(.store) }
        } else {
            // Tap one, or tap a different tile: arm this one. Arming another disarms the first.
            withAnimation(DS.Motion.settle) { armed = c.id }
        }
    }

    private var balance: some View {
        HStack(spacing: 10) {
            Image(systemName: "diamond.fill").font(.system(size: 15)).foregroundColor(DS.Color.provider)
            Text("RouteFuel").font(DS.sans(13, .bold)).foregroundColor(DS.Color.provider)
            Spacer()
            Text("◆ \(app.diamonds)").font(DS.mono(14, .bold)).foregroundColor(DS.Color.provider)
            // WIRE: Top up → RouteFuel purchase (StoreKit). NOT WIRED TODAY — the wallet is a local
            //       ledger and topping up charges no one.
            JRIButton("Top up", kind: .chip, size: .compact, fullWidth: false) { app.showSheet(.store) }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: DS.Radius.card).fill(DS.Color.provider.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: DS.Radius.card).stroke(DS.Color.provider.opacity(0.3), lineWidth: 1))
    }
}

// MARK: - Run complete
//
// The last stop is finished. Previously this was a bare hop back to the hub, which meant a finished run
// left no trace and the saved-routes screen listed fixtures nothing in the app could create.
//
// Nothing is saved until the driver says so, and declining discards cleanly — a half-saved route is
// worse than none. This is not a post-purchase announcement: the driver has just finished a day's work
// and the run is genuinely over, so closing it deliberately is the honest end of the flow.
// WIRE: keep → write a reusable route [RouteLedger] · discard → drop the run, keep the visit records

struct RunCompleteSheet: View {
    @EnvironmentObject private var app: AppModel

    var body: some View {
        // wsh1 · the window carries the healthy finish (keep); "Don't keep it" is the content
        // alternative. DECLARED CALL: two commitments exist here, and the window never lists — the
        // primary one rides the window, the decline stays a quiet row above it.
        SheetShell("Run finished", face: WindowFace(title: "Keep this route", icon: "bookmark.fill", state: .ready) { app.keepRun() }) {
            VStack(alignment: .leading, spacing: 16) {
                if let r = app.finishedRun {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(r.name).font(DS.sans(19, .black)).foregroundColor(DS.Color.data)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(r.summary).font(DS.mono(11, .bold)).foregroundColor(DS.Color.unknown)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: DS.Radius.card).fill(Color.white.opacity(0.04)))
                    .overlay(RoundedRectangle(cornerRadius: DS.Radius.card).stroke(DS.Color.stroke, lineWidth: 1))
                }
                Text("Keep it and it's in your saved routes to run again. Either way your stops are done and today's record stays.")
                    .font(DS.sans(13)).foregroundColor(DS.Color.unknown).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                JRIButton("Don't keep it", kind: .secondary, size: .large) { app.discardRun() }
                Text("Swipe this away and it waits for you in Saved routes.")
                    .font(DS.sans(11.5)).foregroundColor(DS.Color.label)
                    .frame(maxWidth: .infinity, alignment: .center)
            }.padding(.top, 6)
        }
        // Catches the drag-dismiss and the scrim-tap, which set the sheet binding to nil directly.
        // A reflex swipe answers nothing, so it parks the run rather than destroying it.
        .onDisappear { if app.finishedRun != nil { app.parkRun() } }
    }
}

// MARK: - Store (RouteFuel top-up)

struct StoreSheet: View {
    @EnvironmentObject private var app: AppModel
    @State private var tier = 100
    private let tiers = [(50, "$4.99"), (100, "$8.99"), (250, "$19.99")]
    var body: some View {
        SheetShell("RouteFuel", face: WindowFace(title: "Done") { app.hideSheet() }) {
            VStack(alignment: .leading, spacing: 18) {
                Text("RouteFuel powers the paid extras — truck-aware routing, live intel. Buy once, spend when you add an extra. Replanning never re-charges, and navigation is always free.")
                    .font(DS.sans(13)).foregroundColor(DS.Color.unknown).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 10) {
                    ForEach(tiers, id: \.0) { t in
                        Button { withAnimation(DS.Motion.settle) { tier = t.0 } } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "diamond.fill").font(.system(size: 18)).foregroundColor(DS.Color.provider)
                                Text("◆ \(t.0)").font(DS.mono(18, .bold)).foregroundColor(DS.Color.data)
                                Spacer()
                                Text(t.1).font(DS.sans(15, .heavy)).foregroundColor(DS.Color.provider)
                                Image(systemName: tier == t.0 ? "checkmark.circle.fill" : "circle").font(.system(size: 20)).foregroundColor(tier == t.0 ? DS.Color.provider : DS.Color.label)
                            }
                            .padding(16)
                            .background(RoundedRectangle(cornerRadius: DS.Radius.card).fill(tier == t.0 ? DS.Color.provider.opacity(0.08) : .white.opacity(0.03)))
                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.card).stroke(tier == t.0 ? DS.Color.provider.opacity(0.4) : DS.Color.glassStroke, lineWidth: 1))
                        }.buttonStyle(.plain)
                    }
                }
                // WIRE: Buy → StoreKit purchase. NOT WIRED ANYWHERE TODAY: RouteFuel is a real local
                //       ledger and "topping up" charges no one. Nothing here should imply a real charge
                //       until StoreKit lands. [LiveStoreService — TODO comments only]
                JRIButton("Buy ◆\(tier)", kind: .primary, state: .paid, size: .large) { app.diamonds += tier; app.hideSheet() }
            }.padding(.top, 6)
        }
    }
}

// MARK: - Add stop

struct AddStopSheet: View {
    @EnvironmentObject private var app: AppModel
    var body: some View {
        // ea3c · this sheet's exit produces nothing (rows act on their own) — plain Close, no check.
        // -53 · wf1a: an exit is `.plain` (tappable), never `.dull` (disabled). Close always closes.
        SheetShell("Add stops", face: WindowFace(title: "Close", state: .plain) { app.hideSheet() }) {
            VStack(spacing: 12) {
                addRow("magnifyingglass", "Search an address", "Find a place and drop a pin") { app.hideSheet() }
                addRow("doc.on.clipboard", "Paste a list", "Paste addresses — we structure them") { app.hideSheet() }
                addRow("tablecells", "Import a spreadsheet", "CSV or XLSX from Files") { app.hideSheet() }
                addRow("doc.text.viewfinder", "Scan a manifest", "Read addresses off a photo") { app.hideSheet() }
            }.padding(.top, 6)
        }
    }
    private func addRow(_ icon: String, _ title: String, _ sub: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            HStack(spacing: 14) {
                Circle().fill(DS.Color.data.opacity(0.14)).frame(width: 42, height: 42)
                    .overlay(Image(systemName: icon).font(.system(size: 17)).foregroundColor(DS.Color.data))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                    Text(sub).font(DS.sans(12)).foregroundColor(DS.Color.unknown)
                }
                Spacer(); Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(DS.Color.label)
            }.padding(14).glass(DS.Radius.card)
        }.buttonStyle(.plain)
    }
}

// MARK: - Customize stop (name · address · dwell · hours)

struct CustomizeSheet: View {
    @EnvironmentObject private var app: AppModel
    private var stop: Stop { app.focusedStop ?? Stop.none }
    var body: some View {
        SheetShell("Customize stop", face: WindowFace(title: "Done") { app.hideSheet() }) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(stop.name).font(DS.sans(19, .black)).foregroundColor(DS.Color.data)
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.and.ellipse").font(.system(size: 12)).foregroundColor(DS.Color.data)
                        Text(stop.street).font(DS.sans(13)).foregroundColor(DS.Color.unknown)
                    }
                    Text(stop.statusLine).font(DS.sans(12.5, .semibold)).foregroundColor(stop.hoursTone.color)
                }
                // §B · the slot IS the control here too: this card and the stop row are two entry
                // points to the SAME dwell sheet. The stepper that lived here is gone with it.
                VStack(alignment: .leading, spacing: 8) {
                    Text("TIME AT STOP").font(DS.mono(9, .bold)).tracking(9 * 0.16).foregroundColor(DS.Color.label)
                    Button { app.openDwell(stop.id) } label: {
                        HStack(spacing: 10) {
                            // …-d2a7 · quiet, like the row chip: unknown when unset, truth when set.
                            Image(systemName: "timer").font(.system(size: 15))
                                .foregroundColor(stop.dwell == nil ? DS.Color.unknown : DS.Color.truth)
                            Text(stop.dwell.map(AppModel.plainDuration) ?? "Not set")
                                .font(DS.sans(16, .heavy))
                                .foregroundColor(stop.dwell == nil ? DS.Color.unknown : DS.Color.truth)
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(DS.Color.label)
                        }
                        .padding(14).glass(DS.Radius.card).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }.padding(.top, 6)
        }
    }
}

// MARK: - Dwell (ARCH-20260813T211200-f5a9 — never assumed, per-stop, any duration)
//
// TRIP-ONLY BY DESIGN (§C): the stop's name and one question. No address, no phone, no hours, no
// customer anything — nothing here changes a fact about the PLACE. This is a property of THIS run at
// THIS stop. Two entry points, one sheet: a stop row's dwell slot (that stop) and the bar's DWELL
// tile (every stop).

struct DwellSheet: View {
    @EnvironmentObject private var app: AppModel
    // JAMES, 2026-08-13, verbatim law for this sheet: the customer name; right below it the date and
    // that day's business hours; then "how long" ASKED AS A BUTTON, not a sentence; then the same
    // days · hours · minutes wheels; then Done. THAT IS THE WHOLE SHEET. "Until when" is deleted.
    // (This supersedes -34 §C's "no hours" line for the hours only — still no address, no phone.)
    @State private var days = 0
    @State private var hours = 0
    @State private var minutes = 0

    private var target: Stop? { app.dwellTargetID.flatMap { id in app.stops.first { $0.id == id } } }
    private var total: Int { days * 1440 + hours * 60 + minutes }

    var body: some View {
        // §A · zero stays REJECTED — the face is dull and inert until the wheels say something.
        SheetShell(target?.name ?? "Every stop",
                   face: WindowFace(title: "Done", icon: total > 0 ? "checkmark" : nil, state: total > 0 ? .ready : .dull) {
                       guard total > 0 else { return }
                       if let t = target { app.setDwell(t.id, total) }
                       else { for st in app.stops { app.setDwell(st.id, total) } }
                       app.hideSheet()
                   }) {
            VStack(alignment: .leading, spacing: 16) {
                // The date and that day's hours, right under the name. No hours = says so; never invented.
                if let t = target {
                    Text(t.bizHours.map { "\(Stop.todayStr) | \($0)" } ?? "No hours on file")
                        .font(DS.mono(11, .bold)).tracking(0.4)
                        .foregroundColor(t.bizHours == nil ? DS.Color.unknown : t.hoursTone.color)
                }
                // The ask, as a button — not a sentence.
                Text("How long?").font(DS.sans(13, .heavy)).foregroundColor(DS.Color.data)
                    .padding(.horizontal, 16).padding(.vertical, 11)
                    .glassEffect(.regular.tint(Color.black.opacity(0.18)), in: Capsule())
                HStack(spacing: 0) {
                    // r7qv §1 · MINUTES was the longest word on this sheet and the first to wrap in a
                    // narrow column. Icons buy back the space the words cost. The glyph carries the
                    // unit; the number carries the value; nothing wraps.
                    wheel("calendar", 0...14, $days)
                    wheel("clock", 0...23, $hours)
                    wheel("timer", stride: 5, 0...55, $minutes)
                }
                .frame(height: 132)
                .glassEffect(.regular.tint(Color.black.opacity(0.12)), in: RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
            }
            .padding(.top, 6)
            .onAppear {
                if let d = target?.dwell { days = d / 1440; hours = (d % 1440) / 60; minutes = (d % 60) / 5 * 5 }
            }
        }
    }

    /// `symbol` is an SF Symbol name, not a word (r7qv §1). Named `symbol` rather than `label` so a
    /// future edit cannot mistake it for copy and pass a word back in.
    private func wheel(_ symbol: String, stride step: Int = 1, _ range: ClosedRange<Int>, _ sel: Binding<Int>) -> some View {
        VStack(spacing: 4) {
            let unit = symbol == "calendar" ? "Days" : symbol == "clock" ? "Hours" : "Minutes"
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).foregroundColor(DS.Color.label)
                .accessibilityLabel(unit)
            // The wheel style does not draw this label, but VoiceOver reads it — so losing the visible
            // word must not lose the spoken one. Icons are for the eye; the unit stays spelled out here.
            Picker(unit, selection: sel) {
                ForEach(Array(Swift.stride(from: range.lowerBound, through: range.upperBound, by: step)), id: \.self) { v in
                    Text("\(v)").font(DS.sans(18, .bold)).tag(v)
                }
            }
            .pickerStyle(.wheel).clipped()
        }.frame(maxWidth: .infinity)
    }
}

// MARK: - Fuel finder (centered — priced stations)

struct FuelFinderSheet: View {
    @EnvironmentObject private var app: AppModel
    // WIRE: none yet — Fuel Finder has real ranking math and NO live station source. It renders empty
    //       on purpose. Do not populate it with sample stations: an invented price at an invented
    //       station is the most expensive kind of fake data in this app.
    var body: some View {
        SheetShell("Fuel near you", face: WindowFace(title: "Done") { app.hideSheet() }) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 11) {
                    Circle().fill(DS.Color.fillSubtle).frame(width: 40, height: 40)
                        .overlay(Image(systemName: "fuelpump").font(.system(size: 16)).foregroundColor(DS.Color.unknown))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("No stations on file").font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                        Text("We don't have a station feed connected yet, so there's nothing here to rank. When one is connected this fills in along your route.")
                            .font(DS.sans(12)).foregroundColor(DS.Color.unknown).lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: DS.Radius.card).fill(DS.Color.fillFaint))
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.card).stroke(DS.Color.stroke, lineWidth: 1))

                Text("Your own price is still yours to set — the Garage's Fuel row feeds every cost figure in the app.")
                    .font(DS.sans(12.5)).foregroundColor(DS.Color.unknown).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                JRIButton("Set my price", icon: "arrow.right", kind: .secondary, size: .large) {
                    app.hideSheet(); app.dayModal = .fuel
                }
            }.padding(.top, 6)
        }
    }
}

// MARK: - Vehicles

struct VehicleSheet: View {
    @EnvironmentObject private var app: AppModel
    var body: some View {
        SheetShell("Vehicles", face: WindowFace(title: "Done") { app.hideSheet() }) {
            VStack(spacing: 10) {
                Text("The active vehicle decides whether truck-aware routing is required at all. Switch to the car and the truck check stops applying.")
                    .font(DS.sans(12.5)).foregroundColor(DS.Color.unknown).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // WIRE: row tap → set active vehicle profile; invalidates any solved route
                ForEach(Array(app.vehicles.enumerated()), id: \.element.id) { i, v in
                    let active = i == app.activeVehicle
                    Button { app.selectVehicle(i) } label: {
                        HStack(spacing: 12) {
                            Circle().fill(active ? DS.Color.chip2 : DS.Color.fillSubtle).frame(width: 42, height: 42)
                                .overlay(Image(systemName: v.icon).font(.system(size: 17))
                                    .foregroundColor(active ? DS.Color.data : DS.Color.unknown))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(v.name).font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                                Text(active ? "Active · \(v.detail)" : v.detail)
                                    .font(DS.mono(10)).foregroundColor(DS.Color.unknown)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                            }
                            Spacer()
                            Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20)).foregroundColor(active ? DS.Color.truth : DS.Color.label)
                        }
                        .padding(14).glass(DS.Radius.card)
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.card)
                            .stroke(active ? DS.Color.stroke : .clear, lineWidth: 1))
                    }.buttonStyle(.plain)
                }
                // WIRE: none yet — adding a vehicle is the setup form; not wired from this sheet.
                // wsh1 worked example, verbatim: "Add a vehicle is a choice, so it stays a row."
                Button { app.hideSheet() } label: {
                    HStack(spacing: 12) {
                        Circle().fill(DS.Color.fillSubtle).frame(width: 42, height: 42)
                            .overlay(Image(systemName: "plus").font(.system(size: 17, weight: .semibold)).foregroundColor(DS.Color.unknown))
                        Text("Add a vehicle").font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                        Spacer()
                    }
                    .padding(14).glass(DS.Radius.card)
                }.buttonStyle(.plain)
            }.padding(.top, 6)
        }
    }
}

// MARK: - Backup + Calendar (lean confirmations)

struct BackupSheet: View {
    @EnvironmentObject private var app: AppModel
    var body: some View {
        // WIRE: Save a copy → export routes/stops/places [Files / iCloud]
        SheetShell("Backup", face: WindowFace(title: "Save a copy", icon: "icloud.and.arrow.up") { app.hideSheet() }) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Save a copy of your routes, stops and places to Files or iCloud. Your data never leaves the phone unless you send it.")
                    .font(DS.sans(13)).foregroundColor(DS.Color.unknown).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }.padding(.top, 6)
        }
    }
}

struct CalendarSheet: View {
    @EnvironmentObject private var app: AppModel
    var body: some View {
        // WIRE: Sync today → EventKit write of today's route with arrival windows
        SheetShell("Calendar", face: WindowFace(title: "Sync today", icon: "calendar") { app.hideSheet() }) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Sync today's route to your calendar so your day is blocked out with arrival windows.")
                    .font(DS.sans(13)).foregroundColor(DS.Color.unknown).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }.padding(.top, 6)
        }
    }
}

// MARK: - Day modals (centered pop-ups — Target · Dwell · Fuel)
//
// 2026-08-12: TARGET replaced Block on the front page and carries both time anchors. BLOCK left for the
// Garage (personal time — see the placement doctrine), so it is a full sheet now, not a day-modal.
// FUEL is raised from the Garage's Fuel row. Every value reads DATA per the brand code.

struct DayModalCard: View {
    @EnvironmentObject private var app: AppModel
    let kind: DayModal
    @State private var price = "5.80"
    /// The picker edits a DRAFT; nothing reaches the model until Done, so a spin mid-scroll can't
    /// invalidate the solve on every tick.
    @State private var targetDraft = AppModel.at(16, 42)
    /// TICKET-THRESH · the running-late threshold, in minutes, seeded from the store on appear. This
    /// is the door TICKET-…-2210 asked Builder to wire — a `.lateThreshold` case of the EXISTING
    /// value-entry modal (same host as .fuel), not a second minutes picker. Writes back through
    /// Thresholds.set(.runningLate,). COPY + exact treatment below are CANDIDATES — Designer/James own
    /// the final words and look; the wiring is what this delivers.
    @State private var lateMin = ""
    var body: some View {
        ZStack {
            DS.Color.scrim.ignoresSafeArea().onTapGesture { withAnimation(DS.Motion.settle) { app.dayModal = nil } }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    Circle().fill(tone.opacity(0.14)).frame(width: 40, height: 40)
                        .overlay(Image(systemName: glyph).font(.system(size: 17, weight: .semibold)).foregroundColor(tone))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title).font(DS.sans(17, .black)).foregroundColor(DS.Color.data)
                        Text(sub).font(DS.sans(12)).foregroundColor(DS.Color.unknown)
                    }
                    Spacer()
                    // wsh1 · the corner ✕ is dead here too: Done commits, the scrim leaves.
                }.padding(.bottom, 16)
                content
                JRIButton("Done", kind: .primary, state: .ready, size: .large) { commit() }.padding(.top, 18)
            }
            .padding(20).frame(maxWidth: 340)
            .background(GlassPane(shape: RoundedRectangle(cornerRadius: DS.Radius.sheet), tint: 0.45))
            .padding(.horizontal, 24)
        }
        .transition(.opacity)
        .onAppear { if kind == .lateThreshold, lateMin.isEmpty { lateMin = String(Thresholds.value(ruled: .runningLate)) } }
    }

    /// The badge tint is deliberately the DATA tone, not blue or amber: blue is VOICE and amber is
    /// ATTENTION under the brand code, and a value-entry modal is neither.
    private var tone: Color { DS.Color.data }
    private var glyph: String {
        switch kind {
        case .target: return "target"
        case .fuel:   return "fuelpump.fill"
        case .lateThreshold: return "clock.badge.exclamationmark"
        }
    }
    private var title: String {
        switch kind {
        case .target: return "Target"
        case .fuel:   return "Fuel price"
        case .lateThreshold: return "Running late"          // CANDIDATE copy — James/Designer own final
        }
    }
    private var sub: String {
        switch kind {
        case .target: return "Today's time anchor — one or the other"
        case .fuel:   return "What you're paying per gallon"
        case .lateThreshold: return "How far past target before JRI says so"   // CANDIDATE copy
        }
    }

    private func commit() {
        switch kind {
        case .fuel:   app.fuelPrice = Double(price)
        case .target: app.commitTarget(targetDraft)
        case .lateThreshold: if let m = Int(lateMin.trimmingCharacters(in: .whitespaces)), m >= 0 { Thresholds.set(.runningLate, m) }
        }
        withAnimation(DS.Motion.settle) { app.dayModal = nil }
    }

    @ViewBuilder private var content: some View {
        switch kind {
        case .target:
            VStack(alignment: .leading, spacing: 14) {
                // Two anchors, one at a time. "Done by", NEVER "Arrive by" — on a multi-stop route
                // "arrive by" is ambiguous (arrive by which stop?). Done by = when the driver is finished.
                HStack(spacing: 8) {
                    ForEach(TargetMode.allCases, id: \.self) { m in
                        Button { app.setTargetMode(m) } label: {
                            Text(m.label).font(DS.sans(13, .heavy))
                                .foregroundColor(app.targetMode == m ? DS.Color.data : DS.Color.unknown)
                                .frame(maxWidth: .infinity).padding(.vertical, 11)
                                .segmentGlass(RoundedRectangle(cornerRadius: 11, style: .continuous),
                                              selected: app.targetMode == m)
                        }.buttonStyle(.plain)
                    }
                }
                DatePicker("", selection: $targetDraft, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.wheel).labelsHidden()
                    .frame(maxHeight: 160).clipped()
                Text(app.targetMode.explain).font(DS.sans(12.5)).foregroundColor(DS.Color.unknown)
                    .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
        case .fuel:
            HStack(spacing: 8) {
                Text("$").font(DS.sans(24, .black)).foregroundColor(DS.Color.data)
                TextField("0.00", text: $price).font(DS.sans(24, .black)).foregroundColor(DS.Color.data).keyboardType(.decimalPad).textFieldStyle(.plain)
                Text("/ gal").font(DS.sans(14, .medium)).foregroundColor(DS.Color.unknown)
            }.padding(14).glass(DS.Radius.card)
        case .lateThreshold:
            // Same value-entry treatment as .fuel — a number and its unit — per "do not build a
            // second minutes picker". CANDIDATE look; Designer may re-skin.
            HStack(spacing: 8) {
                TextField("15", text: $lateMin).font(DS.sans(24, .black)).foregroundColor(DS.Color.data).keyboardType(.numberPad).textFieldStyle(.plain)
                Text("min late").font(DS.sans(14, .medium)).foregroundColor(DS.Color.unknown)
            }.padding(14).glass(DS.Radius.card)
        }
    }
}

// MARK: - Mint a quick-add chip (the plus affordance)
//
// HARD CONSTRAINT (search/endpoints ticket §2): there is NO address search, NO address lookup and NO
// "help me find a place" in this flow. The plus only binds to something the driver ALREADY has — a saved
// place or a recent stop. JRI does not find addresses. The chip row is user-curated and growable: the
// driver builds it, we don't populate it for them.

struct MintChipSheet: View {
    @EnvironmentObject private var app: AppModel
    @State private var name = ""
    @State private var icon = "mappin.circle.fill"
    @State private var boundAddr: String? = nil
    @State private var boundLabel: String? = nil

    private let icons = ["mappin.circle.fill", "house.fill", "briefcase.fill", "cart.fill",
                         "building.2.fill", "wrench.and.screwdriver.fill"]

    var body: some View {
        SheetShell("Save this as a shortcut",
                   face: WindowFace(title: boundAddr == nil ? "Pick a place first" : "Save shortcut",
                                    icon: boundAddr == nil ? nil : "checkmark",
                                    state: boundAddr == nil ? .dull : .ready) {
                       guard let addr = boundAddr else { return }
                       app.mintChip(name: name.isEmpty ? (boundLabel ?? "Saved") : name, icon: icon, addr: addr)
                       app.hideSheet()
                   }) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Name it, then point it at a place you've already saved or been to. We don't look addresses up — this only builds a shortcut to what's yours.")
                    .font(DS.sans(13)).foregroundColor(DS.Color.unknown).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                TextField("Name it (e.g. Yard)", text: $name)
                    .font(DS.sans(16, .semibold)).foregroundColor(DS.Color.data).textFieldStyle(.plain)
                    .padding(13).glass(DS.Radius.card)

                VStack(alignment: .leading, spacing: 8) {
                    Text("ICON").font(DS.mono(9, .bold)).tracking(9 * 0.16).foregroundColor(DS.Color.label)
                    HStack(spacing: 8) {
                        ForEach(icons, id: \.self) { g in
                            Button { withAnimation(DS.Motion.settle) { icon = g } } label: {
                                Image(systemName: g).font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(icon == g ? DS.Color.data : DS.Color.unknown)
                                    .frame(width: 44, height: 44)   // PRES F5 + the 44pt floor
                                    .segmentGlass(Circle(), selected: icon == g)
                            }.buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("POINT IT AT").font(DS.mono(9, .bold)).tracking(9 * 0.16).foregroundColor(DS.Color.label)
                    // §F · with an empty rolodex there is nothing to point at, and this sheet used to
                    // dead-end silently. It says so, and says what to do instead.
                    if app.places.isEmpty && app.recents.isEmpty {
                        Text("Nothing saved yet — search for a stop first.")
                            .font(DS.sans(13)).foregroundColor(DS.Color.unknown)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.vertical, 4)
                    }
                    VStack(spacing: 0) {
                        ForEach(app.places) { p in bindRow(p.name, p.addr, "bookmark.fill") }
                        ForEach(app.recents) { r in bindRow(r.title, r.sub, "clock.arrow.circlepath") }
                    }
                    .glass(DS.Radius.card)
                }

// The commit rides the window (wsh1); the face arms when a place is bound.
            }.padding(.top, 6)
        }
    }

    private func bindRow(_ title: String, _ addr: String, _ glyph: String) -> some View {
        let picked = boundAddr == addr
        return Button { withAnimation(DS.Motion.settle) { boundAddr = addr; boundLabel = title } } label: {
            HStack(spacing: 12) {
                Image(systemName: glyph).font(.system(size: 14)).foregroundColor(DS.Color.unknown).frame(width: 24)
                // TRUNCATION AUDIT (2026-08-19) · THE WORST INSTANCE IN THE APP, because the error
                // COMPOUNDS: this row BINDS the full address (boundAddr = addr) while showing a cut
                // one, so a shortcut chosen against a truncated label is wrong FOREVER and drops the
                // wrong stop into every future route on one tap (§9 wedge — no truck rolls on a bad
                // stop). Identity wins: the name holds priority, the address holds a scale floor so
                // its TAIL — city/state/ZIP, the part that separates two recents on one street —
                // shrinks rather than vanishes.
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(DS.sans(14.5, .semibold)).foregroundColor(DS.Color.data)
                        .lineLimit(1).minimumScaleFactor(0.8).layoutPriority(2)
                    Text(addr).font(DS.mono(10)).foregroundColor(DS.Color.unknown)
                        .lineLimit(1).minimumScaleFactor(0.7).layoutPriority(1)
                }
                Spacer()
                Image(systemName: picked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18)).foregroundColor(picked ? DS.Color.data : DS.Color.label)
            }
            .padding(.horizontal, 13).padding(.vertical, 11).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

// MARK: - Block time (GARAGE — personal reserved time)
//
// Block is the driver's own "me time" held out of the day — daily prayer, a standing appointment — and
// the route is planned around it. It lives in the Garage, not the front page, because it is IDENTITY:
// data unique to this driver (placement doctrine, Model.swift). Entered as a start-and-finish clock
// (A to B), never a minute spinner, and it supports as many entries as the driver wants plus recurrence.

struct BlockSheet: View {
    @EnvironmentObject private var app: AppModel
    @State private var adding = false
    @State private var label = ""
    @State private var start = AppModel.at(12, 30)
    @State private var end = AppModel.at(12, 50)
    @State private var repeatsDaily = true

    var body: some View {
        // wsh1 · the face follows the task in flight: while the add-form is open the finish is
        // "Save block"; otherwise the sheet's finish is Done.
        SheetShell("Block time",
                   face: adding
                       ? WindowFace(title: "Save block", icon: "checkmark", state: .ready) {
                             app.addBlock(BlockEntry(label: label.isEmpty ? "Block" : label,
                                                     start: start, end: end, repeatsDaily: repeatsDaily))
                             label = ""; withAnimation(DS.Motion.settle) { adding = false }
                         }
                       : WindowFace(title: "Done") { app.hideSheet() }) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Your own time, held out of the day. JRI plans the route around it — it never books over a block.")
                    .font(DS.sans(13)).foregroundColor(DS.Color.unknown).lineSpacing(2).fixedSize(horizontal: false, vertical: true)

                if !app.blocks.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(app.blocks) { b in
                            HStack(spacing: 12) {
                                Circle().fill(DS.Color.data.opacity(0.12)).frame(width: 38, height: 38)
                                    .overlay(Image(systemName: "calendar.badge.clock").font(.system(size: 15)).foregroundColor(DS.Color.data))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(b.label).font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                                    HStack(spacing: 6) {
                                        Text(b.range).font(DS.mono(11, .bold)).foregroundColor(DS.Color.unknown)
                                        if b.repeatsDaily {
                                            Text("DAILY").font(DS.mono(7.5, .bold)).tracking(0.8).foregroundColor(DS.Color.label)
                                                .padding(.horizontal, 5).padding(.vertical, 2)
                                                .overlay(Capsule().stroke(DS.Color.stroke, lineWidth: 1))
                                        }
                                    }
                                }
                                Spacer()
                                Button {
                                    app.askConfirm(title: "Remove \(b.label)?",
                                                   body: "That time goes back to the route, and your day will re-solve around the change.",
                                                   label: "Remove") { app.removeBlock(b.id) }
                                } label: {
                                    Image(systemName: "trash").font(.system(size: 14, weight: .semibold)).foregroundColor(DS.Color.critical)
                                        .frame(width: 36, height: 36)
                                }.buttonStyle(.plain).accessibilityLabel("Remove \(b.label)")
                            }.padding(.vertical, 10)
                            if b.id != app.blocks.last?.id { Rectangle().fill(DS.Color.hairline2).frame(height: 1) }
                        }
                    }
                }

                if adding {
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("What is it? (e.g. Prayer)", text: $label)
                            .font(DS.sans(15, .semibold)).foregroundColor(DS.Color.data).textFieldStyle(.plain)
                            .padding(13).glass(DS.Radius.card)
                        // A to B clock entry — a start and a finish, not a duration spinner.
                        HStack(spacing: 10) {
                            clockField("FROM", $start)
                            clockField("TO", $end)
                        }
                        Button { withAnimation(DS.Motion.settle) { repeatsDaily.toggle() } } label: {
                            HStack(spacing: 10) {
                                Image(systemName: repeatsDaily ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20)).foregroundColor(repeatsDaily ? DS.Color.data : DS.Color.label)
                                Text("Repeat every day").font(DS.sans(14, .semibold)).foregroundColor(DS.Color.data)
                                Spacer()
                            }
                        }.buttonStyle(.plain)
                    }
                } else {
                    JRIButton("Add a block", icon: "plus", kind: .secondary, size: .large) {
                        withAnimation(DS.Motion.settle) { adding = true }
                    }
                }
            }.padding(.top, 6)
        }
    }

    private func clockField(_ eyebrow: String, _ value: Binding<Date>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow).font(DS.mono(8.5, .heavy)).tracking(1).foregroundColor(DS.Color.label)
            DatePicker("", selection: value, displayedComponents: .hourAndMinute)
                .labelsHidden().datePickerStyle(.compact)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12).glass(DS.Radius.card)
    }
}
